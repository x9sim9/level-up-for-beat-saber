---
name: beat-saber-level
description: Optimise Beat Saber community (custom) levels to the standard of the official levels - fix blocks that appear too close, awkward or repeated swings, hidden blocks, missing or dark light shows, and create every missing difficulty from Easy to Expert+. Also checks a level against the official style and relearns that style after a game update. Use whenever the user wants custom levels or songs in Beat Saber improved, polished, rebalanced, checked, or given more difficulties.
---

# Beat Saber level polish

Makes a polished COPY of a community level. The original folder is never changed, so its scores stay. The copy is a
separate level named `<folder> (Polished)`, shown in the game with `[Polished]` after the song name.
Installing mods or launching the game is the `game-mods` skill's job. Game notes: `its card in the game notes`.

## Commands
```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level 56917            # make and check, not installed
powershell -NoProfile -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level 56917 -Install   # and put it in the game
... -All -Install      every level        ... -Level 56917 -Undo   remove the copy        ... -Restudy   learn the official style again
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
- Existing difficulties: distance and block speed to the official range; repeated swing directions, hidden blocks and two blocks in one spot repaired. Nothing wrong = blocks untouched.
- Missing difficulties: easier ones keep the strongest beats and get new, simpler patterns; harder ones add blocks where the music has a hit.
- Lights: a level with none gets a full light show from the music; an existing show is kept and only gets missing laser movement and light in long dark stretches.

## Limits - say these, do not hide them
- Only `Standard` mode. Levels that need special mods, or whose song cannot be read, are skipped.
- Levels using group lighting (newer environments) keep their lights as they are.
- Arcs and chains are kept in existing difficulties, not made for new ones.
- It matches measurable official habits. It does not hear the melody or lyrics like a human mapper.
- Official levels are only measured on this PC. Never copy or share their content; the style file holds counts only.
- Polished copies are for the owner's own use. Mappers own their levels: do not upload copies.

## Changing this skill
Run `tests\Test-Levels.ps1` before and after. All must pass. A changed placement or density rule also needs `validate`, compared with the figures in `ref\conventions.md`.
