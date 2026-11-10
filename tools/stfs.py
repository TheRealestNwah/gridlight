"""Read and unpack Xbox 360 STFS packages (CON, LIVE, PIRS), such as an XBLA game.

    python -B tools/stfs.py info <package>
    python -B tools/stfs.py extract <package> <output folder>

Layout follows the public STFS descriptions used by Xenia and Velocity. Every data
block is checked against the SHA-1 stored in its level-0 hash table.
"""

import argparse
import hashlib
import json
import struct
import sys
from pathlib import Path

BLOCK_SIZE = 0x1000
BLOCKS_PER_TABLE = 170
ENTRY_SIZE = 0x40
END_OF_CHAIN = 0xFFFFFF
ROOT_PARENT = 0xFFFF
MAGICS = (b"CON ", b"LIVE", b"PIRS")
CONTENT_TYPES = {
    0x000D0000: "Arcade title",
    0x000B0000: "Installer",
    0x00080000: "Game demo",
    0x00000002: "Marketplace content",
    0x00000001: "Saved game",
}
INVALID_NAME_CHARS = set('/\\:*?"<>|\0')


class StfsError(ValueError):
    pass


def _u24le(data, offset):
    return data[offset] | data[offset + 1] << 8 | data[offset + 2] << 16


def _utf16_field(data, offset, size=0x80):
    return data[offset:offset + size].decode("utf-16-be", "replace").split("\0", 1)[0]


def parse_header(data):
    """Return the package fields needed to locate and describe its contents."""
    if len(data) < 0x1700:
        raise StfsError("File is too small to be an STFS package.")
    magic = data[0:4]
    if magic not in MAGICS:
        raise StfsError(f"Not an STFS package (magic {magic!r}).")
    (header_size,) = struct.unpack_from(">I", data, 0x340)
    (content_type,) = struct.unpack_from(">I", data, 0x344)
    (title_id,) = struct.unpack_from(">I", data, 0x360)
    (descriptor_type,) = struct.unpack_from(">I", data, 0x3A9)
    if descriptor_type == 1:
        raise StfsError("This is an SVOD package (used for large games), which this tool does not read.")
    if descriptor_type != 0:
        raise StfsError(f"Unknown volume descriptor type {descriptor_type}.")
    flags = data[0x37B]
    total_blocks, free_blocks = struct.unpack_from(">II", data, 0x395)
    return {
        "magic": magic.decode("ascii").strip(),
        "header_size": header_size,
        "content_type": content_type,
        "content_type_name": CONTENT_TYPES.get(content_type, "Unknown"),
        "title_id": f"{title_id:08X}",
        "display_name": _utf16_field(data, 0x411),
        "title_name": _utf16_field(data, 0x1691),
        "read_only": bool(flags & 1),
        "file_table_block_count": struct.unpack_from("<H", data, 0x37C)[0],
        "file_table_block": _u24le(data, 0x37E),
        "total_blocks": total_blocks,
        "free_blocks": free_blocks,
    }


class StfsPackage:
    def __init__(self, data):
        self.data = data
        self.header = parse_header(data)
        self.tables = 1 if self.header["read_only"] else 2
        self.shift = 0 if self.header["read_only"] else 1
        self.first_block = (self.header["header_size"] + BLOCK_SIZE - 1) & ~(BLOCK_SIZE - 1)

    def backing_block(self, n):
        """Map a data block number to its position, skipping interleaved hash tables."""
        block = n
        base = BLOCKS_PER_TABLE
        for _ in range(3):
            block += ((n + base) // base) << self.shift
            if n < base:
                break
            base *= BLOCKS_PER_TABLE
        return block

    def _offset(self, backing):
        offset = self.first_block + backing * BLOCK_SIZE
        if offset + BLOCK_SIZE > len(self.data):
            raise StfsError(f"Block at offset {offset:#x} is past the end of the package.")
        return offset

    def _hash_entry(self, n):
        """Return the (sha1, next block) entry for data block n, picking the valid table copy."""
        if n >= self.header["total_blocks"] and self.header["total_blocks"]:
            raise StfsError(f"Block {n} is outside the package's {self.header['total_blocks']} blocks.")
        block = self.read_raw(n)
        table = self.backing_block((n // BLOCKS_PER_TABLE) * BLOCKS_PER_TABLE) - self.tables
        entry_offset = (n % BLOCKS_PER_TABLE) * 0x18
        expected = hashlib.sha1(block).digest()
        for copy in range(self.tables):
            offset = self._offset(table + copy) + entry_offset
            digest = self.data[offset:offset + 20]
            if digest == expected:
                (info,) = struct.unpack_from(">I", self.data, offset + 20)
                return info & END_OF_CHAIN
        raise StfsError(f"Block {n} does not match its stored SHA-1; the package may be damaged.")

    def read_raw(self, n):
        offset = self._offset(self.backing_block(n))
        return self.data[offset:offset + BLOCK_SIZE]

    def chain(self, start, count, consecutive):
        """Yield count verified data blocks starting at start."""
        n = start
        seen = set()
        for index in range(count):
            if n in seen:
                raise StfsError(f"Block chain loops back to block {n}.")
            seen.add(n)
            following = self._hash_entry(n)
            yield self.read_raw(n)
            if index + 1 < count:
                n = n + 1 if consecutive else following
                if n == END_OF_CHAIN:
                    raise StfsError("Block chain ends early.")

    def entries(self):
        table = b"".join(self.chain(self.header["file_table_block"], self.header["file_table_block_count"], False))
        entries = []
        for offset in range(0, len(table), ENTRY_SIZE):
            raw = table[offset:offset + ENTRY_SIZE]
            name_length = raw[0x28] & 0x3F
            if name_length == 0:
                break
            name = raw[:name_length].decode("latin-1")
            if name in (".", "..") or INVALID_NAME_CHARS.intersection(name):
                raise StfsError(f"Unsafe file name {name!r} in the file table.")
            entries.append({
                "name": name,
                "directory": bool(raw[0x28] & 0x80),
                "consecutive": bool(raw[0x28] & 0x40),
                "blocks": _u24le(raw, 0x29),
                "start": _u24le(raw, 0x2F),
                "parent": struct.unpack_from(">H", raw, 0x32)[0],
                "size": struct.unpack_from(">I", raw, 0x34)[0],
            })
        return entries

    def files(self):
        """Return entries with their relative paths resolved through parent indices."""
        entries = self.entries()

        def path_of(index, depth=0):
            if depth > len(entries):
                raise StfsError("Directory parents form a loop.")
            entry = entries[index]
            parent = entry["parent"]
            if parent == ROOT_PARENT:
                return entry["name"]
            if parent >= len(entries) or not entries[parent]["directory"]:
                raise StfsError(f"{entry['name']!r} has an invalid parent index {parent}.")
            return f"{path_of(parent, depth + 1)}/{entry['name']}"

        for index, entry in enumerate(entries):
            entry["path"] = path_of(index)
        return entries

    def read_file(self, entry):
        if entry["size"] > entry["blocks"] * BLOCK_SIZE:
            raise StfsError(f"{entry['path']} is larger than its allocated blocks.")
        data = b"".join(self.chain(entry["start"], entry["blocks"], entry["consecutive"]))
        return data[:entry["size"]]


def extract(package_path, output):
    package = StfsPackage(Path(package_path).read_bytes())
    output = Path(output).resolve()
    if output.exists() and any(output.iterdir()):
        raise StfsError(f"{output} is not empty.")
    output.mkdir(parents=True, exist_ok=True)
    count = 0
    for entry in package.files():
        target = (output / entry["path"]).resolve()
        if output not in target.parents:
            raise StfsError(f"{entry['path']} would be written outside {output}.")
        if entry["directory"]:
            target.mkdir(parents=True, exist_ok=True)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(package.read_file(entry))
        count += 1
    return count


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    info = commands.add_parser("info", help="print the package header and file list as JSON")
    info.add_argument("package")
    unpack = commands.add_parser("extract", help="unpack every file into an empty folder")
    unpack.add_argument("package")
    unpack.add_argument("output")
    args = parser.parse_args(argv)
    try:
        if args.command == "info":
            package = StfsPackage(Path(args.package).read_bytes())
            report = dict(package.header)
            report["files"] = [
                {"path": e["path"], "size": e["size"]} for e in package.files() if not e["directory"]
            ]
            print(json.dumps(report, indent=2))
        else:
            print(f"Extracted {extract(args.package, args.output)} files.")
    except (StfsError, OSError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
