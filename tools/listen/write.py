"""Turns phrases into the first difficulty of a level. Import it from a small script of your own, for one song:

    from write import b, mirror, write
    line   = b((0,"R",2,"v"), (3,"L",1,"v"), (6,"R",3,"d"), (9,"L",0,"d"))
    land   = b((0,"B",1,"v"), (6,"R",2,"v"), (12,"L",1,"v"))
    write("song.ogg", "out/My level", [(line,0), (mirror(line),1), (land,0)], bpm=124.0, start=1.944, title="My song", artist="Somebody")

A bar has 16 slots, one per quarter beat. A move is: slot, hand (L, R, or B for both), lane 0-3 from the left (B: the left hand's lane, the right hand
mirrors it), cut (v straight, d diagonal), and a row (0 when left out). Up and down follow by themselves, because a hand is where its last cut left it.
The number beside a bar is its lift: 0 low, 1 upward cuts at the sides go to the middle row, 2 upward cuts go to the top row."""
import json, os, shutil, numpy as np
DN, UP, UL, UR, DL, DR = 1, 0, 4, 5, 6, 7
def b(*moves): return tuple((*m, 0) if len(m) == 4 else m for m in moves)
def mirror(bar): return tuple((s, {"L": "R", "R": "L", "B": "B"}[w], l if w == "B" else 3 - l, c, r) for s, w, l, c, r in bar)
def together(bars, above=()):
    """Both hands reach every shared cut going the same way. Where they would not, the least important single cut before it goes.
    above: (bar, slot) of shared cuts that must come from above."""
    e = [[i, *m] for i, (bar, _) in enumerate(bars) for m in bar]; weight = lambda q: {0: 9, 8: 3, 4: 2, 12: 2}.get(q[1], 1); at = lambda q: q[0] * 16 + q[1]
    st = {"L": 0, "R": 0}; k = start = 0; gone = 0
    while k < len(e):
        i, slot, who = e[k][:3]
        if who != "B": st[who] ^= 1; k += 1; continue
        few = "L" if sum(q[2] == "L" for q in e[start:k]) < sum(q[2] == "R" for q in e[start:k]) else "R"; want = 0 if (i, slot) in above else st[few]
        for h in "LR":
            c = [q for q in e[start:k] if q[2] == h]
            if st[h] == want or not c: continue
            t = sorted({at(q) for q in e}); hole = lambda q: t[min(t.index(at(q)) + 1, len(t) - 1)] - t[max(t.index(at(q)) - 1, 0)]
            e.remove(min(c, key=lambda q: (weight(q) + max(0, hole(q) - 6), at(q)))); gone += 1; k -= 1; st[h] ^= 1
        st["L"] ^= 1; st["R"] ^= 1; k += 1; start = k
    return [(tuple(tuple(q[1:]) for q in e if q[0] == i), l) for i, (_, l) in enumerate(bars)], gone
def notes(bars, lead=4):
    down = {"L": True, "R": True}; last = {"L": -99, "R": -99}; o = []
    for i, (bar, lift) in enumerate(bars):
        for slot, who, lane, cut, row in bar:
            beat = lead + i * 4 + slot / 4
            if who == "B":
                for h in "LR":
                    if not down[h] and beat - last[h] >= 1.4: down[h] = True
                if down["L"] != down["R"]: x = "L" if beat - last["L"] > beat - last["R"] else "R"; down[x] = down["L" if x == "R" else "R"]
            for h in "LR" if who == "B" else who:
                x = 3 - lane if who == "B" and h == "R" else lane; d = down[h]; q = ((DL if d else UL) if h == "L" else (DR if d else UR)) if cut == "d" else DN if d else UP; y = row
                if lift and not d: y = (1 if x in (0, 3) else 0) if who == "B" else 2 if lift == 2 else 1 if x in (0, 3) else y
                o.append(dict(_time=beat, _lineIndex=x, _lineLayer=y, _type=0 if h == "L" else 1, _cutDirection=q)); down[h] = not d; last[h] = beat
    return sorted(o, key=lambda n: (n["_time"], n["_type"]))
def write(song, out, bars, bpm, start, title, artist, cover=None, above=(), difficulty="Hard", speed=10, fade=2.5):
    """start: where the first bar of phrases begins in the song, in seconds. The level gets one bar of music before it, and two bars after the last."""
    import soundfile as sf
    os.makedirs(out, exist_ok=True); bar = 240 / bpm; x, sr = sf.read(song, dtype="float32", always_2d=True); a = int(round((start - bar) * sr)); e = min(len(x), int((start + (len(bars) + 2) * bar) * sr))
    y = x[max(0, a):e].copy(); y = np.concatenate([np.zeros((max(0, -a), y.shape[1]), np.float32), y]); n = int(.25 * sr); y[:n] *= np.linspace(0, 1, n)[:, None]; n = int(fade * sr); y[-n:] *= np.linspace(1, 0, n)[:, None] ** 2; y *= min(1, .97 / (abs(y).max() + 1e-9))
    with sf.SoundFile(out + "/song.ogg", "w", sr, y.shape[1], format="OGG", subtype="VORBIS", compression_level=0.0) as f:      # in pieces: one big write can crash the library
        for i in range(0, len(y), 65536): f.write(y[i:i + 65536])
    os.replace(out + "/song.ogg", out + "/song.egg"); bars, gone = together(bars, above); N = notes(bars)
    if cover: shutil.copy(cover, out + "/cover" + os.path.splitext(cover)[1])
    rank = {"Easy": 1, "Normal": 3, "Hard": 5, "Expert": 7, "ExpertPlus": 9}[difficulty]; put = lambda f, o: json.dump(o, open(f"{out}/{f}", "w", encoding="utf-8")); put(difficulty + ".dat", dict(_version="2.0.0", _notes=N, _obstacles=[], _events=[]))
    put("Info.dat", dict(_version="2.0.0", _songName=title, _songSubName="", _songAuthorName=artist, _levelAuthorName="", _beatsPerMinute=bpm, _songTimeOffset=0, _shuffle=0, _shufflePeriod=.5, _previewStartTime=min(30, len(y) / sr / 2), _previewDuration=10, _songFilename="song.egg", _coverImageFilename="cover" + os.path.splitext(cover)[1] if cover else "", _environmentName="BigMirrorEnvironment",
        _difficultyBeatmapSets=[dict(_beatmapCharacteristicName="Standard", _difficultyBeatmaps=[dict(_difficulty=difficulty, _difficultyRank=rank, _beatmapFilename=difficulty + ".dat", _noteJumpMovementSpeed=speed, _noteJumpStartBeatOffset=0)])]))
    for h in (0, 1):
        t = np.array([n["_time"] for n in N if n["_type"] == h]); g = np.diff(t) * 60 / bpm; print("left" if h == 0 else "right", len(t), "blocks, shortest time between two", round(float(g.min()), 2) if len(g) else "-", "s")
    print(f"{len(N)} blocks in {len(bars)} bars, {gone} left out so both hands meet"); return N
