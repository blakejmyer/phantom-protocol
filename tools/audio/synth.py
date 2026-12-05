"""Tiny offline synthesiser used to build every sound in the game.

Pure numpy, no samples: each instrument is a few oscillators, an envelope
and an FFT-domain filter. Tracks are rendered into a loop buffer whose
reverb tail is folded back onto its start, so the exported OGG loops with
no seam.
"""
import os
import subprocess
import wave

import numpy as np

SR = 32000
RNG = np.random.default_rng(1995)


# ----------------------------------------------------------------- basics --

def n_samples(sec):
    return max(int(round(sec * SR)), 1)


def tgrid(sec):
    return np.arange(n_samples(sec)) / SR


def midi(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


NOTE_IDX = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def nn(name):
    """'D3', 'F#4', 'Bb2' -> midi number."""
    i = 1
    v = NOTE_IDX[name[0]]
    while name[i] in "#b":
        v += 1 if name[i] == "#" else -1
        i += 1
    return v + 12 * (int(name[i:]) + 1)


def hz(x):
    return midi(nn(x)) if isinstance(x, str) else midi(x)


def env_adsr(n, a, d, s, r, curve=1.0):
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    a_n = min(a_n, n)
    r_n = min(r_n, max(n - a_n, 0))
    d_n = min(d_n, max(n - a_n - r_n, 0))
    s_n = n - a_n - d_n - r_n
    parts = []
    if a_n:
        parts.append(np.linspace(0, 1, a_n, endpoint=False))
    if d_n:
        parts.append(s + (1 - s) * np.exp(-np.linspace(0, 5, d_n)))
    if s_n:
        parts.append(np.full(s_n, s if d_n else 1.0))
    if r_n:
        start = parts[-1][-1] if parts and len(parts[-1]) else 1.0
        parts.append(start * np.linspace(1, 0, r_n) ** 1.6)
    e = np.concatenate(parts) if parts else np.zeros(n)
    if len(e) < n:
        e = np.pad(e, (0, n - len(e)))
    return e[:n] ** curve


def env_exp(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def fade(x, a=0.004, r=0.01):
    x = np.array(x, dtype=np.float64)
    a_n = min(int(a * SR), len(x) // 2)
    r_n = min(int(r * SR), len(x) // 2)
    if a_n:
        x[:a_n] *= np.linspace(0, 1, a_n)
    if r_n:
        x[-r_n:] *= np.linspace(1, 0, r_n)
    return x


# ------------------------------------------------------------ oscillators --

def phase(freq, n):
    if np.isscalar(freq):
        return np.arange(n) * (freq / SR)
    return np.cumsum(freq) / SR


def osc(kind, freq, n, ph=0.0):
    p = phase(freq, n) + ph
    if kind == "sine":
        return np.sin(2 * np.pi * p)
    if kind == "tri":
        return 2 * np.abs(2 * (p % 1.0) - 1) - 1
    if kind == "saw":
        return _blsaw(p, freq)
    if kind == "square":
        return _blsaw(p, freq) - _blsaw(p + 0.5, freq)
    if kind == "pulse":
        return _blsaw(p, freq) - _blsaw(p + 0.25, freq)
    raise ValueError(kind)


def _blsaw(p, freq):
    """Saw with polyBLEP smoothing so high notes do not alias harshly."""
    t = p % 1.0
    y = 2.0 * t - 1.0
    dt = (freq / SR) if np.isscalar(freq) else np.maximum(freq / SR, 1e-6)
    lo = t < dt
    hi = t > 1.0 - dt
    tl = np.where(lo, t / dt, 0.0)
    th = np.where(hi, (t - 1.0) / dt, 0.0)
    y = y - np.where(lo, tl + tl - tl * tl - 1.0, 0.0)
    y = y - np.where(hi, th * th + th + th + 1.0, 0.0)
    return y


def noise(n):
    return RNG.uniform(-1, 1, n)


def fm(freq, n, ratio=2.0, index=2.0, idx_tau=0.3, fb=0.0):
    t = np.arange(n) / SR
    idx = index * np.exp(-t / idx_tau) if idx_tau else index
    mod = np.sin(2 * np.pi * freq * ratio * t)
    return np.sin(2 * np.pi * freq * t + idx * mod + fb * mod * mod)


# ---------------------------------------------------------------- filters --

def _spec(x):
    n = len(x)
    size = 1
    while size < n:
        size *= 2
    return np.fft.rfft(x, size), np.fft.rfftfreq(size, 1.0 / SR), n


def lp(x, cutoff, order=2):
    X, f, n = _spec(x)
    g = 1.0 / np.sqrt(1.0 + (f / max(cutoff, 1.0)) ** (2 * order))
    return np.fft.irfft(X * g)[:n]


def hp(x, cutoff, order=2):
    X, f, n = _spec(x)
    r = (f / max(cutoff, 1.0)) ** (2 * order)
    g = np.sqrt(r / (1.0 + r))
    return np.fft.irfft(X * g)[:n]


def bp(x, center, q=4.0):
    X, f, n = _spec(x)
    ff = np.maximum(f, 1e-3)
    g = 1.0 / np.sqrt(1.0 + (q * (ff / center - center / ff)) ** 2)
    return np.fft.irfft(X * g)[:n]


def sweep_lp(x, f0, f1, curve=1.0, order=2, steps=8):
    """Lowpass whose cutoff glides from f0 to f1: crossfade of fixed filters."""
    n = len(x)
    k = np.linspace(0, 1, n) ** curve
    out = np.zeros(n)
    cuts = [f0 * (f1 / f0) ** (i / (steps - 1)) for i in range(steps)]
    pos = k * (steps - 1)
    for i, c in enumerate(cuts):
        w = np.clip(1.0 - np.abs(pos - i), 0.0, 1.0)
        if w.max() > 0:
            out += lp(x, c, order) * w
    return out


def sweep_bp(x, f0, f1, q=3.0, curve=1.0, steps=8):
    n = len(x)
    k = np.linspace(0, 1, n) ** curve
    out = np.zeros(n)
    pos = k * (steps - 1)
    for i in range(steps):
        w = np.clip(1.0 - np.abs(pos - i), 0.0, 1.0)
        out += bp(x, f0 * (f1 / f0) ** (i / (steps - 1)), q) * w
    return out


def trim(x, db=-52.0, hold=0.03):
    """Cut the silent tail of a one-shot."""
    a = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
    idx = np.nonzero(a > 10 ** (db / 20.0) * a.max())[0]
    if len(idx) == 0:
        return x
    end = min(len(x), idx[-1] + int(hold * SR))
    return x[:end]


def sat(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive)


def crush(x, bits=6, hold=3):
    q = 2 ** bits
    y = np.round(x * q) / q
    if hold > 1:
        idx = (np.arange(len(y)) // hold) * hold
        y = y[idx]
    return y


# ----------------------------------------------------------------- stereo --

def pan(x, p=0.0):
    """mono -> stereo, p in -1..1 (equal power)."""
    a = (p + 1.0) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1)


def stereo(x):
    return x if x.ndim == 2 else pan(x, 0.0)


def widen(x, ms=11.0, amt=0.6):
    """mono -> stereo with a short Haas-style offset copy."""
    d = int(ms * SR / 1000)
    l = x.copy()
    r = np.concatenate([np.zeros(d), x[:-d]]) if d < len(x) else x.copy()
    return np.stack([l, l * (1 - amt) + r * amt], axis=1)


_IR_CACHE = {}


def _ir(decay, bright, pre):
    key = (decay, bright, pre)
    if key not in _IR_CACHE:
        n = n_samples(decay * 1.6)
        g = np.random.default_rng(7)
        out = []
        for ch in range(2):
            x = g.normal(0, 1, n) * np.exp(-np.arange(n) / (decay * SR / 6.9))
            x = lp(x, bright, 1)
            x = hp(x, 180, 1)
            # sparse early reflections
            er = np.zeros(n)
            for k in range(8):
                i = int((0.007 + 0.011 * k + 0.004 * g.random()) * SR)
                if i < n:
                    er[i] = (0.8 ** k) * (1 if g.random() > 0.4 else -1)
            x = x * 0.5 + er * 0.6
            x = np.concatenate([np.zeros(int(pre * SR)), x])
            out.append(x / np.sqrt(np.sum(x * x)))
        _IR_CACHE[key] = out
    return _IR_CACHE[key]


def reverb(x, decay=2.2, mix=0.3, bright=4200.0, pre=0.02):
    """Convolution reverb with a synthetic IR. Returns a longer stereo buffer."""
    x = stereo(x)
    ir = _ir(decay, bright, pre)
    n = len(x) + len(ir[0]) - 1
    size = 1
    while size < n:
        size *= 2
    out = np.zeros((n, 2))
    for ch in range(2):
        wet = np.fft.irfft(np.fft.rfft(x[:, ch], size) * np.fft.rfft(ir[ch], size))[:n]
        out[:len(x), ch] += x[:, ch] * (1 - mix * 0.5)
        out[:, ch] += wet * mix * 1.6
    return out


def delay(x, time, fb=0.4, mix=0.35, taps=6, damp=3500.0, ping=True):
    x = stereo(x)
    d = int(time * SR)
    out = np.zeros((len(x) + d * taps, 2))
    out[:len(x)] += x
    cur = x.copy()
    for k in range(1, taps + 1):
        cur = np.stack([lp(cur[:, 0], damp, 1), lp(cur[:, 1], damp, 1)], axis=1) * fb
        seg = cur[:, ::-1] if (ping and k % 2 == 1) else cur
        out[d * k:d * k + len(x)] += seg * mix / fb
    return out


# ------------------------------------------------------------ instruments --

def pad(notes, dur, cutoff=900.0, detune=0.08, attack=1.2, release=1.8, kind="saw", bright=0.0):
    """Slow detuned-saw pad chord. Returns stereo."""
    n = n_samples(dur + release)
    out = np.zeros((n, 2))
    for note in notes:
        f = hz(note)
        for ch in range(2):
            v = np.zeros(n)
            for k in range(3):
                dt = 2 ** ((k - 1) * detune / 12 + (ch - 0.5) * 0.03 / 12)
                lfo = 1.0 + 0.0015 * np.sin(2 * np.pi * (0.13 + 0.07 * k) * np.arange(n) / SR + RNG.random() * 6.28)
                v += osc(kind, f * dt * lfo, n, RNG.random())
            out[:, ch] += v / 3
    e = env_adsr(n, attack, 0.3, 0.85, release)
    for ch in range(2):
        y = lp(out[:, ch], cutoff, 2)
        if bright > 0:
            y += hp(out[:, ch], 2500, 1) * bright * 0.15
        out[:, ch] = y * e
    return out / max(len(notes), 1) ** 0.6


def choir(notes, dur, attack=1.5, release=2.0, vowel="a", breath=0.2):
    """Voice-like pad: saws through vowel formants with drift and breath."""
    forms = {"a": [(700, 1.0), (1150, 0.6), (2700, 0.25)], "o": [(450, 1.0), (850, 0.5), (2600, 0.15)],
             "u": [(330, 1.0), (750, 0.35), (2400, 0.1)], "e": [(500, 1.0), (1750, 0.5), (2500, 0.3)]}[vowel]
    n = n_samples(dur + release)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for note in notes:
        f = hz(note)
        for ch in range(2):
            v = np.zeros(n)
            for k in range(4):
                vib = 1.0 + 0.004 * np.sin(2 * np.pi * (4.6 + 0.5 * k) * t + RNG.random() * 6.28) * np.minimum(t / 1.5, 1.0)
                dt = 2 ** ((RNG.random() - 0.5) * 0.24 / 12)
                v += osc("saw", f * dt * vib, n, RNG.random())
            y = np.zeros(n)
            for (cf, g) in forms:
                y += bp(v, cf, 5.0) * g
            y += bp(noise(n), forms[1][0], 2.0) * breath * 0.6
            out[:, ch] += y
    e = env_adsr(n, attack, 0.4, 0.9, release)
    return out * e[:, None] / max(len(notes), 1) ** 0.6 * 0.5


def sub(note, dur, drive=1.4, attack=0.01, release=0.12):
    n = n_samples(dur + release)
    f = hz(note)
    x = osc("sine", f, n) + 0.25 * osc("sine", f * 2, n)
    return sat(x * env_adsr(n, attack, 0.1, 0.9, release), drive)


def bass(note, dur, cutoff=700.0, kind="saw", res=0.0, decay=0.25, release=0.06):
    n = n_samples(dur + release)
    f = hz(note)
    x = osc(kind, f, n) * 0.7 + osc("sine", f, n) * 0.6
    e = env_adsr(n, 0.004, decay, 0.55, release)
    y = sweep_lp(x, cutoff * 3.0, cutoff * 0.6, 0.35, 2, 5)
    if res:
        y += bp(x, cutoff * 1.5, 6) * res
    return sat(y * e, 1.3)


def pluck(note, dur=0.5, cutoff=2600.0, kind="pulse", tau=0.16):
    n = n_samples(dur)
    f = hz(note)
    x = osc(kind, f, n) + 0.5 * osc("saw", f * 1.004, n)
    return fade(sweep_lp(x, cutoff, cutoff * 0.25, 0.4, 2, 5) * env_exp(n, tau), 0.002, 0.02) * 0.6


def bell(note, dur=2.5, ratio=3.5, index=3.0, tau=0.9):
    n = n_samples(dur)
    f = hz(note)
    x = fm(f, n, ratio, index, tau * 0.35) + 0.4 * fm(f * 2.0, n, ratio * 0.5, index * 0.5, tau * 0.2)
    return fade(x * env_exp(n, tau), 0.002, 0.05) * 0.4


def epiano(note, dur=1.6, vel=0.8):
    n = n_samples(dur)
    f = hz(note)
    body = fm(f, n, 1.0, 1.1 * vel, 0.5)
    tine = fm(f, n, 14.0, 0.9 * vel, 0.06) * env_exp(n, 0.12) * 0.35
    trem = 1.0 + 0.12 * np.sin(2 * np.pi * 4.2 * np.arange(n) / SR)
    return fade((body * env_exp(n, 0.9) + tine) * trem, 0.003, 0.06) * 0.5


def koto(note, dur=1.4, bright=1.0):
    """Plucked-string voice (Karplus-ish additive): sharp attack, quick mellowing."""
    n = n_samples(dur)
    f = hz(note)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for h in range(1, 13):
        if f * h > SR * 0.45:
            break
        amp = (1.0 / h) * (1.0 + 0.6 * (h % 3 == 0)) * bright ** (h - 1) ** 0.3
        x += amp * np.sin(2 * np.pi * f * h * (1 + 0.0004 * h * h) * t) * np.exp(-t * (1.6 + 0.9 * h))
    click = hp(noise(n), 2500, 1) * env_exp(n, 0.004) * 0.5
    return fade(x + click, 0.001, 0.03) * 0.5


def kick(dur=0.32, f0=120.0, f1=44.0, punch=1.0, tau=0.12):
    n = n_samples(dur)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.035)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau)
    x += hp(noise(n), 1800, 1) * np.exp(-t / 0.004) * 0.35 * punch
    return fade(sat(x * 1.4, 1.5), 0.0005, 0.02)


def taiko(dur=1.4, f0=92.0, f1=52.0, tau=0.5):
    n = n_samples(dur)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.06)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau)
    x += 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.59) / SR) * np.exp(-t / (tau * 0.4))
    x += bp(noise(n), 240, 1.2) * np.exp(-t / 0.03) * 1.2
    return fade(sat(x, 1.6), 0.0005, 0.05)


def snare(dur=0.22, tone=190.0, tau=0.07, noise_amt=1.0):
    n = n_samples(dur)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * tone * t) * np.exp(-t / 0.045) * 0.6
    x += bp(noise(n), 2400, 0.8) * np.exp(-t / tau) * noise_amt
    return fade(x, 0.0005, 0.02) * 0.8


def rim(dur=0.07):
    n = n_samples(dur)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * 1740 * t) * np.exp(-t / 0.008) + np.sin(2 * np.pi * 820 * t) * np.exp(-t / 0.012) * 0.6
    x += hp(noise(n), 3000, 1) * np.exp(-t / 0.003) * 0.5
    return fade(x, 0.0003, 0.01) * 0.6


def hat(dur=0.05, tau=0.014, bright=7000.0):
    n = n_samples(dur)
    t = np.arange(n) / SR
    x = hp(noise(n), bright, 2) * np.exp(-t / tau)
    return fade(x, 0.0003, 0.01) * 0.5


def shaker(dur=0.09):
    n = n_samples(dur)
    e = np.sin(np.pi * np.arange(n) / n) ** 2
    return bp(noise(n), 5200, 1.5) * e * 0.5


def clang(dur=1.2, base=310.0, tau=0.35, ratios=(1.0, 2.76, 5.4, 8.93, 11.34)):
    n = n_samples(dur)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for i, r in enumerate(ratios):
        x += np.sin(2 * np.pi * base * r * t + RNG.random() * 6) * np.exp(-t / (tau / (1 + i * 0.6))) / (1 + i * 0.5)
    x += hp(noise(n), 1500, 1) * np.exp(-t / 0.006) * 0.6
    return fade(x, 0.0005, 0.05) * 0.4


def tick(freq=2400.0, dur=0.03):
    n = n_samples(dur)
    t = np.arange(n) / SR
    return fade(np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.006), 0.0003, 0.005) * 0.5


def drone(note, dur, cutoff=220.0, wobble=0.07):
    n = n_samples(dur)
    f = hz(note)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for ch in range(2):
        v = np.zeros(n)
        for k in range(4):
            dt = 2 ** ((k - 1.5) * 0.1 / 12)
            v += osc("saw", f * dt, n, RNG.random())
        l = 0.75 + 0.25 * np.sin(2 * np.pi * wobble * t + ch * 1.3)
        out[:, ch] = lp(v / 4, cutoff, 2) * l
    return out


# ------------------------------------------------------------------ track --

class Track:
    """A loop of `beats` beats at `bpm`; events may ring past the end and are
    folded back to the start on export."""

    def __init__(self, bpm, beats, tail=8.0):
        self.bpm = bpm
        self.beats = beats
        self.spb = 60.0 / bpm
        self.len = n_samples(beats * self.spb)
        self.buf = np.zeros((self.len + n_samples(tail), 2))

    def t(self, beat):
        return beat * self.spb

    def add(self, sound, beat, gain=1.0, p=0.0):
        s = stereo(sound) if sound.ndim == 2 else pan(sound, p)
        self._put(s * gain, int(round(self.t(beat) * SR)) % self.len)
        return self

    def _put(self, s, pos):
        # index len(buf) is the same musical moment as len(buf) - len
        while len(s) > 0:
            room = len(self.buf) - pos
            seg = s[:room]
            self.buf[pos:pos + len(seg)] += seg
            s = s[room:]
            pos = len(self.buf) - self.len

    def bus(self):
        return Track(self.bpm, self.beats, (len(self.buf) - self.len) / SR)

    def mix(self, other, gain=1.0):
        """Add a full-length buffer (for example a reverb return) aligned to beat 0."""
        self._put(stereo(np.asarray(other)) * gain, 0)

    def render(self, loop=True):
        out = self.buf[:self.len].copy()
        if loop:
            tail = self.buf[self.len:]
            k = 0
            while k < len(tail):
                seg = tail[k:k + self.len]
                out[:len(seg)] += seg
                k += self.len
            return out
        return self.buf.copy()


def shelf_eq(x, low_db=-4.0, low_f=95.0, high_db=4.0, high_f=2200.0, cut=34.0):
    """Master tone curve: rumble cut, low shelf, high shelf."""
    X, f, n = _spec(x)
    ff = np.maximum(f, 1e-3)
    lo = 10 ** (low_db / 20.0)
    hi = 10 ** (high_db / 20.0)
    g_lo = lo + (1.0 - lo) / (1.0 + (low_f / ff) ** 2)
    g_hi = 1.0 + (hi - 1.0) / (1.0 + (high_f / ff) ** 2)
    r = (ff / cut) ** 4
    return np.fft.irfft(X * g_lo * g_hi * np.sqrt(r / (1.0 + r)))[:n]


def master(x, target=0.89, drive=1.15, low_db=-4.0, high_db=4.0):
    x = stereo(x)
    out = np.zeros_like(x)
    for ch in range(2):
        out[:, ch] = shelf_eq(x[:, ch], low_db, 95.0, high_db)
    peak = np.max(np.abs(out)) + 1e-9
    out = out / peak
    out = np.tanh(out * drive) / np.tanh(drive)
    return out / (np.max(np.abs(out)) + 1e-9) * target


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x * x)) + 1e-9)


def save(path, x, mono=False, quality=4, keep_wav=False):
    """Write x as OGG Vorbis (via ffmpeg)."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.asarray(x)
    if mono and x.ndim == 2:
        x = x.mean(axis=1)
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    wav = path.rsplit(".", 1)[0] + ".wav"
    with wave.open(wav, "wb") as w:
        w.setnchannels(1 if data.ndim == 1 else 2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    if path.endswith(".ogg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(quality), path], check=True)
        if not keep_wav:
            os.remove(wav)
