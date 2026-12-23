using System.Text.Json;
namespace LevelKit;
public class Band { public double p5 { get; set; } public double p25 { get; set; } public double p50 { get; set; } public double p75 { get; set; } public double p95 { get; set; } }
public class Style {
  [System.Text.Json.Serialization.JsonIgnore] public string From = ""; public string source { get; set; } = ""; public int levels { get; set; } public int maps { get; set; } public int notes { get; set; }
  public Dictionary<string, Dictionary<string, Band>> metrics { get; set; } = new();
  // moves[difficulty][gap class][from state] = { to state : count }. Gap class 0 under 0.3 s, 1 under 0.6 s, 2 longer.
  public Dictionary<string, Dictionary<string, Dictionary<string, Dictionary<string, int>>>> moves { get; set; } = new();
  public Dictionary<string, Dictionary<string, int>> doubles { get; set; } = new(); // "right state|left state (mirrored)"
  public Dictionary<string, Dictionary<string, double>> thinning { get; set; } = new(); // "Hard<Expert" -> what the easier one keeps
  public static Style Load(string p) { Wrist.Use(Path.Combine(Path.GetDirectoryName(Path.GetFullPath(p)), "wrist.json")); var ln = Path.Combine(Path.GetDirectoryName(Path.GetFullPath(p)), "lanes.json"); if (System.IO.File.Exists(ln)) Lanes.Use(ln); var pt = Path.Combine(Path.GetDirectoryName(ln), "patterns.json"); if (System.IO.File.Exists(pt)) Patterns.Use(pt); var s = JsonSerializer.Deserialize<Style>(File.ReadAllText(p)); s.From = Path.GetFullPath(p); return s; }
  // A made-up difficulty halfway between two neighbours, kept in the lower one's place. The official levels have no such step.
  public Style Between(int lo) { string a = Geo.DiffNames[lo], b = Geo.DiffNames[lo + 1]; var s = JsonSerializer.Deserialize<Style>(JsonSerializer.Serialize(this)); s.Half = true; double M(double x, double y) => (x + y) / 2; foreach (var k in metrics[a].Keys.Where(metrics[b].ContainsKey)) { var (x, y) = (metrics[a][k], metrics[b][k]); s.metrics[a][k] = new Band { p5 = M(x.p5, y.p5), p25 = M(x.p25, y.p25), p50 = M(x.p50, y.p50), p75 = M(x.p75, y.p75), p95 = M(x.p95, y.p95) }; }
    foreach (var g in moves[b]) foreach (var f in g.Value) { if (!s.moves[a].TryGetValue(g.Key, out var gg)) s.moves[a][g.Key] = gg = new(); if (!gg.TryGetValue(f.Key, out var ff)) gg[f.Key] = ff = new(); foreach (var t in f.Value) ff[t.Key] = ff.GetValueOrDefault(t.Key) + t.Value; } foreach (var d in doubles[b]) s.doubles[a][d.Key] = s.doubles[a].GetValueOrDefault(d.Key) + d.Value; return s; }
  [System.Text.Json.Serialization.JsonIgnore] public bool Half;
}
public static class Study {
  public static int Gap(double s) => s < .3 ? 0 : s < .6 ? 1 : 2;
  public static double Frac(double b) { b -= Math.Floor(b + .01); foreach (var (f, v) in new[] { (0d, 1d), (.5, 2), (.25, 4), (.75, 4) }) if (Math.Abs(b - f) < .02) return v; return Math.Abs(b * 3 - Math.Round(b * 3)) < .05 ? 3 : 8; }
  public static Style Run(List<Map> all) {
    var s = new Style { levels = all.Select(m => m.Level).Distinct().Count(), maps = all.Count, notes = all.Sum(m => m.Notes.Count) };
    foreach (var g in all.GroupBy(m => m.Diff).OrderBy(g => g.Key)) { var name = Geo.DiffNames[g.Key]; var ms = g.Select(m => Measure.Of(m)).Where(x => x.Count > 0).ToList(); s.metrics[name] = ms.SelectMany(x => x.Keys).Distinct().ToDictionary(k => k, k => { var v = ms.Where(x => x.ContainsKey(k)).Select(x => x[k]).ToList(); return new Band { p5 = R(v, .05), p25 = R(v, .25), p50 = R(v, .5), p75 = R(v, .75), p95 = R(v, .95) }; });
      var mv = s.moves[name] = new() { ["0"] = new(), ["1"] = new(), ["2"] = new() }; var db = s.doubles[name] = new();
      foreach (var m in g) { var h = new[] { Geo.Swings(m.Notes, 0), Geo.Swings(m.Notes, 1) }; foreach (var q in h) for (int i = 1; i < q.Count; i++) { var t = mv[Gap(q[i][0].T - q[i - 1][^1].T).ToString()]; string a = Geo.State(q[i - 1][0]).ToString(), b = Geo.State(q[i][0]).ToString(); if (!t.TryGetValue(a, out var row)) row = t[a] = new(); row[b] = row.GetValueOrDefault(b) + 1; }
        int k = 0; foreach (var l in h[0]) { while (k < h[1].Count && h[1][k][0].T < l[0].T - .03) k++; if (k < h[1].Count && Math.Abs(h[1][k][0].T - l[0].T) < .03) { var key = Geo.State(h[1][k][0]) + "|" + Geo.State(l[0]); db[key] = db.GetValueOrDefault(key) + 1; } } } }
    for (int d = 0; d < 4; d++) { var a = new Dictionary<string, List<double>>(); void Add(string k, double v) { if (!a.TryGetValue(k, out var l)) a[k] = l = new(); l.Add(v); }
      foreach (var lv in all.GroupBy(m => m.Level)) { var e = lv.FirstOrDefault(m => m.Diff == d); var x = lv.FirstOrDefault(m => m.Diff == d + 1); if (e == null || x == null) continue; var et = e.Notes.Select(n => Math.Round(n.B, 2)).Distinct().ToHashSet(); var xt = x.Notes.GroupBy(n => Math.Round(n.B, 2)).ToList(); if (et.Count < 10) continue; Add("beatsAlsoInHarder", (double)et.Count(b => xt.Any(z => z.Key == b)) / et.Count); foreach (var c in new[] { 1.0, 2, 4, 3 }) { var q = xt.Where(z => Frac(z.Key) == c).ToList(); if (q.Count > 5) Add("keptAt" + (c == 1 ? "Beat" : c == 2 ? "Half" : c == 4 ? "Quarter" : "Third"), (double)q.Count(z => et.Contains(z.Key)) / q.Count); } foreach (var c in new[] { 1.0, 2, 4, 3 }) Add("shareAt" + (c == 1 ? "Beat" : c == 2 ? "Half" : c == 4 ? "Quarter" : "Third"), (double)et.Count(b => Frac(b) == c) / et.Count); Add("noteRatio", (double)e.Notes.Count / x.Notes.Count);
        int same = 0, tot = 0; foreach (var n in e.Notes) { var c = x.Notes.Where(z => Math.Abs(z.B - n.B) < .02 && z.Hand == n.Hand).ToList(); if (c.Count == 0) continue; tot++; if (c.Any(z => z.X == n.X && z.Y == n.Y && z.Dir == n.Dir)) same++; } if (tot > 0) Add("samePlacement", (double)same / tot); }
      s.thinning[Geo.DiffNames[d] + "<" + Geo.DiffNames[d + 1]] = a.ToDictionary(k => k.Key, k => Math.Round(Measure.Pct(k.Value, .5), 3)); }
    return s; }
  static double R(List<double> v, double p) => Math.Round(Measure.Pct(v, p), 3);
}
