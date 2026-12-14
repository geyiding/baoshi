"""离线合成全部宝石/翡翠音效 WAV（44.1kHz 16-bit mono，对照 web-demo/src/core/audio.js）"""
import math
import os
import random
import struct
import wave

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "Sounds")


class Synth:
    def __init__(self, dur, seed=42):
        self.n = int(dur * SR)
        self.buf = [0.0] * self.n
        self.rng = random.Random(seed)
        # Pink-ish noise bank matching web-demo audio.js
        self.noise_bank = []
        b = 0.0
        for _ in range(SR * 2):
            w = self.rng.uniform(-1.0, 1.0)
            b = (b + 0.02 * w) / 1.02
            self.noise_bank.append(w * 0.6 + b * 3.0)

    def tone(self, freq, dur, wave_type="sine", gain=0.2, attack=0.005, f2=None, when=0.0):
        i0 = max(0, int(when * SR))
        cnt = int((dur + 0.02) * SR)
        att_s = max(1, int(attack * SR))
        rel_s = max(1, int((dur - attack) * SR))
        phase = 0.0
        for k in range(cnt):
            idx = i0 + k
            if idx >= self.n:
                break
            t = k / SR
            if t > dur:
                break
            if f2 and dur > 0:
                f = freq * ((f2 / freq) ** (t / dur))
            else:
                f = freq
            phase += 2.0 * math.pi * f / SR
            if wave_type == "sine":
                v = math.sin(phase)
            elif wave_type == "triangle":
                p = (phase / (2.0 * math.pi)) % 1.0
                v = 4.0 * abs(p - 0.5) - 1.0
            elif wave_type == "square":
                v = 1.0 if math.sin(phase) >= 0 else -1.0
            else:  # sawtooth
                p = (phase / (2.0 * math.pi)) % 1.0
                v = 2.0 * p - 1.0

            if k < att_s:
                env = 0.0001 * ((gain / 0.0001) ** (k / att_s))
            else:
                rt = min(1.0, (k - att_s) / rel_s)
                env = gain * ((0.0001 / gain) ** rt)
            self.buf[idx] += v * env

    def noise(self, dur, ftype="bandpass", freq=1000.0, q=1.0, gain=0.3, attack=0.005, release=None, f2=None, when=0.0):
        dur_env = release if release is not None else dur
        i0 = max(0, int(when * SR))
        cnt = int((dur_env + 0.02) * SR)
        att_s = max(1, int(attack * SR))
        rel_s = max(1, int((dur_env - attack) * SR))
        off = self.rng.randint(0, len(self.noise_bank) - 1)

        # State-variable filter for smooth sweeping
        low = 0.0
        band = 0.0
        damp = 1.0 / max(0.3, q)
        for k in range(cnt):
            idx = i0 + k
            if idx >= self.n:
                break
            t = k / SR
            if t > dur_env:
                break
            fc = freq
            if f2 and dur > 0:
                fc = freq * ((f2 / freq) ** min(1.0, t / dur))
            fc = min(SR * 0.42, max(20.0, fc))
            g = 2.0 * math.sin(math.pi * fc / SR)
            x = self.noise_bank[(off + k) % len(self.noise_bank)]
            high = x - low - damp * band
            band += g * high
            low += g * band
            if ftype == "lowpass":
                out = low
            elif ftype == "highpass":
                out = high
            else:
                out = band

            if k < att_s:
                env = 0.0001 * ((gain / 0.0001) ** (k / att_s))
            else:
                rt = min(1.0, (k - att_s) / rel_s)
                env = gain * ((0.0001 / gain) ** rt)
            self.buf[idx] += out * env

    def save(self, name, peak_target=0.88):
        peak = max((abs(x) for x in self.buf), default=0.0)
        scale = min(1.0, peak_target / peak) if peak > peak_target else 1.0
        # Soft limiter
        pcm = bytearray()
        for x in self.buf:
            s = math.tanh(x * scale * 1.15) * 0.92
            val = max(-32767, min(32767, int(s * 32767)))
            pcm.extend(struct.pack("<h", val))
        path = os.path.join(OUT, f"{name}.wav")
        with wave.open(path, "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            wf.writeframes(bytes(pcm))


def make_loop(name, dur, fn, seed=7):
    s = Synth(dur, seed=seed)
    fn(s)
    # Crossfade edges 80ms for clickless seamless loop
    xf = int(0.08 * SR)
    n = s.n
    for i in range(xf):
        t = i / xf
        a = s.buf[i]
        b = s.buf[n - xf + i]
        s.buf[i] = a * t + b * (1.0 - t)
    s.buf = s.buf[: n - xf]
    s.n = len(s.buf)
    s.save(name)


def main():
    os.makedirs(OUT, exist_ok=True)
    rng = random.Random(1234)

    # click
    s = Synth(0.10, 1)
    s.tone(1320, 0.05, "triangle", 0.14)
    s.noise(0.03, "bandpass", 3500, 2.0, 0.10)
    s.save("click")

    # pick (镐击岩石)
    s = Synth(0.55, 2)
    s.tone(82, 0.22, "sine", 0.45, f2=40)
    s.noise(0.18, "lowpass", 2600, 1.0, 0.45, 0.002, f2=400)
    s.noise(0.05, "highpass", 4000, 1.0, 0.16, 0.001)
    for _ in range(4):
        s.noise(0.04, "bandpass", 1500 + rng.random() * 3000, 5.0, 0.09, when=0.08 + rng.random() * 0.32)
    s.save("pick")

    # tink (敲到晶体叮响)
    s = Synth(0.60, 3)
    f = 2450.0
    s.tone(f, 0.50, "sine", 0.25, 0.001)
    s.tone(f * 2.71, 0.25, "sine", 0.10, 0.001)
    s.noise(0.03, "highpass", 5000, 1.0, 0.18)
    s.save("tink")

    # chisel (锤凿)
    s = Synth(0.45, 4)
    s.tone(160, 0.08, "square", 0.14, f2=90)
    s.noise(0.12, "bandpass", 2200, 1.5, 0.42, 0.001, f2=900)
    for _ in range(3):
        s.noise(0.03, "bandpass", 2500 + rng.random() * 2500, 6.0, 0.12, when=0.05 + rng.random() * 0.22)
    s.save("chisel")

    # crack (裂晶)
    s = Synth(0.48, 5)
    s.noise(0.16, "highpass", 1800, 1.0, 0.45)
    s.tone(64, 0.40, "sine", 0.38, f2=40)
    s.save("crack")

    # pop (收矿瘤)
    s = Synth(0.20, 6)
    s.tone(420, 0.12, "sine", 0.26, f2=900)
    s.noise(0.10, "lowpass", 1200, 1.0, 0.22)
    s.save("pop")

    # crumble (围岩碎落)
    s = Synth(0.55, 7)
    for i in range(9):
        s.noise(0.06, "bandpass", 600 + rng.random() * 1800, 1.5, 0.20, when=i * 0.045 + rng.random() * 0.03)
    s.tone(90, 0.40, "sine", 0.22, f2=50)
    s.save("crumble")

    # drip (矿洞滴水)
    s = Synth(0.22, 8)
    s.tone(1650, 0.12, "sine", 0.14, 0.002, f2=700)
    s.save("drip")

    # meet (刻面交点三音叠叮)
    s = Synth(0.70, 9)
    for i, m in enumerate((1.0, 1.5, 2.0)):
        s.tone(1760.0 * m, 0.60 - i * 0.12, "sine", 0.22 - i * 0.05, 0.002, when=i * 0.04)
    s.save("meet")

    # over (过磨 / 垮了低音)
    s = Synth(0.38, 10)
    s.tone(220, 0.30, "triangle", 0.25, f2=140)
    s.save("over")

    # prong (压爪)
    s = Synth(0.25, 11)
    s.tone(3200, 0.18, "sine", 0.18, 0.001)
    s.noise(0.05, "highpass", 3000, 1.0, 0.25)
    s.tone(220, 0.06, "square", 0.08)
    s.save("prong")

    # drop (宝石落托)
    s = Synth(0.85, 12)
    s.tone(2600, 0.80, "sine", 0.18, 0.001)
    s.tone(4100, 0.50, "sine", 0.08, 0.001)
    s.noise(0.04, "highpass", 4000, 1.0, 0.16)
    s.save("drop")

    # stamp (朱印盖落)
    s = Synth(0.30, 13)
    s.tone(90, 0.22, "sine", 0.55, f2=50)
    s.noise(0.08, "lowpass", 1500, 1.0, 0.40)
    s.save("stamp")

    # coin (铜钱卖出)
    s = Synth(0.45, 14)
    s.tone(1900, 0.15, "sine", 0.20)
    s.tone(2850, 0.32, "sine", 0.18, when=0.06)
    s.save("coin")

    # sparkle (孤品/涨闪光)
    s = Synth(1.20, 15)
    for i in range(6):
        s.tone(2400 + rng.random() * 3600, 0.5 + rng.random() * 0.5, "sine", 0.10, 0.002, when=i * 0.06 + rng.random() * 0.04)
    s.save("sparkle")

    # reveal (大涨/鉴定揭晓琶音)
    s = Synth(2.80, 16)
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        s.tone(f, 2.5 - i * 0.3, "sine", 0.16, 0.01, when=i * 0.09)
    for i in range(10):
        s.tone(2000 + rng.random() * 4000, 0.9, "sine", 0.06, 0.002, when=0.4 + i * 0.08)
    s.save("reveal")

    # whoosh (转胶/切场)
    s = Synth(0.58, 17)
    s.noise(0.50, "bandpass", 400, 0.7, 0.28, 0.15, f2=1800)
    s.save("whoosh")

    # Loops (2s seamless)
    make_loop("loop_lap", 2.08, lambda l: (l.tone(96, 2.08, "sawtooth", 0.08, 0.01), l.noise(2.08, "bandpass", 2800, 0.9, 0.12, 0.01)), 21)
    make_loop("loop_grind", 2.08, lambda l: (l.tone(118, 2.08, "sawtooth", 0.06, 0.01), l.noise(2.08, "bandpass", 3600, 1.0, 0.24, 0.01)), 22)
    make_loop("loop_rub", 2.08, lambda l: l.noise(2.08, "bandpass", 1400, 1.2, 0.25, 0.01), 23)
    make_loop("loop_cave", 2.08, lambda l: l.noise(2.08, "lowpass", 170, 0.8, 0.26, 0.02), 24)
    make_loop("loop_saw", 2.08, lambda l: (l.tone(420, 2.08, "sawtooth", 0.08, 0.01), l.noise(2.08, "bandpass", 4200, 1.4, 0.22, 0.01)), 25)

    print("Generated", len(os.listdir(OUT)), "WAV files in", OUT)


if __name__ == "__main__":
    main()
