namespace LevelKit;
// A draft somebody wrote by hand: when, which hand, both together. This picks lanes, rows and cuts the way official levels do, and keeps the rest.
// keep: 1 = free choice, 5 = close to the draft.
public static class Draft { public static int Run(string levels, string outTo, Style st, double keep) { foreach (var d in Directory.GetDirectories(levels)) { var to = Path.Combine(outTo, Path.GetFileName(d)); Directory.CreateDirectory(to); foreach (var f in Directory.GetFiles(d)) File.Copy(f, Path.Combine(to, Path.GetFileName(f)), true);
      foreach (var m in Read.Folder(d).maps.Where(m => m.Diff >= 0 && m.Notes.Count > 0)) { int was = m.Notes.Count; m.Notes = new Place(st).Run(Place.Hits(m.Notes), m.Diff, keep); int cleared = Space.Repair(m); Write.Save(Path.Combine(to, m.File), Write.Beatmap(m, false)); Console.WriteLine($"{Path.GetFileName(d)} {Geo.Label(m.Diff)}: {was} blocks placed, {cleared} left out because the other hand was in the way"); } } return 0; } }
