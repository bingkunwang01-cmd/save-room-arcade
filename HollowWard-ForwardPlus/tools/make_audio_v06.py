from pathlib import Path
import wave
import numpy as np
OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
rng=np.random.default_rng(606)
def t(seconds):return np.arange(round(seconds*RATE))/RATE
def filtered_noise(n,width):return np.convolve(rng.normal(0,1,n),np.ones(width)/width,'same')
def save(name,x):
    x=np.asarray(x,dtype=float);x-=x.mean();x=x/max(1,float(np.max(np.abs(x))))*.72
    edge=min(round(.015*RATE),len(x)//4);x[:edge]*=np.linspace(0,1,edge);x[-edge:]*=np.linspace(1,0,edge)
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes((x*32767).astype('<i2').tobytes())
x=t(.45);save('clock_draw',filtered_noise(len(x),12)*np.sin(np.pi*x/.45)**2*.5)
x=t(.4);save('clock_throw',filtered_noise(len(x),20)*np.sin(np.pi*x/.4)**2*.8)
x=t(.5);save('clock_impact',(np.sin(2*np.pi*1710*x)*.26+np.sin(2*np.pi*2311*x)*.17+filtered_noise(len(x),9)*.55)*np.exp(-x*15))
x=t(2);pulse=(.35+.65*np.sin(2*np.pi*13*x)**2)
save('clock_ring',(np.sin(2*np.pi*1420*x)*.23+np.sin(2*np.pi*2127*x)*.18+np.sin(2*np.pi*2843*x)*.09)*pulse)
x=t(.7);save('water_splash',(filtered_noise(len(x),11)*.75+np.sin(2*np.pi*(720*x-350*x*x))*.18)*np.exp(-x*7)*np.minimum(1,x*100))
x=t(.35);save('water_step',(filtered_noise(len(x),15)*.7+np.sin(2*np.pi*170*x)*.12)*np.sin(np.pi*x/.35)**2)
# A synthetic glottal source shaped by /ha/ vowel formants, with breathy
# attacks, falling pitches and short room echoes. No sampled human voice.
x=t(9);out=np.zeros_like(x)
for i,at in enumerate([.35,.76,1.16,2.25,2.63,2.99,3.37,5.0,5.47,5.91,6.34,7.4]):
    duration=.29 if i%3 else .4
    u=np.maximum(0,x-at);active=(x>=at)&(u<duration)
    f0=128+13*np.sin(i*1.7)
    phase=f0*u-18*u*u+.13*np.sin(2*np.pi*8*u)
    voice=np.zeros_like(x)
    for harmonic in range(1,29):
        frequency=harmonic*f0
        weight=(.7*np.exp(-((frequency-710)/180)**2)+.42*np.exp(-((frequency-1100)/230)**2)+.2*np.exp(-((frequency-2440)/300)**2)+.1)/harmonic**.58
        voice+=np.sin(2*np.pi*harmonic*phase)*weight
    envelope=np.sin(np.pi*np.minimum(u/duration,1))**1.2
    breath=filtered_noise(len(x),4)*np.exp(-u*45)*.14
    out+=(voice*.62*envelope+breath)*active*(.65+.35*np.sin(i*2.1)**2)
for seconds,amount in [(.047,.19),(.113,.11),(.191,.06)]:
    offset=round(seconds*RATE);out[offset:]+=out[:-offset].copy()*amount
save('clown_laugh',out)
print('7 original alarm-clock, water and formant-synthesised clown-laughter assets generated')
