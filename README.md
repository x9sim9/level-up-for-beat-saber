# Level Up for Beat Saber

**Hard is too easy, but Expert is too fast? Level Up adds the difficulties in between.**

You get up to 15 new difficulties for each song. They are easier because they ask less of you, not because the music is slowed down.

![The new difficulties in the song menu](docs/images/tab-h.png)

- **Official songs** get three new tabs. Nothing in the game's own files changes.
- **Custom songs** get them too, plus any missing difficulty from Easy to Expert+. New downloads are upgraded for you.
- **You keep the original levels.** On custom songs they move to a tab of their own.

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

## Choose your difficulty

Each tab shows a player with two sabers and a letter. The more plus signs, the harder. For Expert it is the other way round: the more minus signs, the easier.

| Tab | For you if | From easiest to hardest |
|---|---|---|
| **N** | Normal is too easy, Hard is too hard | Normal+ to Normal+++++ |
| **H** | Hard is too easy, Expert is too fast | Hard+ to Hard+++++ |
| **E** | You want more moves with both hands at once | Expert----- to Expert- |

Not sure? Start with **Hard+++** and go up or down from there.

![The N tab](docs/images/tab-n.png)
![The E tab](docs/images/tab-e.png)

## Custom songs

Download songs as you always do. Level Up finds the new ones and upgrades them while you are in the menus. An upgraded song has **[Polished]** after its name.

In the usual tab, Easy to Expert+ are then new versions made by Level Up.

The mapper's own levels are in the last tab, the one with an arrow around a music note.

![A custom song with the tab for the original levels](docs/images/tab-original.png)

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
