"""A beat grid that follows the song: beats from the tracker, pulled onto the real drum hits, then joined into stretches of steady tempo."""
import numpy as np
def refine(b, kicks):
    t = np.array([k[0] for k in kicks]); o = []
    for x in b:
        i = np.argmin(abs(t - x)) if len(t) else 0
        o.append(t[i] if len(t) and abs(t[i] - x) < .045 else np.nan)
    return np.array(o)
def grid(r, tol=.018):
    b = np.array(r["beats"]); k = refine(b, r["hits"]["kick"] + r["hits"]["snare"]); med = np.median(np.diff(b))
    n = np.concatenate([[0], np.cumsum(np.maximum(1, np.round(np.diff(b) / med)))]); y = np.where(np.isnan(k), b, k); w = np.where(np.isnan(k), .3, 1.)
    segs = []; i = 0
    def fit(a, e):
        W = w[a:e].copy()
        for _ in range(4):
            A = np.vstack([n[a:e], np.ones(e - a)]).T * W[:, None]; (p, q), *_ = np.linalg.lstsq(A, y[a:e] * W, rcond=None); res = y[a:e] - p * n[a:e] - q; W = w[a:e] / (1 + (res / .012) ** 2)
        return p, q, res
    while i < len(b):
        j = len(b)
        while True:
            p, q, res = fit(i, j)
            roll = np.convolve(res, np.ones(16) / 16, "same") if j - i > 32 else res
            if j - i <= 16 or np.max(abs(roll[4:-4])) < tol: break
            j = i + max(16, int((j - i) * .75))
        segs.append(dict(first=int(n[i]), last=int(n[j - 1]), start=float(p * n[i] + q), bpm=float(60 / p), off_ms=float(1000 * np.median(abs(res))))); i = j
    d = np.array(r["downbeats"]); ph = np.bincount([int(n[np.argmin(abs(b - x))]) % 4 for x in d], minlength=4)
    return segs, int(np.argmax(ph)), ph.tolist()
