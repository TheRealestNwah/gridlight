#include <rex/app/title_app.h>
#include <rex/kernel/recompiled_module.h>

// Defined in recompiled_guest.cpp, so the Host compiles without Recompiled code.
rex::kernel::RecompiledModule& GridlightGuestModule();

namespace {

class GridlightApp final : public rex::app::TitleApp {
public:
    GridlightApp() : TitleApp("gridlight", GridlightGuestModule()) {}
};

} // namespace

REX_TITLE_APP(GridlightApp)
