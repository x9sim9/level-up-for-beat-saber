# Changelog
Newest first. Each entry says what changed and why. Headings below a version are steps on the way to it.

## [Unreleased]

### Added
- **The README says what Level Up was built for and tested with**, and invites changes for other platforms and headsets. Why: players with a Rift or another headset could not tell whether it is for them, and the answer about Quest said more than was tested.
- **"Is this safe?" in the README and on Nexus**, with a signed record of where the programs come from and a virus scan with each release. Why: a mod with programs in it asks for trust, and players could check very little.
- **A banner for the Nexus page.** Why: Nexus asks for one, and it shows at a glance what the mod does. It is drawn for this mod and uses nothing from the game. It is laid out around the text and buttons that Nexus prints over it.

### For developers
- Every file in the zips has the day of the version as its time. Why: the same contents now give the same times, whichever PC packed them.
- **GitHub builds each release from the public code and signs a record of it.** Why: Nexus held the file back, and players had only our word that the programs in it come from this code. The game is not on GitHub, so `.github\Build-Needs.ps1` fetches public reference files, each checked against its fingerprint.
- **A release fills the Nexus page by itself**, with the file, the changelog and the text. Why: it was pasted and uploaded by hand. The address of Nexus is on the list in `tools\Check-Safety.ps1`, and `SECURITY.md` says what connects to it.
- **How to build the download from the source, step by step.** Why: Nexus holds back files with programs in them until its staff has looked, and asks for these steps.
- **The mod's Nexus page is linked in `publish\mod.json`.** Why: the release step finds the page there.

## [2.1.1] - 2026-12-28

### Added
- **The first public version.** Why: it has been played on official and custom songs, and its downloads were tested as a new player gets them.
- **The Nexus page and the README say how AI was used.** Why: players want to know, and Nexus asks for it.

### Changed
- The texts link to the GitHub repo. Why: its address is known now.
- **The install steps are shorter, with a quick version for those who know how.** Why: some steps held three things to do at once.

### Fixed
- **A remix now always comes out the same.** Now and then, building it again gave a different level. Why: the official levels were used in the order the disk delivered them, and that order settled which of two equally good patterns won. They are sorted now, and a test reads them in an order that showed the fault.

### For developers
- **The project uses the shared tools of the skill publish-mod:** commit hooks, version numbers and releases. Why: every mod of the same maker is checked and released the same way, and gets better tools by itself. The checks that belong to this project stay, in `tools\Check-Safety.ps1` and `tests`.
- **The tests run side by side.** Why: they run at every commit now, and took five minutes one after the other.

## [2.1.0] - 2026-12-26

### Remix on every song (2026-12-26)
- **Every official and custom song gets the Remix tab, and new downloads get it too.** Why: it was built for three songs only, for the owner to judge first. The owner had asked for a tab on the songs, and needs many of them to judge it.
- **Remixes are made by default; `-Remix none` leaves them out.** Why: the tab is a main feature, so players should not have to ask for it.
- **Making a remix is several times faster, and the files are the same byte for byte.** Why: every try worked out the same official phrases again and read the list of genres from disk for each phrase it compared. Six remixes were compared.
- **When one hand has too much in a short stretch, only that stretch is thinned.** Used when the plain way leaves a fault. Why: about one remix in five was left out, mostly because the whole song had been thinned for one busy moment and became too light.
- **A remix that is only a little lighter than the original (80 to 90% of its work) is kept when no try does better.** Why: that is not a fault a player runs into, and the slider's speeds are judged the same way. On the PC it was measured on, 60 of 800 remixes were missing without this, and 19 with it.
- **No walls or bombs before the first block or after the last one of a remix.** Why: seen in the data after a first look in the game. They came along with the other song's phrase, and some stood there before the music began. A test looks for them.
- **New command `addremix`:** adds remixes to custom songs that already have the slider. Why: remaking those songs would change levels the owner already plays.
- **Remix is in the README, the guides and the Nexus page.** Why: it now reaches every player.

## [2.0.0] - 2026-12-26

### One slider instead of fifteen difficulties (2026-12-26)
- **New tab LU: every difficulty from 50% to 100% in steps of 5, with the music at full speed.** It replaces the tabs N, H and E. Why: the owner played it against them and prefers it, because it gives finer control. Each speed comes from the level itself, so its own challenges stay.
- **Favourites:** a heart saves up to five picks a song in a tab of their own, a bin removes one after asking. Why: the owner wants the perfect spot one click away. The heart has a plus sign and the tab shows the two-saber player, so neither looks like the game's own favourites.
- **Life from 100% to 500%, and No crouching.** Remembered on every song, and only in our own tabs. Why: the owner wants to play through a song first, and not every player can duck. Walls that pass over the head stay: the game puts them at 1.9 m or higher.
- **Remix, for official songs, on request only (`-Remix`):** a new level from cut patterns of other official levels, as hard as the original. Why: something new for a song the player has mastered. Not in the player texts yet: the owner has to judge it first.
- **The mod now needs BeatSaberMarkupLanguage.** Why: it draws the sliders and the question before a favourite is deleted. The installer says so when it is missing.
- **Building a song takes about 15 seconds instead of 3 minutes on the PC it was measured on.** Why: the slider needs 50 levels a song instead of 15. The placement built the same tables again for every try; ten levels compared file by file came out the same. It also stops at the first try that passes close to its target.
- **The whole panel sits a little higher, and its rows are closer together.** Why: seen in the game, the menu's floor hid Practice and Play when they were moved down. The panel has no more height to give; further options can go beside No crouching or in the game's MODS tab.
- **The row with Practice and Play takes presses of its own.** Why: the game only accepts a press inside the panel's own rectangle, so the lowered buttons could be seen but not pressed.
- **Building all songs writes them.** Why: without song names the reader left out what a level needs to be saved again, and every song counted as done with no files. A test now builds one song that way.
- **A remix that still has a fault is left out**, after up to nine tries. Why: Remix must never ask for something the official levels would not.
- **Seen in the real game** (1.47.0, virtual headset): the speed and life sliders, No crouching, saving, playing and deleting favourites, a remix, and a custom song. Failing on purpose took 11.1 seconds of the song at 100% life and 20.4 at 500%, as calculated from the blocks. The README pictures come from that session. Why: only the game itself shows whether a control can be seen and used.
- **What is usual in official levels is now a file, `ref/lessons.json`.** Why: every custom song would otherwise read all official levels first.

### A level from only a song (2026-12-26)
- **New method `ref/from-a-song.md` with tools in `tools/listen`:** split a song into instruments, see its parts, write a first difficulty in phrases, and let the level tool make the rest. Why: the owner played a Hard made this way and found it good enough for the skill. Before, the skill could only say that it does not turn a song into a level.
- **It knows what official levels follow, and how they go from build-up to drop**, measured on all 125 official songs and split by genre. Why: the first try fitted the music, but the owner missed the flow into the drop.
- **New commands `draft` and `notes`.** Why: `draft` places written blocks the official way without changing the phrases. `notes` writes blocks in real seconds, so they can be compared with the music.
- **The listening packages are not included, and Claude asks before it installs them.** Why: they are about 3 GB, and the licence of one trained model is not clear.
- **The safety check also reads Python files.** Why: the listening tools are the first Python in this project.

## [1.6.0] - 2026-12-25

### Say first why a player wants it (2026-12-25)
- **README, mod page and release notes open with what the player gets**: every custom song at your level, 15 new difficulties on every official song. Why: the owner found the two best features too far down, and wants the text to speak to a player.
- **New page `docs/how-it-works.md`, linked from every statement at the top of the README:** what was learned from the official levels, the five things that make a level hard, and how each difficulty is made. Plain words first, numbers and code behind a click. Why: players should understand what they play and why. The figures are the typical values of the 1,875 steps built on 125 official songs.
- **It says openly that the first steps in tab H are often easier than Hard.** Why: Hard+ has more swings than the official Hard on only about a third of the songs. The help page said "some songs".
- **All pictures are together near the top of the README.** Why: the owner wants to see at a glance how it looks.
- **The README and skill guide show what the skill offers people who make levels.** Why: the owner sees that what it knows is useful for finishing, fixing and tuning a map. Building from only a song is called experimental, because there is no tool for it and nobody has tried it.
- **The comparison with official levels was measured again: 91 to 98% in range, not 97 to 98%.** Why: the old figures were from before the wrist, lane and hand rules, and would have been published.
- **The commands `mind` and `lanes` work again.** Why: they still looked for the steps outside the tabs, and stopped with an error.
- **The tests no longer fail while Beat Saber is open.** Why: the tool rightly refuses to install while the game runs, but it also refused in the tests' own folder, which has no game in it.

### Level Up for Beat Saber (2026-12-24)
- **The project and the mod are now called Level Up for Beat Saber.** Why: the owner's choice of name. No mod on Nexus Mods or BeatMods and no project found on GitHub uses it. The mod's files are now `LevelUp.dll` and `UserData\LevelUp`; the skill keeps its name.
- **Custom levels get the tabs N, H and E too.** Why: the owner tested them on three official songs and wants them everywhere.
- **The mapper's own levels are in the last tab, with an icon of their own**: an arrow around a music note. Why: the owner wants to see at a glance where the originals are.
- **New custom levels are upgraded by themselves.** Why: no Claude is needed for it, so no player should have to do it by hand. The mod starts the builder only while the game is open, so nothing is added to Windows start-up. It works in the menus and rests during a song.
- **`Custom levels` is a menu to do the same by hand**, put originals back, or switch it off. Why: some players want to decide for each level. An original that was put back is not upgraded again.
- **While the game runs, an original stays until the next start.** Why: the game has it in its song list, and removing it could break the song that is about to be played.
- **All 8 tabs that were left out now pass.** Why: seven had only small misses, like two bars out of 60 that start off the beat, which now count as a note. For too few cuts with both hands there is a new attempt that makes room for them. Steps the owner tested stay the same.
- **Missing programs are explained step by step** in the window, with the button names of the download page. Why: players who never installed a mod must be able to solve it alone.
- **No trace of the PC that built it.** Why: the owner asked for it. The program held a folder name, and commits held the time zone. Both are gone, and the release and publish checks now look for them. Old versions in the history were cleaned the same way, before anything was published.
- **Seen in the real game** (1.47.0, virtual headset): the N, H and E tabs with their names and icons, the originals tab, and a new custom level that was upgraded by itself in about a minute. The README pictures come from that session. Why: only the game itself shows whether a control can be seen and used.
- **Tests run from the skill download too:** the two that need the repository are skipped there. Why: a download has no history to check.
- **Made difficulties of custom levels no longer put one hand in the way of the other.** Why: the check found it in five of the owner's levels, and only the steps had a repair. The fewest swings that solve it are left out.
- **A slightly light difficulty is a note, not a failure**, when it is clearly busier or harder than the one below it. Why: a song with few sounds gives a light Hard, and the whole song was refused for it.
- **A step may be up to 15% more tiring than most official levels at its speed**, with a note, when it still tires clearly less than the song's own Expert. Why: on a very long song two steps missed the limit by a little, and the song lost two whole tabs.
- **Making room for both hands no longer costs the first beat of a bar.** Why: four or five bars of a song lost it, so three steps were refused.
- **`Build levels` respects the switch for automatic upgrades, and says when the game version is another one.** Why: an audit read as a novice found that it changed custom songs of players who had said no.
- **README, help page, skill guide, mod page and release notes rewritten.** Why: the old README mixed players, Claude users and developers. Each now has a page, in short steps, after looking at how well-liked projects do it.

## [1.5.0] - 2026-12-24

### Five steps in the E tab (2026-12-24)
- **Expert----- and Expert---- added**, at the speeds of Hard++ and Hard+++. Why: on fast songs the owner needs easier steps with both hands. The other three are unchanged, byte for byte. The baselines for every speed were there already (1,092 values checked, none missing).

### One repo, one release, no levels in it (2026-12-24)
- **The ready-made official levels are gone, from the history too.** Why: they are reworked from Beat Games' maps, which only Beat Games can allow others to hand out. The owner chose to let each player build them from their own game.
- **`Build-Levels.ps1` does that in one step**, without Claude and with the same result on the same game files. Why: nobody should spend tokens on levels that already work. It turns on the memory mode that lets it use the whole processor; without that it ran on about 4 of 32 threads.
- **`New-Release.ps1` makes one release with the mod and the skill**, replacing `New-ModPackage.ps1`. Why: the owner wants GitHub and Nexus Mods to share one repo and one version.
- **A tab with a step that fails its check is left out, and the rest goes on.** Why: other players have music packs that were never tested here.
- **The safety check also works in an unpacked download.** Why: people who download the skill have no git folder, and they are the ones who need it.

### Room to play, three tabs, and a safety page (2026-12-24)
- **No block in, against or hidden by a wall.** Why: the owner could not see or reach some. A wall in the way gets shorter or goes.
- **A cut no longer starts where the other hand rests.** Why: down, then up right behind it, cannot be played. On the three test songs 41 per 1000 blocks became 1.5 to 3. General levels use a lighter rule beside the lane, because the full one made them bland; their style match went from 95-96% to 93-94%.
- **Tabs N, H and E with 13 steps on official levels.** Why: the owner wants steps from Normal upwards, and harder ones with more for both hands. The old Expert-- and Expert- are now Hard++++ and Hard+++++. On three songs first, for a play test.
- **New baselines: Hard at 70 to 90% and Expert at 95%, by tempo and genre; how official levels use both hands at once.** Why: each step needs a measured target.
- **Apache 2.0 licence, with a separate name policy.** Why: anyone may change and fork it, but not under the original name. MIT and GPL say nothing about names.
- **`SECURITY.md`, `Check-Safety.ps1` and a GitHub check.** Why: skills can carry hidden instructions, and users need a way to check this one. The check covers the test files too.

### Ready to publish (2026-12-24)
- **The tools find Beat Saber by themselves.** Why: they only worked in the folder of the PC they were made on.
- **`New-ModPackage.ps1` builds, tests and packs the mod**, with a page text and a readme. Why: Nexus Mods needs one zip, and it must never be packed untested.
- **`Publish.ps1` checks the repo and pushes every commit, once switched on.** Why: the owner wants changes published automatically, but nothing before approval. It is off by default and refuses a repo without a licence, with personal details, or with failing tests.
- **Credits for the two included libraries.** Why: their licence asks for it.

### Every level, all ten difficulties (2026-12-24)
- **Custom levels are graded by what they ask, not by their label.** Why: labels are unreliable. A grader learned from every official difficulty, with tempo and genre, picks the right starting point. Tested on songs it had not seen: 75% exactly right, never more than one off.
- **Custom levels get the five steps in their own tab**, replacing the single Hard+. Why: one halfway step was the wrong measure and could not fit every level.
- **Every official song has the five steps** (125 songs), not only the favourites. Why: the owner played them, found them right and asked for the rollout.
- **13 songs keep their own Legacy tab and get the steps in an extra tab.** Why: the mod had put our maps into that tab on Papercut, One Step Closer and Somewhere I Belong, hiding Beat Games' maps and using their block speeds.
- **Jumps of over 30% more blocks between steps are smoothed.** Why: on some songs a whole rhythm arrived in one step.
- **Hard stays on the light side of official.** Why: tuning it by difficulty alone piled up simple blocks, and Hard ended up with more of them than Hard+.
- **No hand has to turn round in under 0.11 s, checked block by block.** Why: Megalovania's Expert+ had three such spots, copied from the mapper's flicks, and the report only looked at a typical gap.
- **A step may be up to 15% lighter than its goal when that keeps it playable or closes a jump.** Why: A Cookie From Space broke the stamina limit at full work, and went from 1435 to 2226 blocks in one step; the even versions had been made but passed over.
- **Attempts for a step run side by side and are never repeated.** Why: that song took 17 minutes, now under 5.
- **One-saber levels get two-handed difficulties too.** Why: the owner wants all ten on every custom level.
- **The two songs that ship in the custom folder only get the steps.** Why: they are official work already.
- **Levels are built several at a time.** Why: one by one took far too long for a whole library.
- **README, this changelog, and commits that say why.** Why: the owner plans to publish the skill, and others need to follow the decisions.

### Steps start at 70% for slower songs, H tab icon (2026-12-24)
- Songs under 130 BPM use 70 to 90%, faster ones stay at 60 to 80%. Why: the owner found slower songs too easy at the lower speeds.
- A hand's shortest gap adapts to the song. Why: a fixed one removed whole rhythms and gave jumps of 50% between steps.
- The tab shows a two-saber player with an H. Why: the old icon did not say what the tab was.

### Readable lanes (2026-12-24)
- The other colour no longer sits close behind in a lane, and arrows in tight stacks can be guessed. Why: the owner could not perform those parts, and official levels almost never do it.
- Patterns shared by several official levels are preferred slightly. Why: they are proven; a stronger preference made levels bland.

### Steps follow the average Expert at 60 to 80% speed (2026-12-24)
- Baselines by BPM range; bars start in sync and later blocks may shift. Why: the owner plays Expert at those speeds and wants the same demand at full music speed.

### Reading, hands and demand (2026-12-23)
- Steps follow what the player must read and do, per hand and moment. Why: Hard+ was harder than Expert at 80%.
- Every block follows from where the last cut left the hand. Why: some combinations could not be played.
- Five steps instead of one. Why: one cannot fit every level.
- A mod adds the tab to official levels while the game runs. Why: official files are never edited.

### First versions (2026-12-23)
- One song per level with tabs, original packed inside; deeper block colours; near stages replaced; original difficulties remade. Why: the owner wanted no duplicates, found the colours bland, and saw the life bar too close.
- Learns the official style and polishes community levels. Why: many lack difficulties, lights and polish.
