using System.Text.Json;
namespace LevelKit;
// Writes the blocks of official or custom levels in real seconds, so they can be compared with the music: time, lane, row, hand, direction.
public static class Notes { public static int Run(string game, string levels, string outTo) { Directory.CreateDirectory(outTo); var all = levels != null ? Read.Folder(levels).maps : Read.Official(game);
    foreach (var g in all.Where(m => m.Diff >= 0).GroupBy(m => m.Level ?? "level")) File.WriteAllText(Path.Combine(outTo, g.Key.ToLowerInvariant() + ".json"), JsonSerializer.Serialize(g.GroupBy(m => (m.Set ?? "Standard") + "/" + Geo.Label(m.Diff)).ToDictionary(q => q.Key, q => new { bpm = q.First().Bpm, njs = q.First().Njs, offset = q.First().Offset, notes = q.First().Notes.Select(n => new[] { Math.Round(n.T, 4), n.X, n.Y, n.Hand, n.Dir }) })));
    Console.WriteLine($"{all.Select(m => m.Level).Distinct().Count()} songs written to {outTo}"); return 0; } }
