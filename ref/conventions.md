# What the official levels do (measured, typical values)
Source: 126 songs, 629 difficulties in Beat Saber 1.47.0. Full ranges: `official-style.json`.

| | Easy | Normal | Hard | Expert | Expert+ |
|---|---|---|---|---|---|
| Blocks a second | 1.45 | 2.2 | 3.3 | 4.4 | 5.4 |
| Block speed | 10 | 10 | 10 | 14 | 18 |
| Typical time between swings of one hand | 1.09 s | 0.75 s | 0.48 s | 0.37 s | 0.31 s |
| Shortest (2nd percentile) | 0.48 s | 0.35 s | 0.24 s | 0.18 s | 0.17 s |
| Both hands at once | 19% | 16% | 13% | 11% | 13% |
| Diagonal cuts | 0% | 2% | 9% | 20% | 38% |
| Bottom row / top row | 77 / 0% | 77 / 0% | 76 / 1.5% | 68 / 5% | 54 / 18% |
| Share of the next harder level's blocks | 66% | 66% | 73% | 84% | - |
| Blocks on whole beats | 93% | 84% | 62% | 48% | - |

- A hand almost never swings twice in the same direction: about 0% everywhere, at most 1.8% on Expert+.
- No block hides behind another at eye level, and no two share a spot.
- An easier level uses 94 to 99% of the same beats as the harder one, but only 19 to 37% of the same placements: patterns are rewritten, not just thinned.
- First block about 2.3 s in; about 3 s of quiet at the end. About 14 walls a minute.
- Lights: 12 to 14 changes a second in 5 groups, 85 to 94% of blocks have a light change with them, almost never dark.

## Life bar distance by stage
Read from the game's own scenes, all in `stages.json`. 7.8 m on most stages; 6.5 on Billie, FitBeat, Gaga, Green Day, Linkin Park, Origins, Rocket; 4.8 on EDM and Weave; 3.7 on Kaleidoscope and BTS.

## Block colours
44 official colour schemes, 80 of 88 colours not grey: saturation 0.40 / 0.63 / 0.78 (p10 / p25 / median), brightness 0.78 / 0.86 (median / p75).

## Validation (2026-12-23)
25 official songs rebuilt from another difficulty with the audio switched off. "In range" = share of 22 measures inside the official 5 to 95% range.

| Rebuilt | In range | The real ones | Same beats as the real one |
|---|---|---|---|
| Expert+ to Expert | 97% | 95% | 87% |
| Expert+ to Hard | 98% | 92% | 78% |
| Expert to Normal | 98% | 94% | 78% |
| Expert to Easy | 98% | 90% | 72% |
| Expert to Expert+ | 97% | 93% | 86% |
| Hard to Expert | 97% | 95% | 80% |

The style was learned from all 126 songs, these 25 included, so the figures are somewhat flattering. This measures style, not fun.
Measured again on 2026-12-25, with the wrist, lane and hand rules: Expert+ to Expert 94%, Expert+ to Hard 98%, Expert to Normal 98%, Expert to Easy 98%, Expert to Expert+ 91%, Hard to Expert 93%. `docs\how-it-works.md` shows these.

## Demand: what a level asks, moment by moment (`Demand.cs`)
- Burst (2 s): each swing costs more the sooner it follows the hand's last one, the further the hand travels, and the more awkward it is (turn, crossover, sideways, both hands doing different things). Stamina (40 s): arm work.
- Playing slower stretches the gaps, so the same code gives the demand of Expert at any speed.
- Check on 125 official levels: the next difficulty up asks more in 99 to 100% of cases. Hard asks as much as Expert at 67% speed (p10 55%, p90 79%).
- The five steps no longer use this alone: see "Reading" below.
- The weights are judgement, checked only by the ranking above. The owner's feel decides; change them from that.

## Reading: what the player must see, decide and tell each hand to do (`Mind.cs`)
Arms are only half of it. The owner plays Expert at 80% because slowing down buys time to read, above all for the left (weaker) hand.
- Each swing costs "bits": how unexpected the move is after the hand's last one (official Expert levels say what is expected), +1 for a change of rhythm, +1 when the hands do different things at once, less when they mirror. A move seen in the last 4 s costs half: it is read as a pattern. Load = bits a second over 1.5 s, for the left hand, the right hand and both.
- Official medians, usual / peak: Easy 6 / 11, Normal 9 / 14, Hard 12 / 18, Expert 16 / 23, Expert+ 24 / 35. A block is seen for 1.3 s before it arrives on Hard, 0.9 s on Expert, 0.7 s on Expert+. Hard reads like Expert at 72% speed (p10 59, p90 88).
- Known points for the owner on Dance Dance, first 25 s, reading peak / left arm: Hard 13.8 / 3.3 fine; Expert at 80% 15.7 / 3.7 fine; the first Hard+ 18.0 / 5.0 too fast, fine at 80% (15.5 / 3.7). So the line for this player is Expert at 80%.
- How the five steps use this: next section.
- The weights are judgement, fitted to one player's reports on one song. Change them from new reports, not from taste.

## The slider and Remix (owner, 2026-12-26)
- The slider replaces the tabs N, H and E: finer control, and each speed comes from the level itself, so its character stays. The owner missed "the lesson of the level" in the steps.
- Target: this level slowed down, moment by moment, not the average of its tempo range. A level keeps its own quiet and busy parts.
- Remix: thinning a remix until every moment was under the original's limits cost it 15 to 45% of its work. Changing or removing only the cuts with a fault keeps it at 91 to 104%.
- A remix that still has a fault is made again with other phrases or another aim, at most nine times, then nine more times with only the busy stretches thinned. Thinning the whole song for one busy moment left about one in five out. One with 80 to 90% of the work and no other fault is kept: it is easier, not unsafe.
- Remixes take patterns from every installed official song, paid packs too (owner, 2026-12-26). The other choice was only the songs everyone has: the same remix for every player, but less variety, above all for rock.
- Overhead walls in official levels: 1,650 of 43,750 walls looked like ones to crouch under, but those starting in row 3 or 4 pass over the head (the game puts a wall's bottom at 0.1 m + 0.6 m a row).

## The five steps (first version's tab H; the baselines are still used): the average Expert, slowed (`Baseline.cs`, `Refit.cs`, `ref\expert-speeds.json`)
Owner, 2026-12-24, all at full song speed (`Baseline.StepSpeeds`):
| Song | Hard+ | Hard++ | Hard+++ | Expert-- | Expert- |
|---|---|---|---|---|---|
| under 130 BPM | 70% | 75% | 80% | 85% | 90% |
| 130 BPM and up | 60% | 65% | 70% | 75% | 80% |

The owner said "slower songs"; the line at 130 is ours (an edge of the tempo ranges). Change `Baseline.SlowUnder` if they want it elsewhere.
- Baseline: 126 official Expert levels measured at each speed in real seconds: swings, time per hand, hand travel, reading, arm work per hand, block speed, time a block is seen. Compare with levels in the song's own tempo range (listed BPM: under 110, 110-129, 130-149, 150-169, 170-199, 200+), not with all of them.
- Tempo matters: 200+ BPM asks 5.3 swings a second and nearly twice the arm work of songs under 130 (4.0). Do NOT fold tempo into one octave: the link disappears. Only songs listed under 85 BPM with each hand on half beats are really double (Baseline.Tempo).
- Genre (`ref\genres.json`, set by hand): at equal tempo rock has about 50% more two-handed moments than electronic (p .01), used as the limit for those. Difficulty itself does not differ clearly. Pop looks lighter on the arms (p .02, 14 songs, 16 measures tried: not proven, not used). No acoustic songs exist to learn from.
- Rework, not thinning: per bar the moments that carry the song most are chosen, runs stay together, the first block of every bar is on a moment Expert plays, later ones may come up to a beat later on a half, third or quarter beat. Bars with the same rhythm get the same answer. A block that does not fit is dropped, never squeezed in.
- Physical floor (`Steps.HandFloor`): the shortest usual gap of the tempo range (5th percentile), or shorter when the song's own Hard does it, or its Expert down to 0.25 s; never under three quarters of the range's. With the range's gap alone a whole rhythm of the song was missing until a late step, then came back at once (Damage: 506 blocks, next step 800; now 756 and 774). Always look at the blocks of all five steps in a row.
- A step that breaks a limit is tried again: longer hand gaps, 5% less work, then less tied to Expert's places. First clean one wins.
- Bar joins count too. Wrist moves are judged with the time cut to the step's percentage.
- Each 12 s keeps its share of the song's own ups and downs; the total work matches the baseline within 7%.
- A light song cannot reach the average (Beat Saber's Expert asks about what the average Expert asks at 70%): its steps are 80, 85, 90, 95 and 100% of the most it can give at that hand speed.
- On average Hard asks about as much as Expert at 72 to 75%, so Hard+ and Hard++ are usually EASIER than Hard. On a song with a heavy Hard (Dance Dance) all five are.

## Lanes: blocks behind each other (`Lanes.cs`, `ref\lanes.json`)
The front block covers the arrow of the one behind it, so the player must be able to guess it. All 629 official difficulties, Easy to Expert+:
- Same colour within 0.3 s in one lane: the next arrow is opposite or nearly opposite (up then down, left then right) in 85 to 98% up to Expert (dots make up most of the rest; Expert from 0.25 s: 85%), 67 to 96% on Expert+. Sideways or repeated arrows are practically never used under 0.25 s below Expert+. The freedom to turn comes only with time: from about 0.4 s.
- Other colour within 0.3 s in the same lane is avoided. By chance it would be 25% of the time; official levels do it 0 to 2% on Hard, 1 to 5% on Expert, 9 to 13% on Expert+. Per 1000 blocks (median): 0 on Easy, Normal and Hard, 11 on Expert, 64 on Expert+.
- Where it does happen on Easy to Hard from 0.2 s, the arrow behind is mostly opposite too. On Expert under 0.2 s the two blocks are mostly in different rows, so both arrows can be seen.
- Placement pays for each of these (`Lanes.Cost`). The five steps use full strength (owner could not play mixed runs): none are left. Levels in general use a tenth of it, which gives the official rate (14 per 1000 against 16).

## Walls and the other hand (`View.cs`, `Space.cs`)
Owner, 2026-12-24: blocks sat in walls or were hidden by them, and a block behind another colour could not be cut because the first hand was in the way.
- Hidden: the player's head leans or ducks as the walls ask, and a sight line runs to each block. Official Expert hides a block until under 0.7 s before its cut once per 1000 blocks, our first H steps did it 4 times (Gone For Good: up to 10 in one step). Now none: a wall in the way is made shorter, then left out (`View.Fit`). Fewer walls is the price.
- The first hand rests PAST its block. The second hand is blocked when its cut starts there, or runs through there. Down then up behind it: blocked. Up then up: free. Down in the middle row also blocks the bottom block of that lane.
- Official levels do have such pairs (about 29 per 1000 blocks on Expert), but mostly with the second hand already in place (over 60%), and on Hard more than half follow an upward cut. The owner cannot play them, so made levels are stricter: about 1 per 1000, steps 0 to 6.
- Strength: steps full. General levels full in one lane, 0.3 beside it. Full everywhere cut the style match from 95-96% to 89-91% (no diagonals, little movement); 0.3 gives 93-94%.

## Both hands at once (`Setups.cs`)
- Share of moments (median): Normal 16%, Hard 13%, Expert 11%, Expert+ 13%. Top quarter of Expert: 15% and more, top twentieth 22%.
- On Expert: 84% on a whole beat (all moments: 47%), 73% single, 15% two in a row, 7% three. Room before 1.5 times and after 2 times the usual gap. From one to the next both arrows flip (80%).
- Shape on Expert: same arrow 55%, opposite arrows 20%, mirrored 7%. Lanes spread evenly, crossed hands 3%.
- E tab: five steps at the speeds of Hard++ to Hard+++++ and 5% more (owner, 2026-12-24: fast songs need the slower ones). The target also suits the slow steps: at that pace official Hard uses both hands in 13 to 17% of moments, its top quarter in 17 to 23%.
- The target is halfway between the top quarter and the top twentieth of the genre (about 17%), or 1.5 times the song's H tab when that is higher. New pairs go on strong whole beats with room around them. Without a price for opposite arrows and repeated lanes, 38% were opposite and half sat in the two middle lanes.

## Patterns many levels share (`Patterns.cs`, `ref\patterns.json`)
- Three moments in a row, both hands, place, direction and rough timing. About half of all such windows in an official Hard or Expert level also occur in three or more other official levels. The most shared: hands alternating in the two middle lanes, bottom row, each going down then up.
- Preferring them is a light nudge only (0.2, steps only). At 1 or more the levels became bland, moved away from their source and lost much of their work; in general level making it cost 6 points of style match, so it is off there.

## Hand and wrist: every block follows from where the last cut ended (`Wrist.cs`, `ref\wrist.json`)
This comes before density, style and everything else: a level that breaks it cannot be played, however good its numbers are.
- A cut ends PAST the block. Swipe up and the saber is high, so the next block of that colour must be cut downwards, starting high. Swings alternate: forehand (down is its easy direction), backhand (up).
- The model walks each hand through the level: kind of swing, how far the wrist is turned from the easy direction (roll), and reach = distance from where the last cut ended to where the next must start. A dot follows the swing before it.
- Official levels, 322,000 swings on Hard, Expert and Expert+: under 0.3 s between blocks the same swing twice comes in at most 0.2%; from 0.3 to 1 s 0.4 to 5%; only over 1 s does it reach 5 to 15%. So even a second is NOT a free reset.
- Wrist: straight 60 to 66%, 45 degrees 24 to 26%, 90 degrees 8 to 14%, nearly always turned inwards; past 90 under 1%. Turn between two cuts: 45 degrees at most under 0.2 s, 90 above.
- Reach: usually 1 to 2 squares, 98% within 2.2 to 3.3 depending on the time.
- Awkward = same swing twice, or turn or reach outside what 98% of official cuts at that gap stay within, or a wrist change seen in under 0.15%. Official levels themselves: median 2 to 2.5 per 100 blocks on Hard to Expert+.
- New patterns pay for each awkward move while blocks are placed (`Wrist.Cost`): 0.0 to 0.3 per 100 blocks, was 3 to 8. A made difficulty over 5% is not installed.
- Taking a block OUT breaks the chain just as easily as a bad new one: two neighbours that never met now follow each other. Take out swings in pairs, then walk the whole hand again.

## What difficulty is it really? (`Grade.cs`, `ref\difficulties.json`)
Owner, 2026-12-24: do not trust the label of a custom level, compare it with the official ones.
- Baseline of all five difficulties from 126 songs (629 difficulties), by BPM range: swings a second, gaps, reading, arm work, stamina.
- The grade is one number: 0 Easy, 1 Normal, 2 Hard, 3 Expert, 4 Expert+. Tempo and genre are part of it.
- Tested on songs it had not learned from: right difficulty 75%, never more than one off. Neighbours overlap in the official levels too: a light Expert really is a Hard for its tempo.
- A song listed at half tempo uses the tempo of its Expert for all its difficulties.
- Typical swings a second at 110-129 BPM: 1.3 / 2.0 / 3.1 / 4.0 / 4.7. At 200 and up: 1.8 / 2.6 / 3.9 / 5.3 / 6.2.
- Polishing puts each original on its real difficulty first, makes the missing ones, and repeats a made one until its grade is near the official middle. Then the five steps come from the finished Hard and Expert.
