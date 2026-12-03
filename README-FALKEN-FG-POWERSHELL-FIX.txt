FALKEN FRAME GENERATION — v1.1 POWERSHELL STARTUP FIX

YOUR ERROR:
  victory.exe : 2026-12-02... INFO victory_gpu::streamline: ...
  ... play-foxhound.ps1:194
  NativeCommandError

CAUSE:
  Windows PowerShell 5.1 turns native stderr output into error records if
  sent through 2>&1. Because the outer launcher stops on PowerShell errors,
  a normal informational line could prematurely abort Victory.

FIX:
  - Launch the original victory.exe with Start-Process.
  - Write stdout/stderr directly to logs rather than PowerShell error stream.
  - Preserve the game, original compiled binary, graphics settings and SDK.
  - Respect the actual exit code if the runtime genuinely fails.
  - Write play-*.stdout.log and play-*.stderr.log under:
       %LOCALAPPDATA%\victory\logs
  - Combined victory-nvidia-*.log is written after the process exits.

INSTALL FULL PACKAGE:
  Extract the full archive. Run fuck\START-FALKEN.cmd (or top-level
  START-FALKEN.cmd). Choose your game and click SAVE & LAUNCH.

INSTALL SMALL PATCH:
  Extract the patch so this file is replaced:
      fuck\scripts\play-foxhound.ps1
  If your extracted build folder is named fuck, drop its scripts folder
  into your existing C:\Users\<you>\Desktop\fuck\scripts folder.
  Do NOT create a double fuck\fuck folder.

NOTES:
  Your output already confirms NVIDIA Streamline DLLs downloaded and DLSS
  Super Resolution is supported. This specific fix does NOT itself confirm
  actual generated frames or fix unrelated rendering failures.
  The console may be quiet while the game runs; logs update on disk.
  Keep the old preset; no need to install DLLs again.
