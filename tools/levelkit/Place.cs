namespace LevelKit;
public class Hit { public double B, T; public Note[] Src = new Note[2]; public List<Note>[] Rest = { new(), new() }; public bool[] Use = new bool[2]; public bool Added; public double Loyal = 1; public double[] Tie = { 1, 1 }; }
// Chooses where each block goes and how it is cut, using how often official levels make each move.
public class Place {
  readonly Style st;
  // What official levels do next, and which pairs they use: read from the style once and shared. Building these again for every call took most of the time.
  class Known2 { public readonly System.Collections.Concurrent.ConcurrentDictionary<(int d, int g, int s), (int to, double lp)[]> Moves = new(); public readonly System.Collections.Concurrent.ConcurrentDictionary<(int d, int r, int l), double> Pairs = new(); public readonly System.Collections.Concurrent.ConcurrentDictionary<int, double> Sum = new(); }
  static readonly System.Runtime.CompilerServices.ConditionalWeakTable<Style, Known2> tables = new(); readonly Known2 table;
  public Place(Style s) { st = s; table = tables.GetOrCreateValue(s); }
  (int to, double lp)[] Next(int d, int g, int s) { if (table.Moves.TryGetValue((d, g, s), out var r)) return r; var t = new Dictionary<int, double>(); void Add(int dd, int gg, double w) { if (st.moves[Geo.DiffNames[dd]][gg.ToString()].TryGetValue(s.ToString(), out var row)) foreach (var x in row) t[int.Parse(x.Key)] = t.GetValueOrDefault(int.Parse(x.Key)) + x.Value * w; }
    Add(d, g, 1); if (t.Values.Sum() < 40) { for (int k = 0; k < 3; k++) if (k != g) Add(d, k, .2); if (d > 0) Add(d - 1, g, .1); if (d < 4) Add(d + 1, g, .1); } double sum = t.Values.Sum() + 1; r = t.OrderByDescending(x => x.Value).Take(24).Select(x => (x.Key, Math.Log(x.Value / sum))).ToArray(); return table.Moves[(d, g, s)] = r; }
  double Pair(int d, int r, int l) { if (table.Pairs.TryGetValue((d, r, l), out double v)) return v; var t = st.doubles[Geo.DiffNames[d]]; int c = t.GetValueOrDefault(r + "|" + l) + t.GetValueOrDefault(l + "|" + r); return table.Pairs[(d, r, l)] = c == 0 ? -9 : Math.Max(-6, Math.Log(c / (double)table.Sum.GetOrAdd(d, _ => t.Values.Sum()) * 20)); }
  // Under 1: wrist moves are judged as if the player had only this share of the time.
  public double Hurry = 1;
  // How strongly the other colour is kept out of a lane just used. 1 = almost never.
  public double Mixed = 1;
  // How much the usual shapes of two-handed cuts count. The steps need more, or half their pairs get opposite arrows.
  public double PairWeight = 1;
  // With many two-handed cuts: vary their lanes, and lean towards the same arrow for both hands, as official levels do.
  public bool Vary; public double Opp = 3;
  // How strongly patterns shared by several official levels are preferred.
  public double Known = .2; // more makes levels bland and unlike their source
  // The other hand rests where this cut must start: per state of each hand. 1 in the same lane, 2 beside it, 3 only the forearm is close.
  static readonly byte[,,] way = Ways();
  static byte[,,] Ways() { var w = new byte[2, 108, 108]; for (int o = 0; o < 2; o++) for (int a = 0; a < 108; a++) for (int c = 0; c < 108; c++) { if (a % 9 == 8 || c % 9 == 8) continue; var A = Made(a, o, 0); var C = Made(c, 1 - o, 0); w[o, a, c] = Space.OnStart(A, C) ? A.X == C.X ? (byte)1 : (byte)2 : View.Arm(A, C) < .35 ? (byte)3 : (byte)0; } return w; }
  // Away from the lane itself this is a preference, not a ban: at full strength general levels lost their diagonals and movement (style match 95 to 89%).
  public double Beside = 1;
  double InWay(int o, int a, int c, double g) => (way[o, a, c] > 1 ? Beside : 1) * (way[o, a, c] switch { 1 => g < .45 ? 14 : g < .7 ? 8 : 0, 2 => g < .3 ? 9 : g < .5 ? 5 : 0, 3 => g < .3 ? 2 : 0, _ => 0 });
  class Beam { public int Lanes = -1, Lanes2 = -1; public double S; public int[] St = { -1, -1 }; public double[] T = { -9, -9 }; public Beam Prev; public bool[] Fore = new bool[2]; public double[] Roll = new double[2]; public Note[] Lane = new Note[4]; public int[] Put = { -1, -1 }; public int[] H1 = { -1, -1 }, H2 = { -1, -1 }, H3 = { -1, -1 }; }
  static bool Made2(Hit h) => h.Added;
  static Note Made(int s, int hand, double t) { var n = new Note { Hand = hand, T = t }; Geo.Apply(n, s); return n; }
  [ThreadStatic] static Note[,] madeOf; static Note[,] MadeOf() { if (madeOf != null) return madeOf; var w = new Note[2, 108]; for (int k = 0; k < 2; k++) for (int a = 0; a < 108; a++) w[k, a] = Made(a, k, 0); return madeOf = w; }
  static int Cell(int s, int hand) { int c = s / 9, x = c % 4; return c / 4 * 4 + (hand == 1 ? x : 3 - x); }
  // keep: 0 ignores the source, higher sticks to it. 12 changes only what official levels would not do.
  public List<Note> Run(List<Hit> hits, int diff, double keep0, int width = 10) {
    var made = MadeOf(); var beams = new List<Beam> { new() }; int start0 = 1 * 9; // state for a first swing: any
    for (int hi = 0; hi < hits.Count; hi++) { var h = hits[hi]; var next = new List<(double S, Beam b, int l, int r)>(); int phrase = (int)Math.Round((h.B % 16) * 8) + 1000 * (int)(h.B / 32);
      foreach (var b in beams) { var opt = new List<(int st, double lp)>[2]; for (int k = 0; k < 2; k++) { if (!h.Use[k]) { opt[k] = new() { (-1, 0) }; continue; } double keep = keep0 * h.Tie[k]; int src = h.Src[k] != null ? Geo.State(h.Src[k]) : -1; double gap = h.T - b.T[k]; var l = new List<(int, double)>(); IEnumerable<(int to, double lp)> c = b.St[k] >= 0 ? Next(diff, Study.Gap(gap), b.St[k]) : new[] { (2 * 9 + 1, -1.0), (3 * 9 + 1, -1.2), (1 * 9 + 1, -2.5) }; bool has = false;
          foreach (var (to, lp) in c) { if (to == src) has = true; l.Add((to, lp)); } if (src >= 0 && !has) l.Add((src, -7));
          for (int i = 0; i < l.Count; i++) { var (to, lp) = l[i]; double s = lp; int d0 = b.St[k] < 0 ? 8 : b.St[k] % 9, d1 = to % 9; if (d1 == 8 && h.Src[k]?.Dir != 8) s -= 3; if (b.St[k] >= 0) s -= Wrist.Cost(b.St[k], b.Fore[k], b.Roll[k], to, gap * Hurry, diff, out _, out _);
            if (src >= 0) { if (to == src) s += keep * h.Loyal; else { if (to / 9 == src / 9) s += keep * .45; else if (to / 9 % 4 == src / 9 % 4 || to / 36 == src / 36) s += keep * .15; if (d1 == src % 9) s += keep * .35; } }
            if (keep0 <= 5) { int rep = (b.H1[k] == to ? 1 : 0) + (b.H2[k] == to ? 1 : 0) + (b.H3[k] == to ? 1 : 0); s -= rep * .5; s += (diff == 4 ? 1.05 : .8) * -Math.Log(-Math.Log(Math.Clamp(Rand(phrase, b.St[k], to, k), 1e-9, 1 - 1e-9))); } l[i] = (to, s); }
          opt[k] = l.OrderByDescending(x => x.Item2).Take(8).ToList(); }
        foreach (var (l, ls) in opt[0]) foreach (var (r, rs) in opt[1]) { double s = b.S + ls + rs; if (l >= 0 && r >= 0) { if (Cell(l, 0) == Cell(r, 1)) continue; bool srcPair = keep0 > 5 && !Made2(h) && h.Src[0] != null && h.Src[1] != null && l == Geo.State(h.Src[0]) && r == Geo.State(h.Src[1]); if (!srcPair) s += PairWeight * Pair(diff, r, l); if (Vary && !srcPair) { int ln = Cell(l, 0) % 4 * 4 + Cell(r, 1) % 4; s -= (ln == b.Lanes ? 3 : 0) + (ln == b.Lanes2 ? 2 : 0) + (ln == 1 * 4 + 2 ? 1.5 : 0); int dl = l % 9 > 7 ? 8 : Geo.MirrorDir(l % 9), dr = r % 9; if (dl < 8 && dr < 8 && Geo.Turn(dl, dr) > 170) s -= Opp; } }
          for (int k = 0; k < 2; k++) { int me = k == 0 ? l : r, o = 1 - k; if (me < 0 || b.St[o] < 0) continue; double g = h.T - b.T[o]; if (g > .02) s -= InWay(o, b.St[o], me, g); int oc = Cell(b.St[o], o), mc = Cell(me, k); if (g > .001 && g < .36 && oc is 5 or 6 && g < .36 && oc % 4 == mc % 4) s -= 40; if (g < .1 && oc == mc) s -= 40; }
          if (Patterns.Ready && Known > 0 && hi >= 2 && b.Prev?.Prev != null) { double g1 = (hits[hi - 1].T - hits[hi - 2].T) * Hurry, g2 = (h.T - hits[hi - 1].T) * Hurry; if (g1 < 1.2 && g2 < 1.2) s += Known * Patterns.Worth(b.Prev.Put[0], b.Prev.Put[1], g1, b.Put[0], b.Put[1], g2, l, r); }
          for (int k = 0; k < 2; k++) { int me = k == 0 ? l : r; if (me < 0) continue; var n = made[k, me]; var was = b.Lane[n.X]; if (was != null) { n.T = h.T; s -= Lanes.Cost(was, n, (h.T - was.T) * Hurry, diff, Mixed); } }
          next.Add((s, b, l, r)); } }
      if (next.Count == 0) continue;
      // The best few, each with other positions; only these become whole beams. The first of equals wins, as in a stable sort.
      var order = Enumerable.Range(0, next.Count).ToArray(); Array.Sort(order, (x, y) => { int c = next[y].S.CompareTo(next[x].S); return c != 0 ? c : x.CompareTo(y); }); var keepers = new List<Beam>(width); var states = new HashSet<(int, int)>(); foreach (int at in order) { if (keepers.Count == width) break; var (s, b, l, r) = next[at]; if (!states.Add((l >= 0 ? l : b.St[0], r >= 0 ? r : b.St[1]))) continue;
        var lane = b.Lane; if (l >= 0 || r >= 0) { lane = (Note[])b.Lane.Clone(); for (int k = 0; k < 2; k++) { int me = k == 0 ? l : r; if (me >= 0) { var n = Made(me, k, h.T); lane[n.X] = n; } } }
        var nf = new[] { b.Fore[0], b.Fore[1] }; var nr = new[] { b.Roll[0], b.Roll[1] }; for (int k = 0; k < 2; k++) { int me = k == 0 ? l : r; if (me >= 0) Wrist.Cost(b.St[k], b.Fore[k], b.Roll[k], me, (h.T - b.T[k]) * Hurry, diff, out nf[k], out nr[k]); }
        keepers.Add(new() { Lanes = l >= 0 && r >= 0 ? Cell(l, 0) % 4 * 4 + Cell(r, 1) % 4 : b.Lanes, Lanes2 = l >= 0 && r >= 0 ? b.Lanes : b.Lanes2, Lane = lane, Fore = nf, Roll = nr, S = s, Prev = b, Put = new[] { l, r }, St = new[] { l >= 0 ? l : b.St[0], r >= 0 ? r : b.St[1] }, T = new[] { l >= 0 ? h.T : b.T[0], r >= 0 ? h.T : b.T[1] }, H1 = new[] { l >= 0 ? l : b.H1[0], r >= 0 ? r : b.H1[1] }, H2 = new[] { l >= 0 ? b.H1[0] : b.H2[0], r >= 0 ? b.H1[1] : b.H2[1] }, H3 = new[] { l >= 0 ? b.H2[0] : b.H3[0], r >= 0 ? b.H2[1] : b.H3[1] } }); }
      beams = keepers; }
    var path = new List<int[]>(); for (var b = beams[0]; b.Prev != null; b = b.Prev) path.Add(b.Put); path.Reverse(); var res = new List<Note>(); if (path.Count != hits.Count) throw new Exception("placement failed");
    for (int i = 0; i < hits.Count; i++) for (int k = 0; k < 2; k++) if (path[i][k] >= 0) { var s = hits[i].Src[k]; var n = new Note { B = hits[i].B, T = hits[i].T, Hand = k }; if (s != null && Geo.State(s) == path[i][k]) { n = s.Copy(); res.Add(n); if (keep0 > 5) res.AddRange(hits[i].Rest[k].Select(x => x.Copy())); } else { Geo.Apply(n, path[i][k]); if (s != null && keep0 > 5) { n.B = s.B; n.T = s.T; foreach (var x in hits[i].Rest[k]) if (n.X == s.X && n.Y == s.Y && x.Dir == s.Dir && Along(n.Dir, x.X - s.X, x.Y - s.Y)) { var y = x.Copy(); y.Dir = n.Dir; res.Add(y); } } res.Add(n); } }
    return res.OrderBy(n => n.T).ToList(); }
  static bool Along(int d, int dx, int dy) => d switch { 0 or 1 => dx == 0, 2 or 3 => dy == 0, 4 or 7 => dx == -dy, 5 or 6 => dx == dy, _ => false };
  static double Rand(int a, int b, int c, int d) { unchecked { uint h = (uint)(a * 73856093 ^ b * 19349663 ^ c * 83492791 ^ d * 50331653); h ^= h >> 13; h *= 0x5bd1e995; h ^= h >> 15; return h / (double)uint.MaxValue; } }
  public static List<Hit> Hits(List<Note> notes) { var sw = new[] { Geo.Swings(notes, 0), Geo.Swings(notes, 1) }; var r = new List<Hit>(); for (int k = 0; k < 2; k++) foreach (var s in sw[k]) { var h = r.FirstOrDefault(x => Math.Abs(x.T - s[0].T) < .02 && x.Src[k] == null); if (h == null) r.Add(h = new Hit { B = s[0].B, T = s[0].T }); var head = s.FirstOrDefault(n => n.Dir < 8) ?? s[0]; h.Src[k] = head; h.Rest[k] = s.Where(n => n != head).ToList(); h.Use[k] = true; } return r.OrderBy(h => h.T).ToList(); }
}
