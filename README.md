# Level Up for Beat Saber

**You know the song. Hard stopped making you sweat weeks ago, and Expert still knocks you out before the first chorus. Level Up fills that gap, so your next step up is finally within reach.**

No more slowing the music down in practice mode. Every new difficulty plays at full speed, with the song sounding the way it should.

- **Every custom song you download is ready to play at your level.** That great track with only an Expert+ map? It automatically gets the full range from Easy to Expert+, plus 15 new difficulties in between.
- **Every official song you own gets 15 new difficulties too.** Take 5 steps on the way from Normal to Hard, and 10 on the way from Hard to Expert.

Pick a song you gave up on, start one step above what you can finish, and work your way up.

## See it in the game

| | |
|---|---|
| ![Normal+ to Normal+++++ in the song menu](docs/images/tab-n.jpg)<br>**Tab N:** 5 steps from Normal towards Hard | ![Hard+ to Hard+++++ in the song menu](docs/images/tab-h.jpg)<br>**Tab H:** 5 steps from Hard towards Expert |
| ![Expert----- to Expert- in the song menu](docs/images/tab-e.jpg)<br>**Tab E:** 5 more towards Expert, with both hands together more often | ![A custom song with the mapper's own levels in the last tab](docs/images/tab-original.jpg)<br>**Custom songs:** all the new tabs, and the mapper's own levels in the last one |

Click a picture to see it larger.

## Which download do I need?

Both are on the [Releases page](../../releases/latest).

| I want to | Download | Do I need Claude? |
|---|---|---|
| Play the new difficulties | `Level-Up-mod` | No |
| Change how levels are made, with Claude's help | `Level-Up-skill` | Yes. See the [skill guide](docs/skill-guide.md) |

Most people only need the mod. The rest of this page is about the mod.

## Before you start

You need these four things. If 2, 3 or 4 is missing, the installer stops and tells you how to get it.

1. **Beat Saber 1.47.0 on PC, from Steam.** Start it once, then close it.
2. **BSIPA**, which lets the game use mods.
3. **SongCore**, which adds custom songs and extra tabs.
4. **.NET Runtime**, a free program from Microsoft.

New to mods? [Get everything ready](docs/help.md#get-everything-ready) shows each click.

## Install

1. Open the [Releases page](../../releases/latest). Under **Assets**, click the file that starts with **Level-Up-mod**. It goes to your Downloads folder.
2. Close Beat Saber.
3. In Steam, right-click **Beat Saber**, then choose **Manage > Browse local files**. The game's folder opens.
4. Open your Downloads folder and double-click the **Level-Up-mod** file. It is a zip: folders packed into one file.
5. Copy the two folders inside it, **Plugins** and **UserData**, into the game's folder. If Windows asks, choose to replace the files.
6. In the game's folder, open **UserData**, then **LevelUp**. Double-click **Build levels**.
7. Wait until the window says **DONE**. Official songs take about 20 minutes on a fast PC, and can take over an hour on a slower one. Custom songs come next. You can use the PC, but do not start Beat Saber yet.
8. Start Beat Saber and pick a song. You should see the new tabs next to the usual one.

Not there? Go to [Something is not working](docs/help.md#something-is-not-working).

## Find your difficulty

Each tab shows a player with two sabers and a letter. The more plus signs, the harder. For Expert it is the other way round: the more minus signs, the easier.

| You are here | Go to | From easiest to hardest |
|---|---|---|
| Normal is too easy, Hard is too much | **N** | Normal+, Normal++, Normal+++, Normal++++, Normal+++++ |
| Hard is too easy, Expert is too fast | **H** | Hard+, Hard++, Hard+++, Hard++++, Hard+++++ |
| You want to use both hands together more | **E** | Expert-----, Expert----, Expert---, Expert--, Expert- |

Not sure? Start with **Hard+++** and go up or down from there.

## How the new difficulties work

**The idea:** many players can finish Expert when the song is slowed down. So we measured what a slowed Expert asks of you, and made levels that ask the same with the music at full speed.

1. **Learn from the official levels.** We measured 126 official songs: how many swings, how much time for each hand, how much to read at once, and how tiring they are.
2. **Set a target for each step.** Hard+++, for example, asks about as much as an average Expert played at 70% speed, or 80% on slower songs.
3. **Compare like with like.** Each song is compared with official songs of a similar tempo and style.
4. **Rework the level.** The program keeps the moments that carry the music, and picks blocks that flow from one swing to the next.
5. **Check it.** No blocks hidden by walls, no awkward wrist twists, no hand in the way of the other. A level that fails is made again or left out.

| Tab | Made from | Asks as much as | On slower songs (under 130 BPM) |
|---|---|---|---|
| **N** | Hard | Hard at 70, 75, 80, 85, 90% speed | the same |
| **H** | Expert | Expert at 60, 65, 70, 75, 80% speed | 70, 75, 80, 85, 90% |
| **E** | Expert | Expert at 65, 70, 75, 80, 85% speed | 75, 80, 85, 90, 95% |

The first steps in tab H are often a little easier than the official Hard. If they are too easy for you, start higher.

**Want all of it?** [The new difficulties, explained](docs/difficulties.md) has the numbers for each one, every rule and the reason for it.

## Custom songs

Download songs as you always do. Level Up finds the new ones and upgrades them while you are in the menus. An upgraded song has **[Polished]** after its name.

In the usual tab, Easy to Expert+ are then new versions made by Level Up.

The mapper's own levels are in the last tab, the one with an arrow around a music note.

Prefer to do it yourself? Double-click **Custom levels** in `UserData\LevelUp`. There you can:

- upgrade one song, or all of them
- put an original back
- turn automatic upgrades off or on

## Update or remove

**Update:** close the game and copy the new version over the old one. Run **Build levels**. Then run **Custom levels** and choose **3** to renew your custom songs.

**New music pack:** close the game and run **Build levels** again.

**Remove:**
1. Close the game.
2. Run **Custom levels**, type **5** and press Enter. Type **yes** and press Enter. Each song that is back shows **RESTORED**.
3. Delete `Plugins\LevelUp.dll` and the folder `UserData\LevelUp`.

## Questions

**Does it change my scores?**
Scores on the usual official difficulties are not touched. The new difficulties on official songs never go to a leaderboard. An upgraded custom song counts as a new song, so its old scores do not show.

**Does it work on Quest?**
No, only on PC. A Quest headset connected to a PC is fine, as long as the game runs on the PC.

**Why does it build the levels on my PC?**
The new levels are based on Beat Games' own levels, so they are not in the download. They are made from your copy of the game.

**Does it need the internet or Claude?**
No. Building levels uses neither.

**Will it slow my game down?**
It only builds in the menus, uses about a quarter of the processor, and rests while you play a song.

**Are these levels made by people?**
No. A program makes them by following patterns measured in the official levels. It cannot judge whether a level is fun, so tell us what feels wrong.

**Is it safe?**
Read [SECURITY.md](SECURITY.md). It lists everything the mod reads, writes and runs, and how to check it.

**Can I share the levels it makes?**
Please do not. They are based on work that belongs to Beat Games or to the mapper.

More answers: [Help](docs/help.md)

## Licence

You may use, change and share this project under the [Apache License 2.0](LICENSE). If you publish a changed version, give it [another name](TRADEMARK.md). What changed in each version is in the [changelog](CHANGELOG.md).

Beat Saber belongs to Beat Games. This project is not made or endorsed by them.
