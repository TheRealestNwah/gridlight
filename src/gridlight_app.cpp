#include <rex/app/title_app.h>
#include <rex/filesystem/file_system.h>
#include <rex/filesystem/mount.h>
#include <rex/kernel/recompiled_module.h>
#include <rex/kernel/title_runtime.h>

// Defined in recompiled_guest.cpp, so the Host compiles without Recompiled code.
rex::kernel::RecompiledModule& GridlightGuestModule();

namespace {

class GridlightApp final : public rex::app::TitleApp {
public:
    GridlightApp() : TitleApp("gridlight", GridlightGuestModule()) {}

protected:
    // The game links cache: to this device and quits when it can't write there.
    // ReXGlue has no device at that path.
    rex::Result<void> OnTitleLaunch(rex::kernel::TitleRuntime& title) override {
        return title.GetFileSystem().Mount({
            .path = "\\Device\\cache1",
            .type = rex::filesystem::ProviderType::kMemory,
            .flags = rex::filesystem::MountFlags::kWritable,
        });
    }
};

} // namespace

REX_TITLE_APP(GridlightApp)
