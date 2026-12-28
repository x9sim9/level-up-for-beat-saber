---
name: beat-saber-level
description: Optimise Beat Saber community (custom) levels to the standard of the official levels - fix blocks that appear too close, awkward or repeated swings, hidden blocks, missing or dark light shows, and create every missing difficulty from Easy to Expert+, plus a speed slider from 50% to 100% for every difficulty and remixes of official levels. Grades what difficulty a level really is. Also checks a level against the official style and relearns that style after a game update. Use whenever the user wants custom levels or songs in Beat Saber improved, polished, rebalanced, checked, or given more difficulties.
---

# Level Up for Beat Saber

Makes a polished version of a community level, `<folder> (Polished)`, shown with `[Polished]` after the song name. `-Install`
leaves ONE song in the game (owner's choice): the original folder is packed inside it as `original.polish` (a zip, checked by hash)
and removed. Running the tool again starts from that original, so skill improvements reach levels already done; `-Undo` brings it back.
A changed level counts as a new one in the game: its earlier scores no longer show.
Tabs: Standard (Easy to Expert+), LU (every difficulty with a slider, made by our mod from `<song>\levelup`), favourites and RX when there are any, and last "Original levels by the mapper" (stored as `Lawless`, icon `tab-original.png`).
None of this needs Claude: `tools\levelkit\Custom.cs` does it. The mod starts it for new downloads (`NewLevels` in `LevelUp.cs`); players have a menu, `tools\Custom-Levels.ps1`. Levels in `UserData\LevelUp\left-alone.json` (failed, or put back by the player) are not tried again by themselves.
Installing mods or launching the game is the `game-mods` skill's job. Its notes on Beat Saber, if there are any, say which mods are installed.

## Commands
```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level 56917            # make and check, not installed
powershell -NoProfile -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level 56917 -Install   # and put it in the game
... -All -Install      every level        ... -Level 56917 -Undo   put the original back        ... -Restudy   learn the official style again
```
Compare any folder of levels with the official ranges: `dotnet tools\levelkit\bin\levelkit.dll scan <folder> -style ref\official-style.json`.
How close rebuilt difficulties come to the real official ones: `... validate -style ref\official-style.json -part 0` (parts 0 to 5, run them at once).

## Order of work
1. New game version or music packs since `source` in `ref\official-style.json`: `-Restudy`, then read the `table` output for odd changes.
2. Run it without `-Install`. Read the report: what was changed and why, and one line per difficulty (`*` = new).
3. `NOT INSTALLED` = a check failed. Never install such a copy by hand. Find the cause; if the level itself leaves no room (a constant stream of blocks), say so.
4. Install, then ask the owner to play it. The checks measure; only a player can say whether it feels good. For a new kind of change, try one level before all of them.
5. What the owner says about feel goes into `ref\lessons.md`, with the rule or number that was changed for it.

## First rule: hand and wrist
A block must follow from where the last cut of its colour left the hand: swipe up, then the next one is cut down from high. Read "Hand and wrist" in `ref\conventions.md` before making or changing any pattern, and never add, move or remove a block without walking that hand again.
- See it: `dotnet tools\levelkit\bin\levelkit.dll wrist-scan <folder of levels> -style ref\official-style.json` (awkward cuts per 100 blocks), `flow "<game>\UserData\LevelUp" -levels popstars -wrist ref\wrist.json` (older folders of steps: each awkward move, with time and hand).
- The report's `awkward` column must be near 0 for made difficulties.

## Second rule: a lane must be readable
Read "Lanes" in `ref\conventions.md`. Tightly packed blocks in one lane: one colour, opposite arrows. Never put the other colour close behind (under 0.3 s) except as rarely as official levels do.
- See it: `... lanes` (all official levels), `... lanes <folder with index.json> -levels dancedance` (steps against the song's own difficulties).
- After any change to placement run `... validate -style ref\official-style.json -part 5` (and 0, 1, 3): style match must stay at 93% or more (it was 95 to 96% before the hand rule, which the owner needs more). A rule that is right for one song can make all others bland.

## Third rule: room to play
Read "Walls and the other hand" in `ref\conventions.md`. No block in, against or hidden by a wall. No cut that starts where the other hand still rests: down, then up right behind it in the same lane, is the owner's example.
- See it: `... setups` (official levels and installed steps), `... rooms -find 56917` (custom levels), `... view` (official levels and steps).
- These are preferences with a price, not bans, except for walls. At full strength everywhere they made general levels bland. Always run `validate` after changing them.

## What it does (details and numbers: `ref\conventions.md`)
- Stage: a stage whose life bar and scenery sit closer than 6 m (`ref\stages.json`, e.g. Kaleidoscope and BTS 3.7 m) is changed to BigMirror (7.8 m, like most official stages). Newer stages with group lights cannot be swapped; the report says so.
- Existing difficulties: remade in the official style from the difficulty above (Expert+ from the one below), favouring the moments the mapper chose. The mapper's own blocks are kept exactly, with the official distance and speed, in the last tab, "Original levels by the mapper", as "Original Hard" and so on. The game allows five difficulties in a tab, so they cannot be a sixth button after Expert+.
- Real difficulty: each original is graded against the official levels of its tempo and genre (`ref\conventions.md`, "What difficulty is it really?"). Its label is not used, only shown in the report. See it: `... grade <folder of levels> -style ref\official-style.json`; relearn and test: `... grade -style ref\official-style.json`.
- Slider: every finished difficulty at 50 to 95%, in `levelup\index.json` in the song's folder.
- Block colours: a mapper's near-white or very bright colours are deepened to the official range, same hue (`Paint.cs`). Levels only set a colour; block model and textures always come from the game.
- Missing difficulties: easier ones keep the strongest beats and get new, simpler patterns; harder ones add blocks where the music has a hit.
- Lights: a level with none gets a full light show from the music; an existing show is kept and only gets missing laser movement and light in long dark stretches.

## The slider, favourites, remixes (the mod, `tools\mod`)
Official files are never edited. The mod adds its tabs while the game runs, from `<game>\UserData\LevelUp\index.json` (official songs) and `<song>\levelup\index.json` (custom songs): `tabs.LU` and `tabs.RX`, per difficulty a list of `{percent, file, speed, offset, notes, walls, bombs}`. LU at 100% is the level's own map and has no file; RX has one.
- Make: `... levels -levels popstars,damage -style ref\official-style.json -out <folder> [-remix damage]` (`Extras.cs`). `-levels all` for everything. `tools\Build-Levels.ps1` does this and puts it in the game; it makes remixes too (`-Remix none` leaves them out). Remixes for custom songs come with the upgrade; for songs already upgraded: `... addremix -from <CustomLevels> -out <folder>`. Working while the owner plays: set `LU_QUIET=FFFF0000` (hex mask of processors) first.
- One speed (`Slide.cs`): limits per moment come from the same level slowed down; least important blocks go first; the level's lessons (`Lessons.cs`, usual values in `ref\lessons.json`, remake with `... usual -out ref\lessons.json` after a game update) go last. `work` outside 90-108% in the report = a little light or heavy, still written. Any other fault = that speed is left out and the slider takes the nearest.
- Remix (`Remix.cs`): the song's phrases get cut patterns from phrases of other official levels of the same difficulty, chosen by rhythm, work and flow; repeated phrases repeat, hands swapped the second time. Then only the cuts that are a problem are changed (`Slide.Ease`). As hard as the original (work 90-108%, grade within 0.35).
- Baselines of all official levels at 50-100%, by BPM range and genre, rock split into slower and faster: `ref\all-speeds.json` (`... allspeeds`).
- Player choices (speeds, five favourites a song, life, no crouching): `UserData\LevelUp\my-choices.json`. Life divides damage in `GameEnergyCounter.ProcessEnergyChange`. No crouching: `Crouch.Remove` in `Store.cs` (walls over both middle lanes that start in row 1 or 2; row 3 and up passes over the head).
- The panel under the difficulty buttons is in `Panel.cs`. New controls: one more row there and one more property in `Store`. The menu floor is right below: anything lower than now is hidden, so the panel sits `Raise` higher and there is no room for another row. Put a new option beside No crouching or in the game's MODS tab. Practice and Play need their own raycaster there (`OwnCanvas`): outside the panel's rectangle the game ignores presses.
- The game and SongCore keep the last map in memory under song + difficulty. `Store.Now` names the exact map; without it the slider shows a new percentage and plays the old map (2026-12-26).
- Build: `tools\mod\build.ps1 -Out <folder>`. Test: `test.ps1 -Bin <folder> [-Data <built levels>]`. Rebuild and test after a game update. Icons: `icon.ps1`.
- The first version's tabs N, H and E are gone (owner, 2026-12-26: the slider gives finer control). `Steps.cs` and `Refit.cs` still hold their rules, which the placement and checks share.
- Not made: ArtTeamTest, PerformanceTest and Metronome, test levels the game never shows. Our tabs have no leaderboard id, so no score is sent: keep that patch first in `PatchAll`.
- Remove: delete `Plugins\LevelUp.dll` and `UserData\LevelUp`.

## Rollout to everything
- Every official level and every custom level has the LU tab.
- To apply a changed skill to everything again: ask the owner first, then
  1. custom: `Optimise-Level.ps1 -All -Out <work folder>`, read the report, then the same with `-Install`. It starts from each packed original.
  2. official: `tools\Build-Levels.ps1` (all songs, in the background). It swaps the levels in the game only when all are ready.
- Game closed while files are copied. Compare neighbouring steps for jumps, not only each step with its goal.
- New custom levels: the same command with `-Level <key>`. Add rock and pop ones to `ref\genres.json` by their key first.

## Publishing
- The maintainer's skill `publish-mod` does this. Read it before a release or a first publish. Its tools are in `tools\` here: `publish\skill.json` lists them. Do not change those: a newer version replaces them.
- `tools\Publish.ps1 -Check` says what is still missing. Never push another way. Nothing is sent before the owner's yes.
- One repo holds the skill and the mod. `tools\Release.ps1` makes one release with both downloads, tested, with SHA-256 values. It raises the version in `publish\mod.json` and `tools\mod\manifest.json`.
- Keep the repo complete: tools, mod source, reference data, tests, `README.md`, `docs`. NEVER a built level, in a file, a zip or the history: they are reworked from Beat Games' maps. Players build them with `tools\Build-Levels.ps1` (owner, 2026-12-24).
- Never add community levels, songs or personal details.
- Player texts (`README.md`, `docs\help.md`, `publish\*`): for somebody who never installed a mod. One action per step, say where before what, show what success looks like, name problems by what the player sees. On the Nexus page nothing about the Claude skill, only the AI disclosure. Change a button or file name: change it in all of them.
- `tools\Check-Safety.ps1` must stay CLEAN. No hidden comments, no downloads, no `allowed-tools`. A new web address or library goes on its list only after it was looked at.
- Licence: Apache 2.0. Forks need their own name (`TRADEMARK.md`), by the owner's wish.

## Every change
- Commit with `tools\Save.ps1 -What "..." -Why "..."`. It uses UTC, because a time zone gives the country away. The hooks then run every check and test, which takes a few minutes. Never skip them.
- `CHANGELOG.md`: one entry per change under `## [Unreleased]`: what, and `Why:`.
- Commit message: first line what changed; body `Why:` the decision and its reason (who asked, what was measured, what was rejected). A hook checks it.

## Limits - say these, do not hide them
- Only `Standard` mode is polished; a level with only one-saber difficulties gets two-handed ones made from them (blocks shared between the hands). The two "(Built in)" songs only get the slider. Levels that need special mods, whose song cannot be read, or that already have a Lawless tab are skipped.
- Levels using group lighting (newer environments) keep their lights as they are.
- Arcs and chains stay in the tab for the originals only; new and remade difficulties have none.
- It matches measurable official habits. It does not hear the melody or lyrics like a human mapper.
- Files in `ref` hold counts only, no level content. Built steps are reworked official maps and stay on the PC they were built on.
- Polished copies are for the owner's own use. Mappers own their levels: do not upload copies.

## Helping somebody build a level
The level tool needs one finished difficulty with 20 blocks or more. From that it makes the others. Their own blocks stay in the last tab; the tab LU only shows for players who have the mod.

**From only a song:** follow `ref\from-a-song.md`. It splits the song into instruments, decides what each part follows, and you write the first difficulty phrase by phrase with the flow official levels have. Say before you start: it needs about 3 GB of listening tools, it was tried on one song, and only the person can say if it is fun. Make 30 to 60 seconds first and let them play it.

## Changing this skill
Run `tests\Test-Levels.ps1` before and after. All must pass. A changed placement or density rule also needs `validate`, compared with the figures in `ref\conventions.md`.
