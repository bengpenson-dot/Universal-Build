FALKEN VICTORY LAUNCHER v1.3 - UNIVERSAL PC EDITION
==================================================
This package is not locked to the RTX 4060. It configures itself separately on
EACH Windows PC when it first opens. The original Victory engine is unchanged.

START:
1. Extract the ZIP completely. Do not run files from inside the ZIP.
2. Double-click START-FALKEN.cmd.
3. The launcher automatically checks the local GPU, CPU, RAM, VRAM (when available),
   primary monitor resolution and HAGS status.
4. Select the local game_scarlett_master.exe under Game files if needed.
5. Go to Settings to inspect the recommendation. Adjust anything you wish.
6. Click Save & Launch. It will never auto-start the game on its own.

When starting on a new PC, recommended graphics are selected automatically.
When starting again on the same PC, your manual selections are preserved.
Click 'Re-detect PC & Apply Recommended' to refresh recommendations. The button
changes only the selected launcher graphics fields; Save persists them.

COMPATIBILITY NOTES:
- RTX 40- / 50-series with verified adequate VRAM may get DLSS/FG 2X recommended.
- RTX 20-/30-series may get DLSS (but DLSS Frame Generation stays off).
- AMD, Intel and non-RTX GPUs default to DLSS Off, Frame Generation Off.
- 4 GB or less VRAM and 16 GB or less RAM get conservative settings.
- Unknown GPU/VRAM detection falls back to conservative settings.
- If multiple GPUs exist, the launcher prefers a dedicated graphics adapter.
- Hardware recommendations cannot guarantee the experimental Victory runtime
  will support every GPU, game, Windows version or driver. NVIDIA features need
  their NVIDIA files and compatible drivers.
- WMI VRAM reports above 4 GB are unreliable. The launcher uses nvidia-smi when
  available; otherwise VRAM may display as unknown.

WHERE IT SAVES SETTINGS:
%LOCALAPPDATA%\FalkenVictoryLauncher\Profiles\[per-build hash].json
This is LOCAL to each Windows user. The game path and GPU selections are NOT
shared by copying the ZIP to another computer. The original runtime's separate
victory-settings.txt is written only when you press Launch.

IF YOU ALREADY HAVE THE GAME WORKING:
- For the launcher-only ZIP, extract into your existing Victory build folder
  (beside target and scripts), or open the launcher and Browse Victory.exe.
- For the full ZIP, the Victory executable and source are already included.
- Existing settings from the old launcher can be imported if their game path is
  valid on the current computer. Saving stores future settings locally.

NO GAME ASSETS ARE BUNDLED. Each person needs their own compatible game files.
No firewall modifications, administrator privileges, or registry writes are
performed by this launcher.
