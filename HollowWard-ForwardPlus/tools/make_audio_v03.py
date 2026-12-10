from pathlib import Path
import numpy as np,wave
OUT=Path(__file__).resolve().parent.parent/'assets';RATE=22050;rng=np.random.default_rng(303)
def save(name,x):
 x=x/max(1.0,float(np.max(np.abs(x))))*.8
 with wave.open(str(OUT/(name+'.wav')),'wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes((x*32767).astype('<i2').tobytes())
def t(sec):return np.arange(int(sec*RATE))/RATE
x=t(.5);save('shot',(rng.normal(0,1,len(x))*.65+np.sin(2*np.pi*(100*x-65*x*x))*.5)*np.exp(-x*16)*np.minimum(1,x*900))
x=t(1.1);out=np.zeros_like(x)
for p,f in [(0.03,900),(.4,1200),(.83,680)]:
 u=np.maximum(0,x-p);out+=(np.sin(2*np.pi*f*u)*.4+rng.normal(0,1,len(x))*.5)*np.exp(-u*70)*(x>=p)
save('reload',out)
x=t(.12);save('empty',rng.normal(0,1,len(x))*.6*np.exp(-x*100))
x=t(.4);save('ammo',np.sin(2*np.pi*1600*x)*np.exp(-x*18)*.4)
x=t(.45);save('kick',(np.convolve(rng.normal(0,1,len(x)),np.ones(8)/8,'same')*.9+np.sin(2*np.pi*77*x)*.2)*np.sin(np.pi*x/.45)**2)
x=t(.8);env=np.exp(-x*8)*(0.5+0.5*np.sin(2*np.pi*18*x)**2);save('wood',rng.normal(0,1,len(x))*env)
x=t(.5);save('locker',(np.sin(2*np.pi*210*x)+.3*np.sin(2*np.pi*590*x))*np.exp(-x*14)*.45)
x=t(.4);save('crawl',np.convolve(rng.normal(0,1,len(x)),np.ones(25)/25,'same')*np.sin(np.pi*x/.4)*.7)
print('8 additional original sound effects ready')
