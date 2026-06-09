"""Pattern-based chiptune-orchestral music sequencer + ambience beds.
Every track: chord progression in a mode, bass/pad/arp/lead/drum voices,
feedback echo, soft-clip master. Deterministic per-track seeds."""
import os

import numpy as np

from audio_sfx import (SR, N, env_ar, env_exp, highpass, lowpass, mix, noise,
                       saw, sine, soft_clip, square, t, tri, write_wav)

MODES = {
    'major': [0, 2, 4, 5, 7, 9, 11],
    'minor': [0, 2, 3, 5, 7, 8, 10],
    'dorian': [0, 2, 3, 5, 7, 9, 10],
    'phrygian': [0, 1, 3, 5, 7, 8, 10],
    'mixo': [0, 2, 4, 5, 7, 9, 10],
}


def deg_to_midi(root, mode, degree, octave=0):
    sc = MODES[mode]
    return root + sc[degree % 7] + 12 * (octave + degree // 7)


def render_note(wave_fn, midi, dur, vol, a=0.01, rel=0.6):
    if midi is None:
        return np.zeros(int(SR * dur))
    sig = wave_fn(N(midi), dur)
    return env_ar(sig, a, dur * rel) * vol


def echo(sig, delay_s, fb=0.32, wet=0.4):
    d = int(delay_s * SR)
    out = np.copy(sig)
    buf = np.zeros(sig.size + d * 4)
    buf[:sig.size] += sig
    for i in range(3):
        seg = buf[:sig.size] * (fb ** (i + 1))
        start = d * (i + 1)
        end = min(buf.size, start + sig.size)
        buf[start:end] += seg[:end - start] * 0
    # simple two-tap echo
    out2 = np.zeros(sig.size)
    out2[d:] += sig[:-d] * fb
    if 2 * d < sig.size:
        out2[2 * d:] += sig[:-2 * d] * fb * fb
    return sig + lowpass(out2, 3000) * wet


def drum_kick(dur=0.18):
    return env_exp(sine(np.linspace(120, 38, 40), dur), 9) * 1.0


def drum_snare(dur=0.14):
    return env_exp(mix(highpass(noise(dur), 1400) * 0.9, sine(190, dur) * 0.4), 12)


def drum_hat(dur=0.05):
    return env_exp(highpass(noise(dur), 5500), 26) * 0.8


class Track:
    def __init__(self, name, bpm, root, mode, bars, prog, seed,
                 bass=True, pad=True, arp_=True, lead=True, drums=0,
                 lead_wave='square', arp_rate=2, vol=1.0, lead_oct=1):
        self.__dict__.update(locals())

    def render(self):
        rng = np.random.default_rng(self.seed)
        beat = 60.0 / self.bpm
        bar = beat * 4
        total = self.bars * bar
        n_samples = int(total * SR)
        out = np.zeros(n_samples + SR)
        waves = {'square': lambda f, d: square(f, d, 0.4) * 0.5,
                 'tri': lambda f, d: tri(f, d) * 0.8,
                 'saw': lambda f, d: lowpass(saw(f, d), 1800) * 0.7,
                 'sine': lambda f, d: sine(f, d)}
        lead_fn = waves[self.lead_wave]

        def put(sig, when):
            i = int(when * SR)
            j = min(out.size, i + sig.size)
            if i < out.size:
                out[i:j] += sig[:j - i]

        chords = [self.prog[b % len(self.prog)] for b in range(self.bars)]
        scale_tones = MODES[self.mode]

        for b, chord_deg in enumerate(chords):
            t0 = b * bar
            chord_midis = [deg_to_midi(self.root, self.mode, chord_deg + off, 0)
                           for off in (0, 2, 4)]
            # bass: root on 1 and 3 (+ passing 8th)
            if self.bass:
                for beat_i in (0, 2):
                    put(render_note(lambda f, d: tri(f, d), chord_midis[0] - 24,
                                    beat * 0.9, 0.5, 0.005, 0.5), t0 + beat_i * beat)
                if rng.random() < 0.5:
                    put(render_note(lambda f, d: tri(f, d), chord_midis[1] - 24,
                                    beat * 0.45, 0.4, 0.005, 0.5), t0 + 3 * beat)
            # pad: soft chord
            if self.pad:
                for m in chord_midis:
                    put(render_note(lambda f, d: sine(f, d), m - 12, bar * 0.98, 0.10, 0.4, 0.5), t0)
            # arp
            if self.arp_:
                steps = int(4 * self.arp_rate)
                order = [0, 1, 2, 1]
                for s in range(steps):
                    m = chord_midis[order[s % 4]] + (12 if s % 8 >= 4 else 0)
                    put(render_note(lambda f, d: tri(f, d), m, beat / self.arp_rate * 0.8,
                                    0.16, 0.004, 0.5), t0 + s * beat / self.arp_rate)
            # lead melody: constrained random walk, chord tones on strong beats
            if self.lead:
                cur = chord_midis[0] + 12 * self.lead_oct
                rhythm = [(0, 1), (1, 0.5), (1.5, 0.5), (2, 1), (3, 1)] if b % 2 == 0 \
                    else [(0, 0.5), (0.5, 0.5), (1, 1), (2, 0.75), (2.75, 0.25), (3, 1)]
                if rng.random() < 0.22 and b % 4 == 3:
                    rhythm = [(0, 2), (2, 2)]
                for (pos, ln) in rhythm:
                    if rng.random() < 0.14:
                        continue
                    if pos in (0, 2):
                        cur = chord_midis[int(rng.integers(0, 3))] + 12 * self.lead_oct
                    else:
                        step = int(rng.integers(-2, 3))
                        base = cur - self.root
                        # snap to scale
                        cand = base + step
                        oct_, pc = divmod(cand, 12)
                        pc = min(scale_tones, key=lambda s_: abs(s_ - pc))
                        cur = self.root + oct_ * 12 + pc
                    put(render_note(lead_fn, cur, beat * ln * 0.92, 0.22, 0.008, 0.4),
                        t0 + pos * beat)
            # drums
            if self.drums:
                put(drum_kick() * 0.9, t0)
                put(drum_kick() * 0.7, t0 + 2 * beat)
                if self.drums >= 2:
                    put(drum_snare() * 0.5, t0 + beat)
                    put(drum_snare() * 0.55, t0 + 3 * beat)
                    for e in range(8):
                        put(drum_hat() * (0.3 if e % 2 else 0.18), t0 + e * beat / 2)
                if self.drums >= 3:
                    put(drum_kick() * 0.6, t0 + 2.5 * beat)
        sig = out[:n_samples]
        sig = echo(sig, 60.0 / self.bpm * 0.75, fb=0.3, wet=0.35)
        return soft_clip(sig * self.vol, 1.2)


TRACKS = [
    Track('title', 70, 57, 'minor', 8, [0, 5, 3, 4], 11, drums=0, lead_wave='sine',
          arp_rate=1, vol=0.9, lead_oct=1),
    Track('town', 96, 60, 'major', 8, [0, 3, 4, 0, 5, 3, 4, 4], 21, drums=1, lead_wave='square'),
    Track('forest', 102, 55, 'mixo', 8, [0, 6, 3, 4], 31, drums=2, lead_wave='square'),
    Track('swamp', 80, 62, 'phrygian', 8, [0, 1, 0, 4], 41, drums=1, lead_wave='tri', arp_rate=1),
    Track('desert', 92, 64, 'phrygian', 8, [0, 1, 3, 0], 51, drums=2, lead_wave='saw'),
    Track('mountain', 88, 62, 'dorian', 8, [0, 6, 4, 5], 61, drums=2, lead_wave='square'),
    Track('snow', 76, 69, 'minor', 8, [0, 5, 2, 4], 71, drums=0, lead_wave='sine', arp_rate=1),
    Track('ruins', 72, 64, 'minor', 8, [0, 3, 5, 4], 81, drums=0, lead_wave='tri', arp_rate=1),
    Track('darklands', 84, 61, 'phrygian', 8, [0, 1, 5, 0], 91, drums=2, lead_wave='saw', vol=0.95),
    Track('dungeon', 92, 59, 'minor', 8, [0, 0, 3, 4], 101, drums=2, lead_wave='tri'),
    Track('boss', 132, 62, 'minor', 8, [0, 5, 3, 1], 111, drums=3, lead_wave='saw', vol=1.05),
    Track('final', 140, 61, 'phrygian', 8, [0, 1, 0, 4], 121, drums=3, lead_wave='saw', vol=1.05),
]


def victory_jingle():
    from audio_sfx import arp
    a = arp([60, 64, 67, 72], 0.13, tri, 0.5, 0.5)
    b = arp([65, 69, 72, 77], 0.13, tri, 0.5, 0.5)
    c = arp([67, 72, 76, 79, 84], 0.11, tri, 0.9, 0.55)
    out = np.zeros(int(SR * 3.2))
    for sig, st in ((a, 0.0), (b, 0.7), (c, 1.4)):
        i = int(st * SR)
        out[i:i + sig.size] += sig
    return echo(out, 0.22, 0.3, 0.3)


def gameover_sting():
    from audio_sfx import arp
    a = arp([57, 56, 53, 50, 45], 0.4, tri, 0.85, 0.5)
    return echo(a, 0.3, 0.3, 0.35)


# ------------------------------------------------------------- ambience --
def amb_birds(dur=16.0):
    rng = np.random.default_rng(5)
    out = np.zeros(int(SR * dur))
    for _ in range(26):
        st = rng.uniform(0, dur - 0.4)
        f0 = rng.uniform(2200, 3800)
        chirp = env_ar(sine(np.linspace(f0, f0 * rng.uniform(0.8, 1.3), 30),
                            rng.uniform(0.05, 0.14)), 0.01, 0.05) * rng.uniform(0.05, 0.12)
        i = int(st * SR)
        out[i:i + chirp.size] += chirp
    return out + lowpass(noise(dur), 300) * 0.02


def amb_crickets(dur=12.0):
    rng = np.random.default_rng(6)
    out = lowpass(noise(dur), 200) * 0.02
    tt = t(dur)
    chirp_lfo = (np.sin(2 * np.pi * 11 * tt) > 0.6).astype(float)
    out += sine(4200, dur) * chirp_lfo * 0.035
    out += sine(3800, dur) * np.roll(chirp_lfo, SR // 3) * 0.02
    return out


def amb_wind(dur=14.0):
    tt = t(dur)
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * 0.13 * tt) * np.sin(2 * np.pi * 0.071 * tt + 1)
    return lowpass(noise(dur), 400 + 500 * lfo) * (0.10 + 0.12 * lfo)


def amb_cave(dur=15.0):
    rng = np.random.default_rng(8)
    out = lowpass(noise(dur), 150) * 0.05
    for _ in range(9):
        st = rng.uniform(0, dur - 0.5)
        drip = env_exp(sine(np.linspace(rng.uniform(900, 1500), 500, 30), 0.09), 14) * rng.uniform(0.06, 0.13)
        i = int(st * SR)
        out[i:i + drip.size] += drip
    return out


def amb_swamp(dur=14.0):
    rng = np.random.default_rng(9)
    out = lowpass(noise(dur), 260) * 0.04
    for _ in range(8):
        st = rng.uniform(0, dur - 0.6)
        croak = env_ar(saw(np.linspace(rng.uniform(95, 150), 70, 40),
                           rng.uniform(0.12, 0.25)) * 0.5, 0.03, 0.1) * rng.uniform(0.3, 0.55) * 0.25
        i = int(st * SR)
        out[i:i + croak.size] += croak
    for _ in range(6):
        st = rng.uniform(0, dur - 0.3)
        blip = env_exp(sine(np.linspace(300, 140, 20), 0.07), 12) * 0.05
        i = int(st * SR)
        out[i:i + blip.size] += blip
    return out


def gen(out_dir, manifest):
    for tr in TRACKS:
        rel = 'audio/mus_%s.wav' % tr.name
        write_wav(os.path.join(out_dir, rel), tr.render(), gain=0.62)
        manifest['audio']['mus_' + tr.name] = {'file': rel, 'kind': 'music', 'loop': True}
    write_wav(os.path.join(out_dir, 'audio/mus_victory.wav'), victory_jingle(), 0.62)
    manifest['audio']['mus_victory'] = {'file': 'audio/mus_victory.wav', 'kind': 'music', 'loop': False}
    write_wav(os.path.join(out_dir, 'audio/mus_gameover.wav'), gameover_sting(), 0.6)
    manifest['audio']['mus_gameover'] = {'file': 'audio/mus_gameover.wav', 'kind': 'music', 'loop': False}
    for name, fn in (('birds', amb_birds), ('crickets', amb_crickets),
                     ('wind', amb_wind), ('cave', amb_cave), ('swamp', amb_swamp)):
        rel = 'audio/amb_%s.wav' % name
        write_wav(os.path.join(out_dir, rel), fn(), gain=0.5)
        manifest['audio']['amb_' + name] = {'file': rel, 'kind': 'ambient', 'loop': True}
