#!/usr/bin/env python3
"""Generator aset original Indo Strike.

Menghasilkan SELURUH file di assets/audio, assets/images, dan assets/models
tanpa mengunduh materi berlisensi dari internet:

  * SFX  : sintesis DSP prosedural (noise, sweep, resonator, impact)
  * Voice: synthesizer formant source-filter (gaya robot lucu)
  * PNG  : splatter kartun digambar dengan PIL
  * GLB  : low-poly glTF 2.0 yang ditulis langsung (lihat generate_models.py)

Semua output boleh dipakai bebas karena dibuat dari nol oleh script ini.
Jalankan:  python3 tool/generate_assets.py
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "assets" / "audio"
IMAGES = ROOT / "assets" / "images"
MODELS = ROOT / "assets" / "models"
FS = 22050
RNG = np.random.default_rng(20261214)

# --------------------------------------------------------------------- util DSP


def _env(n: int, attack: float = 0.01, decay: float = 0.5, power: float = 2.0) -> np.ndarray:
    t = np.linspace(0, 1, n)
    attack_n = max(1, int(attack * n))
    rise = np.ones(n)
    rise[:attack_n] = np.linspace(0, 1, attack_n)
    return rise * np.exp(-t * decay * power)


def noise(duration: float, low: float = 0.0, high: float = 1.0) -> np.ndarray:
    n = int(duration * FS)
    x = RNG.standard_normal(n)
    spectrum = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1 / FS)
    mask = np.ones_like(freqs)
    mask[freqs < low] = 0.0
    if high > 0:
        mask[freqs > high] *= np.exp(-((freqs[freqs > high] - high) / (high * 0.7 + 1)) ** 2)
    return np.fft.irfft(spectrum * mask, n=n)


def sweep(f0: float, f1: float, duration: float, kind: str = "sine") -> np.ndarray:
    n = int(duration * FS)
    t = np.linspace(0, duration, n)
    phase = 2 * np.pi * (f0 * t + (f1 - f0) * t * t / (2 * duration))
    if kind == "saw":
        return 2 * (phase / (2 * np.pi) % 1) - 1
    return np.sin(phase)


def tone(freq: float, duration: float, harmonics: tuple[float, ...] = (1.0,), decay: float = 6.0) -> np.ndarray:
    n = int(duration * FS)
    t = np.linspace(0, duration, n)
    out = np.zeros(n)
    for i, amp in enumerate(harmonics, start=1):
        out += amp * np.sin(2 * np.pi * freq * i * t)
    return out * _env(n, attack=0.002, decay=decay, power=1.0)


def ping(freq: float, duration: float = 0.3) -> np.ndarray:
    return tone(freq, duration, (1.0, 0.42, 0.22, 0.1), decay=8.0) * 0.5


def formant_filter(x: np.ndarray, formants: list[tuple[float, float, float]]) -> np.ndarray:
    """Filter formant lewat FFT: (freq, amplitude, bandwidth)."""
    n = len(x)
    spectrum = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(n, 1 / FS)
    response = np.zeros_like(freqs)
    for center, amplitude, width in formants:
        response += amplitude * np.exp(-(((freqs - center) / width) ** 2))
    return np.fft.irfft(spectrum * response, n=n)


VOWELS = {
    "a": [(730, 1.0, 90), (1090, 0.7, 110), (2440, 0.25, 180)],
    "e": [(530, 1.0, 80), (1840, 0.65, 120), (2480, 0.25, 180)],
    "i": [(270, 1.0, 70), (2290, 0.75, 130), (3010, 0.3, 190)],
    "o": [(570, 1.0, 85), (840, 0.8, 100), (2410, 0.2, 180)],
    "u": [(300, 1.0, 70), (870, 0.8, 100), (2240, 0.2, 180)],
    "A": [(800, 1.0, 100), (1200, 0.8, 130), (2600, 0.3, 200)],
}
CONSONANTS = {"w", "y", "j", "m", "n", "g", "k", "l", "t", "d", "b", "p", "s", "r", "h", "c", "f", "z"}


def syllable(text: str, base_pitch: float = 185.0, speed: float = 0.115, shout: float = 1.0) -> np.ndarray:
    """Ubah suku kata sederhana jadi audio source-filter yang masih terdengar seperti ucapan."""
    pieces: list[np.ndarray] = []
    for ch in text.lower():
        if ch in VOWELS:
            dur = speed * (1.35 if ch == "A" else 1.0)
            n = int(dur * FS)
            t = np.linspace(0, dur, n)
            vibrato = 1 + 0.018 * np.sin(2 * np.pi * 5.5 * t)
            pitch = base_pitch * vibrato * (1 + 0.06 * np.sin(2 * np.pi * 1.7 * t))
            phase = np.cumsum(pitch / FS)
            excitation = np.sign(np.sin(2 * np.pi * phase)) * 0.6 + 0.4 * (2 * (phase % 1) - 1)
            voiced = formant_filter(excitation, VOWELS[ch])
            pieces.append(voiced * _env(n, attack=0.06, decay=1.4, power=0.7) * 0.9 * shout)
        elif ch in CONSONANTS:
            dur = 0.045
            n = int(dur * FS)
            burst = noise(dur, low=900, high=6000)
            pieces.append(burst * _env(n, attack=0.002, decay=10, power=1.0) * 0.22 * shout)
        elif ch in "!?., ":
            pieces.append(np.zeros(int(0.045 * FS)))
    return np.concatenate(pieces) if pieces else np.zeros(int(0.1 * FS))


def speak(words: str, base_pitch: float = 185.0, speed: float = 0.115, shout: float = 1.0) -> np.ndarray:
    chunks = [syllable(part, base_pitch, speed, shout) for part in words.split()]
    out: list[np.ndarray] = []
    for chunk in chunks:
        out.append(chunk)
        out.append(np.zeros(int(0.055 * FS)))
    return np.concatenate(out)


def normalize(x: np.ndarray, peak: float = 0.82) -> np.ndarray:
    x = np.nan_to_num(x)
    maximum = float(np.max(np.abs(x))) if len(x) else 0.0
    if maximum < 1e-9:
        return x
    return x / maximum * peak


def to_pcm16(x: np.ndarray) -> bytes:
    return (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()


def write_mp3(path: Path, samples: np.ndarray) -> None:
    import lameenc

    mono = normalize(samples)
    encoder = lameenc.Encoder()
    encoder.set_bit_rate(96)
    encoder.set_in_sample_rate(FS)
    encoder.set_channels(1)
    encoder.set_quality(4)
    data = encoder.encode(to_pcm16(mono)) + encoder.flush()
    path.write_bytes(data)


def mix(*layers: np.ndarray) -> np.ndarray:
    length = max(len(x) for x in layers)
    out = np.zeros(length)
    for layer in layers:
        out[: len(layer)] += layer
    return out


def seq(*layers: np.ndarray, gap: float = 0.0) -> np.ndarray:
    spacer = np.zeros(int(gap * FS))
    out: list[np.ndarray] = []
    for i, layer in enumerate(layers):
        if i:
            out.append(spacer)
        out.append(layer)
    return np.concatenate(out)


# --------------------------------------------------------------------- resep SFX


def whoosh(duration: float = 0.32, low: float = 180, high: float = 2600) -> np.ndarray:
    n = int(duration * FS)
    band = noise(duration, low=low, high=high)
    t = np.linspace(0, 1, n)
    envelope = np.sin(math.pi * t) ** 1.4
    return band * envelope * np.linspace(1.4, 0.7, n)


def impact(freq: float = 110, duration: float = 0.35, crack: float = 0.7) -> np.ndarray:
    body = sweep(freq * 2.1, freq * 0.55, duration) * _env(int(duration * FS), attack=0.002, decay=7, power=1)
    snap = noise(duration * 0.35, low=400, high=9000) * _env(int(duration * 0.35 * FS), attack=0.001, decay=14, power=1)
    return mix(body * 0.8, snap * crack)


def explosion(duration: float = 1.35, giant: bool = False) -> np.ndarray:
    n = int(duration * FS)
    rumble = noise(duration, low=20, high=900) * _env(n, attack=0.004, decay=4.0, power=1.1)
    sub = sweep(120 if not giant else 75, 32, duration * 0.7) * _env(int(duration * 0.7 * FS), attack=0.002, decay=5, power=1)
    splash = noise(duration, low=1400, high=9000) * _env(n, attack=0.06, decay=3.2, power=0.8)
    droplets = np.zeros(n)
    for _ in range(34 if not giant else 70):
        at = int(RNG.uniform(0.12, duration * 0.8) * FS)
        p = ping(RNG.uniform(700, 2400), 0.07) * RNG.uniform(0.04, 0.13)
        end = min(n, at + len(p))
        droplets[at:end] += p[: end - at]
    return mix(rumble * 1.0, sub * 0.8, splash * 0.42, droplets)


def splash(duration: float = 0.55) -> np.ndarray:
    n = int(duration * FS)
    water = noise(duration, low=900, high=9500) * _env(n, attack=0.005, decay=5.5, power=1)
    drops = np.zeros(n)
    for _ in range(16):
        at = int(RNG.uniform(0, duration * 0.55) * FS)
        p = ping(RNG.uniform(900, 2600), 0.09) * 0.09
        end = min(n, at + len(p))
        drops[at:end] += p[: end - at]
    return mix(water * 0.8, drops)


def metal(freq: float, duration: float = 0.55) -> np.ndarray:
    return tone(freq, duration, (1.0, 1.63, 2.41, 3.77, 5.12), decay=6.5) * 0.45


def wood(duration: float = 0.16) -> np.ndarray:
    return mix(tone(620, duration, (1.0, 2.1), decay=16), noise(duration, 500, 5000) * _env(int(duration * FS), 0.001, 18, 1) * 0.4)


def click() -> np.ndarray:
    return noise(0.035, low=1800, high=10000) * _env(int(0.035 * FS), 0.001, 20, 1)


def ambience(kind: str, duration: float = 4.0) -> np.ndarray:
    n = int(duration * FS)
    if kind == "angin":
        base = noise(duration, low=30, high=420) * 0.22
        return base * (0.7 + 0.3 * np.sin(np.linspace(0, 8 * math.pi, n)))
    if kind == "hujan":
        base = noise(duration, low=400, high=8000) * 0.32
        return base * (0.85 + 0.15 * np.sin(np.linspace(0, 3 * math.pi, n)))
    if kind == "burung":
        out = np.zeros(n)
        for _ in range(16):
            at = int(RNG.uniform(0, duration - 0.25) * FS)
            chirp = sweep(RNG.uniform(1700, 2600), RNG.uniform(2600, 4100), 0.09) * _env(int(0.09 * FS), 0.02, 4, 1)
            out[at : at + len(chirp)] += chirp * 0.3
        return out + noise(duration, 20, 500) * 0.05
    if kind == "anak":
        out = noise(duration, low=200, high=1600) * 0.07
        for _ in range(9):
            at = int(RNG.uniform(0, duration - 0.4) * FS)
            babble = speak("wa yi wa", base_pitch=RNG.uniform(240, 320), speed=0.07, shout=0.28)
            end = min(n, at + len(babble))
            out[at:end] += babble[: end - at] * 0.25
        return out
    raise ValueError(kind)


def heartbeat(duration: float = 1.6) -> np.ndarray:
    n = int(duration * FS)
    out = np.zeros(n)
    for at in (0.05, 0.32):
        start = int(at * FS)
        thump = impact(62, 0.24, crack=0.05)
        end = min(n, start + len(thump))
        out[start:end] += thump[: end - start] * 0.8
    return out


def fanfare() -> np.ndarray:
    notes = [392, 523, 659, 784]
    return seq(*[tone(f, 0.28, (1.0, 0.5, 0.25), decay=5) * 0.5 for f in notes], gap=0.02)


def build_sfx() -> dict[str, np.ndarray]:
    s: dict[str, np.ndarray] = {}
    s["sarung_throw"] = whoosh(0.34, 150, 1900)
    s["sarung_hit_buk"] = impact(150, 0.3, 0.9)
    s["sendal_throw"] = whoosh(0.42, 260, 4200)
    s["sendal_hit_plak"] = mix(impact(190, 0.24, 1.2), click() * 0.9)
    s["sendal_headshot"] = mix(impact(240, 0.3, 1.3), ping(1800, 0.22) * 0.5)
    s["galon_throw"] = mix(whoosh(0.55, 80, 900), sweep(210, 90, 0.55) * 0.3)
    s["galon_explosion"] = explosion(1.4)
    s["galon_byur"] = splash(0.95)
    s["galon_raksasa_explosion"] = explosion(2.1, giant=True)
    s["sapu_lidi_throw"] = whoosh(0.5, 300, 5200)
    s["sapu_lidi_hit_prak"] = mix(wood(0.24), impact(120, 0.3, 0.7))
    s["sapu_shotgun_throw"] = seq(*[impact(150, 0.17, 1.1) for _ in range(3)], gap=0.055)
    s["sapu_shotgun_hit"] = mix(wood(0.12), click())
    s["ember_throw"] = whoosh(0.28, 120, 1500)
    s["ember_hit_teng"] = metal(440, 0.6)
    s["gayung_throw"] = whoosh(0.22, 250, 2400)
    s["gayung_hit_tok"] = wood(0.18)
    s["panci_throw"] = whoosh(0.3, 180, 2100)
    s["panci_hit_teng"] = seq(metal(520, 0.42), metal(520, 0.42), gap=0.14)
    s["botol_kecap_throw"] = whoosh(0.3, 300, 3000)
    s["botol_kecap_hit_kraak"] = mix(noise(0.22, 800, 8000) * _env(int(0.22 * FS), 0.001, 12, 1), sweep(900, 180, 0.22) * 0.5)
    s["karet_gelang_throw"] = mix(sweep(1500, 420, 0.13), click() * 0.4)
    s["karet_gelang_hit"] = mix(click(), ping(1200, 0.1) * 0.4)
    s["bantal_guling_throw"] = whoosh(0.3, 90, 800)
    s["bantal_guling_hit_puk"] = impact(95, 0.22, 0.25)
    s["sendal_emas_throw"] = mix(whoosh(0.45, 400, 6000), ping(1568, 0.5) * 0.35)
    s["sendal_emas_hit"] = mix(explosion(0.7), fanfare() * 0.4)
    s["ulti_emak_throw"] = seq(*[whoosh(0.2, 300, 4000) for _ in range(5)], gap=0.02)
    s["aduh"] = speak("a duh", base_pitch=215, speed=0.13)
    s["aduh_kalah"] = speak("a duh ka lah", base_pitch=205, speed=0.14, shout=1.15)
    s["nice_kill"] = seq(speak("nais kil", base_pitch=230, speed=0.1), ping(1046, 0.25) * 0.5, gap=0.02)
    s["kalah"] = speak("ka lah", base_pitch=160, speed=0.16)
    s["menang"] = speak("me nang", base_pitch=240, speed=0.13)
    s["taraaa"] = fanfare()
    s["footstep_tuk"] = impact(90, 0.12, 0.35)
    s["weapon_switch_klik"] = seq(click(), click(), gap=0.07)
    s["cooldown_ready_ting"] = ping(1320, 0.24)
    s["cooldown_blocked"] = sweep(420, 180, 0.14) * 0.5
    s["kill_confetti"] = seq(whoosh(0.25, 600, 7000), fanfare() * 0.5, gap=0.02)
    s["slowmo_in"] = sweep(880, 150, 0.5) * 0.45
    s["slowmo_out"] = sweep(180, 900, 0.35) * 0.45
    s["respawn"] = seq(ping(523, 0.16), ping(784, 0.22), gap=0.04)
    s["ultimate_ready"] = seq(ping(659, 0.18), ping(988, 0.28), gap=0.05)
    s["combo_gila"] = seq(speak("gi la", base_pitch=260, speed=0.1, shout=1.2), fanfare() * 0.4, gap=0.01)
    s["emak_emak_woy"] = speak("WOY! jA ngan mA in gA lon!", base_pitch=290, speed=0.105, shout=1.25)
    s["voice_mama_tolong"] = speak("mA mA! to long!", base_pitch=270, speed=0.1, shout=1.2)
    s["voice_woy_belakang"] = speak("WOY! di be lA kAng lu!", base_pitch=225, speed=0.1, shout=1.2)
    s["emote_tobelo"] = seq(*[ping(f, 0.12) for f in (523, 659, 784, 659)], gap=0.03)
    s["emote_ok_gas"] = speak("ok gAs", base_pitch=240, speed=0.09, shout=1.1)
    s["emote_sujud"] = speak("Am pun", base_pitch=150, speed=0.14, shout=0.7)
    s["emote_nangis"] = speak("hiks hiks", base_pitch=300, speed=0.12, shout=0.8)
    s["ambient_burung"] = ambience("burung")
    s["ambient_angin"] = ambience("angin")
    s["ambient_anak_sekolah"] = ambience("anak")
    s["hujan"] = ambience("hujan")
    s["heartbeat"] = heartbeat()
    s["drop_box_jatuh"] = seq(whoosh(0.6, 700, 300), impact(140, 0.3, 0.6), gap=0.05)
    s["drop_box_ambil"] = seq(ping(880, 0.18), ping(1320, 0.28), gap=0.04)
    s["ui_klik"] = click()
    s["ui_gas"] = seq(ping(523, 0.14), ping(784, 0.2), gap=0.03)
    return s


# --------------------------------------------------------------------- gambar


def make_splatter(path: Path, color: tuple[int, int, int, int], seed: int) -> None:
    from PIL import Image, ImageDraw, ImageFilter

    random = np.random.default_rng(seed)
    size = (720, 1280)
    image = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    cx, cy = size[0] / 2, size[1] / 2
    for _ in range(150):
        angle = random.uniform(0, 2 * math.pi)
        distance = random.uniform(80, 520) * (1 if random.random() < 0.6 else 1.4)
        x = cx + math.cos(angle) * distance
        y = cy + math.sin(angle) * distance * 1.35
        r = random.uniform(3, 34)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color)
    for _ in range(34):
        angle = random.uniform(0, 2 * math.pi)
        length = random.uniform(60, 230)
        x = cx + math.cos(angle) * 160
        y = cy + math.sin(angle) * 230
        draw.line((x, y, x + math.cos(angle) * length, y + math.sin(angle) * length),
                  fill=color, width=int(random.uniform(3, 14)))
    image = image.filter(ImageFilter.GaussianBlur(1.2))
    image.save(path)


# --------------------------------------------------------------------- entrypoint


def main() -> None:
    for folder in (AUDIO, IMAGES, MODELS):
        folder.mkdir(parents=True, exist_ok=True)

    sfx = build_sfx()
    expected = set()
    import re
    catalog = (ROOT / "lib" / "services" / "audio_service.dart").read_text()
    expected = set(re.findall(r"'([a-z0-9_]+)'\s*:\s*'([a-z0-9_]+\.mp3)'", catalog))
    missing = {name for _, name in expected} - {f"{key}.mp3" for key in sfx}
    if missing:
        raise SystemExit(f"SFX belum punya resep: {sorted(missing)}")

    for key, samples in sfx.items():
        write_mp3(AUDIO / f"{key}.mp3", samples)
    print(f"audio: {len(sfx)} file MP3")

    make_splatter(IMAGES / "splatter_blood.png", (196, 22, 32, 205), seed=7)
    make_splatter(IMAGES / "splatter_water.png", (90, 195, 245, 190), seed=19)
    print("images: 2 splatter PNG")

    from generate_models import build_models
    built = build_models(MODELS)
    print(f"models: {built} GLB")

    total = sum(1 for p in ROOT.glob("assets/**/*") if p.is_file())
    print(f"selesai. total aset: {total}")


if __name__ == "__main__":
    main()
