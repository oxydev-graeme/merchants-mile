"""Build room ambience from the game's hearth recording and synthesized foley.
Run from project root with numpy, scipy and soundfile.
"""
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

rate = 22050
duration = 24
rng = np.random.default_rng(485)
fire, hz = sf.read("audio/fire_loop.ogg")
assert hz == rate * 2
fire = fire[:duration*hz:2]
fire /= np.std(fire)


def noise(seconds, low, high):
    filt = butter(3, [low, high], fs=rate, btype="band", output="sos")
    buf = sosfilt(filt, rng.normal(size=int(rate*seconds)))
    return buf / np.std(buf)


def mix(at, buf):
    i = int(at*rate)
    length = min(len(buf), len(room)-i)
    room[i:i+length] += buf[:length]


def tap(at, hz, decay, strength=1):
    t = np.arange(int(rate*decay*6))/rate
    wave = sum(np.sin(2*np.pi*t*hz*h)/h for h in (1, 2.03, 3.16))
    mix(at, strength*wave*np.exp(-t/decay)*np.minimum(1, t*1400))


def rustle(at, seconds, low, high, strength):
    buf = noise(seconds, low, high)
    mix(at, buf*np.hanning(len(buf))*strength)


for name in ("home", "inn", "tavern", "smithy", "workshop", "traders",
             "customs", "stable", "shipyard", "harbour", "warehouse"):
    room = fire*(0.85 if name in ("home", "inn", "smithy") else 0.34)
    room += noise(duration, 95, 360)*0.25
    if name in ("home", "inn"):
        for i in range(duration):
            tap(i+0.25, 890 if i%2 else 1150, .019, 1.9)
        if name == "inn":
            for at in [3, 14, 21]:
                tap(at, 1940, .19, 1.2)
                tap(at+.19, 2630, .09)
                rustle(at+.5, 1.1, 500, 3500, .55)
    if name == "tavern":
        for i in range(62):
            rustle(rng.uniform(0, 23), rng.uniform(.25, 1.4), 155, rng.uniform(260, 590), .4)
        for at in (1.4, 5, 11.2, 18, 21):
            tap(at, 1570, .22, 1.7)
            tap(at+.16, 1890, .31, 1.3)
            tap(at+.64, 160, .055, 2.2)
    if name in ("shipyard", "harbour"):
        for at in range(0, 22, 3):
            rustle(at, 3.8, 160, 1800, .77)
            rustle(at+1, 2.1, 1300, 4400, .22)
        if name == "harbour":
            for at in (3, 16):
                for hz in [440, 646, 1098]:
                    tap(at, hz, .75, .58)
    if name in ("warehouse", "shipyard", "stable", "workshop"):
        for at in np.arange(.4, 23, {"warehouse":4, "shipyard":3, "stable":5, "workshop":1.7}[name]):
            for i in range(3 if name == "shipyard" else 2):
                tap(at+i*.29, rng.uniform(110, 215), .065, 2.3)
            rustle(at+.49, .6, 280, 1500, .74)
        if name == "stable":
            for at in (2, 10, 17):
                rustle(at, 1.75, 120, 670, .95)
                rustle(at+.24, .85, 880, 4400, .47)
    if name in ("traders", "customs"):
        for at in [1, 6, 10, 19]:
            rustle(at, .46, 730, 3800, .72)
            rustle(at+.2, .35, 380, 2400, .54)
            for j in range(4):
                tap(at+1+j*.12, rng.uniform(1600, 2590) if name == "traders" else 285, .09 if name == "traders" else .026, 1.3)
    if name == "smithy":
        for at in (3, 10, 19):
            rustle(at, 2, 850, 4100, .68)
    room[:1200] *= np.linspace(0, 1, 1200)
    room[-1200:] *= np.linspace(1, 0, 1200)
    room = np.tanh(room*.113/np.std(room))
    with sf.SoundFile("audio/ambience_room_"+name+".ogg", "w", rate, 1) as target:
        for chunk in np.array_split(room, duration):
            target.write(chunk)
