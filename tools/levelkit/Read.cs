using System.Text.Json.Nodes; using System.Text; using System.IO.Compression; using AssetsTools.NET; using AssetsTools.NET.Extra;
namespace LevelKit;
public static class Read {
  public static void Fill(Map m, JsonObject o, JsonObject light, Tempo t) {
    string v = J.S(o, "version"); if (v == "") v = J.S(o, "_version"); m.Format = v; m.Raw = o;
    if (v.StartsWith("4")) {
      var nd = J.A(o, "colorNotesData"); foreach (var x in J.A(o, "colorNotes")) { var d = At(nd, J.I(x, "i")); m.Notes.Add(new() { B = J.D(x, "b"), X = J.I(d, "x"), Y = J.I(d, "y"), Hand = J.I(d, "c"), Dir = J.I(d, "d"), Angle = J.I(d, "a") }); }
      var bd = J.A(o, "bombNotesData"); foreach (var x in J.A(o, "bombNotes")) { var d = At(bd, J.I(x, "i")); m.Bombs.Add(new() { B = J.D(x, "b"), X = J.I(d, "x"), Y = J.I(d, "y"), Dir = 8 }); }
      var od = J.A(o, "obstaclesData"); foreach (var x in J.A(o, "obstacles")) { var d = At(od, J.I(x, "i")); m.Walls.Add(new() { B = J.D(x, "b"), Len = J.D(d, "d"), X = J.I(d, "x"), Y = J.I(d, "y"), W = J.I(d, "w"), H = J.I(d, "h") }); }
      m.Arcs = J.A(o, "arcs").Count; m.Chains = J.A(o, "chains").Count;
      if (light != null) { var ld = J.A(light, "basicEventsData"); foreach (var x in J.A(light, "basicEvents")) { var d = At(ld, J.I(x, "i")); m.Lights.Add(new() { B = J.D(x, "b"), Type = J.I(d, "t"), Value = J.I(d, "i"), F = J.D(d, "f") }); } m.GroupLights = J.A(light, "eventBoxGroups").Count; m.Boosts = J.A(light, "colorBoostEvents").Count; }
    } else if (v.StartsWith("3")) {
      foreach (var x in J.A(o, "colorNotes")) m.Notes.Add(new() { B = J.D(x, "b"), X = J.I(x, "x"), Y = J.I(x, "y"), Hand = J.I(x, "c"), Dir = J.I(x, "d"), Angle = J.I(x, "a") });
      foreach (var x in J.A(o, "bombNotes")) m.Bombs.Add(new() { B = J.D(x, "b"), X = J.I(x, "x"), Y = J.I(x, "y"), Dir = 8 });
      foreach (var x in J.A(o, "obstacles")) m.Walls.Add(new() { B = J.D(x, "b"), Len = J.D(x, "d"), X = J.I(x, "x"), Y = J.I(x, "y"), W = J.I(x, "w"), H = J.I(x, "h") });
      foreach (var x in J.A(o, "basicBeatmapEvents")) m.Lights.Add(new() { B = J.D(x, "b"), Type = J.I(x, "et"), Value = J.I(x, "i"), F = J.D(x, "f") });
      m.Arcs = J.A(o, "sliders").Count; m.Chains = J.A(o, "burstSliders").Count; m.Boosts = J.A(o, "colorBoostBeatmapEvents").Count;
      m.GroupLights = J.A(o, "lightColorEventBoxGroups").Count + J.A(o, "lightRotationEventBoxGroups").Count + J.A(o, "lightTranslationEventBoxGroups").Count;
    } else {
      foreach (var x in J.A(o, "_notes")) { int ty = J.I(x, "_type"); var n = new Note { B = J.D(x, "_time"), X = J.I(x, "_lineIndex"), Y = J.I(x, "_lineLayer"), Hand = ty, Dir = J.I(x, "_cutDirection") }; if (ty == 3) { n.Dir = 8; n.Hand = 0; m.Bombs.Add(n); } else if (ty < 2) m.Notes.Add(n); }
      foreach (var x in J.A(o, "_obstacles")) { int ty = J.I(x, "_type"); m.Walls.Add(new() { B = J.D(x, "_time"), Len = J.D(x, "_duration"), X = J.I(x, "_lineIndex"), Y = ty == 1 ? 2 : 0, W = J.I(x, "_width"), H = ty == 1 ? 3 : 5 }); }
      foreach (var x in J.A(o, "_events")) { int ty = J.I(x, "_type"); if (ty == 5) m.Boosts++; else m.Lights.Add(new() { B = J.D(x, "_time"), Type = ty, Value = J.I(x, "_value"), F = J.D(x, "_floatValue", 1) }); }
      m.Arcs = J.A(o, "_sliders").Count;
    }
    foreach (var n in m.Notes.Concat(m.Bombs)) n.T = t.Sec(n.B); foreach (var w in m.Walls) w.T = t.Sec(w.B); foreach (var l in m.Lights) l.T = t.Sec(l.B);
    m.Notes.Sort((a, b) => a.T.CompareTo(b.T));
  }
  static JsonNode At(JsonArray a, int i) => i >= 0 && i < a.Count ? a[i] : null;
  public static JsonObject Json(string p) { var raw = File.ReadAllBytes(p); return (JsonObject)JsonNode.Parse(Text(raw)); }
  static string Text(byte[] raw) { if (raw.Length > 2 && raw[0] == 0x1f && raw[1] == 0x8b) { using var g = new GZipStream(new MemoryStream(raw), CompressionMode.Decompress); using var q = new StreamReader(g); return q.ReadToEnd(); } return Encoding.UTF8.GetString(raw).TrimStart('\uFEFF'); }
  public static string InfoFile(string dir) => Directory.GetFiles(dir).FirstOrDefault(f => Path.GetFileName(f).Equals("info.dat", StringComparison.OrdinalIgnoreCase));
  // 0 means the game picks the usual speed of that difficulty.
  static double Njs(double v, string d) => v > 0 ? v : d == "ExpertPlus" ? 16 : d == "Expert" ? 12 : 10;
  // A community level folder (any format version).
  public static (JsonObject info, Tempo tempo, List<Map> maps) Folder(string dir) {
    var info = Json(InfoFile(dir)); var maps = new List<Map>(); bool v4 = J.S(info, "version").StartsWith("4"); Tempo t0 = null;
    if (v4) {
      double bpm = J.D(info["audio"], "bpm"); var ad = Path.Combine(dir, J.S(info["audio"], "audioDataFilename")); t0 = File.Exists(ad) ? new Tempo(Json(ad), bpm) : new Tempo(bpm);
      foreach (var b in J.A(info, "difficultyBeatmaps")) { var m = new Map { Level = J.S(info["song"], "title"), Set = J.S(b, "characteristic"), Diff = Array.IndexOf(Geo.DiffNames, J.S(b, "difficulty")), Bpm = bpm, Njs = Njs(J.D(b, "noteJumpMovementSpeed"), J.S(b, "difficulty")), Offset = J.D(b, "noteJumpStartBeatOffset"), File = J.S(b, "beatmapDataFilename"), LightFile = J.S(b, "lightshowDataFilename") };
        var lf = Path.Combine(dir, m.LightFile); Fill(m, Json(Path.Combine(dir, m.File)), m.LightFile != "" && File.Exists(lf) ? Json(lf) : null, t0); maps.Add(m); }
    } else {
      double bpm = J.D(info, "_beatsPerMinute");
      foreach (var s in J.A(info, "_difficultyBeatmapSets")) foreach (var b in J.A(s, "_difficultyBeatmaps")) {
        var m = new Map { Level = J.S(info, "_songName"), Set = J.S(s, "_beatmapCharacteristicName"), Diff = Array.IndexOf(Geo.DiffNames, J.S(b, "_difficulty")), Bpm = bpm, Njs = Njs(J.D(b, "_noteJumpMovementSpeed"), J.S(b, "_difficulty")), Offset = J.D(b, "_noteJumpStartBeatOffset"), File = J.S(b, "_beatmapFilename") };
        m.HasMods = J.A((b as JsonObject)?["_customData"], "_requirements").Count > 0; var o = Json(Path.Combine(dir, m.File)); var ch = new List<(double, double)>();
        foreach (var x in J.A(o, "bpmEvents")) ch.Add((J.D(x, "b"), J.D(x, "m"))); foreach (var x in J.A(o, "_events")) if (J.I(x, "_type") == 100) ch.Add((J.D(x, "_time"), J.D(x, "_floatValue")));
        var t = new Tempo(bpm, ch); t0 ??= t; Fill(m, o, null, t); maps.Add(m); }
    }
    return (info, t0, maps);
  }
  // Official levels, straight from the installed game. Only statistics are ever saved, never the levels.
  public static List<Map> Official(string game, HashSet<string> only = null) {
    var ids = new Dictionary<string, string>(); var meta = new Dictionary<string, List<(int d, double bpm, double njs, double off, double len, int notes)>>();
    foreach (var p in Directory.GetFiles(Path.Combine(game, "Beat Saber_Data/StreamingAssets/aa/StandaloneWindows64"), "*_pack_assets_all_*.bundle")) Bundle(p, (m, a, i) => {
      if (i.TypeId != 114) return; var f = m.GetBaseField(a, i); var s = f["_previewDifficultyBeatmapSets"]; if (s.IsDummy) return; var l = new List<(int, double, double, double, double, int)>();
      foreach (var x in s["Array"].Children) foreach (var d in x["_previewDifficultyBeatmaps"]["Array"].Children) l.Add((d["_difficulty"].AsInt, f["_beatsPerMinute"].AsFloat, d["_noteJumpMovementSpeed"].AsFloat, d["_noteJumpStartBeatOffset"].AsFloat, f["_songDuration"].AsFloat, d["_notesCount"].AsInt));
      lock (meta) { meta[f["_levelID"].AsString.ToLowerInvariant()] = l; ids[f["_levelID"].AsString.ToLowerInvariant()] = f["_levelID"].AsString; } });
    var files = Directory.GetFiles(Path.Combine(game, "Beat Saber_Data/StreamingAssets/BeatmapLevelsData")).Concat(Directory.Exists(Path.Combine(game, "DLC/Levels")) ? Directory.GetFiles(Path.Combine(game, "DLC/Levels"), "*", SearchOption.AllDirectories) : Array.Empty<string>()).Where(f => Path.GetExtension(f) == "" && (only == null || only.Contains(Path.GetFileName(f).ToLowerInvariant()))).ToList();
    var all = new List<Map>();
    Parallel.ForEach(files, new ParallelOptions { MaxDegreeOfParallelism = 6 }, p => { try {
      var txt = new Dictionary<long, string>(); var links = new List<(string set, int d, long map, long light)>(); long audio = 0;
      Bundle(p, (m, a, i) => { var f = m.GetBaseField(a, i); if (i.TypeId == 49) txt[i.PathId] = Text(f["m_Script"].AsByteArray); else if (i.TypeId == 114) { audio = f["_audioDataAsset"]["m_PathID"].AsLong; foreach (var s in f["_difficultyBeatmapSets"]["Array"].Children) foreach (var d in s["_difficultyBeatmaps"]["Array"].Children) links.Add((s["_beatmapCharacteristicSerializedName"].AsString, d["_difficulty"].AsInt, d["_beatmapAsset"]["m_PathID"].AsLong, d["_lightshowAsset"]["m_PathID"].AsLong)); } });
      var id = Path.GetFileName(p).ToLowerInvariant(); meta.TryGetValue(id, out var md);
      foreach (var l in links.Where(l => l.set == "Standard" && txt.ContainsKey(l.map))) { var o = (JsonObject)JsonNode.Parse(txt[l.map]); int count = J.A(o, "colorNotes").Count; var q = md?.Where(x => x.d == l.d).OrderBy(x => Math.Abs(x.notes - count)).FirstOrDefault() ?? default; double bpm = q.bpm > 0 ? q.bpm : 120;
        var m = new Map { Level = id, Diff = l.d, Bpm = bpm, Njs = q.njs > 0 ? q.njs : new[] { 10d, 10, 10, 12, 16 }[l.d], Offset = q.off, SongSeconds = q.len }; Fill(m, o, txt.TryGetValue(l.light, out var lt) ? (JsonObject)JsonNode.Parse(lt) : null, new Tempo((JsonObject)JsonNode.Parse(txt[audio]), bpm)); if (only == null) m.Raw = null; else { m.Level = ids[id]; m.Tabs = string.Join(",", links.Select(x => x.set + "/" + x.d)); m.Tempo = new Tempo((JsonObject)JsonNode.Parse(txt[audio]), bpm); } lock (all) all.Add(m); }
    } catch (Exception e) { if (!Path.GetFileName(p).StartsWith("performancetest") && !Path.GetFileName(p).StartsWith("metronome")) Console.Error.WriteLine("SKIPPED " + Path.GetFileName(p) + ": " + e.Message); } });
    // The files finish in any order. Always the same order out, because equal scores are settled by it: without this a remix could come out differently.
    List<Map> Sorted() => all.OrderBy(m => m.Level.ToLowerInvariant(), StringComparer.Ordinal).ThenBy(m => m.Diff).ToList();
    // For the tests: a number shuffles the levels before they are sorted, the same way each time. A minus sign leaves them shuffled, to show the fault.
    if (Environment.GetEnvironmentVariable("LU_SHUFFLE") is { Length: > 0 } seed) { var r = new Random(int.Parse(seed)); all = Sorted().OrderBy(_ => r.Next()).ToList(); if (seed[0] == '-') return all; }
    return Sorted();
  }
  static void Bundle(string p, Action<AssetsManager, AssetsFileInstance, AssetFileInfo> go) { var m = new AssetsManager(); try { var b = m.LoadBundleFile(p, true); var a = m.LoadAssetsFileFromBundle(b, 0, false); foreach (var i in a.file.AssetInfos) if (i.TypeId is 49 or 114) go(m, a, i); } finally { m.UnloadAll(true); } }
}
