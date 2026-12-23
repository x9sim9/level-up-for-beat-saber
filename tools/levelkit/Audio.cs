using NVorbis; using System.Numerics;
namespace LevelKit;
// How strongly something is hit at each moment (100 steps a second), and how loud the song is.
public class Audio {
  public double Seconds; double[] on, loud; double top, loudTop;
  public static Audio Load(string p) {
    using var v = new VorbisReader(p); int ch = v.Channels, sr = v.SampleRate, hop = sr / 100, N = 1024; var buf = new float[ch * hop]; var ring = new float[N]; var w = Enumerable.Range(0, N).Select(i => .5 - .5 * Math.Cos(2 * Math.PI * i / N)).ToArray();
    var on = new List<double>(); var ld = new List<double>(); var prev = new double[N / 2]; var c = new Complex[N]; int n;
    while ((n = v.ReadSamples(buf, 0, buf.Length)) > 0) { int fr = n / ch; Array.Copy(ring, fr, ring, 0, N - fr); double e = 0; for (int i = 0; i < fr; i++) { float s = 0; for (int k = 0; k < ch; k++) s += buf[i * ch + k]; s /= ch; ring[N - fr + i] = s; e += s * s; }
      for (int i = 0; i < N; i++) c[i] = ring[i] * w[i]; Fft(c); double f = 0; for (int i = 1; i < N / 2; i++) { double m = Math.Log(1 + 50 * c[i].Magnitude); if (m > prev[i]) f += m - prev[i]; prev[i] = m; } on.Add(f); ld.Add(Math.Sqrt(e / Math.Max(1, fr))); }
    var a = new Audio { Seconds = on.Count / 100.0, on = new double[on.Count], loud = ld.ToArray() }; double sum = 0; int W = 40; for (int i = 0; i < on.Count; i++) { sum += on[i]; if (i > W) sum -= on[i - W - 1]; a.on[i] = Math.Max(0, on[i] - sum / Math.Min(i + 1, W + 1)); }
    a.top = Math.Max(1e-9, Measure.Pct(a.on, .97)); a.loudTop = Math.Max(1e-9, Measure.Pct(ld, .95)); return a; }
  public static Audio Silent(double s) => new() { Seconds = s, on = new double[(int)(s * 100) + 1], loud = new double[(int)(s * 100) + 1], top = 1, loudTop = 1 };
  public double Hit(double t) { double m = 0; int k = (int)Math.Round(t * 100); for (int i = k - 3; i <= k + 4; i++) if (i >= 0 && i < on.Length) m = Math.Max(m, on[i]); return Math.Min(1.5, m / top); }
  public double Loud(double a, double b) { int i = Math.Max(0, (int)(a * 100)), j = Math.Min(loud.Length, (int)(b * 100)); double s = 0; for (int k = i; k < j; k++) s += loud[k]; return j <= i ? 0 : s / (j - i) / loudTop; }
  static void Fft(Complex[] a) { int n = a.Length; for (int i = 1, j = 0; i < n; i++) { int b = n >> 1; for (; (j & b) != 0; b >>= 1) j ^= b; j ^= b; if (i < j) (a[i], a[j]) = (a[j], a[i]); } for (int l = 2; l <= n; l <<= 1) { var wl = Complex.FromPolarCoordinates(1, -2 * Math.PI / l); for (int i = 0; i < n; i += l) { var w = Complex.One; for (int j = 0; j < l / 2; j++) { var u = a[i + j]; var v = a[i + j + l / 2] * w; a[i + j] = u + v; a[i + j + l / 2] = u - v; w *= wl; } } } }
}
