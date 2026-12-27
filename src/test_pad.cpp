#include "test_pad.h"

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <string>
#include <thread>

#include <SDL3/SDL.h>

#include <rex/logging/log_category.h>

namespace {

// Presses the named inputs, or releases them. Virtual pad inputs are numbered like SDL's gamepad.
void Set(SDL_Joystick* pad, std::istringstream inputs, bool down) {
    for (std::string name; inputs >> name;) {
        const bool negative = name.starts_with('-');
        const char* text = name.c_str() + negative;
        if (const auto button = SDL_GetGamepadButtonFromString(text); button != SDL_GAMEPAD_BUTTON_INVALID) {
            SDL_SetJoystickVirtualButton(pad, button, down);
        } else if (const auto axis = SDL_GetGamepadAxisFromString(text); axis != SDL_GAMEPAD_AXIS_INVALID) {
            const bool trigger = axis >= SDL_GAMEPAD_AXIS_LEFT_TRIGGER;
            const auto rest = trigger ? SDL_JOYSTICK_AXIS_MIN : 0;
            SDL_SetJoystickVirtualAxis(pad, axis,
                !down ? rest : negative ? SDL_JOYSTICK_AXIS_MIN : SDL_JOYSTICK_AXIS_MAX);
        } else {
            REXLOG_ERROR("test pad: unknown input '{}'", name);
        }
    }
}

} // namespace

void RunTestPad(std::stop_token stop) {
    const char* path = std::getenv("GRIDLIGHT_TEST_PAD");
    if (!path) return;

    SDL_VirtualJoystickDesc desc;
    SDL_INIT_INTERFACE(&desc);
    desc.type = SDL_JOYSTICK_TYPE_GAMEPAD;
    desc.naxes = SDL_GAMEPAD_AXIS_COUNT;
    desc.nbuttons = SDL_GAMEPAD_BUTTON_DPAD_RIGHT + 1;
    desc.name = "Gridlight test pad";
    const auto id = SDL_AttachVirtualJoystick(&desc);
    SDL_Joystick* pad = id ? SDL_OpenJoystick(id) : nullptr;
    if (!pad) {
        REXLOG_ERROR("test pad: {}", SDL_GetError());
        return;
    }
    Set(pad, std::istringstream("lefttrigger righttrigger"), false);

    std::ifstream file(path);
    std::string line;
    while (!stop.stop_requested()) {
        if (!std::getline(file, line)) {
            file.clear();
            std::this_thread::sleep_for(std::chrono::milliseconds(20));
            continue;
        }
        std::istringstream inputs(line);
        int duration = 0;
        inputs >> duration;
        std::string names;
        std::getline(inputs, names);
        REXLOG_DEBUG("test pad: {}", line);
        Set(pad, std::istringstream(names), true);
        std::this_thread::sleep_for(std::chrono::milliseconds(std::clamp(duration, 0, 10000)));
        Set(pad, std::istringstream(names), false);
        std::this_thread::sleep_for(std::chrono::milliseconds(80));
    }
    SDL_CloseJoystick(pad);
    SDL_DetachVirtualJoystick(id);
}
