from pathlib import Path
import wave
import numpy as np
OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
rng=np.random.default_rng(808)
def time(seconds):return np.arange(round(seconds*RATE))/RATE
def noise(n,width):return np.convolve(rng.normal(0,1,n),np.ones(width)/width,'same')
def save(name,x):
    x=x-x.mean();x=x/max(1,float(np.max(np.abs(x))))*.68
    edge=min(round(.02*RATE),len(x)//4);x[:edge]*=np.linspace(0,1,edge);x[-edge:]*=np.linspace(1,0,edge)
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(RATE);w.writeframes((x*32767).astype('<i2').tobytes())
t=time(4);save('gas_leak',noise(len(t),3)*(.18+.3*np.sin(np.pi*t/4)**2)+noise(len(t),30)*.5)
t=time(1.1);pulse=np.exp(-((t-.18)/.09)**2)+np.exp(-((t-.54)/.12)**2)
save('gas_cough',(noise(len(t),7)*.55+np.sin(2*np.pi*118*t)*.17)*pulse)
t=time(7);env=np.minimum(1,t*5)*np.exp(-t*.35)
save('earthquake',(np.sin(2*np.pi*39*t)*.34+np.sin(2*np.pi*53*t)*.15+noise(len(t),60)*1.7+noise(len(t),6)*.14)*env)
t=time(4);save('hound_breath',(noise(len(t),14)*.42+np.sin(2*np.pi*92*t)*.035)*(.25+.75*np.sin(np.pi*t/2)**4))
t=time(.55);save('hound_grab',(noise(len(t),10)*.42+np.sin(2*np.pi*(115*t-23*t*t))*.22)*np.exp(-t*7))
t=time(.65);save('hound_release',noise(len(t),10)*np.sin(np.pi*t/.65)**2*.65+np.sin(2*np.pi*96*t)*np.exp(-t*15)*.13)
print('6 original gas, earthquake and hound audio assets generated')
