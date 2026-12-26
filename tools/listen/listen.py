"""Listen to a song: split it into instruments, map its beats, and find what is played when.
Usage: listen.py <song file> <output name>. Writes <output name>.json and one sound file per part. Uses half the processor, below normal priority, not the graphics card.
"""
import os, sys, time, json
os.environ.setdefault("OMP_NUM_THREADS", str(max(1, (os.cpu_count() or 4) // 2 - 2)))
import psutil
p = psutil.Process(); n = os.cpu_count() or 4; low = getattr(psutil, "BELOW_NORMAL_PRIORITY_CLASS", 10); p.nice(low)
if hasattr(p, "cpu_affinity"): p.cpu_affinity(list(range(n // 2, n)))
import numpy as np, torch, soundfile as sf, soxr
torch.set_num_threads(int(os.environ["OMP_NUM_THREADS"]))
FPS, SR = 100, 44100
_m = {}
def separate(x):
    from demucs.pretrained import get_model; from demucs.apply import apply_model
    if "d" not in _m: _m["d"] = get_model("htdemucs").cpu().eval()
    m = _m["d"]; t = torch.from_numpy(x.T.astype(np.float32)); r = t.mean(0); mu, sd = r.mean(), r.std() + 1e-8
    with torch.no_grad(): y = apply_model(m, ((t - mu) / sd)[None], device="cpu", shifts=0, split=True, overlap=.1)[0] * sd + mu
    return {n: y[i].numpy().T for i, n in enumerate(m.sources)}
def beats(x):
    from beat_this.inference import Audio2Beats
    if "b" not in _m: _m["b"] = Audio2Beats(checkpoint_path="final0", device="cpu", dbn=False)
    b, d = _m["b"](x.mean(1), SR); return np.asarray(b), np.asarray(d)
def spec(x):
    x = x.mean(1); N, hop = 2048, SR // FPS; x = np.pad(x, (N // 2, N)); n = (len(x) - N) // hop
    w = np.hanning(N).astype(np.float32); out = np.empty((n, N // 2 + 1), np.float32)
    for a in range(0, n, 2000):
        i = np.arange(a, min(n, a + 2000))[:, None] * hop + np.arange(N)[None]; out[a:a + len(i)] = np.abs(np.fft.rfft(x[i] * w, axis=1))
    return out
F = np.fft.rfftfreq(2048, 1 / SR)
def onset(S, lo, hi):
    """Moments where something starts between lo and hi Hz: time, strength 0-1, loudness curve."""
    B = S[:, (F >= lo) & (F < hi)]; ref = np.percentile(B, 99) + 1e-9; L = np.log1p(30 * B / ref)
    f = np.maximum(0, L[2:] - L[:-2]).mean(1); f = np.concatenate([[0, 0], f]); f = np.convolve(f, [.25, .5, .25], "same")
    top = np.percentile(f, 99.5) + 1e-9; loud = B.mean(1); T = []
    for i in range(3, len(f) - 4):
        a, b = max(0, i - 30), min(len(f), i + 30)
        if f[i] == f[i - 3:i + 4].max() and f[i] > .12 * top and f[i] > 1.6 * np.median(f[a:b]) + .02 * top: T.append((i / FPS, float(min(1, f[i] / top))))
    return T, loud / (np.percentile(loud, 99) + 1e-9)
BANDS = {"kick": ("drums", 30, 120), "snare": ("drums", 180, 2500), "hat": ("drums", 6000, 16000), "bass": ("bass", 30, 400), "vocals": ("vocals", 150, 6000), "melody": ("other", 150, 6000)}
def listen(x, sr, wav=None):
    if x.ndim == 1: x = np.stack([x, x], 1)
    if x.shape[1] > 2: x = x[:, :2]
    if sr != SR: x = soxr.resample(x, sr, SR)
    t0 = time.time(); st = separate(x); t1 = time.time(); b, d = beats(x); t2 = time.time()
    S = {n: spec(y) for n, y in st.items()}; r = {"seconds": len(x) / SR, "beats": b.tolist(), "downbeats": d.tolist(), "hits": {}, "level": {}}
    amp = {n: float(np.sqrt((y ** 2).mean())) for n, y in st.items()}; r["amp"] = amp
    for k, (s, lo, hi) in BANDS.items(): r["hits"][k], l = onset(S[s], lo, hi); r["level"][k] = [round(float(v), 3) for v in l[::10]]
    if wav:
        for n, y in st.items(): sf.write(f"{wav}-{n}.flac", y, SR)
    print(f"  {len(x)/SR:.0f} s of music: split {t1-t0:.0f} s, beats {t2-t1:.0f} s, hits {time.time()-t2:.0f} s", flush=True); return r
if __name__ == "__main__":
    x, sr = sf.read(sys.argv[1], dtype="float32"); r = listen(x, sr, sys.argv[2]); json.dump(r, open(sys.argv[2] + ".json", "w"))
    b = np.array(r["beats"]); g = np.diff(b); print("beats", len(b), "bars", len(r["downbeats"]), "tempo median", round(60 / np.median(g), 2), "range p2-p98", np.round(60 / np.percentile(g, [98, 2]), 1)); print({k: len(v) for k, v in r["hits"].items()}, r["amp"])
