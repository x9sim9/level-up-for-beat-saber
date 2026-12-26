# From a song to a level
How to write a first difficulty from only a song file. Read it before you start one. State: tried on one song (48 seconds, electronic, 124 BPM). The owner played that Hard and called it pretty good, with too little polish in the change from build-up to drop. The section "Flow" comes from that remark.

A finished song is all sounds in one wave. From that you can hear that something hits, not what. So split it first.

## Once: set up the listening tools
Python 3.11 with `demucs` 4.1, `beat-this` 1.1, `torch`, `torchaudio`, `soundfile`, `soxr`, `psutil` and `numpy`. About 3 GB with the two models, which these packages download at first use. Ask the person before you install. Put it in a folder of its own, outside the skill. The Demucs program is MIT, but the licence of its trained model is not clear: never copy the model into this repo.

## 1. Listen
1. `python tools\listen\listen.py <song> <name>` splits the song into voice, drums, bass and the rest, finds the beats, and finds what starts when. A song takes a few minutes on the processor.
2. `python tools\listen\look.py <name>` shows the tempo, bar 0, and per four bars how loud and busy each instrument is. Verses, build-ups and drops show in it. More than one tempo line means the song changes tempo: write each stretch with its own tempo, and say that this has not been tried.
3. `look.py <name> <first> <last>` shows every quarter beat of those bars, per instrument. Write from this.
4. Check the tempo and bar 0 against what you know of the song. Is there a free MIDI file? Use it to check which notes belong to the melody, but trust the audio for the time. Do not buy one.

## 2. Decide what each part follows
Measured on 125 official songs, about 1,330 parts of a song per difficulty:
- One song follows about three things in turn. It changes from one part to the next in about half the cases (Hard 57%, Expert 50%).
- Best fit: drums (Hard 36%, Expert 44%), voice (31%, 26%), melody (23%, 22%), bass (10%, 9%). In half the parts it is two or more at once.
- It is the loudest instrument in only a third of the parts. So choose what a listener would tap or sing.
- Without drums, it is voice or melody in about 7 of 10 parts.
- A louder part gets more blocks, but only somewhat (correlation 0.3 to 0.4).
- Beat position comes first: it alone picks the mapper's moments well (0.80 to 0.89, where 0.5 is a guess and 1 is perfect). A hit there adds to it, and which instrument it is adds a little.
- At the same beat position, a snare or hi-hat makes a block likeliest. In rock and pop the voice counts for more than in electronic music (+22 and +26 against +14 points on Expert).

## 3. Flow: from build-up to drop
About 250 drops per difficulty, against ordinary bars of the same songs. Rock is 47 of them and pop 26, so trust those less.

| What official levels do | At a drop | Ordinary bar |
|---|---|---|
| A full beat without blocks just before it, Hard | 64% | 49% |
| The same, Expert | 47% | 31% |
| Both hands on the first beat | 44% | 23% |
| Half a beat or more of room after it, Hard | 86% | 76% |
| Blocks a beat in the last bar before it, Hard | 1.05 | 1.30 |
| Blocks a beat in the last bar before it, Expert | 1.52 | 1.83 |
| The rhythm of its first two bars comes back in the next two | 69-73% | 55-58% |
| A bar of the build-up is like the one before | 49-52% | 56-58% |

So:
1. **Build-up:** let every bar be a little different: fuller, higher or wider than the one before.
2. **Last bar:** fewer blocks, then a full beat of nothing.
3. **Drop:** both hands on its first beat, then room.
4. **After it:** a phrase of two bars that comes back. Then the same phrase for the other hand, or a new one.

By genre:
- **Electronic:** on Expert the bar before the last is the busiest one (1.98 blocks a beat against 1.78). The breath is strongest here.
- **Rock:** two thin bars instead of one, and on Expert no extra breath (34% against 36%). A block on the first beat in every case, more often with both hands (51-57%).
- **Pop:** like electronic, but calmer in the whole build-up.

Not special at a drop: whether the last cut goes up or the first goes down, how far a hand moves, and mirrored bars. Do not make rules of these.

## 4. Write it
Write phrases, not blocks: a sung line, its answer, a build-up, a drop. `tools\listen\write.py` turns phrases into a level, and its head explains how. It keeps up and down in turn for each hand, and makes both hands meet at shared cuts.
- Make 30 to 60 seconds of Hard first, and let the person play it.
- Hard asks about 3 swings a second, and 0.36 s or more between two swings of one hand keeps it comfortable.
- Phrases answer each other: the same rhythm for the other hand, or the same start with another end.
- The voice alone: only its strong syllables, and room at the end of a line.

## 5. Place, check, finish
1. `levelkit draft <folder with the level's folder> -out <folder> -style ref\official-style.json -keep 7` picks lanes, rows and cuts the official way and stays near yours. `-keep 1` gives it a free hand: it moved so much in the first try that the phrases no longer answered each other.
2. `levelkit rooms -dir <folder>` and `levelkit check <level folder> -style ref\official-style.json`. No awkward cuts, nothing hidden, nothing in a wall.
3. `tools\Optimise-Level.ps1` makes the other difficulties and the lights. It also remakes the Hard: the written one is in the last tab.
4. Compare with the table above, and say what you could not check. Only the person can say if it is fun.
