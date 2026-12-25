#include <bit>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <iterator>
#include <stdexcept>
#include <vector>

#include <rex/filesystem/file_system_factory.h>
#include <rex/init.h>
#include <rex/kernel/export.h>

namespace {

template <typename T>
T Unwrap(rex::Result<T> result) {
    if (!result) throw std::runtime_error(result.error().message);
    return std::move(*result);
}

// Writes xex.tsv and the decoded image next to the XEX. Both are Game files.
void Inspect(const std::filesystem::path& executable) {
    auto* files = REX_FILES();
    if (!files) throw std::runtime_error("ReXGlue has no file system module.");

    std::ifstream input(executable, std::ios::binary);
    const std::vector<uint8_t> file{std::istreambuf_iterator<char>(input), {}};
    const auto xex = Unwrap(files->ParseXEX(file));
    std::vector<uint8_t> image(xex->GetImageSize());
    if (auto decoded = xex->Decode(file, image); !decoded) {
        throw std::runtime_error(decoded.error().message);
    }
    const auto pe = Unwrap(files->ParsePE(image));
    const auto base = xex->GetOptHeaderValue(rex::kernel::kXEXHeaderImageBaseAddress)
                          .value_or(xex->GetSecurity().load_address);

    const auto output = executable.parent_path() / ".inspection";
    std::filesystem::create_directories(output);
    std::ofstream report(output / "xex.tsv");
    report.exceptions(std::ios::badbit | std::ios::failbit);
    report << std::hex << "image\t" << base << '\t' << image.size() << '\t'
           << xex->GetOptHeaderValue(rex::kernel::kXEXHeaderEntryPoint).value_or(0) << '\n';
    for (const auto& section : pe.sections) {
        report << "section\t" << section.name << '\t' << base + section.address << '\t'
               << section.size << '\t' << section.flags << '\n';
    }
    for (const auto& library : xex->GetImports()) {
        report << "library\t" << library.name << '\t' << library.version.value << '\t'
               << library.min_version.value << '\n';
        const auto kernelModule = rex::kernel::ModuleFromName(library.name);
        for (const auto address : library.records) {
            const size_t offset = address - base;
            if (offset > image.size() || image.size() - offset < 4) {
                throw std::runtime_error("An import record lies outside the image.");
            }
            uint32_t record;
            std::memcpy(&record, image.data() + offset, sizeof(record));
            record = std::byteswap(record);
            const auto ordinal = static_cast<uint16_t>(record);
            const auto* symbol =
                kernelModule ? rex::kernel::FindByOrdinal(*kernelModule, ordinal) : nullptr;
            // Record type: 0 is the address slot, 1 is the thunk.
            report << "import\t" << library.name << '\t' << ordinal << '\t'
                   << (symbol ? symbol->name : "unknown") << '\t' << address << '\t'
                   << (record >> 24) << '\n';
        }
    }

    std::ofstream decodedImage(output / "image.bin", std::ios::binary);
    decodedImage.exceptions(std::ios::badbit | std::ios::failbit);
    decodedImage.write(reinterpret_cast<const char*>(image.data()), image.size());
    decodedImage.close();
    report.close();
    std::cout << "Wrote local inspection data to " << output << '\n';
}

} // namespace

int main(int argc, char** argv) {
    if (argc != 2) {
        std::cerr << "Usage: inspect_xex <absolute path to extracted default.xex>\n";
        return 2;
    }

    int exitCode = 0;
    try {
        const auto executable = std::filesystem::canonical(argv[1]);
        if (auto started = rex::Init({.core_modules = {"rexfilesystem"}}); !started) {
            throw std::runtime_error(started.error().message);
        }
        Inspect(executable);
    } catch (const std::exception& error) {
        std::cerr << error.what() << '\n';
        exitCode = 1;
    }
    rex::Shutdown();
    return exitCode;
}
