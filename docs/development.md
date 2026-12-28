# For developers

One repo holds the mod, the level builder and the Claude skill.

| Path | What it is |
|---|---|
| `SKILL.md`, `ref\*.md` | What Claude follows and reads |
| `ref\*.json` | Counts learned from the official levels. No level content |
| `tools\levelkit` | The level builder, a .NET program |
| `tools\mod` | The mod that shows the tabs and starts the builder |
| `tools\Build-Levels.ps1`, `tools\Custom-Levels.ps1` | What players start |
| `tools\Build.ps1` | Puts both downloads together |
| `tools\Check-Safety.ps1` | Looks for hidden instructions, unknown program files and internet access |
| `tests\Test-Mod.ps1` | Tests both downloads, and runs `Test-Levels.ps1` |
| `publish\mod.json` | Version, requirements, downloads, AI disclosure |
| `publish\*.txt`, `publish\release-notes.md` | Nexus page, the text in the zip, release notes |

## What you need

Beat Saber with BSIPA, SongCore and BeatSaberMarkupLanguage, one custom song, git, and the .NET SDK.

## Make a change

1. After cloning, switch the checks on: `git config core.hooksPath hooks`
2. Change one thing. A fixed fault gets a test. For a change to block placement, also run the `validate` command in `SKILL.md`.
3. Add an entry under `## [Unreleased]` in `CHANGELOG.md`: what changed, and `Why:`.
4. Commit: `powershell -ExecutionPolicy Bypass -File tools\Save.ps1 -What "Keep walls out of remixes" -Why "They stood there before the music began"`

The commit runs every check and test, which takes a few minutes. When one fails, the commit is refused and says what to do.

To run the level tests alone: `powershell -ExecutionPolicy Bypass -File tests\Test-Levels.ps1`

## Shared tools

`publish\skill.json` lists files that are the same in every mod of the same maker. They come from a skill for Claude called publish-mod, and a newer version replaces them. Put changes for this project in `tools\Build.ps1`, `tools\Check-Safety.ps1` or `tests`.

## Rules for the repo

- Never add a built level, a song or a custom level. Levels are based on other people's work.
- Nothing about your PC or yourself in files, programs, pictures or commits. `tools\Check-Repo.ps1` looks for names, folders and time zones.
- A new web address or library must be added to the list in `tools\Check-Safety.ps1`, after you have looked at it. A library also goes in `publish\mod.json` and `THIRD-PARTY-NOTICES.md`.
- Add pictures with `tools\Add-Picture.ps1`. It removes hidden data.
- A changed button or file name is changed in every text.
