using AssetsTools.NET; using AssetsTools.NET.Extra; using System.Numerics;
namespace LevelKit;
// Where each stage puts the life bar and the scenery, read from the game's own scene files.
public static class Stage {
  public const string Safe = "BigMirrorEnvironment"; public const double Near = 6; // most official stages put the life bar at 7.8 m, a few at 6.5
  // Life bar distance per stage, e.g. kaleidoscope 3.7.
  public static SortedDictionary<string, double> LifeBars(string game) { var r = new SortedDictionary<string, double>(); foreach (var (n, z) in Directory.GetFiles(Path.Combine(game, "Beat Saber_Data/StreamingAssets/aa/StandaloneWindows64"), "*environment_scenes_all_*").AsParallel().WithDegreeOfParallelism(8).Select(p => { var e = Load(p).Where(o => o.Name == "EnergyPanel").ToList(); return (Path.GetFileName(p).Split("environment_")[0], e.Count > 0 ? Math.Round(e.Min(o => o.Pos.Z), 1) : -1.0); })) if (z > 0) r[n] = z; if (r.TryGetValue("thefirst", out var d)) r["default"] = d; return r; }
  public static double Of(IDictionary<string, double> bars, string env) => bars.TryGetValue(env.ToLowerInvariant().Replace("environment", ""), out var z) ? z : 7.8;
  public record Obj(string Name, string Path, Vector3 Pos, Vector3 Scale, bool Active);
  public static List<Obj> Load(string p) {
    var r = new List<Obj>(); var m = new AssetsManager(); try { var b = m.LoadBundleFile(p, true); int n = b.file.BlockAndDirInfo.DirectoryInfos.Count; for (int k = 0; k < n; k++) { AssetsFileInstance a; try { a = m.LoadAssetsFileFromBundle(b, k, false); } catch { continue; } if (a == null) continue;
      var go = new Dictionary<long, (string n, bool on)>(); var tr = new Dictionary<long, (long g, long f, Vector3 p, Quaternion q, Vector3 s)>();
      foreach (var i in a.file.AssetInfos) { if (i.TypeId == 1) { var f = m.GetBaseField(a, i); go[i.PathId] = (f["m_Name"].AsString, f["m_IsActive"].AsBool); } else if (i.TypeId is 4 or 224) { var f = m.GetBaseField(a, i); Vector3 V(string x) => new(f[x]["x"].AsFloat, f[x]["y"].AsFloat, f[x]["z"].AsFloat); var q = f["m_LocalRotation"]; var pos = V("m_LocalPosition"); if (i.TypeId == 224) { pos.X = f["m_AnchoredPosition"]["x"].AsFloat; pos.Y = f["m_AnchoredPosition"]["y"].AsFloat; } tr[i.PathId] = (f["m_GameObject"]["m_PathID"].AsLong, f["m_Father"]["m_PathID"].AsLong, pos, new(q["x"].AsFloat, q["y"].AsFloat, q["z"].AsFloat, q["w"].AsFloat), V("m_LocalScale")); } }
      foreach (var t in tr.Values) { var pos = t.p; var sc = t.s; bool on = go.TryGetValue(t.g, out var g) && g.on; string path = g.n; long f = t.f; while (tr.TryGetValue(f, out var u)) { pos = u.p + Vector3.Transform(pos * u.s, u.q); sc *= u.s; if (go.TryGetValue(u.g, out var h)) { path = h.n + "/" + path; on &= h.on; } f = u.f; } r.Add(new(g.n, path, pos, sc, on)); } } } finally { m.UnloadAll(); } return r; }
}
