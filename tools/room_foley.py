"""Generate short indoor effects. Run from the game root with NumPy and soundfile."""
from pathlib import Path
import numpy as np
import soundfile as sf

rng = np.random.default_rng(391)
rate = 22050


def save(name, samples):
    samples = samples / np.max(np.abs(samples)) * .7
    with sf.SoundFile(Path("audio") / (name+".ogg"), "w", rate, 1) as out:
        for chunk in np.array_split(samples, 4):
            out.write(chunk)


for i in range(3):
    t = np.arange(rate//4)/rate
    noise = rng.normal(size=len(t))
    bump = np.sin(2*np.pi*(120+7*i-160*t)*t)*np.exp(-t*46)
    heel = np.minimum(t*1200, 1)*np.exp(-t*50)
    tap = np.minimum(t*400, 1)
    save("step_wood_"+str(i+1), (bump + .7*np.sin(2*np.pi*(315+10*i)*t)*heel
                               + .34*noise*heel)*tap)
    save("step_stone_"+str(i+1), (.5*bump + noise*heel
                                + .4*np.sin(2*np.pi*(890+55*i)*t)*np.exp(-t*35))*tap)
    save("step_rug_"+str(i+1), (.24*bump + np.convolve(noise, np.ones(14)/14, "same")
                              * np.sin(np.pi*t*4)*np.exp(-t*10))*tap)

t = np.arange(rate)/rate
save("counter_bell", sum(np.sin(2*np.pi*f*t)*np.exp(-t*7) for f in [1200, 1780, 2410])*np.minimum(t*900, 1))
t = np.arange(rate*2)/rate
hum = np.sin(2*np.pi*26*t)*np.sin(2*np.pi*82*t)
save("cat_purr", (hum + .03*rng.normal(size=len(t)))*np.sin(np.pi*t*.5)**2)
