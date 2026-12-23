---
name: beat-saber-level
description: Optimise Beat Saber community (custom) levels to the standard of the official levels - fix blocks that appear too close, awkward or repeated swings, hidden blocks, missing or dark light shows, and create every missing difficulty from Easy to Expert+. Also checks a level against the official style and relearns that style after a game update. Use whenever the user wants custom levels or songs in Beat Saber improved, polished, rebalanced, checked, or given more difficulties.
---

# Beat Saber level polish

Makes a polished version of a community level, `<folder> (Polished)`, shown with `[Polished]` after the song name. `-Install`
leaves ONE song in the game (owner's choice): the original folder is packed inside it as `original.polish` (a zip, checked by hash)
and removed. Running the tool again starts from that original, so skill improvements reach levels already done; `-Undo` brings it back.
A changed level counts as a new one in the game: its earlier scores no longer show.
Tabs: Standard (Easy to Expert+), "Hard+" (stored as `Legacy`), "Community (original)" (stored as `Lawless`).
Installing mods or launching the game is the `game-mods` skill's job. Game notes: `its card in the game notes`.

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

## What it does (details and numbers: `ref\conventions.md`)
- Stage: a stage whose life bar and scenery sit closer than 6 m (`ref\stages.json`, e.g. Kaleidoscope and BTS 3.7 m) is changed to BigMirror (7.8 m, like most official stages). Newer stages with group lights cannot be swapped; the report says so.
- Existing difficulties: remade in the official style from the difficulty above (Expert+ from the one below), favouring the moments the mapper chose. The mapper's own blocks are kept exactly, with the official distance and speed, in the last tab, named "Community (original)" as "Community Hard" and so on. The game allows five difficulties in a tab, so they cannot be a sixth button after Expert+.
- Hard+: halfway between this level's own Hard and Expert (speed 12, blocks a second in the middle, moves from both). Not an official step, so there is nothing official to validate it against.
- Block colours: a mapper's near-white or very bright colours are deepened to the official range, same hue (`Paint.cs`). Levels only set a colour; block model and textures always come from the game.
- Missing difficulties: easier ones keep the strongest beats and get new, simpler patterns; harder ones add blocks where the music has a hit.
- Lights: a level with none gets a full light show from the music; an existing show is kept and only gets missing laser movement and light in long dark stretches.

## Hard+ on official levels
Official files are never edited. Our own mod (`tools\officialhardplus`) adds a tab while the game runs, from map files in `<game>\UserData\OfficialHardPlus` (`index.json` + one `.dat` per level).
- Make: `dotnet tools\levelkit\bin\levelkit.dll official-plus -levels popstars,beatsaber,dancedance -style ref\official-style.json -out <folder>`. It prints Hard, Hard+ and Expert side by side and FAILs one that is not 30 to 70% of the way.
- Build: `tools\officialhardplus\build.ps1 -Out <folder>`. Test: `test.ps1 -Bin <folder> -Data <folder>`. Rebuild and test after a game update.
- Speed and distance are the middle of that level's own Hard and Expert. Lights are Expert's. The tab uses the game's Legacy tab type, button Hard; SongCore's own names only work on custom levels.
- Hard+ has no leaderboard id, so no score is sent. Keep that patch first in `PatchAll`.
- Remove: delete `Plugins\OfficialHardPlus.dll` and `UserData\OfficialHardPlus`.

## Limits - say these, do not hide them
- Only `Standard` mode. Levels that need special mods, whose song cannot be read, or that already have a Lawless tab are skipped.
- Levels using group lighting (newer environments) keep their lights as they are.
- Arcs and chains stay in the Community tab only; new and remade difficulties have none.
- It matches measurable official habits. It does not hear the melody or lyrics like a human mapper.
- Official levels are only measured on this PC. Never copy or share their content; the style file holds counts only.
- Polished copies are for the owner's own use. Mappers own their levels: do not upload copies.

## Changing this skill
Run `tests\Test-Levels.ps1` before and after. All must pass. A changed placement or density rule also needs `validate`, compared with the figures in `ref\conventions.md`.
