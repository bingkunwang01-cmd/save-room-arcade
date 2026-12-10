from pathlib import Path
import numpy as np,wave
OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
def write(name,y):
 y=np.asarray(y,dtype=float);peak=max(.01,float(abs(y).max()));y=np.tanh(y/peak*1.05)*.65
 with wave.open(str(OUT/(name+'.wav')),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes((y*32767).astype('<i2').tobytes())
def tone(t,f):return np.sin(2*np.pi*f*t)+.35*np.sin(2*np.pi*f*2.01*t)+.12*np.sin(2*np.pi*f*4.02*t)
t=np.arange(RATE*8)/RATE;y=np.zeros(len(t))
for i,note in enumerate([72,75,79,84,79,75,74,71,72,75,79,86,84,79,75,71]):
 offset=int(i*.48*RATE);s=np.arange(min(int(1.1*RATE),len(y)-offset))/RATE;f=440*2**((note-69)/12)
 y[offset:offset+len(s)]+=tone(s,f)*np.exp(-s*5.5)*(1-np.exp(-s*150))*.22
write('bear_musicbox',y)
rng=np.random.default_rng(13013)
t=np.arange(int(2.6*RATE))/RATE;y=np.zeros(len(t))
for tick in np.arange(0,2.6,.11):
 start=int(tick*RATE);n=min(int(.05*RATE),len(y)-start);s=np.arange(n)/RATE;y[start:start+n]+=.25*np.sin(2*np.pi*(800+tick*90)*s)*np.exp(-s*90)
write('slot_spin',y)
for name,notes in [('slot_win',[72,76,79,84]),('slot_empty',[48,43]),('slot_curse',[36,37,30])]:
 t=np.arange(int(1.4*RATE))/RATE;y=np.zeros(len(t))
 for i,note in enumerate(notes):
  o=int(i*.2*RATE);s=np.arange(len(y)-o)/RATE;y[o:]+=tone(s,440*2**((note-69)/12))*np.exp(-s*5)*.22
 write(name,y)
t=np.arange(RATE*2)/RATE;noise=rng.normal(0,1,len(t));write('arcade_explosion',noise*np.exp(-t*4)+np.sin(2*np.pi*(65*t-12*t*t))*np.exp(-t*3)*2)
t=np.arange(int(.5*RATE))/RATE;write('fire_launch',rng.normal(0,1,len(t))*np.exp(-t*9)+np.sin(2*np.pi*(180*t+400*t*t))*np.exp(-t*7))
t=np.arange(int(.65*RATE))/RATE;write('bomb_throw',np.sin(2*np.pi*(230*t-140*t*t))*np.exp(-t*6))
t=np.arange(RATE*3)/RATE;write('moth_swarm',rng.normal(0,1,len(t))*(.35+.3*np.sin(2*np.pi*16*t))*.15+np.sin(2*np.pi*135*t)*.06)
print('Created nine original arcade sound effects and loops')
