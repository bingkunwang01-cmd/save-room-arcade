from pathlib import Path
import wave
import numpy as np
OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
rng=np.random.default_rng(707)
def time(seconds):return np.arange(round(seconds*RATE))/RATE
def noise(n,width):return np.convolve(rng.normal(0,1,n),np.ones(width)/width,'same')
def save(name,x):
    x=x-x.mean();x=x/max(1,float(np.max(np.abs(x))))*.7
    edge=min(round(.02*RATE),len(x)//4);x[:edge]*=np.linspace(0,1,edge);x[-edge:]*=np.linspace(1,0,edge)
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes((x*32767).astype('<i2').tobytes())
t=time(1.1);save('red_charge',(np.sin(2*np.pi*(130*t+180*t*t))*.22+noise(len(t),8)*.5)*np.sin(np.pi*t/1.1)**.7)
t=time(3.5);save('shadow_awaken',(np.sin(2*np.pi*49*t)*.19+np.sin(2*np.pi*52*t)*.16+noise(len(t),35)*.7)*np.sin(np.pi*t/3.5)**1.2)
t=time(6);save('shadow_breath',noise(len(t),22)*(.12+.2*np.sin(np.pi*t/6)**2)+np.sin(2*np.pi*76*t)*.045*np.sin(np.pi*t/6)**2)
t=time(.8);save('vault_rustle',noise(len(t),9)*.6*np.sin(np.pi*t/.8)**2)
t=time(.38);save('vault_land',(np.sin(2*np.pi*91*t)*.34+noise(len(t),12)*.6)*np.exp(-t*15))
print('5 original charge, shadow and vault sound effects generated')
