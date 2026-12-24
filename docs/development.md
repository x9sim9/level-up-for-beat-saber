# For developers

One repo holds the mod, the level builder and the Claude skill.

| Path | What it is |
|---|---|
| `SKILL.md`, `ref\*.md` | What Claude follows and reads |
| `ref\*.json` | Counts learned from the official levels. No level content |
| `tools\levelkit` | The level builder, a .NET program |
| `tools\mod` | The mod that shows the tabs and starts the builder |
| `tools\Build-Levels.ps1`, `tools\Custom-Levels.ps1` | What players start |
| `tools\New-Release.ps1` | Makes and tests both downloads |
| `tools\Check-Safety.ps1` | Looks for hidden instructions, unknown program files and internet access |
| `tests\Test-Levels.ps1` | Run it before and after every change |

## Make a change

1. Run the tests: `powershell -ExecutionPolicy Bypass -File tests\Test-Levels.ps1`
2. Change one thing.
3. Run the tests again. For a change to block placement, also run the `validate` command in `SKILL.md`.
4. Add an entry to `CHANGELOG.md`: what changed, and why.
5. Commit. The first line says what changed. The body starts with `Why:` and gives the reason. A test checks this.

## Rules for the repo

- Never add a built level, a song or a custom level. Levels are based on other people's work.
- Nothing about your PC or yourself in files, programs or commits. `tools\Publish.ps1 -Check` looks for names, folders and time zones.
- A new web address or library must be added to the list in `tools\Check-Safety.ps1`, after you have looked at it.
- Raise the version in `tools\mod\manifest.json` for each release. It counts for both downloads.
