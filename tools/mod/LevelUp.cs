using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Threading.Tasks;
using HarmonyLib;
using HMUI;
using IPA;
using UnityEngine;

namespace LevelUp
{
    // Three tabs on every song it has levels for: LU (the usual difficulties with a speed from 50% to 100%), Remix (a new version of the level)
    // and the player's favourites. The song always plays at full speed. Nothing in the game's own files changes, and scores are never sent.
    [Plugin(RuntimeOptions.SingleStartInit)]
    public class Plugin
    {
        [Init]
        public void Init(IPA.Logging.Logger logger)
        {
            Store.Write = s => logger.Info(s); Store.WriteError = s => logger.Error(s);
            // Before SongCore reads the songs.
            try { NewLevels.Finish(NewLevels.Levels); } catch (Exception e) { Store.WriteError("Old copies stay for now: " + e.Message); }
        }

        [OnStart]
        public void OnStart()
        {
            try
            {
                var folder = Path.Combine(IPA.Utilities.UnityGame.UserDataPath, "LevelUp"); Store.Load(folder); Tabs.Register(Pictures.Icon); Patches.Place(new Harmony("levelup.beatsaber")); CustomSongs.Follow();
                Store.Write(Store.Levels.Count == 0 ? "No official levels built yet. Close the game and run \"Build levels.cmd\" in " + folder : "Ready: " + Store.Levels.Count + " official levels");
            }
            catch (Exception e) { Store.WriteError("Not active, levels are as usual: " + e); }
            try { NewLevels.Start(); } catch (Exception e) { Store.WriteError("New custom levels are not upgraded by themselves: " + e.Message); }
        }

        [OnExit]
        public void OnExit() { }
    }

    public static class Tabs
    {
        public static readonly string[] Names = { "LU", "RX", "FAV" };
        // SongCore's names for them; LevelUpN, H and E belonged to version 1.
        static readonly string[] ids = { "LevelUpSpeed", "LevelUpRemix", "LevelUpFavourites" };
        static readonly string[] hints = { "Level Up: pick a difficulty and a speed", "Remix: a new version of this level", "Your favourites" };
        public static readonly Dictionary<string, BeatmapCharacteristic> Own = new Dictionary<string, BeatmapCharacteristic>();
        public static string Of(BeatmapCharacteristic c) { foreach (var o in Own) if (o.Value == c) return o.Key; return null; }

        // SongCore gives the tab types it registers the numbers after the game's own six, in order.
        public static void Register(Func<string, Sprite> icon)
        {
            Own.Clear(); var c = Type.GetType("SongCore.Collections, SongCore"); if (c == null) throw new Exception("SongCore is not installed");
            for (int k = 0; k < Names.Length; k++)
            {
                Sprite i = null; try { i = icon("tab-icon-" + Names[k]); } catch (Exception e) { Store.WriteError("Tab " + Names[k] + " without a picture: " + e.Message); }
                c.GetMethod("RegisterCustomCharacteristic").Invoke(null, new object[] { i, hints[k], hints[k], ids[k], ids[k], false, false, 89 + k });
                int n = 6; foreach (var x in (System.Collections.IEnumerable)c.GetProperty("customCharacteristics").GetValue(null, null)) { if (((BeatmapCharacteristicSO)x).serializedName == ids[k]) { Own[Names[k]] = (BeatmapCharacteristic)n; break; } n++; }
                if (!Own.ContainsKey(Names[k])) { Own.Clear(); throw new Exception("tab type " + Names[k] + " was not accepted"); }
            }
        }
    }

    public static class Pictures
    {
        static readonly Dictionary<string, Sprite> made = new Dictionary<string, Sprite>();
        public static byte[] Png(string name) { using (var s = typeof(Pictures).Assembly.GetManifestResourceStream("LevelUp." + name + ".png")) using (var m = new MemoryStream()) { s.CopyTo(m); return m.ToArray(); } }
        public static Sprite Icon(string name)
        {
            Sprite i; if (made.TryGetValue(name, out i) && i != null) return i;
            var t = new Texture2D(2, 2, TextureFormat.RGBA32, true) { wrapMode = TextureWrapMode.Clamp, hideFlags = HideFlags.HideAndDontSave }; if (!ImageConversion.LoadImage(t, Png(name))) throw new Exception("picture not readable: " + name);
            bool round = name == "button"; i = Sprite.Create(t, new Rect(0, 0, t.width, t.height), new Vector2(.5f, .5f), 100, 0, SpriteMeshType.FullRect, round ? new Vector4(50, 50, 50, 50) : Vector4.zero); i.name = "LevelUp " + name; i.hideFlags = HideFlags.HideAndDontSave; made[name] = i; return i;
        }
    }

    public static class Patches
    {
        public static void Place(Harmony h)
        {
            // The leaderboard guard goes first: if it cannot be placed, no tab is added. The tabs go last, so a tab never appears without what it needs.
            foreach (var t in new[] { typeof(LeaderboardPatch), typeof(MapPatch), typeof(MapAsyncPatch), typeof(LightsPatch), typeof(LightsAsyncPatch), typeof(ContainsPatch), typeof(CachePatch), typeof(SameMapPatch), typeof(SongCorePatch), typeof(NamePatch), typeof(SongScreenPatch), typeof(ButtonsPatch), typeof(TitleBarPatch), typeof(LifePatch), typeof(PlayingPatch), typeof(PanelTextPatch), typeof(PanelPatch), typeof(TabPatch) }) h.CreateClassProcessor(t).Patch();
        }
        public static IEnumerable<MethodBase> Both(string method) { yield return AccessTools.Method(typeof(BeatmapLevelDataSO), method); yield return AccessTools.Method(typeof(FileSystemBeatmapLevelData), method); }
    }

    [HarmonyPatch] public static class TabPatch
    {
        public static IEnumerable<MethodBase> TargetMethods() { return typeof(BeatmapLevelExtensions).GetMethods(BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic).Where(m => m.ReturnType == typeof(BeatmapLevel) && (m.Name == "ToRuntime" || m.Name == "ToCensoredRuntime")); }
        public static void Postfix(BeatmapLevel __result) { try { Store.AddTabs(__result); } catch (Exception e) { Store.WriteError("No extra tabs: " + e); } }
    }

    // The map: our file, or at 100% on LU the level's own map. "No crouching" works on the text of either.
    [HarmonyPatch] public static class MapPatch
    {
        public static IEnumerable<MethodBase> TargetMethods() { return Patches.Both("GetBeatmapString"); }
        [HarmonyPriority(Priority.First)] public static bool Prefix(ref BeatmapKey beatmapKey, ref string __result, out BeatmapKey __state) { __state = beatmapKey; var p = Store.Find(beatmapKey); if (p == null) return true; var t = Store.TextOf(beatmapKey, p); if (t == null) { beatmapKey = Store.Own(beatmapKey, p); return true; } __result = t; return false; }
        [HarmonyPriority(Priority.Last)] public static void Postfix(ref BeatmapKey beatmapKey, ref string __result, BeatmapKey __state) { beatmapKey = __state; var p = Store.Find(__state); if (p != null && Store.StepOf(__state.levelId, p) == null) __result = Store.Finish(__result); }
    }
    [HarmonyPatch] public static class MapAsyncPatch
    {
        public static IEnumerable<MethodBase> TargetMethods() { return Patches.Both("GetBeatmapStringAsync"); }
        [HarmonyPriority(Priority.First)] public static bool Prefix(ref BeatmapKey beatmapKey, ref Task<string> __result, out BeatmapKey __state) { __state = beatmapKey; var p = Store.Find(beatmapKey); if (p == null) return true; var t = Store.TextOf(beatmapKey, p); if (t == null) { beatmapKey = Store.Own(beatmapKey, p); return true; } __result = Task.FromResult(t); return false; }
        [HarmonyPriority(Priority.Last)] public static void Postfix(ref BeatmapKey beatmapKey, ref Task<string> __result, BeatmapKey __state) { beatmapKey = __state; var p = Store.Find(__state); if (p != null && Store.StepOf(__state.levelId, p) == null) __result = Later(__result); }
        static async Task<string> Later(Task<string> t) { return Store.Finish(await t); }
    }
    // The light show is always the level's own, of the same difficulty.
    [HarmonyPatch] public static class LightsPatch
    {
        public static IEnumerable<MethodBase> TargetMethods() { return Patches.Both("GetLightshowString"); }
        [HarmonyPriority(Priority.First)] public static void Prefix(ref BeatmapKey beatmapKey, out BeatmapKey __state) { __state = beatmapKey; var p = Store.Find(beatmapKey); if (p != null) beatmapKey = Store.Own(beatmapKey, p); }
        public static void Postfix(ref BeatmapKey beatmapKey, BeatmapKey __state) { beatmapKey = __state; }
    }
    [HarmonyPatch] public static class LightsAsyncPatch
    {
        public static IEnumerable<MethodBase> TargetMethods() { return Patches.Both("GetLightshowStringAsync"); }
        [HarmonyPriority(Priority.First)] public static void Prefix(ref BeatmapKey beatmapKey, out BeatmapKey __state) { __state = beatmapKey; var p = Store.Find(beatmapKey); if (p != null) beatmapKey = Store.Own(beatmapKey, p); }
        public static void Postfix(ref BeatmapKey beatmapKey, BeatmapKey __state) { beatmapKey = __state; }
    }
    [HarmonyPatch] public static class ContainsPatch
    {
        public static IEnumerable<MethodBase> TargetMethods() { return Patches.Both("ContainsBeatmapData"); }
        public static bool Prefix(ref BeatmapKey beatmapKey, ref bool __result) { if (Store.Find(beatmapKey) == null) return true; __result = true; return false; }
    }
    [HarmonyPatch(typeof(LeaderboardIdsModel), "TryGetPlatformLeaderboardId")] public static class LeaderboardPatch { public static bool Prefix(ref BeatmapKey beatmapKey, ref bool __result) { if (Tabs.Of(beatmapKey.characteristic) == null) return true; __result = false; return false; } }

    // The game keeps the last loaded map by its key, and our key is the same at every speed and with or without crouching.
    [HarmonyPatch(typeof(BeatmapDataLoader), "CreateOrGetTransformedBeatmapDataAsync")] public static class CachePatch { [HarmonyPriority(Priority.First)] public static void Prefix(BeatmapDataLoader __instance, BeatmapKey beatmapKey) { if (Store.Find(beatmapKey) != null && Store.Stale(beatmapKey)) __instance.ClearLastUsedBeatmapCache(); } }
    [HarmonyPatch(typeof(BeatmapDataCache), "AreSameBeatmapDataCached")] public static class SameMapPatch
    {
        static readonly FieldInfo key = AccessTools.Field(typeof(BeatmapDataCache.CacheKey), "_beatmapKey");
        public static void Postfix(ref BeatmapDataCache.CacheKey __0, ref bool __result) { if (!__result) return; var k = (BeatmapKey)key.GetValue(__0); if (Store.Find(k) != null && Store.Stale(k)) __result = false; }
    }
    // SongCore keeps the last map too, by song and difficulty. "Not the selected difficulty" is its own way to say: read it again.
    [HarmonyPatch] public static class SongCorePatch
    {
        public static MethodBase TargetMethod() { return AccessTools.Method(AccessTools.TypeByName("SongCore.Hooks.BeatmapLevelCache.BeatmapLevelCache"), "DifficultyMatches"); }
        public static void Postfix(BeatmapKey __0, ref bool __result) { if (Store.Find(__0) != null) __result = false; }
    }

    // ---- names: only favourites have names of their own, on the buttons, the title bar, the pause and the results screens ----
    [HarmonyPatch(typeof(BeatmapDifficultyMethods), "Name")] public static class NamePatch { public static Dictionary<BeatmapDifficulty, string> Now; public static void Postfix(BeatmapDifficulty difficulty, ref string __result) { string n; if (Now != null && Now.TryGetValue(difficulty, out n)) __result = n; } }
    // The buttons do not know their level, so remember it while the song screen fills them.
    [HarmonyPatch] public static class SongScreenPatch
    {
        public static StandardLevelDetailView View;
        public static IEnumerable<MethodBase> TargetMethods() { return typeof(StandardLevelDetailView).GetMethods(BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.DeclaredOnly).Where(m => m.Name == "SetContent" && m.GetParameters().Length > 2 || m.Name == "HandleBeatmapCharacteristicSegmentedControlControllerDidSelectBeatmapCharacteristic"); }
        public static void Prefix(StandardLevelDetailView __instance, object[] __args) { View = __instance; if (__args.Length > 2) Panel.Remember(__instance, __args); }
        public static void Finalizer() { View = null; }
    }
    [HarmonyPatch(typeof(BeatmapDifficultySegmentedControlController), "SetData")] public static class ButtonsPatch
    {
        public static void Prefix() { var v = SongScreenPatch.View; if (ReferenceEquals(v, null)) return; try { var l = Screen.Level(v); NamePatch.Now = l == null ? null : Store.NamesFor(l.levelID, Screen.Tabs(v).selectedBeatmapCharacteristic); } catch (Exception e) { Store.WriteError("No favourite names: " + e.Message); } }
        public static void Finalizer() { NamePatch.Now = null; }
    }
    [HarmonyPatch] public static class TitleBarPatch
    {
        public static MethodBase TargetMethod() { return AccessTools.AsyncMoveNext(AccessTools.Method(typeof(LevelBar), "SetupData")); }
        public static void Prefix(BeatmapLevel ___beatmapLevel, BeatmapCharacteristic ___beatmapCharacteristic, BeatmapDifficulty ___beatmapDifficulty) { NamePatch.Now = ___beatmapLevel == null ? null : Store.TitleFor(___beatmapLevel.levelID, ___beatmapCharacteristic, ___beatmapDifficulty); }
        public static void Finalizer() { NamePatch.Now = null; }
    }

    // ---- life ----
    // Which song is played: only our tabs get the longer life.
    [HarmonyPatch] public static class PlayingPatch
    {
        public static float Life = 1;
        public static MethodBase TargetMethod() { return AccessTools.GetDeclaredConstructors(typeof(GameplayCoreSceneSetupData)).First(c => c.GetParameters().Length > 5); }
        public static void Postfix(GameplayCoreSceneSetupData __instance) { var k = __instance.beatmapKey; Life = Tabs.Of(k.characteristic) == null ? 1 : Store.Life / 100f; if (Life > 1) Store.Write("Life " + Store.Life + "%"); }
    }
    // The bar shrinks slower: 200% takes twice the damage. What good cuts give stays the same. "4 lives" and "1 life" keep their own rules.
    [HarmonyPatch(typeof(GameEnergyCounter), "ProcessEnergyChange")] public static class LifePatch { public static void Prefix(GameEnergyCounter __instance, ref float energyChange) { energyChange = Damage(energyChange, PlayingPatch.Life, __instance.energyType == GameplayModifiers.EnergyType.Bar && !__instance.instaFail); } public static float Damage(float change, float life, bool bar) { return change < 0 && bar && life > 1 ? change / life : change; } }

    // Custom songs: their Level Up files stand in a folder "levelup" next to the song's own files.
    public static class CustomSongs
    {
        public static void Follow()
        {
            var t = Type.GetType("SongCore.Loader, SongCore"); var e = t.GetEvent("SongsLoadedEvent", BindingFlags.Static | BindingFlags.Public); var f = AccessTools.Field(t, "SongsLoadedEvent");
            var d = Delegate.CreateDelegate(e != null ? e.EventHandlerType : f.FieldType, typeof(CustomSongs).GetMethod("Loaded")); if (e != null) e.AddEventHandler(null, d); else f.SetValue(null, Delegate.Combine((Delegate)f.GetValue(null), d));
        }
        public static void Loaded(object loader, System.Collections.Concurrent.ConcurrentDictionary<string, BeatmapLevel> songs)
        {
            int n = 0; foreach (var s in songs) try { if (Store.LoadSong(s.Value.levelID, Path.Combine(s.Key, "levelup"))) { Store.AddTabs(s.Value); n++; } } catch (Exception e) { Store.WriteError("No Level Up tabs for " + s.Key + ": " + e.Message); } Store.Write("Custom songs with Level Up tabs: " + n);
        }
    }
}
