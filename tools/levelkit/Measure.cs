namespace LevelKit;
// Every number a level is judged by. The same code measures official and community levels.
public static class Measure {
  public static double Pct(IEnumerable<double> v, double p) { var a = v.OrderBy(x => x).ToArray(); if (a.Length == 0) return 0; double i = (a.Length - 1) * p; int k = (int)i; return k + 1 < a.Length ? a[k] + (a[k + 1] - a[k]) * (i - k) : a[k]; }
  public static bool OffGrid(double b) { double A(int g) => Math.Abs(b * g - Math.Round(b * g)) / g; return Math.Min(A(16), A(12)) > 0.012; }
  // A swing's direction: the first note with an arrow, or -1 when all are dots.
  public static int Dir(List<Note> s) { foreach (var n in s) if (n.Dir < 8) return n.Dir; return -1; }
  public static bool Reset(List<Note> a, List<Note> b, double maxGap = 1.0) { int x = Dir(a), y = Dir(b); return x >= 0 && y >= 0 && b[0].T - a[^1].T < maxGap && Geo.Turn(x, y) < 90; }
  public static Dictionary<string, double> Of(Map m, double song = 0) {
    var r = new Dictionary<string, double>(); var n = m.Notes; if (n.Count < 10) return r; double c = n.Count, len = Math.Max(1, n[^1].T - n[0].T), min = len / 60; if (song <= 0) song = m.SongSeconds;
    r["notes"] = c; r["nps"] = c / len; r["njs"] = m.Njs; r["distance"] = Geo.Distance(m.Bpm, m.Njs, m.Offset);
    int hi = 0, peak = 0; for (int i = 0; i < n.Count; i++) { while (n[i].T - n[hi].T > 5) hi++; peak = Math.Max(peak, i - hi + 1); } r["peakNps5s"] = peak / 5.0;
    var win = new double[(int)(len / 8) + 1]; foreach (var x in n) win[(int)((x.T - n[0].T) / 8)]++; double av = win.Average(); r["densityContrast"] = Math.Sqrt(win.Average(w => (w - av) * (w - av))) / av;
    var h = new[] { Geo.Swings(n, 0), Geo.Swings(n, 1) }; var gaps = new List<double>(); int resets = 0, sharp = 0, pairs = 0, stacks = 0, swings = 0; double travel = 0;
    foreach (var s in h) { swings += s.Count; stacks += s.Count(x => x.Count > 1); for (int i = 1; i < s.Count; i++) { double g = s[i][0].T - s[i - 1][^1].T; gaps.Add(g); travel += Math.Abs(s[i][0].X - s[i - 1][^1].X) + Math.Abs(s[i][0].Y - s[i - 1][^1].Y); int a = Dir(s[i - 1]), b = Dir(s[i]); if (a >= 0 && b >= 0 && g < 1) { pairs++; var t = Geo.Turn(a, b); if (t < 90) resets++; else if (t < 135) sharp++; } } }
    r["swingGapP2"] = Pct(gaps, .02); r["swingGapMedian"] = Pct(gaps, .5); r["resetPct"] = 100.0 * resets / Math.Max(1, pairs); r["turn90Pct"] = 100.0 * sharp / Math.Max(1, pairs); r["stackPct"] = 100.0 * stacks / Math.Max(1, swings); r["travel"] = travel / Math.Max(1, gaps.Count);
    var rt = h[1].Select(s => s[0].T).ToArray(); int dbl = h[0].Count(s => { int k = Array.BinarySearch(rt, s[0].T); if (k >= 0) return true; k = ~k; return k < rt.Length && rt[k] - s[0].T < .03 || k > 0 && s[0].T - rt[k - 1] < .03; }); r["doublePct"] = 100.0 * dbl / Math.Max(1, h[0].Count + h[1].Count - dbl);
    double P(Func<Note, bool> f) => 100.0 * n.Count(f) / c;
    r["dotPct"] = P(x => x.Dir == 8); r["diagonalPct"] = P(x => x.Dir is >= 4 and < 8); r["sidewaysPct"] = P(x => x.Dir is 2 or 3); r["rowBottomPct"] = P(x => x.Y == 0); r["rowMiddlePct"] = P(x => x.Y == 1); r["rowTopPct"] = P(x => x.Y == 2); r["outerPct"] = P(x => x.X is 0 or 3); r["crossoverPct"] = P(x => x.Hand == 1 ? x.X == 0 : x.X == 3); r["wrongSidePct"] = P(x => x.Hand == 1 ? x.X < 2 : x.X > 1); r["centrePct"] = P(x => x.Y == 1 && x.X is 1 or 2 && x.Y == 1); r["rightHandPct"] = P(x => x.Hand == 1);
    int vb = 0; for (int i = 0; i < n.Count; i++) if (n[i].Y == 1 && n[i].X is 1 or 2 && n[i].Y == 1) for (int j = i + 1; j < n.Count && n[j].T - n[i].T < .35; j++) if (n[j].T - n[i].T > .05 && n[j].Hand != n[i].Hand && n[j].X == n[i].X) { vb++; break; } r["hiddenPct"] = 100.0 * vb / c;
    r["clashes"] = n.GroupBy(x => (Math.Round(x.T, 2), x.X, x.Y)).Count(g => g.Count() > 1); r["offGridPct"] = P(x => OffGrid(x.B));
    r["firstNote"] = n[0].T; if (song > 0) r["outro"] = song - n[^1].T; r["longestRest"] = n.Zip(n.Skip(1), (a, b) => b.T - a.T).Max();
    r["bombsPerMin"] = m.Bombs.Count / min; r["wallsPerMin"] = m.Walls.Count / min; r["arcsPerMin"] = m.Arcs / min; r["chainsPerMin"] = m.Chains / min;
    var st = new HashSet<(int, int)>(); int tot = 0; foreach (var s in h) for (int i = 1; i < s.Count; i++) { st.Add((Geo.State(s[i - 1][0]), Geo.State(s[i][0]))); tot++; } r["variety"] = tot == 0 ? 0 : st.Count / Math.Sqrt(tot);
    var li = m.Lights.Where(l => l.Type is >= 0 and <= 4 or 6 or 7 or 10 or 11).ToList(); r["groupLights"] = m.GroupLights;
    if (m.GroupLights == 0) { r["lightsPerSec"] = li.Count / len; r["lightGroups"] = li.Select(l => l.Type).Distinct().Count(); r["boostsPerMin"] = m.Boosts / min; r["ringsPerMin"] = m.Lights.Count(l => l.Type is 8 or 9) / min; r["laserSpeedPerMin"] = m.Lights.Count(l => l.Type is 12 or 13) / min;
      var lt = li.Select(l => l.T).OrderBy(x => x).ToArray(); int hit = n.Count(x => { int k = Array.BinarySearch(lt, x.T - .03); if (k < 0) k = ~k; return k < lt.Length && lt[k] < x.T + .03; }); r["litNotesPct"] = 100.0 * hit / c; r["flashPct"] = li.Count == 0 ? 0 : 100.0 * li.Count(l => l.Value is 2 or 3 or 6 or 7 or 10 or 11) / li.Count; r["darkPct"] = Dark(m, n[0].T, n[^1].T); }
    return r; }
  // Share of the song with no light group on (off, or faded out for more than 1.5 s).
  static double Dark(Map m, double a, double b) { var on = new Dictionary<int, double>(); double t = a, dark = 0; bool Lit(double at) => on.Values.Any(u => u > at); var ev = m.Lights.Where(l => l.Type is >= 0 and <= 4).OrderBy(l => l.T).ToList(); int i = 0; for (; t < b; t += .25) { while (i < ev.Count && ev[i].T <= t) { on[ev[i].Type] = ev[i].Value == 0 ? 0 : ev[i].Value % 4 == 3 ? ev[i].T + 1.5 : 1e9; i++; } if (!Lit(t)) dark += .25; } return 100 * dark / (b - a); }
}
