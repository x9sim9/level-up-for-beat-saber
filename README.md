# Beat Saber level polish

A Claude Code skill, with tools you can also run by hand. It does two things for Beat Saber on PC (Steam):

1. **Custom levels**: turns a community level into one with all ten difficulties - Easy, Normal, Hard, Expert, Expert+ and five steps between Hard and Expert - in the style of the official levels.
2. **Official levels**: adds steps between Normal, Hard and Expert in tabs of their own, through a small mod. No game file is changed.

It learns from the official levels in your own copy of the game: how fast they are, how hands and wrists move, how much there is to read, and how that changes with tempo.

## Two downloads, one repo
Every release has both, made from the same version of this repo:

| Download | For | Needs Claude |
|---|---|---|
| `OfficialHardPlus-<version>.zip` | players who want the extra steps on official songs (also on Nexus Mods) | no |
| `beat-saber-level-skill-<version>.zip` | Claude Code users who want to polish custom levels or change how levels are made | yes, though every tool also runs by hand |

No download holds a level. The steps are built on your PC from your own copy of the game, by an ordinary program: no Claude, no tokens, no internet. The same version and the same game files give the same levels.

## What you need
- Windows, Beat Saber on PC, and [BSIPA](https://github.com/nike4613/BeatSaber-IPA-Reloaded) with SongCore.
- For the mod: the free [.NET Runtime](https://dotnet.microsoft.com/download), version 6 or newer. For the skill: the .NET SDK, version 6 or newer.
- Close Beat Saber before installing anything.

The tools find the game in your Steam libraries. If they do not, add `-Game "<your Beat Saber folder>"` to the PowerShell commands, and set `BS_GAME` to that folder for the `levelkit` commands.

## Install the mod
1. Unpack `OfficialHardPlus-<version>.zip` into your Beat Saber folder.
2. Double-click `UserData\OfficialHardPlus\Build levels.cmd`. All songs take about 20 minutes on a fast 16-core PC, and can take over an hour on a slower one.
3. Start the game, pick an official song, then a tab with two sabers and an N, H or E.

New music pack, or a new version of the mod: run it again.

## Install the skill
Unpack `beat-saber-level-skill-<version>.zip` into `.claude\skills` in your user folder, so that `SKILL.md` is in `.claude\skills\beat-saber-level`. Then ask in plain words, for example "polish my custom level 56917" or "add the extra steps to POP/STARS".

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
| I want to | Command |
|---|---|
| Build the mod and all levels, and install both | `powershell -NoProfile -ExecutionPolicy Bypass -File tools\Build-Levels.ps1 -WithMod` |
| Do only a few songs, and leave the rest alone | the same with `-Levels popstars,damage` |
| Build to a folder outside the game | `powershell -NoProfile -ExecutionPolicy Bypass -File tools\Build-Levels.ps1 -Out <folder>` |

The levels in the game stay as they are until every new one is ready. A tab with a step that fails its check is left out and named in `build-report.txt`.

To remove the mod, delete `Plugins\OfficialHardPlus.dll` and `UserData\OfficialHardPlus`. No score from these steps is sent to a leaderboard.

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
| **E** | Expert, with more moments for both hands | Expert-----, Expert----, Expert---, Expert--, Expert- | 75, 80, 85, 90, 95% | 65, 70, 75, 80, 85% |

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
- `tools\Build-Levels.ps1` - builds the steps for official songs from your own game, `tools\New-Release.ps1` - makes both downloads
- `publish\` - the text for the mod page and the readme inside the mod zip
- `tools\Publish.ps1` - checks the repo and publishes it (`-Check` sends nothing)
- `tools\Check-Safety.ps1` - looks for hidden instructions, unknown program files and code that connects to the internet
- `tests\Test-Levels.ps1` - run before and after every change
- `CHANGELOG.md` - what changed and why

## Is it safe?
Read `SECURITY.md`: what it reads, writes and runs on your PC, what it never contains, and how to check that yourself.

## Licence and name
Apache License 2.0 (`LICENSE`): use it, change it, fork it, share it. A published changed version needs its own name: see `TRADEMARK.md`.
The two included libraries are listed in `THIRD-PARTY-NOTICES.md`.
Beat Saber and its levels belong to Beat Games. The levels you build are reworked from their maps: they are for your own use, so do not share them.
