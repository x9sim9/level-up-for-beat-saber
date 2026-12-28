# Security
This project has two downloads. The mod runs inside your game. The skill is text an AI assistant follows, plus programs it runs with your rights. A bad mod or skill can hide instructions, fetch code later, or read private files. So do not trust this one because it says so. Check it.

## What it does on your PC
| | |
|---|---|
| Reads | Beat Saber's level files, your custom levels, and the Steam registry key and library list to find the game |
| Writes | your custom levels (the original is packed inside the new one and checked before the old folder goes), `UserData\LevelUp` (with your speeds, favourites and settings in `my-choices.json`), `Plugins\LevelUp.dll` when you install the mod, and a work folder in your temp folder |
| Runs | PowerShell scripts in this folder, and `dotnet` for the level builder. For a level from a song also Python, with the scripts in `tools\listen`. The skill also uses `git` |
| Runs by itself | when there is a new custom level while Beat Saber is open, the mod starts the level builder in the background. It may finish its work after you close the game. It has no window, works at the lowest priority and rests while you play. Nothing is added to Windows start-up. Turn it off with **Custom levels**, choice 7 |
| Network | the mod and the scripts here make no connection. Only when you make a level from a song: Python packages you agree to install first, and they download two trained models at first use. `dotnet build` may contact NuGet. `tools\Publish.ps1`, `tools\Release.ps1` and the git hooks send to GitHub and are for the maintainer only: off by default, and they need a repo address. `.github\Nexus.ps1` puts a release on the mod's Nexus page. It runs on GitHub, not on your PC. `tools\Set-Identity.ps1` asks GitHub for the public number of the maintainer's account |
| Admin rights | none |
| Scores | the mod gives its tabs no leaderboard id, so the game has nothing to send them to. Life and No crouching work in those tabs only |

Undo: **Custom levels**, choice 5, brings the original levels back (in the skill: `tools\Optimise-Level.ps1 -All -Undo`). Then delete `Plugins\LevelUp.dll` and `UserData\LevelUp` to remove the mod.

## What it never contains
`tools\Check-Safety.ps1` fails when any of these is found, and runs before every commit and on GitHub for every change:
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
3. Compare a download with `SHA256SUMS.txt` from the same GitHub release: `Get-FileHash <file>`.
4. Check that the programs come from this code. GitHub builds them itself and signs a record. With [GitHub CLI](https://cli.github.com), in the folder where you unpacked the mod:
   - `gh attestation verify Plugins\LevelUp.dll -R x9sim9/level-up-for-beat-saber`
   - `gh attestation verify UserData\LevelUp\builder\levelkit.dll -R x9sim9/level-up-for-beat-saber`

   Version 2.1.1 was built on the maintainer's PC. GitHub's build gave the same two programs, byte for byte, so this works for it too. From the next version on, GitHub builds the whole download, and you can check the zip the same way.
5. Look at the virus scan in the notes of the release.
6. Or trust nobody and [build it yourself](docs/development.md#build-the-download-yourself).
7. Stay on a version you have read. Before an update, look at the changes: `git diff <old> <new>`.
8. Keep Claude's permission prompts on while you try it.

The record proves where a program was made, not that it is harmless. A clean virus scan is a good sign, not a guarantee.

Two libraries are included as built files. Their versions, sources and SHA-256 values are in `THIRD-PARTY-NOTICES.md`.

## Report a problem
Use "Report a vulnerability" on the repo's Security tab, so it stays private until it is fixed. Only the newest version gets fixes.
