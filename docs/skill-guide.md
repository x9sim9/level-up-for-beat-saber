# Use Level Up with Claude

The skill teaches Claude how Level Up makes and checks levels. You ask in plain words, and Claude runs the tools for you.

**You do not need this to play.** The [mod](../README.md) works without Claude. Use the skill when you want to fix one song, understand a level, or change how levels are made.

## Install

You need [Claude Code](https://claude.com/claude-code), the [mod](../README.md#install), which shows the new tabs, and the .NET **SDK** instead of the Runtime: open [Microsoft's download page](https://dotnet.microsoft.com/download/dotnet/10.0) and, under **Build apps - SDK**, click **x64** on the Windows line.

1. Press **Windows + R**, type `%USERPROFILE%\.claude` and press Enter. A folder opens.
2. Open the folder `skills`. If there is none, make it.
3. Open the `Level-Up-skill` zip and copy the folder `beat-saber-level` into `skills`.
4. Start a new Claude session and ask: `What can the beat-saber-level skill do?`

Claude should answer with a short list. If it does not know the skill, check that the file `SKILL.md` is directly inside `skills\beat-saber-level`.

**Update:** replace the folder `beat-saber-level` with the one from the new zip. **Remove:** delete it.

## What to ask

Copy one of these and change the song. You can use its name, or the number at the start of its folder.

### Custom songs

- `Upgrade my custom song Crazy Shuffle.`
- `Try to upgrade 56917, but do not install it yet. Tell me what you would change.`
- `Upgrade all my custom songs and tell me which ones failed.`
- `Put the original version of Crazy Shuffle back.`

### Understand a level

- `How hard is RAWFEAR really? The mapper calls it Expert.`
- `Why does the Expert level of LEGACY feel so awkward for my left hand?`
- `Compare Hard++ and Hard+++ on POP/STARS. What gets harder?`
- `Which of my custom songs have blocks behind walls?`

### Say how it feels

Name the song, the difficulty and the time. That is enough for Claude to find the spot.

- `Dance, Dance on Hard++: at about 1:10 the left hand is too fast. Take a look.`
- `Damage on Expert--- is a good challenge, but Expert-- is too big a jump.`
- `On songs over 170 BPM, all the H steps are too hard for me. Make them easier.`

### Official songs

- `Build the new difficulties for POP/STARS and Damage only.`
- `I bought a new music pack. Add the new difficulties to it.`
- `Beat Saber was updated. Check that everything still works, and learn the new levels.`

### Change the rules

Ask for a test on a few songs first. Install everywhere only when you like the result.

- `I want more moves for both hands in the H tab. Try it on three songs I know.`
- `Never put two colours behind each other in one lane. Show me what that does to the levels before you install it.`
- `Undo the last change to the rules and build my test songs again.`

## Good to know

- **Close Beat Saber** before Claude installs anything.
- **Your originals are safe.** Each one is packed inside the upgraded song and checked before the old folder goes.
- **A level that fails a check is not installed.** Claude tells you which check, and why.
- **Claude cannot play.** It measures speed, reach and habits. Only you can say whether a level is fun.
- **Building uses few tokens.** An ordinary program on your PC does the work. Claude starts it and reads the result.

## Without Claude

Every tool also runs by hand. Open PowerShell in the skill's folder. `56917` is the number at the start of a song's folder.

| To | Run |
|---|---|
| Try one song. The result goes to `%TEMP%\beat-saber-polish`, not into the game | `powershell -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level 56917` |
| Install one song | the same, with `-Install` at the end |
| Upgrade all songs | the same, with `-All -Install` instead of `-Level 56917` |
| Put an original back | the same, with `-Undo` at the end |
| Build official songs and the mod | `powershell -ExecutionPolicy Bypass -File tools\Build-Levels.ps1 -WithMod` |

### Read the report

Each upgraded song has a file `polish-report.txt` in its folder.

| It says | It means |
|---|---|
| `Mapper's Expert: plays as Hard (2.2)` | Measured against official levels, this Expert is really a Hard. 0 is Easy, 4 is Expert+ |
| `Hard: remade from Expert: 594 blocks` | Which difficulty it was made from |
| `NOTE` | A small difference from the goal. Fine to play |
| `LEFT OUT tab E` | One of its five difficulties failed a check, so the tab was not added |
| `FAIL` | A check failed. If `LEFT OUT` follows, only that tab is missing. If not, the song is not installed |

Want to change the code? See [For developers](development.md).
