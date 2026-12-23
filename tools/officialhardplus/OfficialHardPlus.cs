using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using HarmonyLib;
using IPA;
using Newtonsoft.Json.Linq;

namespace OfficialHardPlus
{
    // Adds a Hard+ tab (the game's "Legacy" tab type) to official levels listed in UserData\OfficialHardPlus\index.json.
    // Nothing in the game's own files changes, and Hard+ scores are never sent to a leaderboard.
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
                State.PatchAll(new Harmony("local.officialhardplus"));
                State.Write("Ready: Hard+ for " + string.Join(", ", State.Levels.Keys));
            }
            catch (Exception e) { State.WriteError("Not active, official levels are as usual: " + e); }
        }

        [OnExit]
        public void OnExit() { }
    }

    public class Entry { public string File; public float Speed, Offset; public int Notes, Walls, Bombs; }

    public static class State
    {
        public const BeatmapCharacteristic Tab = BeatmapCharacteristic.Legacy;
        public const BeatmapDifficulty Slot = BeatmapDifficulty.Hard;
        public static Dictionary<string, Entry> Levels = new Dictionary<string, Entry>();
        public static Action<string> Write = s => { };
        public static Action<string> WriteError = s => { };

        public static void Load(string folder)
        {
            Levels.Clear();
            foreach (var x in (JArray)JObject.Parse(System.IO.File.ReadAllText(Path.Combine(folder, "index.json")))["levels"])
            {
                var f = Path.Combine(folder, (string)x["file"]);
                if (System.IO.File.Exists(f))
                    Levels[(string)x["levelId"]] = new Entry { File = f, Speed = (float)x["speed"], Offset = (float)x["offset"], Notes = (int)x["notes"], Walls = (int)x["walls"], Bombs = (int)x["bombs"] };
            }
        }

        public static void PatchAll(Harmony h)
        {
            // The leaderboard guard goes first: if it cannot be placed, no tab is added.
            foreach (var t in new[] { typeof(LeaderboardPatch), typeof(MapPatch), typeof(MapAsyncPatch), typeof(LightsPatch), typeof(LightsAsyncPatch), typeof(ContainsPatch), typeof(TabPatch) })
                h.CreateClassProcessor(t).Patch();
        }

        public static bool Ours(in BeatmapKey k)
        {
            return k.characteristic == Tab && k.difficulty == Slot && k.levelId != null && Levels.ContainsKey(k.levelId);
        }

        public static BeatmapKey Expert(in BeatmapKey k)
        {
            return new BeatmapKey(k.levelId, k.gameplayType, BeatmapCharacteristic.Standard, BeatmapDifficulty.Expert);
        }

        public static void AddTab(BeatmapLevel level)
        {
            Entry e;
            if (level == null || level.levelID == null || !Levels.TryGetValue(level.levelID, out e)) return;
            var x = level.GetDifficultyBeatmapData(GameplayType.BeatSaber, BeatmapCharacteristic.Standard, BeatmapDifficulty.Expert);
            if (x == null || level.GetCharacteristics(GameplayType.BeatSaber).Contains(Tab)) return;
            level.AddBeatmapBasicData(GameplayType.BeatSaber, Tab, Slot, new BeatmapBasicData(e.Speed, e.Offset, x.environmentName, x.beatmapColorScheme,
                e.Notes, e.Notes, e.Walls, e.Bombs, x.mappers, x.lighters));
            Write("Hard+ tab added: " + level.levelID);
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
            try { State.AddTab(__result); } catch (Exception e) { State.WriteError("No Hard+ tab: " + e.Message); }
        }
    }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetBeatmapString")]
    public static class MapPatch
    {
        public static bool Prefix(ref BeatmapKey beatmapKey, ref string __result)
        {
            if (!State.Ours(beatmapKey)) return true;
            __result = File.ReadAllText(State.Levels[beatmapKey.levelId].File); State.Write("Hard+ loaded: " + beatmapKey.levelId); return false;
        }
    }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetBeatmapStringAsync")]
    public static class MapAsyncPatch
    {
        public static bool Prefix(ref BeatmapKey beatmapKey, ref Task<string> __result)
        {
            if (!State.Ours(beatmapKey)) return true;
            __result = Task.FromResult(File.ReadAllText(State.Levels[beatmapKey.levelId].File)); State.Write("Hard+ loaded: " + beatmapKey.levelId); return false;
        }
    }

    // Hard+ uses Expert's own light show.
    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetLightshowString")]
    public static class LightsPatch { public static void Prefix(ref BeatmapKey beatmapKey, out BeatmapKey __state) { __state = beatmapKey; if (State.Ours(beatmapKey)) beatmapKey = State.Expert(beatmapKey); } public static void Postfix(ref BeatmapKey beatmapKey, BeatmapKey __state) { beatmapKey = __state; } }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "GetLightshowStringAsync")]
    public static class LightsAsyncPatch { public static void Prefix(ref BeatmapKey beatmapKey, out BeatmapKey __state) { __state = beatmapKey; if (State.Ours(beatmapKey)) beatmapKey = State.Expert(beatmapKey); } public static void Postfix(ref BeatmapKey beatmapKey, BeatmapKey __state) { beatmapKey = __state; } }

    [HarmonyPatch(typeof(BeatmapLevelDataSO), "ContainsBeatmapData")]
    public static class ContainsPatch { public static bool Prefix(ref BeatmapKey beatmapKey, ref bool __result) { if (!State.Ours(beatmapKey)) return true; __result = true; return false; } }

    [HarmonyPatch(typeof(LeaderboardIdsModel), "TryGetPlatformLeaderboardId")]
    public static class LeaderboardPatch { public static bool Prefix(ref BeatmapKey beatmapKey, ref bool __result) { if (!State.Ours(beatmapKey)) return true; __result = false; return false; } }
}
