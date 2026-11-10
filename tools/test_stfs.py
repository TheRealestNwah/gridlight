import hashlib
import struct
import tempfile
import unittest
from pathlib import Path

import stfs

HEADER_SIZE = 0x971A


def u24le(value):
    return bytes((value & 0xFF, value >> 8 & 0xFF, value >> 16 & 0xFF))


class PackageWriter:
    """Builds a small synthetic STFS package. No game data is involved."""

    def __init__(self, read_only=True, magic=b"CON ", descriptor_type=0):
        self.read_only = read_only
        self.magic = magic
        self.descriptor_type = descriptor_type
        self.entries = []
        self.blocks = {0: None}  # data block 0 holds the file table
        self.next = {}

    def directory(self, name, parent=0xFFFF):
        self.entries.append((name.encode("latin-1"), 0x80, 0, 0, parent, 0))
        return len(self.entries) - 1

    def file(self, name, data, parent=0xFFFF, scattered=False):
        count = max(1, -(-len(data) // stfs.BLOCK_SIZE))
        first = max(self.blocks) + 1
        numbers = list(range(first, first + count))
        if scattered:
            numbers.reverse()
        for index, number in enumerate(numbers):
            chunk = data[index * stfs.BLOCK_SIZE:(index + 1) * stfs.BLOCK_SIZE]
            self.blocks[number] = chunk.ljust(stfs.BLOCK_SIZE, b"\0")
            self.next[number] = numbers[index + 1] if index + 1 < count else stfs.END_OF_CHAIN
        flags = 0 if scattered else 0x40
        self.entries.append((name.encode("latin-1"), flags, numbers[0], count, parent, len(data)))
        return len(self.entries) - 1

    def build(self):
        table = bytearray(stfs.BLOCK_SIZE)
        for index, (name, flags, start, count, parent, size) in enumerate(self.entries):
            entry = name.ljust(0x28, b"\0") + bytes((flags | len(name),))
            entry += u24le(count) + u24le(count) + u24le(start)
            entry += struct.pack(">HIII", parent, size, 0, 0)
            table[index * 0x40:(index + 1) * 0x40] = entry
        self.blocks[0] = bytes(table)
        self.next[0] = stfs.END_OF_CHAIN

        header = bytearray(0xA000)
        header[0:4] = self.magic
        struct.pack_into(">II", header, 0x340, HEADER_SIZE, 0x000D0000)
        struct.pack_into(">I", header, 0x360, 0x584108A1)
        header[0x379:0x37C] = bytes((0x24, 0, 1 if self.read_only else 0))
        struct.pack_into("<H", header, 0x37C, 1)
        header[0x37E:0x381] = u24le(0)
        struct.pack_into(">II", header, 0x395, max(self.blocks) + 1, 0)
        struct.pack_into(">I", header, 0x3A9, self.descriptor_type)
        header[0x411:0x411 + 22] = "Test Arcade".encode("utf-16-be")

        package = stfs.StfsPackage.__new__(stfs.StfsPackage)
        package.shift = 0 if self.read_only else 1
        tables = 1 if self.read_only else 2
        body = {}
        for number, data in self.blocks.items():
            body[package.backing_block(number)] = data
            table_block = package.backing_block(number // 170 * 170) - tables
            entry = hashlib.sha1(data).digest() + struct.pack(">I", 0x80000000 | self.next[number])
            # With two copies, only the second is current; the first holds a stale hash.
            for copy in range(tables):
                stored = entry if copy == tables - 1 else bytes(20) + entry[20:]
                body.setdefault(table_block + copy, bytearray(stfs.BLOCK_SIZE))
                body[table_block + copy][number % 170 * 0x18:number % 170 * 0x18 + 0x18] = stored
        image = bytearray(header + bytes((max(body) + 1) * stfs.BLOCK_SIZE))
        for position, data in body.items():
            image[0xA000 + position * stfs.BLOCK_SIZE:0xA000 + (position + 1) * stfs.BLOCK_SIZE] = data
        return bytes(image)


class BackingBlockTests(unittest.TestCase):
    def test_skips_interleaved_hash_tables(self):
        package = stfs.StfsPackage.__new__(stfs.StfsPackage)
        for shift, expected in ((0, {0: 1, 169: 170, 170: 173, 340: 344}), (1, {0: 2, 169: 171, 170: 176})):
            package.shift = shift
            for block, backing in expected.items():
                with self.subTest(shift=shift, block=block):
                    self.assertEqual(package.backing_block(block), backing)


class PackageTests(unittest.TestCase):
    def extract(self, writer):
        with tempfile.TemporaryDirectory() as scratch:
            source = Path(scratch) / "package"
            source.write_bytes(writer.build())
            output = Path(scratch) / "out"
            stfs.extract(source, output)
            return {
                path.relative_to(output).as_posix(): path.read_bytes()
                for path in sorted(output.rglob("*")) if path.is_file()
            }

    def test_reads_header_fields(self):
        header = stfs.parse_header(PackageWriter().build())
        self.assertEqual(header["magic"], "CON")
        self.assertEqual(header["title_id"], "584108A1")
        self.assertEqual(header["content_type_name"], "Arcade title")
        self.assertEqual(header["display_name"], "Test Arcade")
        self.assertTrue(header["read_only"])

    def test_extracts_files_and_directories_for_both_table_layouts(self):
        for read_only in (True, False):
            with self.subTest(read_only=read_only):
                writer = PackageWriter(read_only=read_only)
                writer.file("default.xex", b"XEX2" + bytes(5000))
                folder = writer.directory("data")
                writer.file("small.bin", b"hello", parent=folder)
                files = self.extract(writer)
                self.assertEqual(files["default.xex"], b"XEX2" + bytes(5000))
                self.assertEqual(files["data/small.bin"], b"hello")

    def test_follows_scattered_chains_across_the_170_block_boundary(self):
        payload = bytes(range(256)) * (stfs.BLOCK_SIZE * 180 // 256)
        for read_only in (True, False):
            for scattered in (False, True):
                with self.subTest(read_only=read_only, scattered=scattered):
                    writer = PackageWriter(read_only=read_only)
                    writer.file("big.bin", payload, scattered=scattered)
                    self.assertEqual(self.extract(writer)["big.bin"], payload)

    def test_rejects_unsafe_names(self):
        for name in ("..", "a/b", "c:\\x"):
            with self.subTest(name=name):
                writer = PackageWriter()
                writer.file(name, b"x")
                with self.assertRaisesRegex(stfs.StfsError, "Unsafe file name"):
                    self.extract(writer)

    def test_rejects_corrupted_blocks(self):
        image = bytearray(PackageWriter().build())
        image[0xA000 + stfs.BLOCK_SIZE] ^= 0xFF  # data block 0, the file table
        with self.assertRaisesRegex(stfs.StfsError, "SHA-1"):
            stfs.StfsPackage(bytes(image)).files()

    def test_rejects_svod_and_other_formats(self):
        with self.assertRaisesRegex(stfs.StfsError, "SVOD"):
            stfs.parse_header(PackageWriter(descriptor_type=1).build())
        with self.assertRaisesRegex(stfs.StfsError, "magic"):
            stfs.parse_header(PackageWriter(magic=b"XSF\0").build())


if __name__ == "__main__":
    unittest.main()
