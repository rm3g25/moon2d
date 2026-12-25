"""Synthesises the sounds of the death of TEK-R1 (docs/mechanics/
boss-1-death.md) into bin/sounds. 44.1 kHz, 16 bit, mono.

  discfall.wav  - from the last shot to the blow: the rim runs down, three
                  notes of the protocol, the charge rising with the beat of
                  the rim in it, the wind of the vortex, the crackle of the
                  arcs, one clean note as the rings lock, everything sucked
                  in, and next to nothing
  discblast.wav - the blow: the crack, the mass, the beam; the wave drawn
                  out while the world all but stands, and the world coming
                  back at full speed; three plates going off
  disceye.wav   - the eye asks with two notes and goes out

The last shot itself, the iron of the eye's hops and the shake are the
game's. The two long ones start apart, so the blow is heard on its tick
whatever the frame rate.

  python discdeath.py [path/to/bin/sounds]

The blast is laid over four sounds of the game already there. Needs numpy.
"""
import sys
import wave
from pathlib import Path

import numpy as np

from armor import SampleRate, save

# The scene's seconds (DiscDeath.Scene), told from the last shot
LAST_SHOT, STILL, WAKE = 0.62, 1.5, 2.0
VORTEX, LOCK, FALL, DARK, BURST = 2.9, 4.75, 5.15, 5.42, 5.86
# The crest: from here the world all but stands, so long to the ear
CREST_FROM, CREST_LASTS = 0.08, 0.66
PLATES = (0.62, 0.88, 1.14)
EYE_LOOKS = 0.95

DICE = np.random.default_rng(8)


def seconds(length):
    return np.arange(int(length * SampleRate)) / SampleRate


def low(sound, pitch):
    spectrum = np.fft.rfft(sound)
    pitches = np.fft.rfftfreq(len(sound), 1 / SampleRate)
    return np.fft.irfft(spectrum / (1 + (pitches / pitch) ** 4), len(sound))


def hiss(length):
    return DICE.normal(size=int(length * SampleRate))


def tone(pitch):
    return np.sin(2 * np.pi * np.cumsum(pitch) / SampleRate)


def risen(now, start, end):
    share = np.clip((now - start) / (end - start), 0, 1)
    return share * share * (3 - 2 * share)


def lay(track, sound, at, level):
    start = int(at * SampleRate)
    sound = sound[:max(0, len(track) - start)]
    track[start:start + len(sound)] += sound * level


def load(folder, name, speed=1.0, length=None):
    with wave.open(str(folder / name)) as source:
        raw = source.readframes(source.getnframes())
        if source.getsampwidth() == 1:
            sound = np.frombuffer(raw, np.uint8).astype(float) / 128 - 1
        else:
            sound = np.frombuffer(raw, '<i2').astype(float) / 32768
        sound = sound.reshape(-1, source.getnchannels()).mean(axis=1)
        step = source.getframerate() / SampleRate * speed
    sound = np.interp(np.arange(0, len(sound) - 1, step), np.arange(len(sound)), sound)
    if length:
        sound = sound[:int(length * SampleRate)]
        sound = sound * np.linspace(1, 0, len(sound))
    return sound


def crackle(length, density=0.12):
    noise = hiss(length)
    noise = noise * (DICE.random(len(noise)) < density) * 3
    return noise - low(noise, 900)


def beep(pitch, length):
    now = seconds(length)
    square = np.sign(np.sin(2 * np.pi * pitch * now)) * 0.4
    soft = np.clip(now / 0.003, 0, 1) * np.clip((length - now) / 0.02, 0, 1)
    return (square + np.sin(2 * np.pi * pitch * now)) * soft


def fall():
    now = seconds(BURST - LAST_SHOT) + LAST_SHOT
    track = np.zeros(len(now))
    # The rim, from its speed down to nothing
    pitch = np.interp(now, [LAST_SHOT, STILL], [210, 28])
    track += (tone(pitch) + 0.4 * tone(pitch * 2.01)) * \
        np.interp(now, [LAST_SHOT, STILL - 0.1, STILL], [0.2, 0.05, 0])
    for i in range(7):
        lay(track, crackle(0.05) * np.exp(-seconds(0.05) * 30), i * 0.13, 0.25)
    for at, pitch, length in ((1.62, 880, 0.07), (1.74, 660, 0.07), (1.86, 440, 0.2)):
        lay(track, beep(pitch, length), at - LAST_SHOT, 0.13)

    # The charge and the wind
    charge = np.clip((now - WAKE) / (LOCK - WAKE), 0, 1)
    alive = (now >= WAKE) * (1 - np.clip((now - FALL) / 0.05, 0, 1))
    pitch = 55 * np.power(17, charge ** 1.5)
    beat = 0.6 + 0.4 * tone(2 + 26 * charge ** 2)
    voice = np.tanh(2.2 * (tone(pitch) + 0.6 * tone(pitch * 1.007) + 0.5 * tone(pitch / 2)))
    voice = voice * 0.55 + 0.35 * tone(pitch * 3.01) * charge
    track += voice * beat * (0.1 + 0.42 * charge ** 1.6) * alive
    noise = DICE.normal(size=len(now))
    wind = low(noise, 700) * (1 - charge) + (low(noise, 2600) - low(noise, 600)) * charge
    track += wind * (0.15 + 0.6 * charge ** 2) * alive * (0.7 + 0.3 * tone(0.8 + 5 * charge))
    track += np.sin(2 * np.pi * 38 * now) * risen(now, 2.8, LOCK) * alive * 0.45

    at = WAKE + 0.55
    while at < FALL - 0.05:
        length = DICE.uniform(0.05, 0.16)
        spark = crackle(length)
        lay(track, spark * np.exp(-np.arange(len(spark)) / SampleRate * 18), at - LAST_SHOT, 0.3)
        at += DICE.uniform(0.05, 0.26) * (1.5 - 1.05 * float(risen(at, 2.6, 4.6)))

    track += np.sin(2 * np.pi * 1760 * now) * np.clip((now - LOCK) / 0.05, 0, 1) * alive * 0.16
    away = seconds(DARK - FALL + 0.02)
    share = away / away[-1]
    lay(track, low(DICE.normal(size=len(away)), 3000) * share ** 3 * 2.2 +
        np.sin(2 * np.pi * (900 * away - 1300 * away ** 2)) * share ** 2 * 0.6, FALL - LAST_SHOT, 0.8)
    dark = now > DARK + 0.05
    track = np.where(dark, track * 0.05, track)
    return track + np.sin(2 * np.pi * 3150 * now) * dark * 0.018


def blast(folder):
    length = 5.0
    track = np.zeros(int(length * SampleRate))
    back = CREST_FROM + CREST_LASTS
    now = seconds(0.09)
    crack = hiss(0.09)[:len(now)]
    lay(track, (crack - low(crack, 2500)) * np.exp(-now * 45), 0, 2.2)

    now = seconds(4.2)
    lay(track, np.sin(2 * np.pi * (27 * now + 34 * (1 - np.exp(-now * 7)))) * np.exp(-now * 0.95), 0, 2.4)
    noise = DICE.normal(size=len(now))
    lay(track, low(noise, 800) * np.exp(-now * 1.5), 0, 2.6)
    lay(track, (noise - low(noise, 1500)) * np.exp(-now * 7), 0, 1.0)
    lay(track, load(folder, 'hullbreak.wav'), 0, 1.2)
    lay(track, load(folder, 'diveslam.wav'), 0, 1.2)
    lay(track, load(folder, 'granade.wav', length=4), 0, 1.0)
    lay(track, load(folder, 'granade.wav', speed=0.42, length=4), 0.1, 0.9)

    # The wave drawn out, then the world at full speed
    now = seconds(back)
    lay(track, low(DICE.normal(size=len(now)), 1600) * (now / now[-1]) ** 2, 0, 1.0)
    now = seconds(3)
    lay(track, np.sin(2 * np.pi * (30 * now + 20 * (1 - np.exp(-now * 9)))) * np.exp(-now * 1.7), back, 1.6)
    lay(track, low(DICE.normal(size=len(now)), 500) * np.exp(-now * 1.9), back, 1.7)
    lay(track, load(folder, 'granade.wav', speed=0.7, length=3), back, 0.6)

    now = seconds(1.35)
    beam = np.sign(np.sin(2 * np.pi * 98 * now)) + np.sign(np.sin(2 * np.pi * 147.6 * now))
    lay(track, low(beam, 2400) * (1 - now / 1.35) ** 1.5 * (0.7 + 0.3 * np.sin(2 * np.pi * 31 * now)),
        0.05, 0.2)
    lost = CREST_LASTS * 0.78 # what the ear has waited more than the scene
    for at in PLATES:
        now = seconds(0.9)
        lay(track, low(DICE.normal(size=len(now)), 1400) * np.exp(-now * 6), at + lost, 0.9)
        lay(track, np.sin(2 * np.pi * (45 * now + 9 * (1 - np.exp(-now * 12)))) * np.exp(-now * 5),
            at + lost, 0.6)
        lay(track, load(folder, 'crash.wav'), at + lost, 0.3)
    for _ in range(26):
        at = 0.1 + 2.2 * DICE.random() ** 1.5
        length = DICE.uniform(0.04, 0.12)
        spark = crackle(length)
        lay(track, spark * np.exp(-np.arange(len(spark)) / SampleRate * 20), at, 0.22 * (1 - at / 2.6))
    return track


def eye():
    track = np.zeros(int((EYE_LOOKS + 0.6) * SampleRate))
    lay(track, beep(520, 0.08), 0, 0.12)
    lay(track, beep(780, 0.11), 0.1, 0.12)
    now = seconds(0.7)
    lay(track, np.sin(2 * np.pi * (430 * now - 270 * now ** 2)) * np.exp(-now * 3) *
        np.clip((0.7 - now) / 0.1, 0, 1), EYE_LOOKS - 0.25, 0.2)
    return track


def tamed(track, drive, peak):
    """Into a soft clip, then to its peak, with a clean end."""
    track = np.tanh(track * drive)
    fade = int(0.03 * SampleRate)
    track[-fade:] *= np.linspace(1, 0, fade)
    return track * peak / np.abs(track).max()


def main():
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else \
        Path(__file__).resolve().parents[2] / 'bin' / 'sounds'
    save(folder / 'discfall.wav', tamed(fall(), 1.25, 0.7))
    save(folder / 'discblast.wav', tamed(blast(folder), 1.25, 0.95))
    save(folder / 'disceye.wav', tamed(eye(), 1.0, 0.3))


if __name__ == '__main__':
    main()
