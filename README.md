# Level Up for Beat Saber

**You know the song. Hard stopped making you sweat weeks ago, and Expert still knocks you out before the first chorus. Level Up fills that gap, so your next step up is finally within reach.**

Pick a song, pick a difficulty, and slide it to exactly the level you want. The music always plays at full speed. Only the blocks get easier.

- **Every difficulty gets a slider from 50% to 100%.** Love how Expert feels, but cannot keep up yet? Play it at 70% today and 75% next week. It is still [that song's Expert, with its own challenges](docs/how-it-works.md#what-makes-a-song-special-stays).
- **Every custom song you download is ready to play at your level.** That great track with only an Expert+ map? It automatically gets [the full range from Easy to Expert+](docs/how-it-works.md#how-custom-songs-get-easy-to-expert), each with the slider.
- **Mastered a song? Play its remix.** The same song and difficulty, with [new patterns taken from other official levels](docs/how-it-works.md#how-a-remix-is-made).
- **Save your favourites.** Found the perfect spot? Press the heart, and it is one click away next time.
- **Play it your way.** Get up to five times the life, or take out the walls that make you crouch.

**None of it is random.** Level Up learned its rules from [126 official songs](docs/how-it-works.md#what-we-learned-from-the-official-levels): what they do and what they never ask of you. Every level it makes is built around how you really play:

- [Where your wrist is](docs/how-it-works.md#where-your-wrist-is) after every swing, so the next block always follows on
- [How much you have to read](docs/how-it-works.md#how-much-you-have-to-read) at once, so a pattern does not hit you faster than you can take it in
- [How fast each hand must be](docs/how-it-works.md#how-fast-each-hand-must-be), compared with official songs of the same tempo
- [How tiring it gets](docs/how-it-works.md#how-tiring-it-gets), so you make it to the end of the song
- [What you can see and reach](docs/how-it-works.md#what-you-can-see-and-reach), so nothing hides behind a wall or your other hand

Curious? Click any of them, or see [how a level is made easier](docs/how-it-works.md#how-a-level-is-made-easier).

**Do you make levels yourself?** The same knowledge comes as [a skill for Claude](#make-your-own-levels). Use it to finish, fix and tune your own maps.

## See it in the game

| The LU tab | The Remix tab | The favourites tab |
|---|---|---|
| [![An official song in the tab LU, set to Expert at 70%](docs/images/slider.jpg)](docs/images/slider.jpg) | [![A custom song in the tab Remix, set to Expert at 70%](docs/images/remix.jpg)](docs/images/remix.jpg) | [![A saved favourite named Expert 80%, with a bin to remove it](docs/images/favourites.jpg)](docs/images/favourites.jpg) |
| Pick a difficulty, then set **Speed** and **Life**. The heart saves it | The same song with new patterns, and the same controls | Your saved picks for this song. The bin removes one |

The last two pictures show a custom song. Its last tab, an arrow around a music note, holds the mapper's own levels. Click a picture to see it larger.

## Which download do I need?

Both are on the [Releases page](../../releases/latest).

| I want to | Download | Do I need Claude? |
|---|---|---|
| Play | `Level-Up-mod` | No |
| Make or improve levels, with Claude's help | `Level-Up-skill` | Yes. See the [skill guide](docs/skill-guide.md) |

Most people only need the mod. The steps below are for the mod.

## What you need

You need these five things. If one of 2 to 5 is missing, the installer stops and tells you how to get it.

1. **Beat Saber 1.47.0 on PC, from Steam.** Start it once, then close it.
2. **BSIPA**, which lets the game use mods.
3. **SongCore**, which adds custom songs and extra tabs.
4. **BeatSaberMarkupLanguage**, which draws the sliders.
5. **.NET Runtime**, a free program from Microsoft.

New to mods? [Get everything ready](docs/help.md#get-everything-ready) shows each click.

## Compatibility

Level Up was built for the **Steam version** of Beat Saber and tested with the **Steam Frame**.

| You have | Does it work? |
|---|---|
| Steam version, Steam Frame | Yes, this is what we play on |
| Steam version, another PC headset | It should, but we have not tested it |
| Oculus Rift version, from the Meta store | Not tested. It may need changes, and [Claude](https://claude.com/claude-code) should be able to help you make them |
| Beat Saber on a Quest, without a PC | No |

**Got it working on something else?** Pull requests are welcome, for other platforms and for tweaks to a specific headset. Start with [how the project is built](docs/development.md), and say in your pull request what you tested it on.

## Quick install

For those who know how: copy **Plugins** and **UserData** from the zip into the game's folder. Then run `UserData\LevelUp\Build levels.cmd` and wait for **DONE**.

## Install step by step

1. Open the [Releases page](../../releases/latest). Under **Assets**, click the file that starts with **Level-Up-mod**. It goes to your Downloads folder.
2. Close Beat Saber.
3. In Steam, right-click **Beat Saber**, then choose **Manage > Browse local files**. The game's folder opens.
4. Open your Downloads folder and double-click the **Level-Up-mod** file. It is a zip: folders packed into one file.
5. Copy the two folders inside it, **Plugins** and **UserData**, into the game's folder. If Windows asks, choose to replace the files.
6. In the game's folder, open **UserData**, then **LevelUp**. Double-click **Build levels**.
7. Wait until the window says **DONE**. Do not start Beat Saber before that.

The official songs take about an hour on a fast PC, and can take several hours on a slower one. Custom songs come next. You can use the PC for other things.

## Check that it works

Start Beat Saber and pick a song. You should see the new **LU** and **Remix** tabs next to the usual one.

Not there? Go to [Something is not working](docs/help.md#something-is-not-working).

## Find your level

1. Pick a song and open the **LU** tab: two sabers with the letters LU. LU is short for Level Up.
2. Choose a difficulty.
3. Move **Speed** to where you want it. 100% is the level as it was made. Lower is easier.
4. Press **Play**.

| You are here | Start with |
|---|---|
| Easy is too easy, Normal is too much | **Normal** at 75% |
| Normal is too easy, Hard is too much | **Hard** at 75% |
| Hard is too easy, Expert is too much | **Expert** at 75% |
| Expert is too easy, Expert+ is too much | **Expert+** at 75% |

Go up or down 5% from there. Level Up remembers your choice for every song and difficulty.

### More you can set

| | What it does |
|---|---|
| **Heart** | Saves this difficulty and speed in the **favourites** tab, the one with a heart. Each song can have five |
| **Bin** | Removes a favourite. It asks first |
| **Life** | From 100% to 500%. At 200% you can take twice the damage before you fail |
| **No crouching** | Takes out the walls you have to duck under. Walls you step around stay |

Life and No crouching stay as you set them, on every song. They only work in Level Up's own tabs, so the normal levels and their leaderboards are never affected.

## Play a remix

Open the **Remix** tab: two sabers with a circling arrow. It has the same difficulties and the same controls as LU. The song is the same, but the patterns are new to it.

A remix is about as hard as the original. If one cannot be made without a fault, that difficulty is left out.

## How it works

**The idea:** many players can finish Expert when the song is slowed down. So we measured what a slowed Expert asks of you, and make levels that ask the same with the music at full speed.

1. **Learn** from 629 official difficulties what makes a level flow, and what makes it hard.
2. **Set a target** for each speed: what this very level would ask of you if it were slowed down that much.
3. **Find what makes the level special**, such as long runs, wide swings or off-beat blocks, and protect it.
4. **Take away** as little as possible elsewhere, until every moment is within the target. Every block still follows from where your hand is.
5. **Check** wrists, reading, speed, stamina and sight again.

**[Read how it works](docs/how-it-works.md).** It is written in plain words, with the numbers, the method and the code one click deeper.

## Custom songs

Download songs as you always do. Level Up finds the new ones and upgrades them while you are in the menus. An upgraded song has **[Polished]** after its name and takes about 70 MB of disk space.

In the usual tab, Easy to Expert+ are then new versions made by Level Up.

The mapper's own levels are in the last tab, the one with an arrow around a music note.

Prefer to do it yourself? Double-click **Custom levels** in `UserData\LevelUp`. There you can:

- upgrade one song, or all of them
- put an original back
- turn automatic upgrades off or on

## Make your own levels

Level Up also comes as a skill for [Claude](https://claude.com/claude-code), an AI assistant. It gives Claude everything we learned from the official levels, and the tools to measure a map against them.

| You have | What it does for you |
|---|---|
| **One finished difficulty** | Makes the others, from Easy to Expert+, in the style of the official levels |
| **A map that does not feel right** | Finds awkward swings, blocks hidden by walls, hands in each other's way and jumps in difficulty. Then fixes them |
| **A label you are not sure of** | Tells you if your Expert really plays like an Expert |
| **A player in mind** | Tunes a level to them: less for the left hand, more with both hands, slower to read |
| **Only a song** | Hears its voice, drums, bass and melody apart, writes a first difficulty that follows them, and makes the others from it. This is new and experimental: play it, then say what to change |

Your own version is always kept. See the [skill guide](docs/skill-guide.md#make-your-own-levels) for how to install it and what to ask.

## Update or remove

**Update:** close the game and copy the new version over the old one. Run **Build levels**. Then run **Custom levels** and choose **3** to renew your custom songs.

**New music pack:** close the game and run **Build levels** again.

**Remove:**
1. Close the game.
2. Run **Custom levels**, type **5** and press Enter. Type **yes** and press Enter. Each song that is back shows **RESTORED**.
3. Delete `Plugins\LevelUp.dll` and the folder `UserData\LevelUp`.

## Is this safe?

No check can prove that a mod is safe, so here is what you can look at yourself:

- **What it does:** it reads the game's levels, writes new ones and never goes online. It needs no admin rights. [Everything it reads, writes and runs](SECURITY.md).
- **Virus scan:** the notes of each [release](https://github.com/x9sim9/level-up-for-beat-saber/releases) link to the result for that very file.
- **Where it comes from:** all the code is here, and GitHub builds the same programs from it. A signed record proves that, and [you can check your copy](SECURITY.md#check-it-yourself).

## Questions

**Does it change my scores?**
Scores on the usual official difficulties are not touched. Levels in Level Up's own tabs never go to a leaderboard. An upgraded custom song counts as a new song, so its old scores do not show.

**Does it work on Quest?**
Not on the headset alone. With a Quest connected to a PC that runs the Steam version it should work, but we have not tested that. See [Compatibility](#compatibility).

**Why does it build the levels on my PC?**
The new levels are based on Beat Games' own levels, so they are not in the download. They are made from your copy of the game.

**Does it need the internet or Claude?**
No. Building levels uses neither.

**Will it slow my game down?**
It only builds in the menus, uses about a quarter of the processor, and rests while you play a song.

**Are these levels made by people?**
No. A program makes them by following patterns measured in the official levels. It cannot judge whether a level is fun, so tell us what feels wrong.

**Was AI used to make this mod?**
Yes. Claude, an AI assistant, wrote most of the code and texts of this mod and drew the banner. Its maker decided what it does and played the levels. The screenshots are from the game. The level builder is an ordinary program and uses no AI.

**Can I share the levels it makes?**
Please do not. They are based on work that belongs to Beat Games or to the mapper.

More answers: [Help](docs/help.md)

## Licence

You may use, change and share this project under the [Apache License 2.0](LICENSE). If you publish a changed version, give it [another name](TRADEMARK.md). What changed in each version is in the [changelog](CHANGELOG.md).

Beat Saber belongs to Beat Games. This project is not made or endorsed by them.
