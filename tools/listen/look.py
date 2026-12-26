"""See a song as the level maker needs it: tempo, sections, and what each instrument plays in every bar.
Usage: look.py <output name of listen.py> [first bar] [last bar]"""
import json, sys, numpy as np
from grid import grid
SRC = ["kick", "snare", "hat", "bass", "vocals", "melody"]
def slots(r):
    segs, bar, _ = grid(r); T = []; P = []
    for s in segs:
        n = np.arange(s["first"] * 4, (s["last"] + 1) * 4); T.append(s["start"] + (n / 4 - s["first"]) * 60 / s["bpm"]); P.append((n - bar * 4) % 16)
    return np.concatenate(T), np.concatenate(P), segs
def strength(hits, T, w=.035):
    if not len(hits): return np.zeros(len(T))
    t = np.array([h[0] for h in hits]); v = np.array([h[1] for h in hits]); o = np.zeros(len(T)); i = np.searchsorted(T, t)
    for d in (-1, 0):
        j = np.clip(i + d, 0, len(T) - 1); ok = abs(T[j] - t) <= w; np.maximum.at(o, j[ok], v[ok])
    return o
def feats(r):
    T, P, segs = slots(r); H = np.stack([strength(r["hits"][s], T) for s in SRC], 1); lv = np.stack([np.interp(T, np.arange(len(r["level"][s])) / 10, np.convolve(r["level"][s], np.ones(20) / 20, "same")) * (r["amp"][{"kick":"drums","snare":"drums","hat":"drums","melody":"other"}.get(s, s)]) for s in SRC], 1)
    share = lv / (lv.sum(1, keepdims=True) + 1e-9); pos = np.stack([P == 0, P % 4 == 0, P % 4 == 2, P % 2 == 1], 1).astype(float); loud = lv.sum(1) / (np.percentile(lv.sum(1), 95) + 1e-9)
    return T, P, segs, H, share, pos, loud
if __name__ == "__main__":
    r = json.load(open(sys.argv[1] + ".json")); T, P, segs, H, share, pos, loud = feats(r); s, bar, _ = grid(r)
    print("Tempo, one line per steady stretch:"); [print("  from %.3f s: %.3f BPM, typical miss %.0f ms" % (x["start"], x["bpm"], x["off_ms"])) for x in s]
    a = int(np.argmax(P == 0)); n = (len(T) - a) // 16; print("Bar 0 starts at %.3f s" % T[a]); c = lambda v: "." if v < .12 else "-" if v < .3 else "o" if v < .6 else "X"
    if len(sys.argv) < 4:
        lv = {k: np.array(v) for k, v in r["level"].items()}; print("Loudness (0-1) and hits a second, four bars at a time\n bar  time   " + "  ".join(f"{x:>10}" for x in SRC))
        for i in range(0, n - 3, 4):
            t0, t1 = T[a + i * 16], T[min(len(T) - 1, a + (i + 4) * 16)]; print("%4d %6.1f  " % (i, t0) + "  ".join("%5.2f %4.1f" % (lv[k][int(t0 * 10):max(int(t0 * 10) + 1, int(t1 * 10))].mean(), sum(t0 <= x[0] < t1 and x[1] > .25 for x in r["hits"][k]) / (t1 - t0)) for k in SRC))
    else:
        print("One mark per quarter beat: . nothing, - soft, o clear, X strong\nbar   time  " + "  ".join(f"{x:19}" for x in SRC))
        for b in range(int(sys.argv[2]), min(n, int(sys.argv[3]) + 1)):
            i = a + b * 16; print(f"{b:3} {T[i]:6.1f}  " + "  ".join(" ".join("".join(c(v) for v in H[i + k:i + k + 4, q]) for k in range(0, 16, 4)) for q in range(6)))
