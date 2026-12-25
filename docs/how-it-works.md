# How Level Up works

**In short:** Level Up studied how the official levels are built, learned what makes them flow, and uses those rules to make new difficulties. Nothing is placed at random.

New to this? Read the plain text and skip the grey **Technical details** lines. Want to dig deeper? Click them to open the numbers.

- [What we learned from the official levels](#what-we-learned-from-the-official-levels)
- [What makes a level hard](#what-makes-a-level-hard)
  - [Where your wrist is](#where-your-wrist-is)
  - [How much you have to read](#how-much-you-have-to-read)
  - [How fast each hand must be](#how-fast-each-hand-must-be)
  - [How tiring it gets](#how-tiring-it-gets)
  - [What you can see and reach](#what-you-can-see-and-reach)
- [How a new difficulty is made](#how-a-new-difficulty-is-made)
- [The 15 new difficulties](#the-15-new-difficulties)
- [How custom songs get Easy to Expert+](#how-custom-songs-get-easy-to-expert)
- [How well does it work?](#how-well-does-it-work)
- [What it cannot do](#what-it-cannot-do)

## What we learned from the official levels

The official levels feel good because they were made with care and played by a lot of people. So instead of guessing, we measured them: **126 songs, 629 difficulties, from Easy to Expert+.**

Here is what they do, and what they avoid.

| Do | Don't |
|---|---|
| Follow a swing up with a swing down | Ask for the same swing twice in a quick run |
| Start the next cut close to where the last one ended | Make a hand jump across the lanes with no time |
| Keep most cuts straight up or down | Turn the wrist further than sideways |
| Let the player guess an arrow that is hidden behind another block | Hide a surprise behind a block |
| Give red and blue their own space when it gets fast | Pack both colours into one lane |
| Use both hands together on strong beats, with room around them | Put them in the middle of a fast run |
| Use fewer, simpler patterns on easier levels | Just delete blocks until it is easy |
| Get busy when the song does | Stay equally busy from start to end |

<details>
<summary>Technical details</summary>

| | Easy | Normal | Hard | Expert | Expert+ |
|---|---|---|---|---|---|
| Blocks a second | 1.45 | 2.2 | 3.3 | 4.4 | 5.4 |
| Block speed (m/s) | 10 | 10 | 10 | 14 | 18 |
| Usual time between swings of one hand | 1.09 s | 0.75 s | 0.48 s | 0.37 s | 0.31 s |
| Both hands at once | 19% | 16% | 13% | 11% | 13% |
| Diagonal cuts | 0% | 2% | 9% | 20% | 38% |

- An easier official level uses 94 to 99% of the same beats as the harder one, but only 19 to 37% of the same placements. Patterns are rewritten, not thinned out.
- Both hands together on Expert: 84% fall on a whole beat (47% for all moments), with about 1.5 times the usual gap before and 2 times after.
- All values are medians from Beat Saber 1.47.0. The full ranges are in [official-style.json](../ref/official-style.json).

</details>

## What makes a level hard

Counting blocks is not enough. Two levels with the same number of blocks can feel completely different. So Level Up looks at five things, for every moment of the song and for each hand.

### Where your wrist is

After a swing up, your saber is high. A block that must also be cut upwards means you first have to bring it back down, with no time to do so. That is why some levels feel impossible even when they are not fast.

Level Up follows both hands through the whole song. It knows where each saber ended up and how your wrist is turned, and picks the next block to match. Swings flow into each other: up, down, up, down.

<details>
<summary>Technical details</summary>

- Learned from about 322,000 swings on official Hard, Expert and Expert+.
- With under 0.3 s between blocks, the same swing comes twice in at most 0.2% of cases. Between 0.3 and 1 s it is 0.4 to 5%. So even a second is not a free reset.
- Each swing has a kind (forehand or backhand), a wrist turn, and a reach: the distance from where the last cut ended to where the next must start.
- 60 to 66% of cuts are straight, 24 to 26% turned 45 degrees, 8 to 14% turned 90 degrees. Past 90 degrees is under 1%.
- A move counts as awkward when it falls outside what 98% of official cuts do in that amount of time. Official levels have about 2 to 2.5 awkward moves in 100 blocks.
- Awkward moves cost points while blocks are being placed, and are counted again at the end. A made Easy to Expert+ with more than 5 in 100 is not installed.
- Code: [Wrist.cs](../tools/levelkit/Wrist.cs). Data: [wrist.json](../ref/wrist.json).

</details>

### How much you have to read

Your eyes and head have to keep up too. You see a pattern, understand it, and tell each hand what to do. A steady left-right-left-right is easy to read, even when it is fast. A sudden change of rhythm, or two hands doing different things, is not.

This is why slowing a song down helps so much: it gives you time to read. Level Up measures how much there is to take in at each moment, and keeps it at the right level for the difficulty.

<details>
<summary>Technical details</summary>

- Each swing carries information, counted in bits: how unexpected it is after the hand's last move. Official Expert levels say what is expected.
- One bit is added for a change of rhythm, and one when the hands do different things at once. It costs less when they mirror each other.
- A move seen in the last 4 seconds costs half, because you read it as a pattern.
- The load is bits a second over a window of 1.5 s, for the left hand, the right hand and both together.
- Official levels, usual / peak: Easy 6 / 11, Normal 9 / 14, Hard 12 / 18, Expert 16 / 23, Expert+ 24 / 35.
- The weights are our judgement, tuned on what a player reported.
- Code: [Mind.cs](../tools/levelkit/Mind.cs).

</details>

### How fast each hand must be

A song at 180 beats a minute is built differently from one at 100. So "fast" has to be judged against similar songs.

Level Up compares each song with official songs of a similar tempo. It also looks at each hand by itself, because a run that is fine for your stronger hand can be too much for the other.

<details>
<summary>Technical details</summary>

- Tempo groups: under 110 BPM, 110-129, 130-149, 150-169, 170-199, and 200 and up. A typical Expert has 4.0 swings a second at 110-129 BPM, and 5.3 at 200 and up.
- Style matters for one thing only: at the same tempo, rock has about 50% more moments with both hands than electronic music. So each style has its own target for those. For difficulty itself, no clear link was found.
- Each hand has a shortest time between swings, taken from the official levels of that tempo group and the song's own levels. A block that does not fit is dropped, never squeezed in.
- Code: [Baseline.cs](../tools/levelkit/Baseline.cs). Data: [expert-speeds.json](../ref/expert-speeds.json).

</details>

### How tiring it gets

Some levels are not too fast. They just never let you rest. Level Up adds up the work your arms do over time, so a long song does not wear you out more than it should at that difficulty.

<details>
<summary>Technical details</summary>

- Short bursts are measured over 2 seconds, stamina over 40 seconds.
- A swing costs more when it comes soon after the hand's last one, when the hand travels further, or when it is awkward.
- Checked on 125 official songs: the next difficulty up asks more in 99 to 100% of cases.
- Every 12 seconds keep their share of the song's own ups and downs.
- Code: [Demand.cs](../tools/levelkit/Demand.cs).

</details>

### What you can see and reach

You cannot cut what you cannot see. So Level Up also checks:

- **Walls:** no block sits in a wall, or stays hidden behind one until it is too late.
- **Blocks behind blocks:** when one hides the next, the arrow behind it is the one you would expect.
- **Your other hand:** after a cut, your hand is still there. The other one is not sent through it.

<details>
<summary>Technical details</summary>

- Walls: the player's head leans or ducks as the walls ask, and a sight line runs to every block. A wall in the way is made shorter, then left out.
- Same colour, same lane, within 0.3 s: in official levels up to Expert, the next arrow is opposite or nearly opposite in 85 to 98% of cases.
- Other colour, same lane, within 0.3 s: by chance it would be 25% of the time. Official Hard does it in 0 to 2% of cases, Expert in 1 to 5%. In 94% of the new difficulties it does not happen at all, and in the rest only in a few blocks per 1,000.
- Code: [View.cs](../tools/levelkit/View.cs), [Lanes.cs](../tools/levelkit/Lanes.cs), [Space.cs](../tools/levelkit/Space.cs).

</details>

## How a new difficulty is made

It started with a player who could finish Hard, but could only finish Expert in practice mode, slowed to between 60 and 80%. Slowing down works, but it makes the music sound bad.

So the question was: **what does a slowed Expert ask of you, and can a level ask the same with the music at full speed?**

1. **Set the target.** The official levels are measured as if they were slowed down. Hard+++, for example, aims at an average Expert at 70% speed, or 80% on slower songs.
2. **Choose the moments.** The program starts from the song's own Hard or Expert, and keeps the moments that carry the music.
3. **Place the blocks.** Each one has to follow from where that hand is, stay readable, and leave enough time.
4. **Stay with the song.** Every bar starts on a moment the original level plays, so it never drifts away from the music.
5. **Check it.** The five things above are all measured again. A difficulty that fails is made again. If one of the five in a tab still fails, that song does not get that tab.

<details>
<summary>Technical details</summary>

- Expert is measured at 60 to 95% speed and Hard at 70 to 90%, in real seconds, for each tempo group.
- Total work matches the target within 7%, unless the song's own level is too light to reach it.
- Bars with the same rhythm get the same answer, so a song's repeats stay repeats.
- A failed step is tried again with longer gaps, then with 5% less work, then tied less closely to the original placements. The first clean one wins.
- Patterns shared by several official levels get a small bonus. A larger one made levels bland.
- Code: [Steps.cs](../tools/levelkit/Steps.cs), [Refit.cs](../tools/levelkit/Refit.cs).

</details>

## The 15 new difficulties

**Aims at** is the speed of an average official level that asks about the same of you. Slower songs are under 130 beats a minute (BPM).

**Swings a second** and **time to react** are what the finished difficulties came out at: the typical value on 125 official songs. Time to react is how long you see a block before you must cut it.

### Tab N: on the way from Normal to Hard

Made from the song's Hard.

| Difficulty | Aims at | Swings a second, slower / faster songs | Time to react, slower / faster songs |
|---|---|---|---|
| *Official Normal* | | *2.0 / 2.2* | *1.3 / 1.3 s* |
| **Normal+** | Hard at 70% | 2.2 / 2.5 | 1.8 / 1.9 s |
| **Normal++** | Hard at 75% | 2.4 / 2.7 | 1.7 / 1.8 s |
| **Normal+++** | Hard at 80% | 2.6 / 2.8 | 1.6 / 1.7 s |
| **Normal++++** | Hard at 85% | 2.7 / 3.0 | 1.5 / 1.6 s |
| **Normal+++++** | Hard at 90% | 2.8 / 3.1 | 1.4 / 1.5 s |
| *Official Hard* | | *3.0 / 3.4* | *1.3 / 1.3 s* |

### Tab H: on the way from Hard to Expert

Made from the song's Expert.

| Difficulty | Aims at Expert at, slower / faster songs | Swings a second, slower / faster songs | Time to react, slower / faster songs |
|---|---|---|---|
| *Official Hard* | | *3.0 / 3.4* | *1.3 / 1.3 s* |
| **Hard+** | 70 / 60% | 2.8 / 3.0 | 1.4 / 1.5 s |
| **Hard++** | 75 / 65% | 3.2 / 3.3 | 1.3 / 1.4 s |
| **Hard+++** | 80 / 70% | 3.5 / 3.5 | 1.2 / 1.3 s |
| **Hard++++** | 85 / 75% | 3.6 / 3.7 | 1.1 / 1.2 s |
| **Hard+++++** | 90 / 80% | 3.7 / 4.0 | 1.1 / 1.1 s |
| *Official Expert* | | *4.0 / 4.5* | *0.9 / 0.9 s* |

### Tab E: the same climb, with both hands together more often

Made from the song's Expert. In the H tab your hands mostly take turns. Here both hands cut at the same moment about 1 time in 6. In an official Expert it is about 1 in 9.

| Difficulty | Aims at Expert at, slower / faster songs | Swings a second, slower / faster songs | Time to react, slower / faster songs |
|---|---|---|---|
| **Expert-----** | 75 / 65% | 3.3 / 3.3 | 1.3 / 1.4 s |
| **Expert----** | 80 / 70% | 3.5 / 3.5 | 1.2 / 1.3 s |
| **Expert---** | 85 / 75% | 3.8 / 3.8 | 1.1 / 1.2 s |
| **Expert--** | 90 / 80% | 4.0 / 4.0 | 1.1 / 1.1 s |
| **Expert-** | 95 / 85% | 4.1 / 4.2 | 1.0 / 1.1 s |
| *Official Expert* | | *4.0 / 4.5* | *0.9 / 0.9 s* |

### Why can Hard+ feel easier than Hard?

Because it often is. Hard+ is an easier Expert, not a harder Hard. How hard an official Hard is differs a lot from song to song.

On most songs, Hard+ has slightly fewer swings than the official Hard, and it is calmer to read. By Hard+++ most songs have passed it. If the first steps are too easy for you, start higher.

The same goes for the top: on slower songs, **Expert-** has about as many swings as Expert. It is easier because its patterns are simpler to read and you see each block sooner.

## How custom songs get Easy to Expert+

1. **Find out how hard each level really is.** Labels on custom songs are often off. So each level is compared with official ones of a similar tempo, and placed where it belongs.
2. **Make what is missing.** Easier ones keep the strongest beats and get simpler patterns. Harder ones get blocks where the music has a hit.
3. **Remake the existing ones** in the style of the official levels, using the moments the mapper chose.
4. **Fix what often goes wrong:** blocks that appear too close, scenery that is too near, washed-out block colours, and dark or missing light shows.
5. **Add the tabs N, H and E**, made from the finished Normal, Hard and Expert.

The mapper's own levels are kept with their blocks unchanged, in the last tab.

<details>
<summary>Technical details</summary>

- The grade is one number: 0 is Easy, 1 Normal, 2 Hard, 3 Expert, 4 Expert+. Tested on official songs it had not learned from, it named the right difficulty 75% of the time and was never more than one off. Neighbours overlap in the official levels too.
- Blocks appear at the distance official levels use. A stage with its life bar closer than 6 m is changed to one at 7.8 m.
- Lights follow the music in five groups, with 12 to 14 changes a second in a typical official level.
- Code: [Improve.cs](../tools/levelkit/Improve.cs), [Grade.cs](../tools/levelkit/Grade.cs).

</details>

## How well does it work?

As a test, Level Up rebuilt difficulties of 25 official songs from another difficulty, and the result was compared with the real ones. **It stayed within the official range on 91 to 98% of the things we measure. The real difficulties score 90 to 95% on the same test.**

That shows it follows the same habits. It does not show that a level is fun. Only you can tell.

<details>
<summary>Technical details</summary>

| Rebuilt | In range | The real ones | Same moments as the real one |
|---|---|---|---|
| Expert to Easy | 98% | 90% | 72% |
| Expert to Normal | 98% | 94% | 78% |
| Expert+ to Hard | 98% | 92% | 78% |
| Expert+ to Expert | 94% | 95% | 88% |
| Hard to Expert | 93% | 95% | 80% |
| Expert to Expert+ | 91% | 93% | 86% |

- 22 measures, each compared with the middle 90% of official levels. Measured on 2026-12-25, without using the audio.
- The style was learned from all 126 songs, these 25 included, so the figures are somewhat flattering.
- What is off is on purpose: made levels have fewer sideways cuts and crossed hands than official ones, because the wrist rules are stricter.
- Every rule, with its numbers and reason: [conventions.md](../ref/conventions.md). To run the tests yourself: [For developers](development.md).

</details>

## What it cannot do

- It follows patterns that can be measured. It does not hear a melody the way a person does.
- There are no arcs (the curved trails between blocks) or chains in the new difficulties.
- If an official Expert is unusually light, its steps are close together, because there is little to take away.

Does a level feel wrong? [Tell us](help.md#ask-for-help) the song, the difficulty and the time in the song. Many of these rules came from exactly that.
