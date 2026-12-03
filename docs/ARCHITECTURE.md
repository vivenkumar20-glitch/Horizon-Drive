# M1 architecture

The project entry point is game/smoke.tscn. A built-in Godot button emits the same pressed signal in the headless check and exported Web scene. The Android and Web presets ship that same scene. There are no runtime services or asset downloads.

tools/bootstrap.sh resolves checksum-locked archives. tools/check.sh validates import, runs the logic probe, exports both packages and verifies the Android signature, package ID and ABI. tools/browser_smoke.py checks real touch dispatch in software-rendered Chromium. The workflow only offers deployment when the owner dispatches it from main.
