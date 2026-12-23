using System.Text.Json.Nodes;
namespace LevelKit;
// Block colours. The game's own block colours are deep: near-white ones look flat because the block's shading and glow no longer show.
public static class Paint {
  public const double MinDeep = .6, MaxBright = .87; // official coloured blocks: see ref/conventions.md
  public static (double r, double g, double b) Deepen(double r, double g, double b) { double v = Math.Max(r, Math.Max(g, b)), lo = Math.Min(r, Math.Min(g, b)); if (v <= 0) return (r, g, b); double s = (v - lo) / v; if (s >= MinDeep - .005 && v <= MaxBright + .005 || s >= .85) return (r, g, b); double v2 = Math.Min(v, s < .2 ? .65 : MaxBright), s2 = s < .2 ? s : Math.Max(s, s < MinDeep ? .68 : s); double k(double c) => Math.Round(v2 * (1 - (v - c) / (v - lo + 1e-12) * s2), 3); return (k(r), k(g), k(b)); }
  public static void Fix(JsonObject info, bool v4, List<string> log) { var seen = new HashSet<string>(); void Say(string hand, (double r, double g, double b) a, (double r, double g, double b) z) { var t = $"{hand} block colour: {Hex(a)} -> {Hex(z)}, same hue, as deep as the official ones"; if (seen.Add(t)) log.Add(t); }
    void Obj(JsonNode o, string key, string hand) { if (o?[key] is not JsonObject c) return; var a = (J.D(c, "r"), J.D(c, "g"), J.D(c, "b")); var z = Deepen(a.Item1, a.Item2, a.Item3); if (z == a) return; c["r"] = z.r; c["g"] = z.g; c["b"] = z.b; Say(hand, a, z); }
    if (v4) { foreach (var s in J.A(info, "colorSchemes")) foreach (var (k, h) in new[] { ("saberAColor", "Left"), ("saberBColor", "Right") }) { var x = J.S(s, k)?.TrimStart('#'); if (x == null || x.Length < 6) continue; double C(int i) => Convert.ToInt32(x.Substring(i, 2), 16) / 255.0; var a = (C(0), C(2), C(4)); var z = Deepen(a.Item1, a.Item2, a.Item3); if (z == a) continue; s[k] = Hex(z)[1..] + (x.Length > 6 ? x[6..] : ""); Say(h, a, z); } }
    else { foreach (var set in J.A(info, "_difficultyBeatmapSets")) foreach (var d in J.A(set, "_difficultyBeatmaps")) { Obj(d["_customData"], "_colorLeft", "Left"); Obj(d["_customData"], "_colorRight", "Right"); } foreach (var c in J.A(info, "_colorSchemes")) { Obj(c["colorScheme"], "saberAColor", "Left"); Obj(c["colorScheme"], "saberBColor", "Right"); } } }
  static string Hex((double r, double g, double b) c) => $"#{(int)Math.Round(c.r * 255):X2}{(int)Math.Round(c.g * 255):X2}{(int)Math.Round(c.b * 255):X2}";
}
