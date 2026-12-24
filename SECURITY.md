# Security
A skill is text an AI assistant obeys, plus programs it runs with your rights. A bad one can hide instructions, fetch code later, or read private files. So do not trust this one because it says so. Check it.

## What it does on your PC
| | |
|---|---|
| Reads | Beat Saber's level files, your custom levels, and the Steam registry key and library list to find the game |
| Writes | your custom levels (the original is packed inside the new one), `UserData\OfficialHardPlus` and `Plugins\OfficialHardPlus.dll` when you install the mod, and the work folder you name |
| Runs | PowerShell scripts in this folder, `dotnet` to build and run `tools\levelkit`, and `git` |
| Network | the tools and the mod make no connection. `dotnet build` may contact NuGet. `tools\Publish.ps1` pushes to GitHub and is for the maintainer only: off by default, and it needs a repo address |
| Admin rights | none |
| Scores | the mod gives its steps no leaderboard id, so the game has nothing to send them to |

Undo: `tools\Optimise-Level.ps1 -All -Undo` brings the original levels back. Delete the two mod items above to remove the mod.

## What it never contains
`tools\Check-Safety.ps1` fails when any of these is found, and runs before every publish and on GitHub for every change:
- invisible or direction-changing characters, or hidden comments in the instructions
- encoded commands, code run from text, or code that connects to the internet
- skill settings that skip permission prompts, hooks for Claude, or commands that run while the skill loads
- a web address that is not on the list in that script
- a level, a song or a packed file
- a program file (`.dll`, `.exe` and similar) that is not listed with its SHA-256

That is a filter, not a guarantee. A clean result from any scanner is weak evidence.

## Check it yourself
1. Read `SKILL.md`. It is all Claude is told at first. `ref\*.md` is what it may read later.
2. Run `powershell -NoProfile -ExecutionPolicy Bypass -File tools\Check-Safety.ps1`.
3. Compare a download with `SHA256SUMS.txt` from the same GitHub release: `Get-FileHash <file>`. The mod and the level tool in it are built on the maintainer's PC, because the build needs the game. To avoid that trust, build both yourself: `tools\Build-Levels.ps1 -WithMod`.
4. Stay on a version you have read. Before an update, look at the changes: `git diff <old> <new>`.
5. Keep Claude's permission prompts on while you try it.

Two libraries are included as built files. Their versions, sources and SHA-256 values are in `THIRD-PARTY-NOTICES.md`.

## Report a problem
Use "Report a vulnerability" on the repo's Security tab, so it stays private until it is fixed. Only the newest version gets fixes.
