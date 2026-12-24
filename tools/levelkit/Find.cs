using System.Text.RegularExpressions; using Microsoft.Win32;
namespace LevelKit;
// The Beat Saber folder: the BS_GAME variable, then every Steam library on this PC (same rule as tools\Find-Game.ps1).
public static class Find {
  public static string Game() {
    var set = Environment.GetEnvironmentVariable("BS_GAME"); if (!string.IsNullOrEmpty(set)) return set;
    var libs = new List<string>();
    if (OperatingSystem.IsWindows()) foreach (var (k, v) in new[] { (@"HKEY_CURRENT_USER\Software\Valve\Steam", "SteamPath"), (@"HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath") })
      if (Registry.GetValue(k, v, null) is string s) { libs.Add(s); var f = Path.Combine(s, "steamapps", "libraryfolders.vdf"); if (File.Exists(f)) libs.AddRange(Regex.Matches(File.ReadAllText(f), @"""path""\s+""([^""]+)""").Select(m => Regex.Unescape(m.Groups[1].Value))); }
    return libs.Select(l => Path.Combine(l, "steamapps", "common", "Beat Saber")).FirstOrDefault(p => Directory.Exists(Path.Combine(p, "Beat Saber_Data"))) ?? throw new DirectoryNotFoundException("Beat Saber was not found. Set the BS_GAME variable to its folder.");
  }
}
