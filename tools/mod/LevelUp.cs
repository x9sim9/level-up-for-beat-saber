using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using HarmonyLib;
using HMUI;
using IPA;
using Newtonsoft.Json.Linq;
using UnityEngine;

namespace LevelUp
{
    // Adds up to three tabs of named steps to official levels listed in UserData\LevelUp\index.json:
    // N (from Normal towards Hard), H (from Hard towards Expert) and E (like H, with more moments for both hands).
    // Nothing in the game's own files changes, and their scores are never sent to a leaderboard.
    [Plugin(RuntimeOptions.SingleStartInit)]
    public class Plugin
    {
        [Init]
        public void Init(IPA.Logging.Logger logger)
        {
            State.Write = s => logger.Info(s);
            State.WriteError = s => logger.Error(s);
            // Before SongCore reads the songs.
            try { NewLevels.Finish(NewLevels.Levels); } catch (Exception e) { State.WriteError("Old copies stay for now: " + e.Message); }
        }

        [OnStart]
        public void OnStart()
        {
            Official();
            try { NewLevels.Start(); } catch (Exception e) { State.WriteError("New custom levels are not upgraded by themselves: " + e.Message); }
        }

        void Official()
        {
            try
            {
                var folder = Path.Combine(IPA.Utilities.UnityGame.UserDataPath, "LevelUp");
                if (!System.IO.File.Exists(Path.Combine(folder, "index.json"))) { State.Register(TabIconPatch.Icon); /* custom levels use the tab types too */ State.Write("No levels built yet. Close the game and run \"Build levels.cmd\" in " + folder); return; }
                State.Load(folder);
                State.Register(TabIconPatch.Icon);
                State.PatchAll(new Harmony("levelup.beatsaber"));
                State.Write("Ready: extra steps for " + string.Join(", ", State.Levels.Keys));
            }
            catch (Exception e) { State.WriteError("Not active, official levels are as usual: " + e); }
        }

        [OnExit]
        public void OnExit() { }
    }

    public class Entry { public string Name, File; public float Speed, Offset; public int Notes, Walls, Bombs; }

    public static class State
    {
        // A song with only an H tab uses the game's own "Legacy" tab type for it. Songs that have a real Legacy tab (their first maps), and songs with
        // more than one of our tabs, use tab types of their own, registered with SongCore. The tabs then stand in the order N, H, E.
        public const BeatmapCharacteristic Tab = BeatmapCharacteristic.Legacy;
        public static readonly string[] Letters = { "N", "H", "E" };
        static readonly string[] ownNames = { "NormalToHardSteps", "HardToExpertSteps", "ExpertBothHandsSteps" };
        public static string Hint(string letter) { return letter == "N" ? "Two sabers, steps between Normal and Hard" : letter == "E" ? "Two sabers, steps below Expert with more for both hands at once" : "Two sabers, steps between Hard and Expert"; }
        public static readonly Dictionary<string, BeatmapCharacteristic> Own = new Dictionary<string, BeatmapCharacteristic>();
        static readonly HashSet<string> useOwn = new HashSet<string>();
        public static BeatmapCharacteristic TabOf(string levelId, string letter)
        {
            BeatmapCharacteristic c; if (letter == "H" && !useOwn.Contains(levelId)) return Tab;
            return Own.TryGetValue(letter, out c) ? c : (BeatmapCharacteristic)(-1);
        }
        // Level, tab letter, difficulty button.
        public static Dictionary<string, Dictionary<string, Dictionary<BeatmapDifficulty, Entry>>> Levels = new Dictionary<string, Dictionary<string, Dictionary<BeatmapDifficulty, Entry>>>();
        public static string LetterOf(string levelId, BeatmapCharacteristic tab)
        {
            Dictionary<string, Dictionary<BeatmapDifficulty, Entry>> t; if (levelId == null || !Levels.TryGetValue(levelId, out t)) return null;
            foreach (var l in t.Keys) if (TabOf(levelId, l) == tab) return l;
            return null;
        }
        // Set only while the game writes the difficulty names of one of our tabs.
        public static Dictionary<BeatmapDifficulty, Entry> Naming;
        public static Action<string> Write = s => { };
        public static Action<string> WriteError = s => { };

        public static void Load(string folder)
        {
            Levels.Clear(); useOwn.Clear(); RealLegacy.Clear();
            foreach (var x in (JArray)JObject.Parse(System.IO.File.ReadAllText(Path.Combine(folder, "index.json")))["levels"])
            {
                var tabs = new Dictionary<string, Dictionary<BeatmapDifficulty, Entry>>();
                // Older lists have one set of steps per song: the H tab.
                var list = x["tabs"] != null ? ((JArray)x["tabs"]).Select(t => new KeyValuePair<string, JToken>((string)t["letter"], t["steps"])) : new[] { new KeyValuePair<string, JToken>("H", x["steps"]) };
                foreach (var t in list)
                {
                    var all = new Dictionary<BeatmapDifficulty, Entry>();
                    foreach (var s in (JArray)t.Value)
                    {
                        var f = Path.Combine(folder, (string)s["file"]);
                        if (System.IO.File.Exists(f)) all[(BeatmapDifficulty)(int)s["slot"]] = Read(s, f);
                    }
                    if (all.Count > 0 && Letters.Contains(t.Key)) tabs[t.Key] = all;
                }
                if (tabs.Count == 0) continue;
                var id = (string)x["levelId"]; Levels[id] = tabs; if ((bool?)x["hasLegacy"] == true) RealLegacy.Add(id); if ((bool?)x["hasLegacy"] == true || tabs.Count > 1 || !tabs.ContainsKey("H")) useOwn.Add(id);
            }
        }

        // SongCore gives tab types it registers the numbers after the game's own six, in order. Without SongCore only songs that can use the Legacy type get a tab.
        public static void Register(Func<string, Sprite> icon)
        {
            Own.Clear();
            try
            {
                var c = Type.GetType("SongCore.Collections, SongCore"); if (c == null) throw new Exception("SongCore is not installed");
                for (int k = 0; k < Letters.Length; k++)
                {
                    var l = Letters[k]; Sprite i = null; try { i = icon(l); } catch (Exception e) { WriteError("Tab " + l + " without a picture: " + e.Message); }
                    c.GetMethod("RegisterCustomCharacteristic").Invoke(null, new object[] { i, Hint(l), Hint(l), ownNames[k], ownNames[k], false, false, 89 + k });
                    int n = 6; foreach (var x in (System.Collections.IEnumerable)c.GetProperty("customCharacteristics").GetValue(null, null)) { if (((BeatmapCharacteristicSO)x).serializedName == ownNames[k]) { Own[l] = (BeatmapCharacteristic)n; break; } n++; }
                    if (!Own.ContainsKey(l)) throw new Exception("tab type " + l + " was not accepted");
                }
            }
            catch (Exception e)
            {
                WriteError("Songs that need tab types of their own get fewer tabs: " + e.Message); Own.Clear();
                foreach (var id in useOwn.ToList()) if (!RealLegacy.Contains(id) && Levels[id].ContainsKey("H")) { var h = Levels[id]["H"]; Levels[id].Clear(); Levels[id]["H"] = h; useOwn.Remove(id); } else Levels.Remove(id);
            }
        }
        static readonly HashSet<string> RealLegacy = new HashSet<string>();

        static Entry Read(JToken x, string f)
        {
            return new Entry { Name = (string)x["name"], File = f, Speed = (float)x["speed"], Offset = (float)x["offset"], Notes = (int)x["notes"], Walls = (int)x["walls"], Bombs = (int)x["bombs"] };
        }

        public static void PatchAll(Harmony h)
        {
            // The leaderboard guard goes first: if it cannot be placed, no tab is added.
            foreach (var t in new[] { typeof(LeaderboardPatch), typeof(MapPatch), typeof(MapAsyncPatch), typeof(LightsPatch), typeof(LightsAsyncPatch), typeof(ContainsPatch), typeof(TabPatch) })
                h.CreateClassProcessor(t).Patch();
            // Names only: if the game changed here, the tab still works with the game's own names.
            try { foreach (var t in new[] { typeof(NamePatch), typeof(SongScreenPatch), typeof(ButtonsPatch), typeof(TitleBarPatch) }) h.CreateClassProcessor(t).Patch(); }
            catch (Exception e) { WriteError("Steps keep the game's own names: " + e); }
            try { h.CreateClassProcessor(typeof(TabIconPatch)).Patch(); }
            catch (Exception e) { WriteError("The tab keeps the game's own icon: " + e); }
        }

        public static bool Ours(in BeatmapKey k)
        {
            var l = LetterOf(k.levelId, k.characteristic); return l != null && Levels[k.levelId][l].ContainsKey(k.difficulty);
        }

        public static string FileOf(in BeatmapKey k)
        {
            var e = Levels[k.levelId][LetterOf(k.levelId, k.characteristic)][k.difficulty]; Write(e.Name + " loaded: " + k.levelId); return System.IO.File.ReadAllText(e.File);
        }

        public static Dictionary<BeatmapDifficulty, Entry> NamesFor(string levelId, BeatmapCharacteristic tab)
        {
            var l = LetterOf(levelId, tab); return l == null ? null : Levels[levelId][l];
        }

        public static BeatmapKey Expert(in BeatmapKey k)
        {
            return new BeatmapKey(k.levelId, k.gameplayType, BeatmapCharacteristic.Standard, BeatmapDifficulty.Expert);
        }

        public static void AddTab(BeatmapLevel level)
        {
            Dictionary<string, Dictionary<BeatmapDifficulty, Entry>> tabs;
            if (level == null || level.levelID == null || !Levels.TryGetValue(level.levelID, out tabs)) return;
            var x = level.GetDifficultyBeatmapData(GameplayType.BeatSaber, BeatmapCharacteristic.Standard, BeatmapDifficulty.Expert); if (x == null) return;
            foreach (var letter in Letters.Where(tabs.ContainsKey).ToList())
            {
                var steps = tabs[letter]; var tab = TabOf(level.levelID, letter); if ((int)tab < 0) continue;
                if (level.GetCharacteristics(GameplayType.BeatSaber).Contains(tab))
                {
                    // Already there: ours from an earlier pass, or one the game made. Never put our maps into a tab of the game.
                    if (steps.All(s => { var o = level.GetDifficultyBeatmapData(GameplayType.BeatSaber, tab, s.Key); return o != null && o.notesCount == s.Value.Notes && o.noteJumpMovementSpeed == s.Value.Speed; })) continue;
                    tabs.Remove(letter); if (tabs.Count == 0) Levels.Remove(level.levelID); WriteError("No " + letter + " tab, the game has its own there: " + level.levelID); continue;
                }
                foreach (var s in steps)
                {
                    var e = s.Value;
                    level.AddBeatmapBasicData(GameplayType.BeatSaber, tab, s.Key, new BeatmapBasicData(e.Speed, e.Offset, x.environmentName, x.beatmapColorScheme,
                    e.Notes, e.Notes, e.Walls, e.Bombs, x.mappers, x.lighters));
                }
                Write("Tab added: " + level.levelID + " " + letter + " (" + string.Join(", ", steps.Values.Select(s => s.Name)) + ")");
            }
        }
    }

    [HarmonyPatch]
    public static class TabPatch
    {
        public static IEnumerable<MethodBase> TargetMethods()
        {
            return typeof(BeatmapLevelExtensions).GetMethods(BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic).Where(m => m.ReturnType == typeof(BeatmapLevel) && (m.Name == "ToRuntime" || m.Name == "ToCensoredRuntime"));
        }
        public static void Postfix(BeatmapLevel __result)
        {
            try { State.AddTab(__result); } catch (Exception e) { State.WriteError("No extra tab: " + e.Message); }
        }
    }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetBeatmapString")]
    public static class MapPatch
    {
        public static bool Prefix(ref BeatmapKey beatmapKey, ref string __result)
        {
            if (!State.Ours(beatmapKey)) return true;
            __result = State.FileOf(beatmapKey); return false;
        }
    }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetBeatmapStringAsync")]
    public static class MapAsyncPatch
    {
        public static bool Prefix(ref BeatmapKey beatmapKey, ref Task<string> __result)
        {
            if (!State.Ours(beatmapKey)) return true;
            __result = Task.FromResult(State.FileOf(beatmapKey)); return false;
        }
    }

    // The steps use Expert's own light show.
    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetLightshowString")]
    public static class LightsPatch { public static void Prefix(ref BeatmapKey beatmapKey, out BeatmapKey __state) { __state = beatmapKey; if (State.Ours(beatmapKey)) beatmapKey = State.Expert(beatmapKey); } public static void Postfix(ref BeatmapKey beatmapKey, BeatmapKey __state) { beatmapKey = __state; } }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetLightshowStringAsync")]
    public static class LightsAsyncPatch { public static void Prefix(ref BeatmapKey beatmapKey, out BeatmapKey __state) { __state = beatmapKey; if (State.Ours(beatmapKey)) beatmapKey = State.Expert(beatmapKey); } public static void Postfix(ref BeatmapKey beatmapKey, BeatmapKey __state) { beatmapKey = __state; } }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "ContainsBeatmapData")]
    public static class ContainsPatch { public static bool Prefix(ref BeatmapKey beatmapKey, ref bool __result) { if (!State.Ours(beatmapKey)) return true; __result = true; return false; } }

    [HarmonyPatch(typeof(LeaderboardIdsModel), "TryGetPlatformLeaderboardId")]
    public static class LeaderboardPatch { public static bool Prefix(ref BeatmapKey beatmapKey, ref bool __result) { if (!State.Ours(beatmapKey)) return true; __result = false; return false; } }
    // ---- names ----
    [HarmonyPatch(typeof(BeatmapDifficultyMethods), "Name")]
    public static class NamePatch { public static void Postfix(BeatmapDifficulty difficulty, ref string __result) { Entry e; if (State.Naming != null && State.Naming.TryGetValue(difficulty, out e)) __result = e.Name; } }

    // The buttons do not know their level, so remember it while the song screen fills them.
    [HarmonyPatch]
    public static class SongScreenPatch
    {
        public static StandardLevelDetailView View;
        public static IEnumerable<MethodBase> TargetMethods()
        {
            return typeof(StandardLevelDetailView).GetMethods(BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.DeclaredOnly).Where(m => m.Name == "SetContent" && m.GetParameters().Length > 2 || m.Name == "HandleBeatmapCharacteristicSegmentedControlControllerDidSelectBeatmapCharacteristic");
        }
        public static void Prefix(StandardLevelDetailView __instance) { View = __instance; }
        public static void Finalizer() { View = null; }
    }

    [HarmonyPatch(typeof(BeatmapDifficultySegmentedControlController), "SetData")]
    public static class ButtonsPatch
    {
        static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapLevel> Level = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapLevel>("_beatmapLevel");
        static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController> Tabs = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController>("_beatmapCharacteristicSegmentedControlController");
        public static void Prefix()
        {
            var v = SongScreenPatch.View; if (ReferenceEquals(v, null)) return;
            try { var l = Level(v); State.Naming = l == null ? null : State.NamesFor(l.levelID, Tabs(v).selectedBeatmapCharacteristic); } catch (Exception e) { State.WriteError("No step names: " + e.Message); }
        }
        public static void Finalizer() { State.Naming = null; }
    }

    // Two sabers with the tab's letter, and a plain hover text, only on our tabs of our levels. A real Legacy tab elsewhere keeps the clock.
    [HarmonyPatch(typeof(IconSegmentedControl), "SetData")]
    public static class TabIconPatch
    {
        static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapLevel> Level = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapLevel>("_beatmapLevel");
        static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController> Tabs = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController>("_beatmapCharacteristicSegmentedControlController");
        static readonly AccessTools.FieldRef<BeatmapCharacteristicSegmentedControlController, IconSegmentedControl> Control = AccessTools.FieldRefAccess<BeatmapCharacteristicSegmentedControlController, IconSegmentedControl>("_segmentedControl");
        static readonly AccessTools.FieldRef<BeatmapCharacteristicSegmentedControlController, List<BeatmapCharacteristic>> Shown = AccessTools.FieldRefAccess<BeatmapCharacteristicSegmentedControlController, List<BeatmapCharacteristic>>("_currentlyAvailableBeatmapCharacteristics");
        static readonly Dictionary<string, Sprite> icons = new Dictionary<string, Sprite>(); static bool failed;
        // Where the tab with this letter is drawn, or -1.
        public static int Place(IconSegmentedControl control, int count, string letter)
        {
            var v = SongScreenPatch.View; if (ReferenceEquals(v, null)) return -1;
            var t = Tabs(v); if (ReferenceEquals(t, null) || !ReferenceEquals(Control(t), control)) return -1;
            var l = Level(v); var s = Shown(t); return l == null || s == null || s.Count != count || State.LetterOf(l.levelID, State.TabOf(l.levelID, letter)) != letter ? -1 : s.IndexOf(State.TabOf(l.levelID, letter));
        }
        public static void Prefix(IconSegmentedControl __instance, IconSegmentedControl.DataItem[] __0)
        {
            if (failed || __0 == null) return;
            try { foreach (var l in State.Letters) { int i = Place(__instance, __0.Length, l); if (i >= 0) __0[i] = new IconSegmentedControl.DataItem(Icon(l), State.Hint(l), true); } }
            catch (Exception e) { failed = true; State.WriteError("The tab keeps the game's own icon: " + e.Message); }
        }
        public static byte[] Png(string letter)
        {
            using (var s = typeof(TabIconPatch).Assembly.GetManifestResourceStream("LevelUp.tab-icon-" + letter + ".png")) using (var m = new MemoryStream()) { s.CopyTo(m); return m.ToArray(); }
        }
        public static Sprite Icon(string letter)
        {
            Sprite icon; if (icons.TryGetValue(letter, out icon) && icon != null) return icon;
            var t = new Texture2D(2, 2, TextureFormat.RGBA32, true) { wrapMode = TextureWrapMode.Clamp, hideFlags = HideFlags.HideAndDontSave };
            if (!ImageConversion.LoadImage(t, Png(letter))) throw new Exception("picture not readable");
            icon = Sprite.Create(t, new Rect(0, 0, t.width, t.height), new Vector2(.5f, .5f), 200); icon.name = "TwoSabers" + letter; icons[letter] = icon; icon.hideFlags = HideFlags.HideAndDontSave; State.Write("Two-saber icon with " + letter + " ready"); return icon;
        }
    }

    // The title bar on the song, pause and results screens.
    [HarmonyPatch]
    public static class TitleBarPatch
    {
        public static MethodBase TargetMethod() { return AccessTools.AsyncMoveNext(AccessTools.Method(typeof(LevelBar), "SetupData")); }
        public static void Prefix(BeatmapLevel ___beatmapLevel, BeatmapCharacteristic ___beatmapCharacteristic) { State.Naming = ___beatmapLevel == null ? null : State.NamesFor(___beatmapLevel.levelID, ___beatmapCharacteristic); }
        public static void Finalizer() { State.Naming = null; }
    }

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
                    if (Stamp(o) != System.IO.File.ReadAllText(w) || !System.IO.File.Exists(Path.Combine(d, "original.polish"))) { State.Write("Kept, it was changed: " + o); continue; }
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
            if (!Wanted(Home)) { State.Write("New custom levels are left as they are (settings.json)"); return; }
            if (!System.IO.File.Exists(Path.Combine(Home, "builder", "levelkit.dll"))) { State.Write("No level builder in " + Home + ", new custom levels stay as they are"); return; }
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
                if (!work.HasExited) return; int now = Made(); State.Write("New custom levels: finished, " + (now - before) + " upgraded" + (work.ExitCode == 0 ? "" : ", exit code " + work.ExitCode)); work.Dispose(); work = null; if (now != before) Refresh(); else quiet = Time.unscaledTime + 60; return;
            }
            if (Time.unscaledTime < quiet) return; int n = Count(Levels, Home); if (n == 0) return;
            before = Made(); var b = Path.Combine(Home, "builder"); var game = IPA.Utilities.UnityGame.InstallPath;
            var p = new System.Diagnostics.ProcessStartInfo("dotnet", "\"" + Path.Combine(b, "levelkit.dll") + "\" custom -new -style \"" + Path.Combine(b, "ref", "official-style.json") + "\"") { UseShellExecute = false, CreateNoWindow = true, WorkingDirectory = b };
            p.EnvironmentVariables["BS_GAME"] = game.TrimEnd('\\'); p.EnvironmentVariables["LEVELUP_PAUSE"] = Playing; p.EnvironmentVariables["DOTNET_PROCESSOR_COUNT"] = Math.Max(2, Environment.ProcessorCount / 4).ToString();
            work = System.Diagnostics.Process.Start(p); try { work.PriorityClass = System.Diagnostics.ProcessPriorityClass.Idle; } catch (Exception) { }
            State.Write("New custom levels: upgrading " + n + " in the background");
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
                try { Look(); } catch (Exception e) { State.WriteError("New custom levels: " + e.Message + (e is System.ComponentModel.Win32Exception ? ". Is the .NET Runtime installed?" : "")); if (++fails >= 3) enabled = false; next = Time.unscaledTime + 60; }
            }
        }
    }
}
