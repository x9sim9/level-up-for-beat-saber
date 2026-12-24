# Lessons
- "Bland blocks" (owner, 2026-12-23) = colours too close to white, not other textures. The cure had saturation 0.34 and full brightness; Lady Gaga 0.49 and 0.85.
- The owner finds the step from Hard to Expert too big and practises Expert at 60 to 80% speed. That led to the five steps.
- Halfway in blocks a second was the wrong measure for Hard+ (owner, 2026-12-23). The owner likes how Expert plays, but fails where complexity jumps or tires where it stays fast. So keep Expert and ease only those moments; never rewrite its patterns. Several steps, because one cannot fit every level. Name them in the game: a button that says "Hard" confuses.
- The owner wants one song per level, with tabs, not a copy beside the original.
- Changing the stage was the quick way to fix a near life bar: positions are built into the game's stage, a level file cannot move them. Keeping the mapper's stage would need a mod of our own that moves the scenery.
- "Too close" had TWO causes (owner, 2026-12-23): where blocks appear, and the STAGE. Kaleidoscope and BTS have the life bar at 3.7 m, the usual official one is 7.8 m. The level the owner called right used BigMirror. When something looks near, compare the life bar first.
- The owner found the made Normal of the cure more polished than the mapper's Hard. Hard had only had its distance and lights changed. So originals are now remade too, and kept in their own tab.
- Distance, not reaction time, is what makes a level feel "too close" (owner, 2026-12-22). Official levels sit at 10 m or more, typically 12 to 13.5 m. A cut-off of 10.2 m missed levels at 10 to 12.6 m that still looked wrong; the official typical distance is the target.
- Old levels sit a fixed fraction off the beat grid to match their audio. That is not an error: never snap it away.
- Always taking the most common next move gives dull, repetitive patterns. Moves are picked about as often as official levels use them.
- A level with a constant stream has no room for a harder version. Refusing is right.
- The first five steps had moves nobody can play (owner, 2026-12-23, Dance Dance): blocks were taken out with only a rough check of directions, counting one second as a free reset and any dot as harmless. 27 bad moves in Hard+ of Dance Dance, 46 in PopStars. Always walk each hand through the finished level (`Wrist.Bad`), and check the written file with separate code too.
- Hard+ was harder than Expert at 80% (owner, 2026-12-23): one ceiling for a whole song, both hands added together, arms only. The opening of Dance Dance kept Expert's left hand untouched. Before installing a step, compare it with what the owner can play, for the first 25 s and per hand (`levelkit mind`).
- A check that reads zero of something that must exist (0 left-hand blocks) is a broken check, not a pass: v4 files keep colour and direction in `colorNotesData`.
- A usual value is not a minimum: using the median gap as the shortest allowed one gave levels with 51 to 93% of the intended work (2026-12-24). Minimums come from the 5th percentile.
- One average over all songs hid a strong tempo effect until the owner asked. Split by tempo first, then test genre with tempo taken out.
- Lanes (owner, 2026-12-24): hands were checked one at a time, so nothing noticed red and blue blocks packed behind each other. Steps had 34 to 76 per 1000 blocks on Dance Dance, official Expert has about 11. Wrist, reading, lanes: each time the official levels already followed a rule that had not been measured. Before making something new, ask what else they do that is not measured yet.
- A rule that held on three songs broke on seventeen (2026-12-24): a fixed shortest hand gap removed a whole rhythm from Damage, Untamed and I Don't Care and gave jumps of 50% between steps, while most of those steps passed their own checks. Compare neighbouring steps with each other, not only each with its target.
- A check written for one file format fails every file of another (2026-12-24): the step check counted `colorNotes`, older custom levels keep blocks in `_notes`. Every step was then tried eight times, so the build crawled. When everything fails the same way, suspect the check.
- A fast double hit in the mapper's own level was carried into the harder difficulty made from it (Rihanna, 0.12 s for one hand). Sources are calmed to the official shortest gap first.
- Before using a tab type of the game, look which songs already have it (2026-12-24): 13 official songs have a real Legacy tab. Three of them had been tested and installed with our maps inside it, and every check passed, because no check asked what was there before.
- Typical values hide single bad spots (2026-12-24): a 0.15 s same-hand gap in the report, and three reversals at 0.08 s in the song. What nobody can play must be checked for every block.

## 2026-12-24 - walls and hands in the way
- "The hand is in the way" was not in the numbers I had: same-lane mixing was already near zero. The hand rests past its block, often in the next lane or row. Model the body, not only the grid.
- My first rule missed the owner's own example (down in the middle row, up in the bottom row). A small made-up test level found it, the big comparison did not.
- A rule right for the steps made general levels bland. `validate` caught it. Rules are prices, not bans, wherever the official levels do it too.
