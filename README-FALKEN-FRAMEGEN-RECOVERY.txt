FALKEN / ORIGINAL 'fuck' VICTORY BUILD — FRAME GENERATION RECOVERY
=================================================================

This archive is based on your recent fuck(3).rar, which is byte-for-byte identical
with fuck(2).rar. The precompiled target\release\victory.exe is preserved.
The full original Rust source, debug build files, scripts, D3D12 runtime and
associated material remain included. Your game installation is NOT included.

WHAT WAS WRONG
--------------
Original START-FALKEN.cmd called Falken.py. Falken.py invokes victory.exe
with --dlss off and --no-framegen-ready, so the main start path prevented
DLSS Frame Generation from being active.

USE IT
------
1. Extract the ZIP, including the entire 'fuck' folder.
2. Double-click fuck\START-FALKEN.cmd (or START-FALKEN-FRAMEGEN.cmd).
3. Browse to game_scarlett_master.exe inside your existing full game folder.
4. Defaults: Series S, DLSS Balanced, Frame Generation 2X, cap 60.
5. Click SAVE & LAUNCH. The startup console stays visible for diagnostics.

On the first launch the script checks for NVIDIA's proprietary Streamline / DLSS
runtime libraries. Those DLLs were NOT contained in your original archive.
If absent, the supplied original get-nvidia-sdks.ps1 downloads them from
NVIDIA's official Streamline release, retaining their licensing notices.
Internet access is necessary the first time, or you can provide the DLLs
from an authorized SDK distribution under nvidia-sdk\Streamline\bin\x64.
The original Microsoft D3D12 runtime files ARE present in target\release\D3D12.

DOES FRAME GENERATION WORK?
---------------------------
DLSS frame generation requires an RTX 40-series or newer, functioning NVIDIA
Streamline DLLs, compatible drivers and Hardware Accelerated GPU Scheduling.
On the RTX 4060 PC, it can be attempted. We cannot validate successful
frame generation on your PC from this build package alone.

A title loading menu or pause screen may not generate frames. In gameplay,
open %LOCALAPPDATA%\victory\logs and look for:
    Streamline loaded
    DLSS Frame Generation loaded
    DLSS Frame Generation: ... frames shown by it
An increasing number of generated frames confirms actual operation;
checking a 2X selection alone does not.

SETTINGS PRESERVATION
---------------------
The launcher remembers game path and UI choices in
    Falken-FrameGen-Preferences.json
Your other F1 graphics preferences are kept in the original
    victory-settings.txt
The first launch backs up any existing F1 file to
    victory-settings.before-framegen.bak
The launcher sets ONLY the game profile, DLSS, FG and FPS fields when launching.
Other original F1 controls (lighting, HUD, depth, etc.) are not changed.

ADDITIONAL SHORTCUTS
--------------------
CHECK-FALKEN-FG.cmd          Check GPU, HAGS, DLLs, build and game location
START-FALKEN-BUILD-HELPER.cmd  Previous original Python compile/test helper
PLAY_FRAMEGEN.cmd           Previous original 6-mode command-line launcher
Get-NVIDIA-DLSS.cmd        Upstream official SDK downloader

The full source is included, but this recovery DOES NOT compile a new engine;
it reuses your already compiled victory.exe. It does not repair renderer
features, alter game models, or supply game files. Windows runtime testing
is required. If generated frames remain zero, send the latest runtime log.
