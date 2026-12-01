"""Generate the small original WAV assets used by KUTBURC Savunma."""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path


RATE = 22_050
OUT = Path(__file__).resolve().parents[1] / "assets"


def write_wav(name: str, samples: list[float]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as target:
        target.setnchannels(1)
        target.setsampwidth(2)
        target.setframerate(RATE)
        pcm = bytearray()
        for sample in samples:
            value = max(-1.0, min(1.0, sample))
            pcm.extend(struct.pack("<h", int(value * 32767)))
        target.writeframes(pcm)


def envelope(t: float, duration: float, attack: float = 0.01, release: float = 0.07) -> float:
    return min(1.0, t / max(attack, 0.001), (duration - t) / max(release, 0.001))


def tone(duration: float, start_hz: float, end_hz: float, volume: float = 0.25, harmonics: bool = False) -> list[float]:
    count = int(RATE * duration)
    result: list[float] = []
    phase = 0.0
    for i in range(count):
        t = i / RATE
        progress = t / duration
        hz = start_hz + (end_hz - start_hz) * progress
        phase += 2.0 * math.pi * hz / RATE
        sample = math.sin(phase)
        if harmonics:
            sample = 0.72 * sample + 0.20 * math.sin(phase * 2.03) + 0.08 * math.sin(phase * 3.01)
        result.append(sample * volume * max(0.0, envelope(t, duration)))
    return result


def make_ambient() -> None:
    duration = 8.0
    count = int(RATE * duration)
    rng = random.Random(8042)
    result = []
    for i in range(count):
        t = i / RATE
        fade = min(1.0, t / 0.05, (duration - t) / 0.05)
        lfo = 0.78 + 0.22 * math.sin(2.0 * math.pi * 0.375 * t)
        drone = (
            0.23 * math.sin(2.0 * math.pi * 55.0 * t)
            + 0.12 * math.sin(2.0 * math.pi * 82.5 * t + 0.2)
            + 0.065 * math.sin(2.0 * math.pi * 110.0 * t + 0.8)
            + 0.035 * math.sin(2.0 * math.pi * 220.0 * t + 1.2)
        )
        shimmer = 0.012 * rng.uniform(-1.0, 1.0)
        result.append((drone * lfo + shimmer) * 0.42 * max(0.0, fade))
    write_wav("ambient", result)


def make_shot() -> None:
    result = tone(0.14, 760.0, 210.0, 0.30, True)
    write_wav("shot", result)


def make_ui() -> None:
    result = tone(0.095, 740.0, 980.0, 0.19, False)
    write_wav("ui", result)


def make_build() -> None:
    first = tone(0.16, 330.0, 540.0, 0.24, True)
    second = tone(0.20, 500.0, 760.0, 0.18, False)
    result = first + [0.0] * int(RATE * 0.025) + second
    write_wav("build", result)


def make_impact() -> None:
    duration = 0.18
    rng = random.Random(19)
    result = []
    for i in range(int(RATE * duration)):
        t = i / RATE
        decay = math.exp(-t * 20.0)
        result.append((0.12 * rng.uniform(-1, 1) + 0.35 * math.sin(2 * math.pi * (125 - 50 * t) * t)) * decay)
    write_wav("impact", result)


def make_wave() -> None:
    a = tone(0.18, 392.0, 520.0, 0.18, False)
    b = tone(0.28, 523.0, 784.0, 0.21, True)
    result = a + [0.0] * int(RATE * 0.035) + b
    write_wav("wave", result)


if __name__ == "__main__":
    make_ambient()
    make_shot()
    make_ui()
    make_build()
    make_impact()
    make_wave()
    print(f"Generated 6 WAV assets in {OUT}")
