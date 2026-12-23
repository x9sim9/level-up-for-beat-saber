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

namespace OfficialHardPlus
{
    // Adds a tab with up to five named steps between Hard and Expert (the game's "Legacy" tab type) to official levels listed in UserData\OfficialHardPlus\index.json.
    // Nothing in the game's own files changes, and their scores are never sent to a leaderboard.
    [Plugin(RuntimeOptions.SingleStartInit)]
    public class Plugin
    {
        [Init]
        public void Init(IPA.Logging.Logger logger)
        {
            State.Write = s => logger.Info(s);
            State.WriteError = s => logger.Error(s);
        }

        [OnStart]
        public void OnStart()
        {
            try
            {
                State.Load(Path.Combine(IPA.Utilities.UnityGame.UserDataPath, "OfficialHardPlus"));
                State.Register(TabIconPatch.Icon);
                State.PatchAll(new Harmony("local.officialhardplus"));
                State.Write("Ready: steps between Hard and Expert for " + string.Join(", ", State.Levels.Keys));
            }
            catch (Exception e) { State.WriteError("Not active, official levels are as usual: " + e); }
        }

        [OnExit]
        public void OnExit() { }
    }

    public class Entry { public string Name, File; public float Speed, Offset; public int Notes, Walls, Bombs; }

    public static class State
    {
        public const BeatmapCharacteristic Tab = BeatmapCharacteristic.Legacy;
        // Some songs have a real Legacy tab (their first maps). Those keep it, and our steps get a tab type of their own, registered with SongCore.
        public const string OwnName = "HardToExpertSteps";
        public static BeatmapCharacteristic? Own;
        static readonly HashSet<string> keepLegacy = new HashSet<string>();
        public static BeatmapCharacteristic TabOf(string levelId) { return keepLegacy.Contains(levelId) ? Own.GetValueOrDefault((BeatmapCharacteristic)(-1)) : Tab; }
        public static Dictionary<string, Dictionary<BeatmapDifficulty, Entry>> Levels = new Dictionary<string, Dictionary<BeatmapDifficulty, Entry>>();
        // Set only while the game writes the difficulty names of one of our tabs.
        public static Dictionary<BeatmapDifficulty, Entry> Naming;
        public static Action<string> Write = s => { };
        public static Action<string> WriteError = s => { };

        public static void Load(string folder)
        {
            Levels.Clear(); keepLegacy.Clear();
            foreach (var x in (JArray)JObject.Parse(System.IO.File.ReadAllText(Path.Combine(folder, "index.json")))["levels"])
            {
                var all = new Dictionary<BeatmapDifficulty, Entry>();
                foreach (var s in (JArray)x["steps"])
                {
                    var f = Path.Combine(folder, (string)s["file"]);
                    if (System.IO.File.Exists(f)) all[(BeatmapDifficulty)(int)s["slot"]] = Read(s, f);
                }
                if (all.Count > 0) { Levels[(string)x["levelId"]] = all; if ((bool?)x["hasLegacy"] == true) keepLegacy.Add((string)x["levelId"]); }
            }
        }

        // SongCore gives tab types it registers the numbers after the game's own six, in order. Without SongCore those songs simply get no extra tab.
        public static void Register(Func<Sprite> icon)
        {
            Own = null; if (keepLegacy.Count == 0) return;
            try
            {
                var c = Type.GetType("SongCore.Collections, SongCore"); if (c == null) throw new Exception("SongCore is not installed");
                Sprite i = null; try { i = icon(); } catch (Exception e) { WriteError("Own tab without a picture: " + e.Message); }
                var all = (System.Collections.IEnumerable)c.GetProperty("customCharacteristics").GetValue(null, null);
                c.GetMethod("RegisterCustomCharacteristic").Invoke(null, new object[] { i, "Steps between Hard and Expert", "Two sabers, steps between Hard and Expert", OwnName, OwnName, false, false, 90 });
                int n = 6; foreach (var x in all) { if (((BeatmapCharacteristicSO)x).serializedName == OwnName) { Own = (BeatmapCharacteristic)n; break; } n++; }
                if (Own == null) throw new Exception("the tab type was not accepted");
            }
            catch (Exception e) { WriteError("No steps for songs with their own Legacy tab: " + e.Message); foreach (var id in keepLegacy) Levels.Remove(id); }
        }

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
            return k.levelId != null && Levels.ContainsKey(k.levelId) && k.characteristic == TabOf(k.levelId) && Levels[k.levelId].ContainsKey(k.difficulty);
        }

        public static string FileOf(in BeatmapKey k)
        {
            var e = Levels[k.levelId][k.difficulty]; Write(e.Name + " loaded: " + k.levelId); return System.IO.File.ReadAllText(e.File);
        }

        public static Dictionary<BeatmapDifficulty, Entry> NamesFor(string levelId, BeatmapCharacteristic tab)
        {
            Dictionary<BeatmapDifficulty, Entry> r; return levelId != null && tab == TabOf(levelId) && Levels.TryGetValue(levelId, out r) ? r : null;
        }

        public static BeatmapKey Expert(in BeatmapKey k)
        {
            return new BeatmapKey(k.levelId, k.gameplayType, BeatmapCharacteristic.Standard, BeatmapDifficulty.Expert);
        }

        public static void AddTab(BeatmapLevel level)
        {
            Dictionary<BeatmapDifficulty, Entry> steps;
            if (level == null || level.levelID == null || !Levels.TryGetValue(level.levelID, out steps)) return;
            var x = level.GetDifficultyBeatmapData(GameplayType.BeatSaber, BeatmapCharacteristic.Standard, BeatmapDifficulty.Expert);
            var tab = TabOf(level.levelID); if (x == null) return;
            if (level.GetCharacteristics(GameplayType.BeatSaber).Contains(tab))
            {
                // Already there: ours from an earlier pass, or one the game made. Never put our maps into a tab of the game.
                if (steps.All(s => { var o = level.GetDifficultyBeatmapData(GameplayType.BeatSaber, tab, s.Key); return o != null && o.notesCount == s.Value.Notes && o.noteJumpMovementSpeed == s.Value.Speed; })) return;
                Levels.Remove(level.levelID); WriteError("No extra tab, the game has its own there: " + level.levelID); return;
            }
            foreach (var s in steps)
            {
                var e = s.Value;
                level.AddBeatmapBasicData(GameplayType.BeatSaber, tab, s.Key, new BeatmapBasicData(e.Speed, e.Offset, x.environmentName, x.beatmapColorScheme,
                e.Notes, e.Notes, e.Walls, e.Bombs, x.mappers, x.lighters));
            }
            Write("Tab added: " + level.levelID + " (" + string.Join(", ", steps.Values.Select(s => s.Name)) + ")");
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

    // Two sabers with an H, and a plain hover text, only on our tab of our levels. A real Legacy tab elsewhere keeps the clock.
    [HarmonyPatch(typeof(IconSegmentedControl), "SetData")]
    public static class TabIconPatch
    {
        static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapLevel> Level = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapLevel>("_beatmapLevel");
        static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController> Tabs = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController>("_beatmapCharacteristicSegmentedControlController");
        static readonly AccessTools.FieldRef<BeatmapCharacteristicSegmentedControlController, IconSegmentedControl> Control = AccessTools.FieldRefAccess<BeatmapCharacteristicSegmentedControlController, IconSegmentedControl>("_segmentedControl");
        static readonly AccessTools.FieldRef<BeatmapCharacteristicSegmentedControlController, List<BeatmapCharacteristic>> Shown = AccessTools.FieldRefAccess<BeatmapCharacteristicSegmentedControlController, List<BeatmapCharacteristic>>("_currentlyAvailableBeatmapCharacteristics");
        static Sprite icon; static bool failed;
        // Which of the tabs being drawn is ours, or -1.
        public static int Place(IconSegmentedControl control, int count)
        {
            var v = SongScreenPatch.View; if (ReferenceEquals(v, null)) return -1;
            var t = Tabs(v); if (ReferenceEquals(t, null) || !ReferenceEquals(Control(t), control)) return -1;
            var l = Level(v); var s = Shown(t); return l == null || s == null || s.Count != count || State.NamesFor(l.levelID, State.TabOf(l.levelID)) == null ? -1 : s.IndexOf(State.TabOf(l.levelID));
        }
        public static void Prefix(IconSegmentedControl __instance, IconSegmentedControl.DataItem[] __0)
        {
            if (failed || __0 == null) return;
            try { int i = Place(__instance, __0.Length); if (i >= 0) __0[i] = new IconSegmentedControl.DataItem(Icon(), "Two sabers, steps between Hard and Expert", true); }
            catch (Exception e) { failed = true; State.WriteError("The tab keeps the game's own icon: " + e.Message); }
        }
        public static byte[] Png()
        {
            using (var s = typeof(TabIconPatch).Assembly.GetManifestResourceStream("OfficialHardPlus.tab-icon.png")) using (var m = new MemoryStream()) { s.CopyTo(m); return m.ToArray(); }
        }
        public static Sprite Icon()
        {
            if (icon != null) return icon;
            var t = new Texture2D(2, 2, TextureFormat.RGBA32, true) { wrapMode = TextureWrapMode.Clamp, hideFlags = HideFlags.HideAndDontSave };
            if (!ImageConversion.LoadImage(t, Png())) throw new Exception("picture not readable");
            icon = Sprite.Create(t, new Rect(0, 0, t.width, t.height), new Vector2(.5f, .5f), 200); icon.name = "TwoSabersH"; icon.hideFlags = HideFlags.HideAndDontSave; State.Write("Two-saber icon with H ready"); return icon;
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
}
