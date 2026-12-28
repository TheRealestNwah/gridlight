#include "test_pad.h"

#include <chrono>
#include <condition_variable>
#include <mutex>
#include <stop_token>
#include <thread>
#include <utility>

#include <rex/app/title_app.h>
#include <rex/filesystem/file_system.h>
#include <rex/filesystem/mount.h>
#include <rex/gpu/graphics_system.h>
#include <rex/kernel/recompiled_module.h>
#include <rex/kernel/title_runtime.h>
#include <rex/logging/log_category.h>
#include <rex/settings_registry.h>

// Defined in recompiled_guest.cpp, so the Host compiles without Recompiled code.
rex::kernel::RecompiledModule& GridlightGuestModule();

namespace {

// Once a second, so the boot log shows when the frame rate changes.
void LogFrameRate(std::stop_token stop) {
    std::mutex mutex;
    std::condition_variable_any wake;
    std::unique_lock lock(mutex);
    while (!wake.wait_for(lock, stop, std::chrono::seconds(1), [&] { return stop.stop_requested(); })) {
        if (auto* graphics = REX_GRAPHICS()) {
            const auto stats = graphics->GetFrameStats();
            REXLOG_DEBUG("frame rate {:.1f} ({} frames)", stats.fps, stats.frame_count);
        }
    }
}

class GridlightApp final : public rex::app::TitleApp {
public:
    GridlightApp() : TitleApp("gridlight", GridlightGuestModule()) {}

protected:
    // Players can override these.
    rex::Result<void> OnConfigure(rex::SettingsRegistry& settings) override {
        constexpr std::pair<const char*, const char*> defaults[] = {
            // Draw at 2560x1440 instead of the original 1280x720.
            {"gpu.resolution_scale_x", "2"},
            {"gpu.resolution_scale_y", "2"},
            // Between plays the game shows a frame every second vblank, so 240 Hz allows 120 fps
            // there. game_hooks.cpp raises the game's own limit.
            {"gpu.vblank_rate", "240"},
            // Pop-up dialogs draw their choices with textures ReXGlue rejects otherwise.
            // ReXGlue 0.16 always allows them and has no such setting.
            {"gpu.xenos.allow_invalid_fetch_constants", "true"},
        };
        for (const auto& [name, value] : defaults) {
            if (auto set = settings.SetText(rex::SettingLayer::kTitle, name, value); !set) return set;
        }
        return {};
    }

    // The game links cache: to this device and quits when it can't write there.
    // ReXGlue has no device at that path.
    rex::Result<void> OnTitleLaunch(rex::kernel::TitleRuntime& title) override {
        auto mounted = title.GetFileSystem().Mount({
            .path = "\\Device\\cache1",
            .type = rex::filesystem::ProviderType::kMemory,
            .flags = rex::filesystem::MountFlags::kWritable,
        });
        if (mounted) {
            frameRateLog_ = std::jthread(LogFrameRate);
            testPad_ = std::jthread(RunTestPad);
        }
        return mounted;
    }

    void OnTitleUnload(rex::kernel::TitleRuntime&) override {
        frameRateLog_ = {};
        testPad_ = {};
    }

private:
    std::jthread frameRateLog_;
    std::jthread testPad_;
};

} // namespace

REX_TITLE_APP(GridlightApp)
