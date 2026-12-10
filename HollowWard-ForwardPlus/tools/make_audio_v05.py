from pathlib import Path
import numpy as np
import wave

OUT=Path(__file__).resolve().parent.parent/'assets'
RATE=22050
rng=np.random.default_rng(505)

def timeline(seconds):return np.arange(round(seconds*RATE))/RATE
def noise(n,width):return np.convolve(rng.normal(0,1,n),np.ones(width)/width,mode='same')
def save(name,signal,loop=False):
    signal=np.asarray(signal,dtype=float)
    signal-=np.mean(signal)
    if loop:
        # Endpoints fade gently to zero, avoiding a click on loop or floor change.
        edge=min(round(.08*RATE),len(signal)//4)
        signal[:edge]*=np.linspace(0,1,edge)
        signal[-edge:]*=np.linspace(1,0,edge)
    signal=signal/max(1,float(np.max(np.abs(signal))))*.72
    with wave.open(str(OUT/(name+'.wav')),'wb') as target:
        target.setnchannels(1);target.setsampwidth(2);target.setframerate(RATE)
        target.writeframes((signal*32767).astype('<i2').tobytes())

def drop(t,at):
    u=np.maximum(0,t-at)
    return (np.sin(2*np.pi*(1300*u-370*u*u))*.6+np.sin(2*np.pi*1960*u)*.18)*np.exp(-u*17)*(t>=at)

t=timeline(12)
save('fluorescent_ward',(.12*np.sin(2*np.pi*100*t)+.05*np.sin(2*np.pi*200*t)+noise(len(t),18)*.19)*(.8+.2*np.sin(2*np.pi*t/6)),True)
save('surgical_ventilation',noise(len(t),280)*2.2+.07*np.sin(2*np.pi*74*t)+.04*np.sin(2*np.pi*148*t),True)
save('warehouse_wind',noise(len(t),600)*3.2*(.65+.3*np.sin(2*np.pi*t/12))+.04*np.sin(2*np.pi*46*t),True)
save('drip_loop',sum(drop(t,at) for at in [1.2,3.7,7.4,10.9]),True)
signal=np.zeros_like(t)
for at in [.8,3.1,3.34,6.7,10.5]:
    u=np.maximum(0,t-at)
    signal+=(np.sin(2*np.pi*640*u)*.2+np.sin(2*np.pi*981*u)*.15+noise(len(t),3)*.2)*np.exp(-u*20)*(t>=at)
save('vent_rattle',signal,True)
signal=np.zeros_like(t)
for at in [1.8,8.0]:
    u=np.maximum(0,t-at)
    signal+=(np.sin(2*np.pi*(88*u+12*u*u)+2*np.sin(2*np.pi*8*u))*.16+noise(len(t),35)*.2)*np.exp(-u*2.5)*(t>=at)
save('wood_creak_loop',signal,True)
t=timeline(1.0);save('water_drop',drop(t,.08))
t=timeline(1.7);save('distant_door',(noise(len(t),22)*.75+.3*np.sin(2*np.pi*69*t))*np.exp(-t*5)+.05*np.sin(2*np.pi*(240*t-70*t*t))*np.exp(-t*3))
t=timeline(1.8);signal=np.zeros_like(t)
for at in [.05,.13,.3,.44]:
    u=np.maximum(0,t-at);signal+=(np.sin(2*np.pi*1160*u)*.3+np.sin(2*np.pi*1727*u)*.15)*np.exp(-u*12)*(t>=at)
save('instrument_rattle',signal)
t=timeline(1.5);signal=np.zeros_like(t)
for at in [.05,.38,.8]:
    u=np.maximum(0,t-at);signal+=(np.sin(2*np.pi*117*u)*.5+np.sin(2*np.pi*347*u)*.2+noise(len(t),9)*.3)*np.exp(-u*13)*(t>=at)
save('pipe_knock',signal)
t=timeline(2.2);save('crate_creak',(np.sin(2*np.pi*(75*t+18*t*t)+2*np.sin(2*np.pi*11*t))*.18+noise(len(t),25)*.3)*np.sin(np.pi*t/2.2)**2)
t=timeline(6);pulse=np.maximum(0,np.sin(2*np.pi*3.7*t))**3
voice=sum(np.sin(2*np.pi*k*(120*t+2*np.sin(2*np.pi*.5*t)))/k for k in range(1,7))
save('clown_voice',voice*.22*pulse*(.45+.55*np.sin(np.pi*t/6)**2)+noise(len(t),20)*.14,True)
t=timeline(8);beat=np.mod(t,.5);bass=np.sin(2*np.pi*82.4069*t)*np.exp(-beat*9)*.23
chord=(np.sin(2*np.pi*164.8138*t)+np.sin(2*np.pi*233.0819*t))*.065
tom=np.sin(2*np.pi*(94*beat-22*beat*beat))*np.exp(-beat*23)*.13
siren=np.sin(2*np.pi*550*t+55*np.sin(2*np.pi*.5*t))*.065
save('warning_music',bass+chord+tom+siren+noise(len(t),40)*.07,True)
t=timeline(1.8);save('alarm_start',np.sin(2*np.pi*510*t+36*np.sin(2*np.pi*1.5*t))*.35*np.sin(np.pi*t/1.8)**2)
t=timeline(.9);save('room_door',(np.sin(2*np.pi*(170*t-55*t*t))*.18+noise(len(t),16)*.22)*np.sin(np.pi*t/.9)**2)
print('15 original environmental, clown, door and warning-music assets generated')
