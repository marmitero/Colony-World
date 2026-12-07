"""Bake original sea ambience and wave strikes for Colony World."""
from pathlib import Path
import subprocess

import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "client/world/audio"
rng = np.random.default_rng(105)


def noise(length, low, high):
    frequencies = np.fft.rfftfreq(length, 1 / RATE)
    spectrum = np.fft.rfft(rng.standard_normal(length))
    band = (1 - np.exp(-(frequencies / low) ** 2)) * np.exp(-(frequencies / high) ** 2)
    result = np.fft.irfft(spectrum * band, n=length)
    return result / np.std(result)


def save(name, samples):
    pcm = (np.tanh(samples) * 32767).astype("<i2")
    subprocess.run(
        ["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(RATE),
         "-ac", "1", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "3",
         str(OUT / (name + ".ogg"))],
        input=pcm.tobytes(), check=True,
    )


def main():
    count = RATE * 8
    time = np.arange(count) / RATE
    wash = .055 * noise(count, 70, 1300) + .018 * noise(count, 220, 3400)
    swell = .78 + .14 * np.sin(2 * np.pi * time / 8) + .08 * np.sin(2 * np.pi * time / 4 + .6)
    save("sea_wash", wash * swell)
    count = int(RATE * 1.7)
    time = np.arange(count) / RATE
    tail = np.clip((1.7 - time) / .26, 0, 1)
    for name, rise, decay, body in [("wave_beach", .16, .52, .08), ("wave_rock", .035, .31, .18)]:
        envelope = (1 - np.exp(-time / rise)) * np.exp(-time / decay) * tail
        water = body * noise(count, 45, 390) + .22 * noise(count, 160, 3100)
        save(name, envelope * water)


if __name__ == "__main__":
    main()
