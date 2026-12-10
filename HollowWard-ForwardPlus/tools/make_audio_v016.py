"""Original 24-second looping mechanical music-box waltz; no external samples."""
from pathlib import Path
import numpy as np,wave
OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
length=24.0
y=np.zeros(int(RATE*length),dtype=np.float64)
# An original A-minor / diminished carousel figure, eight bars at 60 beats/minute.
melody=[81,76,72, 80,77,74, 79,76,71, 77,74,68,
        81,79,76, 80,77,74, 79,74,71, 76,72,69]
for i,note in enumerate(melody):
    start=i
    t=np.arange(int(RATE*3.8))/RATE
    hz=440*2**((note-69)/12)
    env=(1-np.exp(-t*500))*np.exp(-t*2.2)
    strike=(np.sin(2*np.pi*hz*t)*env
            +.34*np.sin(2*np.pi*hz*2.01*t)*env*np.exp(-t*2.1)
            +.14*np.sin(2*np.pi*hz*3.99*t)*env*np.exp(-t*4))
    for delay,gain in [(0,.20),(.115,.05),(.247,.024)]:
        indices=(np.arange(len(t))+int((start+delay)*RATE))%len(y)
        np.add.at(y,indices,strike*gain)
    if i%3==0:
        base_hz=hz/4
        t2=np.arange(int(RATE*2.8))/RATE
        bass=.06*np.sin(2*np.pi*base_hz*t2)*(1-np.exp(-t2*350))*np.exp(-t2*2.3)
        np.add.at(y,(np.arange(len(t2))+int(start*RATE))%len(y),bass)
# Light mechanical ticks on the rotating cylinder, deliberately quieter than notes.
for i in range(48):
    t=np.arange(int(RATE*.035))/RATE
    tick=.009*np.sin(2*np.pi*1850*t)*np.exp(-t*160)
    np.add.at(y,(np.arange(len(t))+int(i*.5*RATE))%len(y),tick)
dest=OUT/'party_musicbox_v016.wav'
y=y/max(float(abs(y).max()),.000001)*.6
with wave.open(str(dest),'wb') as f:
    f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes())
print(f'Wrote original music-box loop: {length:.0f}s, {dest.stat().st_size} bytes')
