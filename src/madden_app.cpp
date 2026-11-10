#include <memory>

#include <rex/rex_app.h>

#include "kernel_audit.h"

rex::PPCImageInfo MaddenGuestImage();

namespace {

class MaddenApp final : public rex::ReXApp {
public:
    explicit MaddenApp(rex::ui::WindowedAppContext& context)
        : ReXApp(context, "maddenport", MaddenGuestImage()) {}

private:
    void OnPreSetup(rex::RuntimeConfig& config) override {
        if (config.gpu_plugin.empty()) {
            config.gpu_plugin = "xenos";
        }
    }

    void OnPostLoadXexImage() override {
        LogKernelImportCoverage(*runtime());
    }
};

std::unique_ptr<rex::ui::WindowedApp> CreateMaddenApp(rex::ui::WindowedAppContext& context) {
    return std::make_unique<MaddenApp>(context);
}

} // namespace

REX_DEFINE_APP(maddenport, CreateMaddenApp)
