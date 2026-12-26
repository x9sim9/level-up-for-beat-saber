using System;
using System.IO;
using System.Linq;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace LevelUp
{
    // Upgrades new custom levels while the player is in the menus, with the level builder in UserData\LevelUp\builder. That is a plain program on this PC:
    // no internet, a quarter of the processor at the lowest priority, and it rests while a song is played.
    public static class NewLevels
    {
        public const string End = " (Polished)", Wait = "original-still-here.txt";
        public static string Home { get { return Path.Combine(IPA.Utilities.UnityGame.UserDataPath, "LevelUp"); } }
        public static string Levels { get { return Path.Combine(IPA.Utilities.UnityGame.InstallPath, "Beat Saber_Data", "CustomLevels"); } }
        static string Playing { get { return Path.Combine(Home, "playing.flag"); } }
        static System.Diagnostics.Process work;

        // Same rule as Custom.cs: an original that stayed because the game was running goes, unless somebody changed it.
        public static void Finish(string levels)
        {
            if (!Directory.Exists(levels)) return;
            foreach (var d in Directory.GetDirectories(levels, "*" + End))
            {
                var w = Path.Combine(d, Wait); if (!System.IO.File.Exists(w)) continue; var o = d.Substring(0, d.Length - End.Length);
                if (Directory.Exists(o))
                {
                    if (Stamp(o) != System.IO.File.ReadAllText(w) || !System.IO.File.Exists(Path.Combine(d, "original.polish"))) { Store.Write("Kept, it was changed: " + o); continue; }
                    foreach (var f in Directory.GetFiles(o, "*", SearchOption.AllDirectories)) System.IO.File.SetAttributes(f, FileAttributes.Normal); Directory.Delete(o, true);
                }
                System.IO.File.Delete(w);
            }
        }
        public static string Stamp(string dir)
        {
            return string.Join("\n", new DirectoryInfo(dir).GetFiles("*", SearchOption.AllDirectories).OrderBy(f => f.FullName, StringComparer.Ordinal).Select(f => f.FullName.Substring(dir.Length + 1) + "|" + f.Length + "|" + f.LastWriteTimeUtc.Ticks));
        }
        public static bool Wanted(string home)
        {
            var f = Path.Combine(home, "settings.json"); return !System.IO.File.Exists(f) || (bool?)JObject.Parse(System.IO.File.ReadAllText(f))["upgradeNewLevels"] != false;
        }
        public static int Count(string levels, string home)
        {
            if (!Directory.Exists(levels)) return 0; var f = Path.Combine(home, "left-alone.json"); var left = System.IO.File.Exists(f) ? JObject.Parse(System.IO.File.ReadAllText(f)) : new JObject();
            return Directory.GetDirectories(levels).Count(d => !d.EndsWith(End) && System.IO.File.Exists(Path.Combine(d, "Info.dat")) && !Directory.Exists(d + End) && left[Path.GetFileName(d)] == null);
        }
        public static void Start()
        {
            if (System.IO.File.Exists(Playing)) System.IO.File.Delete(Playing);
            if (!Wanted(Home)) { Store.Write("New custom levels are left as they are (settings.json)"); return; }
            if (!System.IO.File.Exists(Path.Combine(Home, "builder", "levelkit.dll"))) { Store.Write("No level builder in " + Home + ", new custom levels stay as they are"); return; }
            var o = new GameObject("LevelUp new levels") { hideFlags = HideFlags.HideAndDontSave }; UnityEngine.Object.DontDestroyOnLoad(o); o.AddComponent<Watch>();
        }
        public static bool InSong() { for (int i = 0; i < UnityEngine.SceneManagement.SceneManager.sceneCount; i++) if (UnityEngine.SceneManagement.SceneManager.GetSceneAt(i).name == "GameCore") return true; return false; }
        static int before; static float quiet;
        // Every few seconds: keep the flag right, start work when a new level is there, and show the result when it is done.
        public static void Look()
        {
            bool song = InSong(); if (song != System.IO.File.Exists(Playing)) { if (song) System.IO.File.WriteAllText(Playing, ""); else System.IO.File.Delete(Playing); }
            if (song) return;
            if (work != null)
            {
                if (!work.HasExited) return; int now = Made(); Store.Write("New custom levels: finished, " + (now - before) + " upgraded" + (work.ExitCode == 0 ? "" : ", exit code " + work.ExitCode)); work.Dispose(); work = null; if (now != before) Refresh(); else quiet = Time.unscaledTime + 60; return;
            }
            if (Time.unscaledTime < quiet) return; int n = Count(Levels, Home); if (n == 0) return;
            before = Made(); var b = Path.Combine(Home, "builder"); var game = IPA.Utilities.UnityGame.InstallPath;
            var p = new System.Diagnostics.ProcessStartInfo("dotnet", "\"" + Path.Combine(b, "levelkit.dll") + "\" custom -new -style \"" + Path.Combine(b, "ref", "official-style.json") + "\"") { UseShellExecute = false, CreateNoWindow = true, WorkingDirectory = b };
            p.EnvironmentVariables["BS_GAME"] = game.TrimEnd('\\'); p.EnvironmentVariables["LEVELUP_PAUSE"] = Playing; p.EnvironmentVariables["DOTNET_PROCESSOR_COUNT"] = Math.Max(2, Environment.ProcessorCount / 4).ToString();
            work = System.Diagnostics.Process.Start(p); try { work.PriorityClass = System.Diagnostics.ProcessPriorityClass.Idle; } catch (Exception) { }
            Store.Write("New custom levels: upgrading " + n + " in the background");
        }
        static int Made() { return Directory.Exists(Levels) ? Directory.GetDirectories(Levels, "*" + End).Length : 0; }
        static void Refresh()
        {
            var t = Type.GetType("SongCore.Loader, SongCore"); var l = t == null ? null : t.GetField("Instance").GetValue(null); if (l != null) t.GetMethod("RefreshSongs").Invoke(l, new object[] { false });
        }
        class Watch : MonoBehaviour
        {
            float next = 20; int fails;
            void Update()
            {
                if (Time.unscaledTime < next) return; next = Time.unscaledTime + 3;
                try { Look(); } catch (Exception e) { Store.WriteError("New custom levels: " + e.Message + (e is System.ComponentModel.Win32Exception ? ". Is the .NET Runtime installed?" : "")); if (++fails >= 3) enabled = false; next = Time.unscaledTime + 60; }
            }
        }
    }
}
