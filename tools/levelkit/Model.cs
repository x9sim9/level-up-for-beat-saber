using System.Text.Json.Nodes;
namespace LevelKit;
// One note, in beats and seconds. X 0-3 left to right, Y 0-2 bottom to top, Hand 0 left 1 right,
// Dir 0 up 1 down 2 left 3 right 4 up-left 5 up-right 6 down-left 7 down-right 8 any.
public class Note { public double B, T; public int X, Y, Hand, Dir, Angle; public Note Copy() => (Note)MemberwiseClone(); }
public class Wall { public double B, T, Len; public int X, Y, W, H; public Wall Shorter(double len) { var w = (Wall)MemberwiseClone(); w.Len = len; return w; } }
public class Light { public double B, T; public int Type, Value; public double F; }
public class Map { public Map With(List<Note> notes) { var m = (Map)MemberwiseClone(); m.Notes = notes; m.Walls = Walls.ToList(); m.Bombs = Bombs.ToList(); return m; } public string Tabs; public Tempo Tempo;
  public string Level = "", Set = "Standard"; public int Diff; public double Bpm, Njs, Offset, SongSeconds;
  public List<Note> Notes = new(), Bombs = new(); public List<Wall> Walls = new(); public List<Light> Lights = new();
  public int Arcs, Chains, GroupLights, Boosts; public string Format = ""; public bool HasMods;
  public JsonObject Raw; public string File = "", LightFile = "";
}
public class Tempo { // beats to seconds
  readonly List<(double b, double t, double spb)> seg = new();
  public Tempo(double bpm) { seg.Add((0, 0, 60 / bpm)); }
  public Tempo(double bpm, IEnumerable<(double b, double bpm)> ch) { seg.Add((0, 0, 60 / bpm)); foreach (var (b, m) in ch.OrderBy(x => x.b)) { if (m <= 0) continue; var l = seg[^1]; if (b <= l.b) seg[^1] = (l.b, l.t, 60 / m); else seg.Add((b, l.t + (b - l.b) * l.spb, 60 / m)); } }
  public Tempo(JsonObject audio, double bpm) { double f = J.D(audio, "songFrequency", 44100); foreach (var x in J.A(audio, "bpmData")) { double s0 = J.D(x, "si") / f, s1 = J.D(x, "ei") / f, b0 = J.D(x, "sb"), b1 = J.D(x, "eb"); if (b1 > b0) seg.Add((b0, s0, (s1 - s0) / (b1 - b0))); } if (seg.Count == 0) seg.Add((0, 0, 60 / bpm)); }
  public double Sec(double b) { var s = seg[0]; foreach (var x in seg) { if (x.b > b) break; s = x; } return s.t + (b - s.b) * s.spb; }
  public double Beat(double t) { var s = seg[0]; foreach (var x in seg) { if (x.t > t) break; s = x; } return s.b + (t - s.t) / s.spb; }
  public double Spb(double b) { var s = seg[0]; foreach (var x in seg) { if (x.b > b) break; s = x; } return s.spb; }
}
public static class J {
  public static double D(JsonNode n, string k, double d = 0) { var v = (n as JsonObject)?[k]; if (v == null) return d; try { return v.GetValue<double>(); } catch { try { return v.GetValue<int>(); } catch { return double.TryParse(v.ToString(), out var r) ? r : d; } } }
  public static int I(JsonNode n, string k, int d = 0) => (int)Math.Round(D(n, k, d));
  public static string S(JsonNode n, string k) => (n as JsonObject)?[k]?.ToString() ?? "";
  public static JsonArray A(JsonNode n, string k) => (n as JsonObject)?[k] as JsonArray ?? new JsonArray();
}
public static class Geo { public static string Label(int d) => d == 4 ? "Expert+" : DiffNames[d];
  public static readonly string[] DiffNames = { "Easy", "Normal", "Hard", "Expert", "ExpertPlus" };
  static readonly double[] ang = { 90, 270, 180, 0, 135, 45, 225, 315 };
  public static double Ang(int d) => ang[d];
  public static double Turn(int a, int b) { var x = Math.Abs(ang[a] - ang[b]) % 360; return x > 180 ? 360 - x : x; }
  public static int Opp(int d) => d switch { 0 => 1, 1 => 0, 2 => 3, 3 => 2, 4 => 7, 7 => 4, 5 => 6, 6 => 5, _ => 8 };
  public static int MirrorDir(int d) => d switch { 2 => 3, 3 => 2, 4 => 5, 5 => 4, 6 => 7, 7 => 6, _ => d };
  // The same note seen as if the right hand played it, so both hands share one model.
  public static int State(Note n) { int x = n.Hand == 1 ? n.X : 3 - n.X, d = n.Hand == 1 ? n.Dir : MirrorDir(n.Dir); return (Math.Clamp(n.Y, 0, 2) * 4 + Math.Clamp(x, 0, 3)) * 9 + Math.Clamp(d, 0, 8); }
  public static void Apply(Note n, int s) { int d = s % 9, c = s / 9, x = c % 4; n.Y = c / 4; n.X = n.Hand == 1 ? x : 3 - x; n.Dir = n.Hand == 1 ? d : MirrorDir(d); n.Angle = 0; }
  public static double Distance(double bpm, double njs, double off) { if (njs <= 0 || bpm <= 0) return 0; double s = 60 / bpm, h = 4; while (njs * s * h > 17.999) h /= 2; return Math.Max(.25, h + off) * s * njs; }
  // Swings: notes of one hand closer than 0.07 s are one swing (stacks, towers, windows).
  public static List<List<Note>> Swings(IEnumerable<Note> notes, int hand) { var r = new List<List<Note>>(); foreach (var n in notes.Where(n => n.Hand == hand).OrderBy(n => n.T)) { if (r.Count > 0 && n.T - r[^1][^1].T < 0.07) r[^1].Add(n); else r.Add(new() { n }); } return r; }
}
