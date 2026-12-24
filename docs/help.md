# Help

- [Get everything ready](#get-everything-ready)
- [Something is not working](#something-is-not-working)
- [Which tab is which](#which-tab-is-which)
- [Ask for help](#ask-for-help)

## Get everything ready

You do this once. It takes about 10 minutes.

### 1. Start the game once

Start Beat Saber from Steam. When you see the menu, close it.

### 2. Add BSIPA and SongCore

The easiest way is BSManager, a free program for Beat Saber mods.

1. Open the [BSManager downloads](https://github.com/Zagrios/bs-manager/releases/latest).
2. Under **Assets**, click the file that starts with **BSManager-Setup** and ends in **.exe**. Not there? Click **Show all assets**.
3. Open the file to install BSManager.
4. Open BSManager and choose your Steam version of Beat Saber on the left. It shows the version number, which should be **1.47.0**.
5. Open the **Mods** tab.
6. Tick **BSIPA** and **SongCore**, then click **Install or update**. Other mods they need are added for you.
7. Start Beat Saber once more, then close it.

Does BSManager say that no mods are available yet for your version? Then the game was updated a short time ago. Wait until the mods have caught up.

### 3. Add the .NET Runtime

1. Open [Microsoft's download page](https://dotnet.microsoft.com/download/dotnet/10.0/runtime).
2. Under **Run console apps**, click **Download x64**.
3. Open the file you downloaded and click **Install**.
4. Restart your PC.

Now go back to [Install](../README.md#install).

## Something is not working

Find what you see, then do what is next to it.

### While building

| You see | Do this |
|---|---|
| **Windows protected your PC** | Windows shows this for files from the internet. If you downloaded the mod from this repo or its Nexus page, click **More info**, then **Run anyway** |
| **Open File - Security Warning** | The same. If you downloaded the mod from one of those two pages, click **Run** |
| **MISSING: ...** | Follow the steps in the window, then double-click **Build levels** again |
| **Close Beat Saber first** | Close the game. Still there? Restart the PC |
| **Beat Saber was not found** | Your game is not in a Steam folder. See [the game is somewhere else](#the-game-is-somewhere-else) |
| **Beat Saber was started meanwhile** | Close the game and run **Build levels** again. Nothing was changed |
| **another upgrade is running** | Level Up is still finishing a song. Wait a few minutes and try again |
| **LEFT OUT ...** | Nothing to do. One tab of that song did not pass a check, so it was not added |
| **SKIPPED** or **NOT INSTALLED** | Nothing to do. That song cannot be upgraded, and stays as it was |
| **more than one level matches** | Type more of the song name |
| The window closed by itself | Double-click **Build levels** again. Finished levels are only put in place at the end, so nothing is broken |

### In the game

| You see | Do this |
|---|---|
| No new tabs on any song | Check that `LevelUp.dll` is in the `Plugins` folder of the game. Then run **Build levels** again |
| No new tabs on one official song | Did you add its music pack later? Run **Build levels** again. Still nothing? A few songs cannot get the new tabs |
| No new tabs after a game update | The mods need an update too. Check BSManager, then look for a new version of Level Up |
| A new custom song has no **[Polished]** version | Stay in the menu for a few minutes. If it still does not come, close the game, run **Custom levels** and choose **2**. Type part of the song name. The window tells you why a song is skipped |
| The same custom song twice | That is normal right after an upgrade. The old one goes when you next start the game |
| The song list jumps back while I browse | A new level has just finished upgrading, so the list was refreshed. Pick your song again |
| A tab called **Missing Characteristic** | The song was upgraded, but the mod is not running. Install the mod again, or put the original song back |

### The game is somewhere else

1. Open the folder that holds `Beat Saber.exe`. Click the address bar at the top and copy the path.
2. Open `UserData\LevelUp` in that folder. Click the address bar, type `cmd` and press Enter. A black window opens.
3. Type this, with your own path between the quotes, and press Enter:

```
"Build levels.cmd" -Game "D:\Games\Beat Saber"
```

For the menu for custom songs, type the same with `"Custom levels.cmd"` at the start. Automatic upgrades work without this.

Only the Steam version was tested.

## Which tab is which

| Tab picture | Holds |
|---|---|
| The usual tab | Easy to Expert+ |
| Two sabers and **N** | Normal+ to Normal+++++ |
| Two sabers and **H** | Hard+ to Hard+++++ |
| Two sabers and **E** | Expert----- to Expert-, with more moves for both hands at once |
| An arrow around a music note | The mapper's original levels (custom songs only) |

Some songs do not have every tab. A tab is only added when all five of its difficulties pass their checks.

### How hard is each one?

The new difficulties are compared with official levels that are slowed down. **Hard+** at full speed asks about as much of you as an average Expert level at 60% speed. On songs slower than 130 beats a minute it is 70%.

| Tab | Compared with | Slow songs (under 130 BPM) | Faster songs |
|---|---|---|---|
| **N** | Hard | 70, 75, 80, 85, 90% | the same |
| **H** | Expert | 70, 75, 80, 85, 90% | 60, 65, 70, 75, 80% |
| **E** | Expert | 75, 80, 85, 90, 95% | 65, 70, 75, 80, 85% |

Some songs have a very hard Hard. On those, the first steps in the H tab can be easier than Hard.

## Ask for help

Open an [issue](../../../issues) and tell us:

1. what you did, and what you saw
2. the name of the song
3. your Beat Saber version

If a level feels wrong, add the difficulty and the time in the song. "Hard++ on POP/STARS, at 1:20, the left hand cannot get there" is perfect.
