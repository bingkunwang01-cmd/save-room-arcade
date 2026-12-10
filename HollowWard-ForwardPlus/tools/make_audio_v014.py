from pathlib import Path
import numpy as np,wave
OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
rng=np.random.default_rng(14014)
def write(name,y):
 y=np.tanh(y/max(.01,float(abs(y).max())))*.7
 with wave.open(str(OUT/(name+'.wav')),'wb') as f:
  f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes((y*32767).astype('<i2').tobytes())
t=np.arange(int(RATE*.52))/RATE
noise=rng.standard_normal(len(t));high=noise-np.roll(noise,1)
write('sword_draw',high*np.sin(np.pi*t/.52)**1.3*.25+np.sin(2*np.pi*(1500*t-700*t*t))*np.exp(-t*8)*.15)
t=np.arange(int(RATE*.42))/RATE
noise=rng.standard_normal(len(t));soft=np.convolve(noise,np.ones(25)/25,mode='same')
write('sword_throw',soft*np.sin(np.pi*t/.42)**2+np.sin(2*np.pi*(500*t-250*t*t))*.05*np.exp(-t*8))
t=np.arange(int(RATE*.8))/RATE
y=sum(np.sin(2*np.pi*f*t)*np.exp(-t*(5+i*2))*.25/(i+1) for i,f in enumerate([1320,1927,2769,4031,5327]))
y+=rng.standard_normal(len(t))*np.exp(-t*65)*.25
write('sword_parry',y)
t=np.arange(int(RATE*.46))/RATE
write('sword_wall',np.sin(2*np.pi*870*t)*np.exp(-t*12)+rng.standard_normal(len(t))*np.exp(-t*50)*.6)
print('Wrote four original sword sounds')
