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

## Demand: what a level asks, moment by moment (`Demand.cs`)
- Burst (2 s): each swing costs more the sooner it follows the hand's last one, the further the hand travels, and the more awkward it is (turn, crossover, sideways, both hands doing different things). Stamina (40 s): arm work.
- Playing slower stretches the gaps, so the same code gives the demand of Expert at any speed.
- Check on 125 official levels: the next difficulty up asks more in 99 to 100% of cases. Hard asks as much as Expert at 67% speed (p10 55%, p90 79%).
- A step's ceiling is the burst peak and the highest stamina of Expert at a speed between that level's Hard equivalent and 100%, in six equal parts. Blocks go only where full-speed Expert is over the ceiling; what stays is Expert's own block in its own place. Swings must still alternate. Moments Hard also uses go last. Unneeded cuts are put back.
- Block speed and distance move evenly from Hard's to Expert's.
- The weights are judgement, checked only by the ranking above. The owner's feel decides; change them from that.
