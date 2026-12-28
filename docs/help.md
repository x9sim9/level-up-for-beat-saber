# Help

- [Get everything ready](#get-everything-ready)
- [Something is not working](#something-is-not-working)
- [Which tab is which](#which-tab-is-which)
- [Ask for help](#ask-for-help)

## Get everything ready

You do this once. It takes about 10 minutes.

### 1. Start the game once

Start Beat Saber from Steam. When you see the menu, close it.

### 2. Add the other mods

The easiest way is BSManager, a free program for Beat Saber mods.

1. Open the [BSManager downloads](https://github.com/Zagrios/bs-manager/releases/latest).
2. Under **Assets**, click the file that starts with **BSManager-Setup** and ends in **.exe**. Not there? Click **Show all assets**.
3. Open the file to install BSManager.
4. Open BSManager and choose your Steam version of Beat Saber on the left. It shows the version number, which should be **1.47.0**.
5. Open the **Mods** tab.
6. Tick **BSIPA**, **SongCore** and **BeatSaberMarkupLanguage**, then click **Install or update**. Other mods they need are added for you.
7. Start Beat Saber once more, then close it.

Does BSManager say that no mods are available yet for your version? Then the game was updated a short time ago. Wait until the mods have caught up.

### 3. Add the .NET Runtime

1. Open [Microsoft's download page](https://dotnet.microsoft.com/download/dotnet/10.0/runtime).
2. Under **Run console apps**, click **Download x64**.
3. Open the file you downloaded and click **Install**.
4. Restart your PC.

Now go back to [Install step by step](../README.md#install-step-by-step).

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
| **LEFT OUT ...** | Nothing to do. A few speeds did not pass a check. The slider plays the nearest one |
| **SKIPPED** or **NOT INSTALLED** | Nothing to do. That song cannot be upgraded, and stays as it was |
| **more than one level matches** | Type more of the song name |
| The window closed by itself | Double-click **Build levels** again. Finished levels are only put in place at the end, so nothing is broken |

### In the game

| You see | Do this |
|---|---|
| No **LU** tab on any song | Check that `LevelUp.dll` is in the `Plugins` folder of the game. Then run **Build levels** again |
| No **LU** tab on one official song | Did you add its music pack later? Run **Build levels** again. Still nothing? Ask for help below |
| No **LU** tab after a game update | The mods need an update too. Check BSManager, then look for a new version of Level Up |
| A new custom song has no **[Polished]** version | Stay in the menu for a few minutes. If it still does not come, close the game, run **Custom levels** and choose **2**. Type part of the song name. The window tells you why a song is skipped |
| The same custom song twice | That is normal right after an upgrade. The old one goes when you next start the game |
| The song list jumps back while I browse | A new level has just finished upgrading, so the list was refreshed. Pick your song again |
| The heart is grey | This song already has five favourites. Remove one first |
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
| Two sabers and **LU** | Easy to Expert+, each with a slider from 50% to 100% |
| Two sabers and a circling arrow | **Remix**: the same song with new patterns, with the same slider |
| Two sabers and a **heart** | Your favourites for this song. The tab is only there when you have saved one |
| An arrow around a music note | The mapper's original levels (custom songs only) |

How much easier is each speed? See [what each speed asks of you](how-it-works.md#what-each-speed-asks-of-you).

## Ask for help

Open an [issue](../../../issues) and tell us:

1. what you did, and what you saw
2. the name of the song
3. your Beat Saber version

If a level feels wrong, add the difficulty and the time in the song. "Expert at 70% on POP/STARS, at 1:20, the left hand cannot get there" is perfect.
