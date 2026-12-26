"""Synthesises the sounds of the rage of TEK-R1 (docs/mechanics/
boss-1-rage.md) into bin/sounds. 44.1 kHz, 16 bit, mono.

  ragewhirl.wav  - from the last shot to the break: the rim runs down, then
                   up past anything it flew at, and its bearings scream
  ragebreak.wav  - the shell comes off: the crack, iron torn, plates
                   ringing as they go
  ragegather.wav - from the eye's waking to the blaze: a spark in the dark,
                   the charge rising, the lightning crackling at each plate
  rageblaze.wav  - the blaze: the crack, the mass, fire roaring out and
                   embers

The shot that empties the first row and the clack of a plate in its seat
are the game's.

  python discrage.py [path/to/bin/sounds]

The two blasts are laid over sounds of the game already there. Needs numpy.
"""
import sys
from pathlib import Path

import numpy as np

import discdeath
from armor import SampleRate, save
from discdeath import beep, crackle, hiss, lay, load, low, seconds, tamed, tone

# The scene's seconds (DiscRage.Scene), told from the last shot
WHIRL, BREAK = 0.5, 1.4
WAKE, FIRST_CATCH, CATCH_EVERY, FLY, BLAZE = 2.1, 2.5, 0.17, 0.34, 3.85
PLATES = 6

discdeath.DICE = np.random.default_rng(21)


def crack(track, level):
    now = seconds(0.08)
    noise = hiss(0.08)
    lay(track, (noise - low(noise, 2500)) * np.exp(-now * 50), 0, level)


def thump(track, pitch, drop, dying, level, at=0.0, length=2.5):
    now = seconds(length)
    lay(track, np.sin(2 * np.pi * (pitch * now + drop * (1 - np.exp(-now * 9)))) *
        np.exp(-now * dying), at, level)


def whirl():
    now = seconds(BREAK)
    speed = np.interp(now, [0, WHIRL - 0.1], [1, 0]) + \
        5 * np.clip((now - WHIRL) / (BREAK - WHIRL), 0, 1) ** 2
    pitch = 30 + 190 * speed
    # Louder as it goes faster, and nothing while it stands
    level = np.clip(speed / 5, 0, 1) ** 0.7
    track = (np.tanh(2 * (tone(pitch) + 0.5 * tone(pitch * 2.01))) + 0.5 * tone(pitch * 3.02)) * level * 0.5
    noise = hiss(BREAK)[:len(now)]
    track += (low(noise, 3500) - low(noise, 700)) * level ** 2 * 0.9
    scream = np.clip((now - 1.0) / (BREAK - 1.0), 0, 1) ** 2
    return track + tone(1500 + 900 * scream) * scream * 0.25


def shell(folder):
    track = np.zeros(int(3 * SampleRate))
    crack(track, 2.2)
    thump(track, 33, 24, 2.2, 2.2, length=2.8)
    lay(track, load(folder, 'granade.wav', length=2.8), 0, 1.0)
    lay(track, load(folder, 'granade.wav', speed=0.6, length=2.8), 0.05, 0.6)
    lay(track, load(folder, 'hullbreak.wav'), 0, 1.0)
    lay(track, load(folder, 'crash.wav'), 0.02, 0.7)
    noise = hiss(1.2)
    lay(track, low(noise, 900) * np.exp(-seconds(1.2) * 4), 0, 1.4)
    # Six plates, each a bar of its own length
    for i in range(PLATES):
        now = seconds(0.9)
        pitch = 520 * (1 + 0.23 * i)
        ring = sum(np.sin(2 * np.pi * pitch * part * now) * np.exp(-now * (6 + 5 * n)) / (n + 1)
                   for n, part in enumerate((1, 2.76, 5.4)))
        lay(track, ring, 0.03 + 0.05 * i, 0.09)
    return track


def gather():
    now = seconds(BLAZE - WAKE)
    track = np.zeros(len(now))
    lay(track, beep(330, 0.06), 0, 0.2)
    lay(track, beep(495, 0.12), 0.08, 0.2)
    charge = np.clip((now - 0.2) / (now[-1] - 0.2), 0, 1)
    pitch = 52 * np.power(9, charge ** 1.6)
    voice = np.tanh(2.4 * (tone(pitch) + 0.6 * tone(pitch * 1.008) + 0.5 * tone(pitch / 2)))
    track += voice * (0.65 + 0.35 * tone(4 + 24 * charge)) * charge ** 1.5 * 0.5
    wind = hiss(BLAZE - WAKE)[:len(now)]
    track += (low(wind, 2400) - low(wind, 500)) * charge ** 2.4 * 0.7
    for i in range(PLATES):
        at = FIRST_CATCH + i * CATCH_EVERY - WAKE
        length = seconds(FLY)
        # The arc buzzes at the mains' pitch and tightens as it pulls
        buzz = crackle(FLY)[:len(length)] * (0.5 + 0.5 * np.sign(tone(48 + 90 * length / FLY)))
        lay(track, buzz * np.clip(length * 30, 0, 1), at, 0.3)
    return track


def blaze(folder):
    length = 4.0
    track = np.zeros(int(length * SampleRate))
    crack(track, 2.4)
    thump(track, 29, 30, 1.3, 2.3, length=3.8)
    now = seconds(3.6)
    noise = hiss(3.6)[:len(now)]
    lay(track, low(noise, 700) * np.exp(-now * 1.9), 0, 2.5)
    lay(track, (noise - low(noise, 1500)) * np.exp(-now * 8), 0, 0.9)
    # Fire rolls: the roar comes in gusts
    gusts = 0.6 + 0.4 * np.sin(2 * np.pi * (7 * now - 0.8 * now ** 2))
    lay(track, (low(noise, 1800) - low(noise, 250)) * gusts * np.exp(-now * 2.2), 0.06, 1.3)
    lay(track, load(folder, 'granade.wav', length=3), 0, 1.0)
    lay(track, load(folder, 'granade.wav', speed=0.5, length=3.5), 0.08, 0.8)
    lay(track, load(folder, 'diveslam.wav'), 0, 0.9)
    for _ in range(30):
        at = 0.15 + 2.4 * discdeath.DICE.random() ** 1.4
        spark = crackle(discdeath.DICE.uniform(0.03, 0.1))
        lay(track, spark * np.exp(-np.arange(len(spark)) / SampleRate * 22), at,
            0.2 * (1 - at / 3))
    return track


def main():
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else \
        Path(__file__).resolve().parents[2] / 'bin' / 'sounds'
    save(folder / 'ragewhirl.wav', tamed(whirl(), 1.1, 0.6))
    save(folder / 'ragebreak.wav', tamed(shell(folder), 1.25, 0.95))
    save(folder / 'ragegather.wav', tamed(gather(), 1.1, 0.6))
    save(folder / 'rageblaze.wav', tamed(blaze(folder), 1.25, 0.95))


if __name__ == '__main__':
    main()
