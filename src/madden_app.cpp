#include <rex/app/title_app.h>
#include <rex/kernel/recompiled_module.h>

// Defined in recompiled_guest.cpp, so the Host compiles without Recompiled code.
rex::kernel::RecompiledModule& MaddenGuestModule();

namespace {

class MaddenApp final : public rex::app::TitleApp {
public:
    MaddenApp() : TitleApp("maddenport", MaddenGuestModule()) {}
};

} // namespace

REX_TITLE_APP(MaddenApp)
