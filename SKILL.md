---
name: beat-saber-level
description: Optimise Beat Saber community (custom) levels to the standard of the official levels - fix blocks that appear too close, awkward or repeated swings, hidden blocks, missing or dark light shows, and create every missing difficulty from Easy to Expert+, plus in-between steps (Normal+, Hard+, Expert- and so on) on official and custom levels. Grades what difficulty a level really is. Also checks a level against the official style and relearns that style after a game update. Use whenever the user wants custom levels or songs in Beat Saber improved, polished, rebalanced, checked, or given more difficulties.
---

# Level Up for Beat Saber

Makes a polished version of a community level, `<folder> (Polished)`, shown with `[Polished]` after the song name. `-Install`
leaves ONE song in the game (owner's choice): the original folder is packed inside it as `original.polish` (a zip, checked by hash)
and removed. Running the tool again starts from that original, so skill improvements reach levels already done; `-Undo` brings it back.
A changed level counts as a new one in the game: its earlier scores no longer show.
Tabs: Standard (Easy to Expert+), N, H and E with five steps each (tab types our mod registers with SongCore, so the mod must be installed), and last "Original levels by the mapper" (stored as `Lawless`, icon `tab-original.png`).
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
- See it: `dotnet tools\levelkit\bin\levelkit.dll wrist-scan <folder of levels> -style ref\official-style.json` (awkward cuts per 100 blocks), `flow "<game>\UserData\LevelUp" -levels popstars -wrist ref\wrist.json` (each awkward move in the steps, with time and hand).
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
- Steps: the same three tabs as on official levels, made from the finished Normal, Hard and Expert. A tab with a step that fails its check is left out.
- Block colours: a mapper's near-white or very bright colours are deepened to the official range, same hue (`Paint.cs`). Levels only set a colour; block model and textures always come from the game.
- Missing difficulties: easier ones keep the strongest beats and get new, simpler patterns; harder ones add blocks where the music has a hit.
- Lights: a level with none gets a full light show from the music; an existing show is kept and only gets missing laser movement and light in long dark stretches.

## Steps on official levels
Three tabs (`Steps.N`, `.H`, `.E`): N = Normal+ to Normal+++++ from Hard, H = Hard+ to Hard+++++ from Expert, E = Expert----- to Expert- from Expert with more moments for both hands. Speeds and results: `docs\how-it-works.md` (change it when `Baseline.StepSpeeds` or the rules change). Rules and reasons: `ref\conventions.md`, "The five steps" and "Both hands at once".
Official files are never edited. Our own mod (`tools\mod`) adds the tabs while the game runs, from `<game>\UserData\LevelUp` (`index.json` + the `.dat` files).
- Measure: `dotnet tools\levelkit\bin\levelkit.dll demand [-levels popstars,beatsaber]` shows what each difficulty asks, and Expert at 90 to 60% speed.
- Make: `... official-steps -levels popstars,beatsaber,dancedance -style ref\official-style.json -out <folder>` (every level that shall have the tab, or `-levels all`: it writes a new `index.json`; all 125 songs take 6 to 10 minutes). The owner's favourites: `favoritesLevelIds` in the game's `PlayerData.dat`. One line per step; a FAIL is never installed. `-tabs NHE` picks tabs. `... merge -from <folder> -into <folder>` puts single songs into an existing set.
- Baselines per speed and tempo range: `... baseline -style ref\official-style.json -out ref\expert-speeds.json` (also part of `-Restudy`). Genre check: `... genre -style ref\official-style.json`. New songs: add rock and pop ones to `ref\genres.json`.
- See what a level asks of the head and of each hand at any speed: `... mind -style ref\official-style.json -levels dancedance -from 0 -to 25` (reads the installed steps; without -levels: all official levels).
- Build: `tools\mod\build.ps1 -Out <folder>`. Test: `test.ps1 -Bin <folder> -Data <folder>`. Rebuild and test after a game update.
- Tab icons: `icon.ps1` draws `tab-icon-N`, `-H` and `-E.png` (two-saber player with the letter, own drawing); the mod puts them on our tabs only (`TabIconPatch`).
- 13 songs (Linkin Park, High Hopes, Radioactive) have a real Legacy tab with their first maps. They keep it; the steps get a tab type of their own there, registered with SongCore (`hasLegacy` in `index.json`). The mod never puts a map into a tab the game made.
- Not made: ArtTeamTest, PerformanceTest and Metronome, test levels the game never shows. A `NOTE` on a step = a little lighter than meant, still good to play. A `FAIL` is never installed.
- Songs with more than one of our tabs also use own types (order N, H, E). On all other songs the H tab uses the game's Legacy tab type; the mod writes the step names on the buttons and title bars. Scores have no leaderboard id, so none is sent: keep that patch first in `PatchAll`.
- Remove: delete `Plugins\LevelUp.dll` and `UserData\LevelUp`.

## Rollout to everything (done 2026-12-24, on the owner's word)
- Every official level with a Hard and an Expert, and every custom level, has the tabs N, H and E where the steps pass.
- To apply a changed skill to everything again: ask the owner first, then
  1. custom: `Optimise-Level.ps1 -All -Out <work folder>`, read the report, then the same with `-Install`. It starts from each packed original.
  2. official: `tools\Build-Levels.ps1` (all songs, about 20 minutes, in the background). It swaps the levels in the game only when all are ready.
- Game closed while files are copied. Compare neighbouring steps for jumps, not only each step with its goal.
- New custom levels: the same command with `-Level <key>`. Add rock and pop ones to `ref\genres.json` by their key first.

## Publishing
- `tools\Publish.ps1 -Check` says what is still missing. Never push another way.
- Once the owner has switched it on (`-Activate`), every commit is checked and then pushed by itself. A failed check keeps the commit on this PC and says why.
- One repo holds the skill and the mod. `tools\New-Release.ps1` makes one release with both downloads, tested, with SHA-256 values. It sends nothing. Raise the version in `tools\mod\manifest.json` first; it counts for both.
- Keep the repo complete: tools, mod source, reference data, tests, `README.md`, `docs`. NEVER a built level, in a file, a zip or the history: they are reworked from Beat Games' maps. Players build them with `tools\Build-Levels.ps1` (owner, 2026-12-24).
- Never add community levels, songs or personal details.
- Player texts (`README.md`, `docs\help.md`, `publish\*`): for somebody who never installed a mod. One action per step, say where before what, show what success looks like, name problems by what the player sees. Nothing about Claude on the Nexus page. Change a button or file name: change it in all of them.
- `tools\Check-Safety.ps1` must stay CLEAN. No hidden comments, no downloads, no `allowed-tools`. A new web address or library goes on its list only after it was looked at.
- Licence: Apache 2.0. Forks need their own name (`TRADEMARK.md`), by the owner's wish.

## Every change
- Commit with the time zone set to UTC (`TZ=UTC git commit ...`, in PowerShell `$env:TZ='UTC'` first) and no personal name or address: a commit's time zone gives the country away, and `Publish.ps1` refuses it.
- `CHANGELOG.md`: one entry per change, newest first: what, and why.
- Commit message: first line what changed; body `Why:` the decision and its reason (who asked, what was measured, what was rejected). `tests\Test-Levels.ps1` checks the last commit for it.

## Limits - say these, do not hide them
- Only `Standard` mode is polished; a level with only one-saber difficulties gets two-handed ones made from them (blocks shared between the hands). The two "(Built in)" songs only get the steps. Levels that need special mods, whose song cannot be read, or that already have a Lawless tab are skipped.
- Levels using group lighting (newer environments) keep their lights as they are.
- Arcs and chains stay in the tab for the originals only; new and remade difficulties have none.
- It matches measurable official habits. It does not hear the melody or lyrics like a human mapper.
- Files in `ref` hold counts only, no level content. Built steps are reworked official maps and stay on the PC they were built on.
- Polished copies are for the owner's own use. Mappers own their levels: do not upload copies.

## Helping somebody build a level
The tool needs one finished difficulty with 20 blocks or more; from that it makes the others. It does NOT turn a song into a level: say so when asked. For a level from scratch, use what is in `ref\conventions.md` as the guide while the person (or you, block by block) writes the first difficulty, then measure it with `scan`, `wrist-scan`, `rooms` and `grade`, fix what they show, and let the tool make the rest. This way of working has not been tried by the owner yet: call it experimental, start with one short part of the song, and let the person play it. Their own blocks stay in the last tab; tabs N, H and E only show for players who have the mod.

## Changing this skill
Run `tests\Test-Levels.ps1` before and after. All must pass. A changed placement or density rule also needs `validate`, compared with the figures in `ref\conventions.md`.
