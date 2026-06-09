"""Synthesized sound effects (numpy DSP -> 16-bit mono WAV @ 22050 Hz)."""
import os
import wave

import numpy as np

SR = 22050


def t(dur):
    return np.linspace(0, dur, int(SR * dur), endpoint=False)


def sine(freq, dur):
    tt = t(dur)
    f = np.asarray(freq) if not np.isscalar(freq) else np.full(tt.shape, freq)
    if f.shape != tt.shape:
        f = np.interp(np.linspace(0, 1, tt.size), np.linspace(0, 1, f.size), f)
    phase = np.cumsum(2 * np.pi * f / SR)
    return np.sin(phase)


def square(freq, dur, duty=0.5):
    s = sine(freq, dur)
    return np.where(s > np.cos(np.pi * duty), 1.0, -1.0) * 0.7


def saw(freq, dur):
    tt = t(dur)
    f = freq if np.isscalar(freq) else np.interp(np.linspace(0, 1, tt.size), np.linspace(0, 1, len(freq)), freq)
    phase = np.cumsum(np.full(tt.shape, f) / SR) if np.isscalar(f) else np.cumsum(f / SR)
    return 2 * (phase % 1.0) - 1.0


def tri(freq, dur):
    return 2 * np.abs(saw(freq, dur)) - 1.0


def noise(dur):
    return np.random.default_rng(hash(dur) % (2**31)).uniform(-1, 1, int(SR * dur))


def env_ar(sig, a=0.005, r=0.1):
    n = sig.size
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e = np.ones(n)
    e[:na] = np.linspace(0, 1, na)
    if nr < n:
        e[n - nr:] = np.linspace(1, 0, nr)
    else:
        e *= np.linspace(1, 0, n)
    return sig * e


def env_exp(sig, k=8.0):
    n = sig.size
    return sig * np.exp(-np.linspace(0, k, n))


def lowpass(sig, cutoff):
    out = np.empty_like(sig)
    c = np.asarray(cutoff) if not np.isscalar(cutoff) else np.full(sig.shape, float(cutoff))
    if c.size != sig.size:
        c = np.interp(np.linspace(0, 1, sig.size), np.linspace(0, 1, c.size), c)
    alpha = np.clip(2 * np.pi * c / SR / (2 * np.pi * c / SR + 1), 0.001, 0.999)
    acc = 0.0
    for i in range(sig.size):
        acc += alpha[i] * (sig[i] - acc)
        out[i] = acc
    return out


def highpass(sig, cutoff):
    return sig - lowpass(sig, cutoff)


def soft_clip(sig, drive=1.0):
    return np.tanh(sig * drive)


def mix(*sigs):
    n = max(s.size for s in sigs)
    out = np.zeros(n)
    for s in sigs:
        out[:s.size] += s
    return out


def seq(*parts):
    """Concatenate (signal, start_time) pairs."""
    end = max(int(st * SR) + s.size for s, st in parts)
    out = np.zeros(end)
    for s, st in parts:
        i = int(st * SR)
        out[i:i + s.size] += s
    return out


def write_wav(path, sig, gain=0.8):
    sig = np.asarray(sig, dtype=np.float64)
    peak = np.max(np.abs(sig)) or 1.0
    sig = sig / peak * gain
    data = (np.clip(sig, -1, 1) * 32767).astype('<i2')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


N = lambda midi: 440.0 * 2 ** ((midi - 69) / 12.0)


def arp(midis, step, wave_fn=tri, dur_each=None, vol=0.5):
    parts = []
    for i, m in enumerate(midis):
        d = dur_each or step * 1.6
        parts.append((env_ar(wave_fn(N(m), d), 0.004, d * 0.6) * vol, i * step))
    return seq(*parts)


# ------------------------------------------------------------------ bank --
def build_all():
    rng = np.random.default_rng(7)
    out = {}

    def swing(p):
        d = 0.13
        n_ = noise(d)
        cut = np.linspace(3800 * p, 500, n_.size)
        return env_ar(lowpass(n_, cut) * 2.2, 0.004, 0.09)
    out['swing_1'] = swing(1.0)
    out['swing_2'] = swing(1.25)
    out['swing_3'] = swing(0.8)

    out['hit_1'] = mix(env_exp(sine(np.linspace(160, 55, 50), 0.1), 9) * 1.0,
                       env_exp(lowpass(noise(0.06), 1800), 14) * 0.6)
    out['hit_2'] = mix(env_exp(sine(np.linspace(190, 70, 50), 0.09), 10),
                       env_exp(lowpass(noise(0.05), 2400), 16) * 0.5)
    out['hit_crit'] = mix(env_exp(sine(np.linspace(220, 60, 60), 0.16), 8) * 1.1,
                          env_exp(mix(sine(880, 0.12), sine(1320, 0.1) * 0.5), 18) * 0.5,
                          env_exp(highpass(noise(0.1), 2000), 12) * 0.45)
    out['hit_metal'] = env_exp(mix(sine(720, 0.18), sine(1083, 0.16) * 0.6, sine(1900, 0.1) * 0.3), 11) * 0.7
    out['dodge'] = env_ar(lowpass(noise(0.2), np.linspace(600, 4200, int(SR * 0.2))) * 1.6, 0.02, 0.1)

    out['step_grass'] = env_ar(lowpass(noise(0.07), 900) * 1.4, 0.004, 0.05)
    out['step_stone'] = env_ar(lowpass(noise(0.05), 2000) * 1.1, 0.002, 0.035)

    out['fire_cast'] = mix(env_ar(saw(np.linspace(170, 420, 80), 0.28), 0.02, 0.18) * 0.5,
                           env_ar(lowpass(noise(0.28), 2600) * (0.6 + 0.4 * sine(31, 0.28)), 0.02, 0.2) * 0.7)
    out['explosion'] = mix(env_exp(lowpass(noise(0.6), np.linspace(3200, 220, int(SR * 0.6))), 5.5) * 1.5,
                           env_exp(sine(np.linspace(110, 38, 90), 0.5), 5) * 1.1)
    out['explosion_big'] = mix(env_exp(lowpass(noise(1.0), np.linspace(3600, 150, int(SR * 1.0))), 4.2) * 1.6,
                               env_exp(sine(np.linspace(90, 30, 120), 0.9), 3.6) * 1.2)
    out['frost_cast'] = mix(env_ar(sine(N(88) * (1 + 0.01 * sine(6, 0.3)), 0.3), 0.03, 0.22) * 0.5,
                            env_ar(highpass(noise(0.3), 3800), 0.05, 0.22) * 0.35,
                            arp([100, 104, 107], 0.05, sine, 0.2, 0.3))
    out['frost_hit'] = mix(env_exp(highpass(noise(0.16), 2600), 13) * 0.9,
                           env_exp(mix(sine(1640, 0.13), sine(2300, 0.1) * 0.5), 16) * 0.5)
    out['arcane_cast'] = env_ar(sine(np.linspace(280, 920, 70), 0.24) *
                                (0.7 + 0.3 * sine(140, 0.24)), 0.01, 0.16) * 0.8
    out['arcane_hit'] = mix(env_exp(square(np.linspace(900, 240, 50), 0.14), 12) * 0.5,
                            env_exp(highpass(noise(0.1), 1500), 14) * 0.5)
    out['shadow_cast'] = env_ar(saw(np.linspace(160, 60, 70), 0.32) *
                                (0.7 + 0.3 * sine(9, 0.32)), 0.03, 0.24) * 0.8
    out['poison_cast'] = seq(*[(env_exp(sine(np.linspace(p, p * 0.6, 30), 0.09), 10) * 0.5, i * 0.055)
                               for i, p in enumerate((340, 460, 300, 520))])
    out['web'] = mix(env_ar(lowpass(noise(0.1), 1600), 0.004, 0.08) * 0.9,
                     env_exp(sine(np.linspace(700, 180, 40), 0.1), 12) * 0.5)
    out['beam'] = env_ar(sine(np.linspace(420, 460, 40), 0.45) * (0.6 + 0.4 * square(33, 0.45)), 0.03, 0.3) * 0.6

    out['heal'] = arp([72, 76, 79, 84], 0.085, sine, 0.3, 0.5)
    out['buff'] = arp([67, 74], 0.07, tri, 0.22, 0.5)
    out['levelup'] = mix(arp([60, 64, 67, 72, 76], 0.09, tri, 0.4, 0.6),
                         env_ar(highpass(noise(0.5), 5000), 0.1, 0.35) * 0.18)
    out['coin'] = env_exp(mix(sine(1230, 0.12), sine(1846, 0.1) * 0.6), 13) * 0.7
    out['chest'] = seq((env_ar(saw(np.linspace(70, 95, 30), 0.16) * 0.5, 0.02, 0.1), 0.0),
                       (env_exp(lowpass(noise(0.08), 900), 12) * 0.8, 0.16),
                       (arp([76, 83], 0.06, sine, 0.18, 0.35), 0.22))
    out['equip'] = mix(env_exp(lowpass(noise(0.07), 1200), 12) * 0.7,
                       env_exp(sine(940, 0.09), 14) * 0.4)
    out['click'] = env_exp(sine(1500, 0.035), 22) * 0.6
    out['hover'] = env_exp(sine(1100, 0.025), 26) * 0.35
    out['open'] = env_ar(lowpass(noise(0.12), np.linspace(800, 3000, int(SR * 0.12))), 0.01, 0.08) * 0.5
    out['close'] = env_ar(lowpass(noise(0.12), np.linspace(3000, 700, int(SR * 0.12))), 0.01, 0.08) * 0.5
    out['error'] = env_ar(square(118, 0.12) * 0.4, 0.005, 0.07)
    out['potion'] = seq((env_exp(sine(np.linspace(300, 200, 30), 0.08), 9) * 0.5, 0.0),
                        (env_exp(sine(np.linspace(340, 230, 30), 0.08), 9) * 0.5, 0.09),
                        (arp([79, 84], 0.05, sine, 0.14, 0.3), 0.18))
    out['eat'] = seq((env_exp(lowpass(noise(0.07), 2600), 10) * 0.8, 0.0),
                     (env_exp(lowpass(noise(0.07), 2200), 10) * 0.7, 0.12))

    out['mon_die_1'] = mix(env_exp(saw(np.linspace(150, 50, 60), 0.32), 6) * 0.8,
                           env_exp(lowpass(noise(0.25), 1100), 8) * 0.6)
    out['mon_die_2'] = mix(env_exp(sine(np.linspace(290, 70, 60), 0.3), 7) * 0.9,
                           env_exp(lowpass(noise(0.3), 700), 7) * 0.7)
    out['boss_roar'] = mix(env_ar(saw(np.linspace(95, 55, 90), 0.85) *
                                  (0.7 + 0.3 * sine(13, 0.85)), 0.05, 0.5) * 1.1,
                           env_ar(lowpass(noise(0.85), 900), 0.08, 0.6) * 0.8)
    out['boss_die'] = mix(env_exp(lowpass(noise(1.4), np.linspace(2800, 120, int(SR * 1.4))), 3.2) * 1.4,
                          env_exp(saw(np.linspace(80, 30, 140), 1.2), 3) * 1.0)
    out['hurt'] = mix(env_exp(sine(np.linspace(230, 120, 40), 0.12), 11) * 0.9,
                      env_exp(lowpass(noise(0.07), 1500), 13) * 0.5)
    out['die'] = arp([57, 53, 50, 45], 0.22, tri, 0.5, 0.55)
    out['stun_hit'] = env_exp(mix(sine(620, 0.2), sine(870, 0.18) * 0.7), 9) * 0.6

    out['hatch'] = seq((env_exp(highpass(noise(0.06), 1800), 14) * 0.8, 0.0),
                       (env_exp(highpass(noise(0.05), 2300), 14) * 0.7, 0.1),
                       (arp([84, 88, 91], 0.06, sine, 0.16, 0.4), 0.18))
    out['evolve'] = mix(env_ar(lowpass(noise(1.2), np.linspace(500, 6000, int(SR * 1.2))), 0.4, 0.5) * 0.5,
                        arp([60, 67, 72, 76, 79, 84], 0.14, tri, 0.5, 0.5))
    out['quest_new'] = arp([76, 81], 0.09, sine, 0.3, 0.55)
    out['quest_done'] = arp([72, 76, 79, 84], 0.11, tri, 0.4, 0.6)
    out['secret'] = arp([66, 70, 74, 78], 0.1, sine, 0.3, 0.5)
    out['portal'] = mix(env_ar(lowpass(noise(0.8), np.linspace(300, 2400, int(SR * 0.8))), 0.25, 0.4) * 0.7,
                        env_ar(sine(np.linspace(120, 480, 100), 0.8) * 0.4, 0.2, 0.5))
    out['blink'] = env_ar(sine(np.linspace(500, 1500, 60), 0.16) * 0.6, 0.01, 0.1)
    out['knife'] = env_ar(highpass(noise(0.09), 3000) * 1.3, 0.004, 0.07)
    out['warcry'] = env_ar(saw(np.linspace(170, 230, 60), 0.4) *
                           (0.65 + 0.35 * sine(7, 0.4)), 0.03, 0.28) * 0.8
    out['charge_hit'] = mix(env_exp(sine(np.linspace(130, 45, 60), 0.25), 7) * 1.1,
                            env_exp(lowpass(noise(0.2), 1400), 9) * 0.8)
    out['summon'] = mix(env_ar(saw(np.linspace(90, 140, 60), 0.5) * 0.4, 0.1, 0.35),
                        arp([55, 58, 62], 0.12, tri, 0.3, 0.35))
    out['pet_zap'] = env_exp(sine(np.linspace(760, 420, 40), 0.1), 13) * 0.5
    out['meteor_fall'] = env_ar(sine(np.linspace(1400, 300, 120), 0.7) * 0.4 +
                                lowpass(noise(0.7), 1200) * 0.3, 0.05, 0.3)
    out['freeze'] = env_exp(highpass(noise(0.3), 2200), 7) * 0.7
    out['shade_phase'] = env_ar(sine(np.linspace(600, 150, 80), 0.4) *
                                (0.5 + 0.5 * sine(22, 0.4)), 0.05, 0.3) * 0.5
    return out


def gen(out_dir, manifest):
    bank = build_all()
    for name, sig in bank.items():
        rel = 'audio/sfx_%s.wav' % name
        write_wav(os.path.join(out_dir, rel), sig, gain=0.72)
        manifest['audio'][name] = {'file': rel, 'kind': 'sfx'}
    return bank
