using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Newtonsoft.Json.Linq;

namespace LevelUp
{
    public class Step { public string File; public float Speed, Offset; public int Notes, Walls, Bombs; }
    public class Made { public readonly Dictionary<string, Dictionary<BeatmapDifficulty, SortedDictionary<int, Step>>> Tabs = new Dictionary<string, Dictionary<BeatmapDifficulty, SortedDictionary<int, Step>>>(); }
    // One version of a level: the tab it comes from (LU or RX), the difficulty and the speed.
    public class Pick
    {
        public string Tab; public BeatmapDifficulty Diff; public int Percent;
        public string Name { get { return (Tab == "RX" ? "Remix " : "") + Label(Diff) + " " + Percent + "%"; } }
        public static string Label(BeatmapDifficulty d) { return d == BeatmapDifficulty.ExpertPlus ? "Expert+" : d.ToString(); }
        public bool Same(Pick o) { return o.Tab == Tab && o.Diff == Diff && o.Percent == Percent; }
    }

    // The levels, and what the player chose. No Unity in here, so the tests can run all of it outside the game.
    public static class Store
    {
        public const int MaxFavourites = 5, LeastLife = 100, MostLife = 500, LifeStep = 50, LeastSpeed = 50, SpeedStep = 5, FirstSpeed = 80;
        public static Action<string> Write = s => { }, WriteError = s => { };
        public static readonly Dictionary<string, Made> Levels = new Dictionary<string, Made>();
        static readonly Dictionary<string, List<WeakReference<BeatmapLevel>>> seen = new Dictionary<string, List<WeakReference<BeatmapLevel>>>();
        static readonly Dictionary<string, List<Pick>> favourites = new Dictionary<string, List<Pick>>();
        static JObject mine = new JObject(); static string mineFile, read;

        public static void Load(string folder)
        {
            Levels.Clear(); seen.Clear(); favourites.Clear(); read = null; mineFile = Path.Combine(folder, "my-choices.json"); mine = new JObject();
            if (File.Exists(mineFile)) try { mine = JObject.Parse(File.ReadAllText(mineFile)); } catch (Exception e) { var aside = mineFile + ".unreadable"; File.Copy(mineFile, aside, true); WriteError("Your choices could not be read and start again, the old file is " + aside + ": " + e.Message); }
            foreach (var f in Part("favourites")) { var l = new List<Pick>(); foreach (var x in (JArray)f.Value) { BeatmapDifficulty d; if (Enum.TryParse((string)x["difficulty"], out d)) l.Add(new Pick { Tab = (string)x["tab"], Diff = d, Percent = (int)x["percent"] }); } favourites[f.Key] = Sort(l); }
            var i = Path.Combine(folder, "index.json"); if (!File.Exists(i)) return;
            foreach (var x in (JArray)JObject.Parse(File.ReadAllText(i))["levels"]) Add((string)x["levelId"], x, folder);
        }
        public static bool LoadSong(string id, string folder) { var i = Path.Combine(folder, "index.json"); if (!File.Exists(i)) return false; Levels.Remove(id); Add(id, JObject.Parse(File.ReadAllText(i)), folder); return Levels.ContainsKey(id); }
        static void Add(string id, JToken x, string folder)
        {
            var m = new Made(); var tabs = x["tabs"] as JObject; if (tabs == null) return; // an index of version 1 has a list here: those levels have to be built again
            foreach (var t in tabs)
            {
                var ds = new Dictionary<BeatmapDifficulty, SortedDictionary<int, Step>>();
                foreach (var d in (JArray)t.Value)
                {
                    var o = new SortedDictionary<int, Step>(); foreach (var s in (JArray)d["steps"]) { var f = Path.Combine(folder, (string)s["file"]); if (File.Exists(f)) o[(int)s["percent"]] = new Step { File = f, Speed = (float)s["speed"], Offset = (float)s["offset"], Notes = (int)s["notes"], Walls = (int)s["walls"], Bombs = (int)s["bombs"] }; }
                    if (o.Count > 0) ds[(BeatmapDifficulty)(int)d["diff"]] = o;
                }
                if (ds.Count > 0) m.Tabs[t.Key] = ds;
            }
            if (m.Tabs.Count > 0) Levels[id] = m;
        }

        // ---- choices ----
        static JObject Part(string name) { var o = mine[name] as JObject; if (o == null) mine[name] = o = new JObject(); return o; }
        static void Keep() { try { File.WriteAllText(mineFile + ".new", mine.ToString()); File.Copy(mineFile + ".new", mineFile, true); File.Delete(mineFile + ".new"); } catch (Exception e) { WriteError("Your choice is not kept: " + e.Message); } }
        public static int Life { get { return FitLife((int?)mine["life"] ?? 100); } set { mine["life"] = FitLife(value); Keep(); } }
        public static bool NoCrouching { get { return (bool?)mine["noCrouching"] ?? false; } set { mine["noCrouching"] = value; Keep(); } }
        public static int FitLife(int v) { return Math.Max(LeastLife, Math.Min(MostLife, (int)Math.Round(v / (double)LifeStep) * LifeStep)); }
        public static int FitSpeed(int v) { return Math.Max(LeastSpeed, Math.Min(100, (int)Math.Round(v / (double)SpeedStep) * SpeedStep)); }
        public static int Speed(string id, string tab, BeatmapDifficulty d) { var o = Part("speed")[id] as JObject; return FitSpeed((int?)(o == null ? null : o[tab + " " + d]) ?? (int?)mine["lastSpeed"] ?? FirstSpeed); }
        public static void SetSpeed(string id, string tab, BeatmapDifficulty d, int v) { var o = Part("speed")[id] as JObject; if (o == null) Part("speed")[id] = o = new JObject(); mine["lastSpeed"] = o[tab + " " + d] = FitSpeed(v); Keep(); Refresh(id); }

        // ---- favourites: of one song, five at most, because the game has five buttons ----
        static List<Pick> Sort(List<Pick> l) { return l.OrderBy(p => p.Tab == "LU" ? 0 : 1).ThenBy(p => p.Diff).ThenBy(p => p.Percent).Take(MaxFavourites).ToList(); }
        // What is stored but not built (a song built again with fewer levels) is kept, and not shown.
        public static List<Pick> Favourites(string id) { List<Pick> l; return favourites.TryGetValue(id, out l) ? l.Where(p => Has(id, p)).ToList() : new List<Pick>(); }
        static bool Has(string id, Pick p) { Made m; Dictionary<BeatmapDifficulty, SortedDictionary<int, Step>> t; SortedDictionary<int, Step> s; return Levels.TryGetValue(id, out m) && m.Tabs.TryGetValue(p.Tab, out t) && t.TryGetValue(p.Diff, out s) && (p.Tab == "LU" && p.Percent == 100 || s.ContainsKey(p.Percent)); }
        public static bool AddFavourite(string id, Pick p) { List<Pick> l; if (!favourites.TryGetValue(id, out l)) l = new List<Pick>(); if (l.Count >= MaxFavourites || l.Any(p.Same) || !Has(id, p)) return false; l = new List<Pick>(l) { new Pick { Tab = p.Tab, Diff = p.Diff, Percent = p.Percent } }; Put(id, l); return true; }
        public static void RemoveFavourite(string id, Pick p) { List<Pick> l; if (favourites.TryGetValue(id, out l)) Put(id, l.Where(x => !x.Same(p)).ToList()); }
        public static bool Full(string id) { List<Pick> l; return favourites.TryGetValue(id, out l) && l.Count >= MaxFavourites; }
        static void Put(string id, List<Pick> l) { favourites[id] = l = Sort(l); if (l.Count == 0) Part("favourites").Remove(id); else Part("favourites")[id] = new JArray(l.Select(p => new JObject { ["tab"] = p.Tab, ["difficulty"] = p.Diff.ToString(), ["percent"] = p.Percent })); Keep(); Refresh(id); }

        // ---- from a button in the game to a version ----
        public static Pick Find(in BeatmapKey k) { return k.levelId == null ? null : Find(k.levelId, k.characteristic, k.difficulty); }
        public static Pick Find(string id, BeatmapCharacteristic c, BeatmapDifficulty d)
        {
            Made m; var t = LevelUp.Tabs.Of(c); if (t == null || id == null || !Levels.TryGetValue(id, out m)) return null;
            if (t == "FAV") { var l = Favourites(id); return (int)d < l.Count ? l[(int)d] : null; }
            Dictionary<BeatmapDifficulty, SortedDictionary<int, Step>> x; return m.Tabs.TryGetValue(t, out x) && x.ContainsKey(d) ? new Pick { Tab = t, Diff = d, Percent = Speed(id, t, d) } : null;
        }
        // Null: the level's own map. Only LU at 100% may be that; a speed that was not built gives the nearest one that was.
        public static Step StepOf(string id, Pick p) { var s = Levels[id].Tabs[p.Tab][p.Diff]; Step e; if (p.Tab == "LU" && p.Percent == 100) return null; if (s.TryGetValue(p.Percent, out e)) return e; return s.OrderBy(x => Math.Abs(x.Key - p.Percent)).First().Value; }
        public static BeatmapKey Own(in BeatmapKey k, Pick p) { return new BeatmapKey(k.levelId, k.gameplayType, BeatmapCharacteristic.Standard, p.Diff); }
        static string Now(in BeatmapKey k) { var p = Find(k); return k.levelId + " " + (p == null ? "" : p.Name) + (NoCrouching ? " no crouching" : ""); }
        public static bool Stale(in BeatmapKey k) { return read != Now(k); }
        public static string TextOf(in BeatmapKey k, Pick p) { read = Now(k); Write("Loading " + read); var s = StepOf(k.levelId, p); return s == null ? null : Finish(File.ReadAllText(s.File)); }
        public static string Finish(string map) { if (!NoCrouching || map == null) return map; try { return Crouch.Remove(map); } catch (Exception e) { WriteError("Crouch walls stay: " + e.Message); return map; } }

        // ---- names ----
        public static Dictionary<BeatmapDifficulty, string> NamesFor(string id, BeatmapCharacteristic c) { if (id == null || LevelUp.Tabs.Of(c) != "FAV") return null; var l = Favourites(id); var r = new Dictionary<BeatmapDifficulty, string>(); for (int i = 0; i < l.Count; i++) r[(BeatmapDifficulty)i] = l[i].Name; return r; }
        public static Dictionary<BeatmapDifficulty, string> TitleFor(string id, BeatmapCharacteristic c, BeatmapDifficulty d) { var p = Find(id, c, d); return p == null ? null : new Dictionary<BeatmapDifficulty, string> { { d, p.Name } }; }

        // ---- the tabs in the level the game holds: block speed, distance and counts of what is picked ----
        public static void AddTabs(BeatmapLevel b)
        {
            if (b == null || b.levelID == null || !Levels.ContainsKey(b.levelID) || LevelUp.Tabs.Own.Count == 0) return; Fill(b);
            List<WeakReference<BeatmapLevel>> l; if (!seen.TryGetValue(b.levelID, out l)) seen[b.levelID] = l = new List<WeakReference<BeatmapLevel>>(); BeatmapLevel q; l.RemoveAll(w => !w.TryGetTarget(out q) || ReferenceEquals(q, b)); l.Add(new WeakReference<BeatmapLevel>(b));
        }
        static void Refresh(string id) { List<WeakReference<BeatmapLevel>> l; BeatmapLevel b; if (id != null && seen.TryGetValue(id, out l)) foreach (var w in l) if (w.TryGetTarget(out b)) Fill(b); }
        static void Fill(BeatmapLevel b)
        {
            foreach (var t in LevelUp.Tabs.Own) for (int i = 0; i < 5; i++)
            {
                var d = (BeatmapDifficulty)i; if (b.GetDifficultyBeatmapData(GameplayType.BeatSaber, t.Value, d) != null) b.RemoveBeatmapBasicData(GameplayType.BeatSaber, t.Value, d);
                var p = Find(b.levelID, t.Value, d); if (p == null) continue; var x = b.GetDifficultyBeatmapData(GameplayType.BeatSaber, BeatmapCharacteristic.Standard, p.Diff); if (x == null) continue; var s = StepOf(b.levelID, p);
                b.AddBeatmapBasicData(GameplayType.BeatSaber, t.Value, d, s == null ? x : new BeatmapBasicData(s.Speed, s.Offset, x.environmentName, x.beatmapColorScheme, s.Notes, s.Notes, s.Walls, s.Bombs, x.mappers, x.lighters));
            }
        }
    }

    // Takes out the walls the player has to crouch under, and no others. A wall counts when it hangs at head height without touching the floor
    // and leaves no room to stand in the two middle lanes, alone or together with a wall beside it at the same moment.
    public static class Crouch
    {
        // The game puts a wall's bottom at 0.1 m + 0.6 m a row: rows 1 and 2 are at chest and head height. From row 3 (1.9 m) it passes over the head, so it stays.
        class W { public double B, E; public int X, Y, Wide, High; public JToken At; public bool Overhead { get { return Y >= 1 && Y <= 2 && Y + High >= 3; } } public bool Covers(int lane) { return X <= lane && lane < X + Wide; } }
        public static int Removed;
        public static string Remove(string map)
        {
            Removed = 0; var o = JObject.Parse(map); var walls = new List<W>(); var v2 = o["_obstacles"] as JArray; var list = v2 ?? o["obstacles"] as JArray; if (list == null) return map; var data = o["obstaclesData"] as JArray;
            foreach (var w in list)
            {
                W x; if (v2 != null) { int type = N(w, "_type"); if (type > 1) continue; x = new W { B = D(w, "_time"), E = D(w, "_duration"), X = N(w, "_lineIndex"), Y = type == 1 ? 2 : 0, Wide = N(w, "_width"), High = type == 1 ? 3 : 5 }; }
                else { var s = data == null ? w : data[N(w, "i")]; x = new W { B = D(w, "b"), E = D(s, "d"), X = N(s, "x"), Y = N(s, "y"), Wide = N(s, "w"), High = N(s, "h") }; }
                if (x.Wide <= 0 || x.X < -50 || x.X > 50 || x.Wide > 50) continue; /* walls of other mods, with places of their own */ x.E = x.B + Math.Abs(x.E); x.At = w; walls.Add(x);
            }
            var go = walls.Where(w => w.Overhead && (w.Covers(1) || w.Covers(2)) && new[] { 1, 2 }.All(l => w.Covers(l) || walls.Any(q => q != w && q.Covers(l) && q.B < w.E && q.E > w.B && (q.Overhead || q.Y == 0 && q.High >= 3)))).ToList();
            if (go.Count == 0) return map; foreach (var w in go) w.At.Remove(); Removed = go.Count; return o.ToString(Newtonsoft.Json.Formatting.None);
        }
        static double D(JToken t, string k) { return (double?)t[k] ?? 0; }
        static int N(JToken t, string k) { return (int)((double?)t[k] ?? 0); }
    }
}
