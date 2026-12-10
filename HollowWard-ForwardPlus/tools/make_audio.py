from pathlib import Path
import numpy as np, wave
OUT=Path(__file__).resolve().parent.parent/'assets';RATE=22050;rng=np.random.default_rng(150)
def save(name,x):
 x=np.asarray(x);x=x/max(1.0,np.max(np.abs(x)))*0.85
 with wave.open(str(OUT/(name+'.wav')),'wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes((x*32767).astype('<i2').tobytes())
def t(sec):return np.arange(int(sec*RATE))/RATE
x=t(18);noise=np.convolve(rng.normal(0,1,len(x)),np.ones(100)/100,'same')
save('ambience',.23*np.sin(2*np.pi*42*x)+.12*np.sin(2*np.pi*57*x)+.05*np.sin(2*np.pi*119*x)*(1+np.sin(2*np.pi*x/9))+.4*noise)
x=t(2.0);beats=np.zeros_like(x)
for p,a in [(0.08,0.8),(0.28,0.55)]:
 u=np.maximum(0,x-p);beats+=a*np.sin(2*np.pi*(55*u-22*u*u))*np.exp(-u*34)*(x>=p)
save('heartbeat',beats)
x=t(.23);noise=rng.normal(0,1,len(x));save('step',(.4*np.sin(2*np.pi*95*x)+.6*noise)*np.exp(-x*29)*np.minimum(1,x*500))
x=t(.25);save('book',(.3*np.sin(2*np.pi*660*x)+.2*np.sin(2*np.pi*990*x))*np.exp(-x*16))
x=t(1.6);save('freeze',(.3*np.sin(2*np.pi*(900*x-170*x*x))+.18*np.sin(2*np.pi*1350*x)+.08*rng.normal(0,1,len(x)))*np.exp(-x*2.8))
x=t(2);save('reveal',sum(.16*np.sin(2*np.pi*f*x)*np.exp(-np.maximum(0,x-i*.16)*3)*(x>i*.16) for i,f in enumerate([330,440,550,660])))
x=t(2.6);noise=np.convolve(rng.normal(0,1,len(x)),np.ones(10)/10,'same');save('door',(.3*np.sin(2*np.pi*(118*x-8*x*x))+.5*noise)*np.sin(np.pi*x/2.6)**.5)
x=t(4);carrier=np.sin(2*np.pi*(61*x+1.9*np.sin(2*np.pi*.75*x)));growl=np.tanh(4*carrier)*(.35+.15*np.sin(2*np.pi*2.5*x));noise=np.convolve(rng.normal(0,1,len(x)),np.ones(12)/12,'same');save('monster',growl+.18*noise)
x=t(1.8);noise=rng.normal(0,1,len(x));save('scream',np.tanh(3*(np.sin(2*np.pi*(210*x+34*np.sin(2*np.pi*2*x)))+.28*noise))*np.exp(-x*1.7)*np.minimum(1,x*100))
print('9 original synthesized sound assets generated')
