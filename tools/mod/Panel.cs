using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using HarmonyLib;
using HMUI;
using TMPro;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace LevelUp
{
    // The parts of the song screen this mod reads.
    public static class Screen
    {
        public static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapLevel> Level = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapLevel>("_beatmapLevel");
        public static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController> Tabs = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapCharacteristicSegmentedControlController>("_beatmapCharacteristicSegmentedControlController");
        public static readonly AccessTools.FieldRef<StandardLevelDetailView, BeatmapDifficultySegmentedControlController> Diffs = AccessTools.FieldRefAccess<StandardLevelDetailView, BeatmapDifficultySegmentedControlController>("_beatmapDifficultySegmentedControlController");
        public static readonly AccessTools.FieldRef<StandardLevelDetailView, GameObject> Buttons = AccessTools.FieldRefAccess<StandardLevelDetailView, GameObject>("_buttonsWrapper");
        public static readonly AccessTools.FieldRef<PracticeViewController, PercentSlider> Slider = AccessTools.FieldRefAccess<PracticeViewController, PercentSlider>("_speedSlider");
        public static readonly MethodInfo ShowCounts = AccessTools.Method(typeof(StandardLevelDetailView), "SetContentForBeatmapData"), Tell = AccessTools.Method(typeof(StandardLevelDetailView), "TriggerEvent");
        public static readonly MethodInfo Fill = AccessTools.GetDeclaredMethods(typeof(StandardLevelDetailView)).First(m => m.Name == "SetContent" && m.GetParameters().Length > 2);
    }

    [HarmonyPatch(typeof(StandardLevelDetailView), "RefreshContent")] public static class PanelPatch
    {
        static bool failed;
        public static void Postfix(StandardLevelDetailView __instance) { if (failed) return; try { Panel.Show(__instance); } catch (Exception e) { failed = true; Store.WriteError("No controls: " + e); } }
    }
    [HarmonyPatch(typeof(PercentSlider), "TextForValue")] public static class PanelTextPatch { public static void Postfix(PercentSlider __instance, float value, ref string __result) { var t = Panel.TextFor(__instance, value); if (t != null) __result = t; } }

    // A picture that can be pressed.
    public class Press : MonoBehaviour, IPointerClickHandler, IPointerEnterHandler, IPointerExitHandler
    {
        public Action Do; public Image Picture; public Color Colour = Color.white; public bool Enabled = true; bool over;
        public void OnPointerClick(PointerEventData e) { if (Enabled && Do != null) try { Do(); } catch (Exception x) { Store.WriteError("Button: " + x); } }
        public void OnPointerEnter(PointerEventData e) { over = true; Paint(); }
        public void OnPointerExit(PointerEventData e) { over = false; Paint(); }
        void OnDisable() { over = false; Paint(); }
        public void Paint() { if (Picture == null) return; var c = Colour; if (!Enabled) c.a *= .3f; else if (over) c = Color.Lerp(c, Color.white, .45f); Picture.color = c; }
    }
    // Keeps something lower (or higher) than the game puts it while this is on, and puts it back when it is off.
    public class Lower : MonoBehaviour
    {
        public RectTransform Row; public float By; float home, set; bool moved;
        void OnEnable() { Move(); }
        void LateUpdate() { Move(); }
        void Move() { if (Row == null) return; float y = Row.anchoredPosition.y; if (moved && Mathf.Abs(y - set) < .01f) return; home = y; set = home - By; moved = true; Row.anchoredPosition = new Vector2(Row.anchoredPosition.x, set); }
        void OnDisable() { if (Row != null && moved && Mathf.Abs(Row.anchoredPosition.y - set) < .01f) Row.anchoredPosition = new Vector2(Row.anchoredPosition.x, home); moved = false; }
    }

    // The controls under the difficulties, on LU, Remix and favourites. One row per control: a new control is one more row, and the buttons move down with it.
    public class Panel
    {
        const float Width = 66, Line = 5.5f, Label = 11, Side = 8, Lead = .8f, Gap = 6;
        // The menu's floor is only a few units below the game's own buttons, and hides what goes through it (seen 2026-12-26). So the whole panel sits higher, on every song:
        // then the tabs stay where they are when another one is chosen. There is room for these rows and no more: put further tick boxes beside "No crouching".
        const float Raise = 7; const int Rows = 3;
        static void Lift(StandardLevelDetailView v) { if (v.GetComponent<Lower>() != null) return; var l = v.gameObject.AddComponent<Lower>(); l.enabled = false; l.Row = (RectTransform)v.transform; l.By = -Raise; l.enabled = true; }
        static readonly Color pink = new Color(1, .38f, .66f), blue = new Color(.35f, .75f, 1), red = new Color(.85f, .13f, .18f), grey = new Color(.38f, .4f, .46f);
        static readonly Dictionary<StandardLevelDetailView, Panel> all = new Dictionary<StandardLevelDetailView, Panel>();
        static readonly Dictionary<StandardLevelDetailView, object[]> last = new Dictionary<StandardLevelDetailView, object[]>();
        readonly StandardLevelDetailView view; GameObject box; Lower lower; PercentSlider speed, life; GameObject speedRow; Press heart, bin, tick; TextMeshProUGUI say; GameObject ask; bool setting; string shown;
        Panel(StandardLevelDetailView v) { view = v; }

        public static void Remember(StandardLevelDetailView v, object[] args) { last[v] = (object[])args.Clone(); }
        public static string TextFor(PercentSlider s, float value) { foreach (var p in all.Values) { if (ReferenceEquals(p.speed, s)) return Store.FitSpeed((int)Math.Round(value * 100)) + "%"; if (ReferenceEquals(p.life, s)) return Store.FitLife((int)Math.Round(value * 100)) + "%"; } return null; }
        public static void Show(StandardLevelDetailView v)
        {
            Lift(v); var l = Screen.Level(v); var c = Screen.Tabs(v).selectedBeatmapCharacteristic; var d = Screen.Diffs(v).selectedDifficulty; var pick = l == null ? null : Store.Find(l.levelID, c, d);
            Panel p; if (!all.TryGetValue(v, out p) || p.box == null) { if (pick == null) return; foreach (var gone in all.Keys.Where(k => k == null).ToList()) { all.Remove(gone); last.Remove(gone); } p = new Panel(v); all[v] = p; p.Make(); }
            p.box.SetActive(pick != null); if (pick != null) p.Set(l.levelID, Tabs.Of(c), pick); else p.CloseAsk();
        }

        void Set(string id, string tab, Pick p)
        {
            var key = id + tab + p.Diff; if (key != shown) { CloseAsk(); shown = key; }
            bool fav = tab == "FAV"; speedRow.SetActive(!fav); bin.gameObject.SetActive(fav); setting = true;
            try { if (!fav) speed.value = p.Percent / 100f; life.value = Store.Life / 100f; } finally { setting = false; }
            var saved = Store.Favourites(id).Any(p.Same); heart.Picture.sprite = Pictures.Icon(saved ? "heart-saved" : "heart-add"); heart.Enabled = !saved && !Store.Full(id); heart.Colour = pink; heart.Paint(); if (saved) heart.Picture.color = pink;
            tick.Picture.sprite = Pictures.Icon(Store.NoCrouching ? "box-ticked" : "box"); tick.Colour = Store.NoCrouching ? blue : Color.white; tick.Paint();
            say.text = fav ? p.Name : saved ? "Saved in favourites" : Store.Full(id) ? "5 favourites saved, delete one first" : "";
        }
        // The screen as the game last filled it, with the favourites as they are now.
        void Again(BeatmapCharacteristic tab, BeatmapDifficulty d) { object[] a; if (!last.TryGetValue(view, out a)) return; a = (object[])a.Clone(); a[3] = d; a[4] = (BeatmapCharacteristic?)tab; Screen.Fill.Invoke(view, a); Screen.Tell.Invoke(view, null); }

        Pick Now(out string id, out BeatmapCharacteristic c, out BeatmapDifficulty d) { var l = Screen.Level(view); c = Screen.Tabs(view).selectedBeatmapCharacteristic; d = Screen.Diffs(view).selectedDifficulty; id = l == null ? null : l.levelID; return id == null ? null : Store.Find(id, c, d); }
        void Speed(float x) { if (setting) return; string id; BeatmapCharacteristic c; BeatmapDifficulty d; var p = Now(out id, out c, out d); var t = Tabs.Of(c); int v = Store.FitSpeed((int)Math.Round(x * 100)); if (p == null || t == "FAV" || v == p.Percent) return; Store.SetSpeed(id, t, d, v); p.Percent = v; Set(id, t, p); Screen.ShowCounts.Invoke(view, null); }
        void Life(float x) { if (setting) return; int v = Store.FitLife((int)Math.Round(x * 100)); if (v != Store.Life) Store.Life = v; }
        void Tick() { Store.NoCrouching = !Store.NoCrouching; string id; BeatmapCharacteristic c; BeatmapDifficulty d; var p = Now(out id, out c, out d); if (p != null) Set(id, Tabs.Of(c), p); }
        void Heart() { string id; BeatmapCharacteristic c; BeatmapDifficulty d; var p = Now(out id, out c, out d); if (p != null && Store.AddFavourite(id, p)) { Store.Write("Favourite saved: " + id + " " + p.Name); Again(c, d); } }
        void Bin()
        {
            string id; BeatmapCharacteristic c; BeatmapDifficulty d; var p = Now(out id, out c, out d); if (p == null || Tabs.Of(c) != "FAV") return;
            Ask("Are you sure you want to delete " + p.Name + "?", () =>
            {
                Store.RemoveFavourite(id, p); Store.Write("Favourite deleted: " + id + " " + p.Name); int left = Store.Favourites(id).Count;
                if (left > 0) Again(c, (BeatmapDifficulty)Math.Min((int)d, left - 1)); else Again(Tabs.Own[p.Tab == "RX" ? "RX" : "LU"], p.Diff);
            });
        }

        // ---- making it ----
        void Make()
        {
            var row = (RectTransform)Screen.Diffs(view).transform; var at = row.localPosition; box = New("LevelUpControls", row.parent, Width, Rows * Line); box.AddComponent<LayoutElement>().ignoreLayout = true; var r = (RectTransform)box.transform; r.pivot = new Vector2(.5f, 1);
            r.localPosition = new Vector3(at.x + (.5f - row.pivot.x) * row.rect.width, at.y - row.pivot.y * row.rect.height - Lead, at.z);
            // Speed and life have the same shape: name, slider, room for a button at the end.
            speedRow = New("Speed", box.transform, Width, Line, 0, 0); speed = SliderIn(speedRow.transform, "Speed", Store.LeastSpeed, 100, Store.SpeedStep, Speed); heart = Button(speedRow.transform, "heart-add", 5f, Width - 3.4f, Heart, "Save this difficulty and speed as a favourite");
            bin = Button(box.transform, "bin", 5f, Width - 3.4f, Bin, "Delete this favourite"); say = Text(box.transform, "", 3, Width - 9, Line, 0, 0, TextAlignmentOptions.MidlineLeft); 
            var lifeRow = New("Life", box.transform, Width, Line, 0, -Line); life = SliderIn(lifeRow.transform, "Life", Store.LeastLife, Store.MostLife, Store.LifeStep, Life);
            var crouch = New("Crouch", box.transform, Width, Line, 0, -2 * Line); tick = Button(crouch.transform, "box", 4.2f, 3, Tick, "Takes out the walls above you that make you crouch. Other walls stay."); Text(crouch.transform, "No crouching", 3.4f, 25, Line, 6.6f, 0, TextAlignmentOptions.MidlineLeft);
            // The words can be pressed too: the box alone is a small target with a saber.
            var words = Picture(crouch.transform, "button", 21, Line, 6, 0); words.color = new Color(0, 0, 0, 0); words.gameObject.AddComponent<Press>().Do = Tick;
            var s = (RectTransform)say.transform; s.SetParent(crouch.transform, false); Place(s, 30, Line, Width - 30, 0); say.alignment = TextAlignmentOptions.MidlineRight; say.color = new Color(1, 1, 1, .7f);
            lower = box.AddComponent<Lower>(); lower.enabled = false; lower.Row = (RectTransform)Screen.Buttons(view).transform; lower.By = Rows * Line + Lead - Gap; lower.enabled = true; OwnCanvas(lower.Row.gameObject);
            // The sliders wrote their first text before they were ours.
            setting = true; try { speed.value = Store.LeastSpeed / 100f; life.value = Store.MostLife / 100f; } finally { setting = false; }
            Store.Write("Controls made: difficulties " + row.rect + " at " + at + ", buttons " + lower.Row.rect + " at " + lower.Row.anchoredPosition + " in " + lower.Row.parent.name + ", screen " + ((RectTransform)view.transform).rect);
        }
        // The game only takes a press that lies inside the panel's own rectangle (VRGraphicRaycaster.RaycastCanvas), and the buttons now sit below it: seen, but dead (2026-12-26).
        // So the row of buttons gets a canvas and a raycaster of its own, as each of the game's panels has.
        static void OwnCanvas(GameObject row)
        {
            if (row.GetComponent<Canvas>() != null) return; var from = row.GetComponentsInParent<BaseRaycaster>(true).First(x => x.GetType().Name == "VRGraphicRaycaster"); var old = from.GetComponent<Canvas>();
            bool on = row.activeSelf; row.SetActive(false);
            try
            {
                var c = row.AddComponent<Canvas>(); c.additionalShaderChannels = old.additionalShaderChannels; c.overrideSorting = false; var ray = row.AddComponent(from.GetType());
                foreach (var f in new[] { "_physicsRaycaster", "_blockingMask" }) AccessTools.Field(from.GetType(), f).SetValue(ray, AccessTools.Field(from.GetType(), f).GetValue(from)); AccessTools.Field(from.GetType(), "_canvas").SetValue(ray, c);
            }
            finally { row.SetActive(on); }
        }
        static GameObject New(string name, Transform parent, float w, float h) { var o = new GameObject(name, typeof(RectTransform)) { layer = 5 }; o.transform.SetParent(parent, false); ((RectTransform)o.transform).anchorMin = ((RectTransform)o.transform).anchorMax = new Vector2(.5f, .5f); ((RectTransform)o.transform).sizeDelta = new Vector2(w, h); return o; }
        static GameObject New(string name, Transform parent, float w, float h, float x, float y) { var o = New(name, parent, w, h); Place((RectTransform)o.transform, w, h, x, y); return o; }
        // From the top left corner of the parent; y goes down as a negative number.
        static void Place(RectTransform r, float w, float h, float x, float y) { r.anchorMin = r.anchorMax = r.pivot = new Vector2(0, 1); r.sizeDelta = new Vector2(w, h); r.anchoredPosition = new Vector2(x, y); r.localScale = Vector3.one; r.localRotation = Quaternion.identity; }
        TextMeshProUGUI Text(Transform parent, string text, float size, float w, float h, float x, float y, TextAlignmentOptions how)
        {
            var t = BeatSaberMarkupLanguage.BeatSaberUI.CreateCurvedUIText<CurvedTextMeshPro>((RectTransform)parent, text); Place(t.rectTransform, w, h, x, y); t.fontSize = size; t.alignment = how; t.enableWordWrapping = false; t.overflowMode = TextOverflowModes.Ellipsis; t.raycastTarget = false; return t;
        }
        PercentSlider SliderIn(Transform row, string label, int least, int most, int step, Action<float> changed)
        {
            Text(row, label, 3.4f, Label, Line, 1, 0, TextAlignmentOptions.MidlineLeft);
            var from = Resources.FindObjectsOfTypeAll<PracticeViewController>().Select(p => Screen.Slider(p)).First(p => p != null); var s = UnityEngine.Object.Instantiate(from, row, false); s.name = label + "Slider";
            foreach (var c in s.GetComponentsInChildren<MonoBehaviour>(true)) if (c.GetType().Name.Contains("Localized")) UnityEngine.Object.Destroy(c); Place((RectTransform)s.transform, Width - Label - Side, Line - .2f, Label, -.1f);
            s.minValue = least / 100f; s.maxValue = most / 100f; s.numberOfSteps = (most - least) / step + 1; /* never set interactable: this slider has no buttons and the game's code expects them */ s.valueDidChangeEvent += (q, x) => { try { changed(x); } catch (Exception e) { Store.WriteError(label + ": " + e); } }; return s;
        }
        static Image Picture(Transform parent, string name, float w, float h, float x, float y) { var o = New(name, parent, w, h, x, y); var i = o.AddComponent<ImageView>(); i.material = BeatSaberMarkupLanguage.Utilities.ImageResources.NoGlowMat; i.sprite = Pictures.Icon(name); return i; }
        Press Button(Transform row, string picture, float size, float middle, Action act, string hint)
        {
            var i = Picture(row, picture, size, size, middle - size / 2, -(Line - size) / 2); i.preserveAspect = true; var b = i.gameObject.AddComponent<Press>(); b.Picture = i; b.Do = act; b.Paint();
            try { var h = i.gameObject.AddComponent<HoverHint>(); AccessTools.Field(typeof(HoverHint), "_hoverHintController").SetValue(h, BeatSaberMarkupLanguage.BeatSaberUI.HoverHintController); h.text = hint; } catch (Exception e) { Store.WriteError("No hover text: " + e.Message); } return b;
        }

        // ---- the question before a favourite is deleted ----
        void CloseAsk() { if (ask != null) UnityEngine.Object.Destroy(ask); ask = null; }
        void Ask(string question, Action yes)
        {
            CloseAsk(); var over = (RectTransform)view.transform; ask = New("LevelUpQuestion", over, 200, 120); ask.AddComponent<LayoutElement>().ignoreLayout = true; ask.transform.SetAsLastSibling();
            // A dark sheet behind it takes every press that is not one of the two buttons.
            var sheet = Picture(ask.transform, "button", 200, 120, 0, 0); sheet.color = new Color(0, 0, 0, .6f); var card = Picture(ask.transform, "button", 74, 30, 63, -45); Round(card); card.color = new Color(.09f, .1f, .14f, 1);
            var t = Text(card.transform, question, 4.2f, 66, 14, 4, -3, TextAlignmentOptions.Center); t.enableWordWrapping = true;
            Choice(card.transform, "Cancel", grey, 6, CloseAsk); Choice(card.transform, "Delete", red, 39, () => { CloseAsk(); yes(); });
        }
        static void Round(Image i) { i.type = Image.Type.Sliced; i.pixelsPerUnitMultiplier = 14; }
        void Choice(Transform card, string text, Color colour, float x, Action act) { var i = Picture(card, "button", 29, 8, x, -19); Round(i); var b = i.gameObject.AddComponent<Press>(); b.Picture = i; b.Colour = colour; b.Do = act; b.Paint(); Text(i.transform, text, 4, 29, 8, 0, 0, TextAlignmentOptions.Center); }
    }
}
