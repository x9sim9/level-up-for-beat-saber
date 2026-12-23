namespace LevelKit;
// What a level asks of the player, moment by moment, at any playing speed.
// Burst: how fast, far and awkward the last ~2 seconds of swings were, both arms together. This is where a player loses track.
// Stamina: arm work over the last ~40 seconds. This is where a player tires.
public class Demand {
  public const double BurstSec = 2, StaminaSec = 40;
  public class Swing { public double T, Cost, Burst, Stamina; public int Hand; public List<Note> Notes; }
  public List<Swing> All = new();
  public Demand(List<Note> notes, double speed = 1) {
    var h = new[] { Geo.Swings(notes, 0), Geo.Swings(notes, 1) };
    for (int k = 0; k < 2; k++) { var other = h[1 - k].Select(s => s[0].T).ToArray(); for (int i = 0; i < h[k].Count; i++) {
        var s = h[k][i]; double gap = i == 0 ? 2 : (s[0].T - h[k][i - 1][^1].T) / speed, move = 1, work = 1; var head = s.FirstOrDefault(n => n.Dir < 8) ?? s[0];
        if (i > 0 && gap < 1.5) { var p = h[k][i - 1].FirstOrDefault(n => n.Dir < 8) ?? h[k][i - 1][0]; double far = Math.Min(4, Math.Sqrt((head.X - p.X) * (head.X - p.X) + (head.Y - p.Y) * (head.Y - p.Y))); move += .22 * far; work += .15 * far; if (head.Dir < 8 && p.Dir < 8) { double t = Geo.Turn(p.Dir, head.Dir); move += t >= 179 ? 0 : t >= 134 ? .12 : t >= 89 ? .4 : .9; } }
        if (k == 1 ? head.X == 0 : head.X == 3) move += .3; if (s.Count > 1) move += .1; if (head.Dir is >= 2 and < 8) move += .1;
        int j = Array.BinarySearch(other, s[0].T); if (j < 0) j = ~j; double near = Math.Min(j < other.Length ? Math.Abs(other[j] - s[0].T) : 9, j > 0 ? Math.Abs(other[j - 1] - s[0].T) : 9);
        if (near < .03) { var o = h[1 - k][j < other.Length && Math.Abs(other[j] - s[0].T) < .03 ? j : j - 1]; var q = o.FirstOrDefault(n => n.Dir < 8) ?? o[0]; bool same = q.Dir == head.Dir || q.Dir == Geo.MirrorDir(head.Dir); move += same ? .05 : .35; } else if (near / speed < .2) move += .15;
        double quick = Math.Pow(.4 / Math.Clamp(gap, .12, 1.2), .7); All.Add(new Swing { T = s[0].T, Hand = k, Notes = s, Cost = move * quick, Stamina = work * quick }); } }
    All = All.OrderBy(x => x.T).ToList(); double b = 0, e = 0, last = 0; foreach (var x in All) { double dt = (x.T - last) / speed; b = b * Math.Exp(-dt / BurstSec) + x.Cost / BurstSec; e = e * Math.Exp(-dt / StaminaSec) + x.Stamina / StaminaSec; x.Burst = b; x.Stamina = e; last = x.T; } }
  public double Peak => All.Count == 0 ? 0 : Measure.Pct(All.Select(x => x.Burst), .98);
  public double Tire => All.Count == 0 ? 0 : All.Max(x => x.Stamina);
  public double Usual => Measure.Pct(All.Select(x => x.Burst), .5);
  // The speed at which level m asks no more than the given limits.
  public static double SpeedFor(List<Note> m, double peak, double tire) { double lo = .2, hi = 2; for (int i = 0; i < 18; i++) { double s = (lo + hi) / 2; var d = new Demand(m, s); if (d.Peak > peak || d.Tire > tire) hi = s; else lo = s; } return (lo + hi) / 2; }
}
