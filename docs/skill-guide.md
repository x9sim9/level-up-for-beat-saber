# Use Level Up with Claude

The skill gives Claude what we learned from 126 official songs: how swings flow, how much a player can read at once, what makes a level tiring, and what the official levels never do. It also gives Claude the tools to measure any level against that. You ask in plain words.

**Use it to:**

- [make your own levels](#make-your-own-levels): finish the missing difficulties, or find out why a map feels wrong
- [tune a level](#say-how-it-feels) to you or to somebody else
- [change the rules](#change-the-rules) that levels are made by

**You do not need this to play.** The [mod](../README.md) works without Claude.

## Install

You need [Claude Code](https://claude.com/claude-code), the [mod](../README.md#install-step-by-step), which shows the new tabs, and the .NET **SDK** instead of the Runtime: open [Microsoft's download page](https://dotnet.microsoft.com/download/dotnet/10.0) and, under **Build apps - SDK**, click **x64** on the Windows line.

1. Press **Windows + R**, type `%USERPROFILE%\.claude` and press Enter. A folder opens.
2. Open the folder `skills`. If there is none, make it.
3. Open the `Level-Up-skill` zip and copy the folder `beat-saber-level` into `skills`.
4. Start a new Claude session and ask: `What can the beat-saber-level skill do?`

Claude should answer with a short list. If it does not know the skill, check that the file `SKILL.md` is directly inside `skills\beat-saber-level`.

**Update:** replace the folder `beat-saber-level` with the one from the new zip. **Remove:** delete it.

## What to ask

Copy one of these and change the song. You can use its name, or the number at the start of its folder.

### Custom songs

- `Upgrade my custom song Crazy Shuffle.`
- `Try to upgrade 56917, but do not install it yet. Tell me what you would change.`
- `Upgrade all my custom songs and tell me which ones failed.`
- `Put the original version of Crazy Shuffle back.`

### Make your own levels

Your map must be in the game's folder for custom levels. It needs one difficulty with at least 20 blocks.

**Finish what is missing**

- `I made only an Expert for my map Night Drive. Make the other difficulties, but do not install them yet.`
- `Compare my Hard with the official ones at this tempo. Where is it too easy, and where too hard?`

**Improve what you have**

- `Check my map Night Drive for awkward swings, and tell me the time and the hand for each one.`
- `Is my Expert really an Expert?`
- `Which blocks are hidden by a wall, or cannot be reached because the other hand is there?`

**Learn the craft**

- `What do official Expert levels do before and after a moment for both hands?`
- `How much time should I leave between two swings of one hand on a Hard at 128 BPM?`

**Start from a song (experimental)**

- `Make a Hard from this song: D:\Music\my-song.ogg. Start with 45 seconds around the first drop.`
- `Show me the parts of my song, and what you would follow in each: voice, drums or melody.`
- `The build-up feels flat. Make it grow, and leave a breath before the drop.`

Good to know:

- **From a song takes more than one try.** Claude splits the song into voice, drums, bass and the rest, writes a first difficulty that follows them, and makes the others from it. You play it and say what feels wrong. It has been tried on one song so far.
- **It needs extra tools the first time**, about 3 GB. Claude asks before it downloads them. Everything else in this guide works without them.
- **Your own blocks are kept** in the last tab. The usual tab gets new versions made by Level Up.
- **Sharing your map?** The LU tab only shows for players who have the mod. Everybody sees Easy to Expert+. Check the rules of the site you upload to about levels made with a tool.
- **Only share levels made from your own map.** Others belong to Beat Games or to their mapper.

### Understand a level

- `How hard is RAWFEAR really? The mapper calls it Expert.`
- `Why does the Expert level of LEGACY feel so awkward for my left hand?`
- `Compare Expert at 70% and 80% on POP/STARS. What gets harder?`
- `Which of my custom songs have blocks behind walls?`

### Say how it feels

Name the song, the difficulty and the time. That is enough for Claude to find the spot.

- `Dance, Dance, Expert at 70%: at about 1:10 the left hand is too fast. Take a look.`
- `Damage on Expert at 75% is a good challenge, but 80% is too big a jump.`
- `On songs over 170 BPM, Expert at 60% is still too hard for me. Make it easier.`

### Official songs

- `Build the slider levels for POP/STARS and Damage only.`
- `I bought a new music pack. Add the slider to it.`
- `Beat Saber was updated. Check that everything still works, and learn the new levels.`

### Change the rules

Ask for a test on a few songs first. Install everywhere only when you like the result.

- `I want more moves for both hands. Try it on three songs I know.`
- `Never put two colours behind each other in one lane. Show me what that does to the levels before you install it.`
- `Undo the last change to the rules and build my test songs again.`

## Good to know

- **Close Beat Saber** before Claude installs anything.
- **Your originals are safe.** Each one is packed inside the upgraded song and checked before the old folder goes.
- **A level that fails a check is not installed.** Claude tells you which check, and why.
- **Claude cannot play.** It measures speed, reach and habits. Only you can say whether a level is fun.
- **Building uses few tokens.** An ordinary program on your PC does the work. Claude starts it and reads the result.

## Without Claude

Every tool also runs by hand. Open PowerShell in the skill's folder. `56917` is the number at the start of a song's folder.

| To | Run |
|---|---|
| Try one song. The result goes to `%TEMP%\beat-saber-polish`, not into the game | `powershell -ExecutionPolicy Bypass -File tools\Optimise-Level.ps1 -Level 56917` |
| Install one song | the same, with `-Install` at the end |
| Upgrade all songs | the same, with `-All -Install` instead of `-Level 56917` |
| Put an original back | the same, with `-Undo` at the end |
| Build official songs and the mod | `powershell -ExecutionPolicy Bypass -File tools\Build-Levels.ps1 -WithMod` |

### Read the report

Each upgraded song has a file `polish-report.txt` in its folder.

| It says | It means |
|---|---|
| `Mapper's Expert: plays as Hard (2.2)` | Measured against official levels, this Expert is really a Hard. 0 is Easy, 4 is Expert+ |
| `Hard: remade from Expert: 594 blocks` | Which difficulty it was made from |
| `NOTE` | A small difference from the goal. Fine to play |
| `LEFT OUT 2 speeds` | Two speeds failed a check. The slider plays the nearest one |
| `FAIL` | A check failed. The song is not installed. After `work` in a line with a speed, it only means a little lighter or heavier than planned |

Want to change the code? See [For developers](development.md).
