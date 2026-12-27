#pragma once

#include <stop_token>

// Plays a virtual gamepad from the file named by GRIDLIGHT_TEST_PAD, following it as it grows.
// Each line is a duration in milliseconds, then the inputs held for it: "150 a", "800 -lefty x".
// Names are SDL's. A line with only a duration waits. Returns at once when the variable is unset.
void RunTestPad(std::stop_token stop);
