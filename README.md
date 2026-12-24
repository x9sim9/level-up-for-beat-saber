# Beat Saber level polish

A Claude Code skill, with tools you can also run by hand. It does two things for Beat Saber on PC (Steam):

1. **Custom levels**: turns a community level into one with all ten difficulties - Easy, Normal, Hard, Expert, Expert+ and five steps between Hard and Expert - in the style of the official levels.
2. **Official levels**: adds steps between Normal, Hard and Expert in tabs of their own, through a small mod. No game file is changed.

It learns from the official levels in your own copy of the game: how fast they are, how hands and wrists move, how much there is to read, and how that changes with tempo.

## What you need
- Windows, Beat Saber on PC, and [BSIPA](https://github.com/nike4613/BeatSaber-IPA-Reloaded) with SongCore for custom levels.
- .NET SDK 6 or newer.
- Close Beat Saber before installing anything.

The tools find the game in your Steam libraries. If they do not, add `-Game "<your Beat Saber folder>"` to the PowerShell commands, and set `BS_GAME` to that folder for the `levelkit` commands.

## Use it through Claude
Put this folder in `.claude\skills\beat-saber-level` in your user folder. Then ask in plain words, for example "polish my custom level 56917" or "add the five steps to POP/STARS".

## Use it by hand
Run these from this folder. `<key>` is the number at the start of the level's folder name.

| I want to | Command |
|---|---|
| Try one level, nothing installed | `powershell -NoProfile -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level <key> -Out <work folder>` |
| Install one level | the same with `-Install` |
| Install every custom level | `... -All -Install -Out <work folder>` |
| Put the original back | `... -Level <key> -Undo` (or `-All -Undo`) |
| Learn the official style again after a game update | `... -Restudy` |

Applying a changed version of the skill is the same command again. It always starts from the mapper's original, which is packed inside the polished level as `original.polish`.

### What you see in the game
Restart Beat Saber. The song has `[Polished]` after its name and these tabs:

| Tab | Content |
|---|---|
| Standard | Easy to Expert+ |
| Two-saber icon with an H | Hard+, Hard++, Hard+++, Hard++++, Hard+++++ |
| Community (original) | the mapper's own difficulties, blocks unchanged |

The game counts it as a new song, so earlier scores on it do not show.

### Official levels
The quick way uses the ready-made steps for 125 songs: run `powershell -NoProfile -ExecutionPolicy Bypass -File tools\New-ModPackage.ps1`, then unpack `dist\OfficialHardPlus-<version>.zip` into your Beat Saber folder.

To make the steps yourself, for example for a music pack that is not in the set:
1. Build the tools: `dotnet build tools\levelkit -c Release -o tools\levelkit\bin`
2. Build the levels: `dotnet tools\levelkit\bin\levelkit.dll official-steps -levels all -style ref\official-style.json -out <data folder>` (6 to 10 minutes). For a few songs, list them instead of `all`: `-levels popstars,beatsaber`. It writes a new `index.json` each time. The ready-made set is in `levels\official-steps.zip`; it still holds only the five H steps, under their first names (the last two are called Expert-- and Expert- there).
   To put newly made songs into an existing folder and leave the rest alone: `dotnet tools\levelkit\bin\levelkit.dll merge -from <new folder> -into <data folder>`.
3. Build the mod: `powershell -NoProfile -ExecutionPolicy Bypass -File tools\officialhardplus\build.ps1 -Out <mod folder>`
4. Test both: `powershell -NoProfile -ExecutionPolicy Bypass -File tools\officialhardplus\test.ps1 -Bin <mod folder> -Data <data folder>`
5. Copy `OfficialHardPlus.dll` to `<game>\Plugins`, and the data files to `<game>\UserData\OfficialHardPlus`.

To remove it, delete those two. No score from these steps is sent to a leaderboard.

## How to read the report
Every run prints a report, also saved as `polish-report.txt` in the polished level.

- `Mapper's Expert: plays as Hard (2.2)` - what the level really asks, measured against official levels. 0 is Easy, 1 Normal, 2 Hard, 3 Expert, 4 Expert+. The mapper's label is not used.
- `Hard: remade from Expert: 594 blocks` - which difficulty it was built from.
- The table has one line per difficulty. `*` means made by this tool. `awkward` is the share of cuts that do not follow from where the hand is.
- `FAIL` - a check failed. That level is not installed.

| Last line | Meaning |
|---|---|
| `INSTALLED` / `MADE` | every check passed |
| `NOT INSTALLED` | a check failed; the level in the game is untouched |
| `SKIPPED` | the tool cannot work with it; the reason is given |

## The steps
Each step asks about what the average official level asks when it is slowed down, but the music plays at full speed.

| Tab | Made from | Steps | Under 130 BPM | 130 BPM and up |
|---|---|---|---|---|
| **N** | Hard | Normal+ to Normal+++++ | 70, 75, 80, 85, 90% | the same |
| **H** | Expert | Hard+ to Hard+++++ | 70, 75, 80, 85, 90% | 60, 65, 70, 75, 80% |
| **E** | Expert, with more moments for both hands | Expert---, Expert--, Expert- | 85, 90, 95% | 75, 80, 85% |

Custom levels have the H tab only for now.

## Limits
- It measures habits. It cannot tell whether a level is fun: play it.
- Levels that need special mods, or whose song cannot be read, are skipped.
- Levels using the newer group lighting keep their lights and stage.
- Mappers own their levels. Do not upload polished copies of them.

## In this folder
- `SKILL.md` - instructions Claude follows
- `ref\` - what was learned: `conventions.md` (rules and numbers), `lessons.md` (what went wrong and why), and the data files
- `tools\levelkit` - the level tool, `tools\officialhardplus` - the mod
- `levels\official-steps.zip` - the five steps for all 125 official songs, ready to copy
- `publish\` - the text for the mod page and the readme inside the mod zip
- `tools\Publish.ps1` - checks the repo and publishes it (`-Check` sends nothing)
- `tools\Check-Safety.ps1` - looks for hidden instructions, unknown program files and code that connects to the internet
- `tests\Test-Levels.ps1` - run before and after every change
- `CHANGELOG.md` - what changed and why

## Is it safe?
Read `SECURITY.md`: what it reads, writes and runs on your PC, what it never contains, and how to check that yourself.

## Licence and name
Apache License 2.0 (`LICENSE`): use it, change it, fork it, share it. A published changed version needs its own name: see `TRADEMARK.md`.
The two included libraries are listed in `THIRD-PARTY-NOTICES.md`. The levels in `levels\official-steps.zip` are reworked from Beat Games' maps and are not covered by this licence.
