"""Original three-floor instrumental score and character foley. No remote generation."""
from pathlib import Path
import numpy as np
import wave,subprocess,shutil
BASE=Path(__file__).resolve().parent
OUT=BASE.parent/'assets'
TMP=BASE/'audio-sources/v09-composition'
TMP.mkdir(parents=True,exist_ok=True)
FFMPEG=shutil.which("ffmpeg") or "ffmpeg"
RATE=22050
rng=np.random.default_rng(909)
def frequency(midi):return 440*2**((midi-69)/12)
def save_wav(path,x):
    x=np.asarray(x);x=np.tanh(x);x=x/max(.01,float(np.max(np.abs(x))))*.68
    with wave.open(str(path),'wb') as f:
        f.setnchannels(1 if x.ndim==1 else 2);f.setsampwidth(2);f.setframerate(RATE);f.writeframes((x*32767).astype('<i2').tobytes())
def instrument(midi,duration,kind):
    t=np.arange(round(duration*RATE))/RATE;f=frequency(midi)
    if kind=='felt':
        x=sum(np.sin(2*np.pi*f*(h+.0003*h*h)*t+rng.uniform(0,.2))*np.exp(-t*(1.5+h*.6))/h**2 for h in range(1,7));env=(1-np.exp(-t*95))*np.exp(-t*.16)
    elif kind=='glass':
        x=np.sin(2*np.pi*f*t+1.2*np.sin(2*np.pi*f*2.01*t)*np.exp(-t*2))*np.exp(-t*1.25);env=(1-np.exp(-t*65))
    elif kind=='bow':
        x=sum(np.sin(2*np.pi*f*h*t+.012*h*np.sin(2*np.pi*.13*t))/h**1.8 for h in range(1,6));env=np.sin(np.pi*np.minimum(t/duration,1))**1.6
    elif kind=='bass':
        x=np.sin(2*np.pi*f*t)+.17*np.sin(2*np.pi*f*2*t);env=np.sin(np.pi*np.minimum(t/duration,1))**1.2
    else:
        x=np.sin(2*np.pi*f*t+.65*np.sin(2*np.pi*f*1.41*t));env=np.sin(np.pi*np.minimum(t/duration,1))**2
    return (x*env).astype(np.float32)
def score(name,bpm,roots,chords,melody):
    beat=60/bpm;length=64*beat;n=round(length*RATE);out=np.zeros((n,2),np.float32)
    def note(at,midi,duration,gain,kind,pan=0):
        x=instrument(midi,duration,kind)*gain;start=round(at*RATE);count=min(len(x),n-start)
        if count<=0:return
        out[start:start+count,0]+=x[:count]*np.sqrt((1-pan)/2);out[start:start+count,1]+=x[:count]*np.sqrt((1+pan)/2)
    for bar in range(16):
        root=roots[(bar//2)%len(roots)];chord=chords[(bar//2)%len(chords)]
        note(bar*4*beat,root,beat*4,.17,'bass')
        for i,midi in enumerate(chord):note(max(0,bar*4*beat-.3),midi,beat*7,.055,'bow',[-.42,.3,0][i%3])
        for j,offset in enumerate([.35,2.7]):
            midi=melody[(bar*2+j)%len(melody)]
            if midi>0:note((bar*4+offset)*beat,midi,beat*3.5,.13 if name=='admissions' else .095,'felt' if name=='admissions' else 'glass',(-.32 if j%2==0 else .32))
        if name=='surgery':
            for j in range(4):note((bar*4+j+.5)*beat,chord[j%len(chord)]+12,beat*.8,.034,'glass',.35*(-1)**j)
        if name=='warehouse':
            note((bar*4+1.6)*beat,root+19,beat*3,.065,'metal',-.25)
    # Soft early reflections and diffuse stereo tails, kept below the musical notes.
    original=out.copy()
    for delay,gain in [(.083,.12),(.171,.10),(.293,.08),(.487,.06),(.733,.045),(.997,.03)]:
        k=round(delay*RATE);out[k:]+=original[:-k,::-1]*gain
    # Wrap the musical tail into the opening and use smooth endpoints for gapless streaming.
    k=round(2*RATE);out[:k]+=out[-k:]*np.linspace(1,0,k,dtype=np.float32)[:,None]*.45
    edge=round(.06*RATE);out[:edge]*=np.linspace(0,1,edge)[:,None];out[-edge:]*=np.linspace(1,0,edge)[:,None]
    wav=TMP/(name+'.wav');save_wav(wav,out)
    subprocess.run([FFMPEG,'-y','-hide_banner','-loglevel','error','-i',str(wav),'-c:a','libvorbis','-q:a','5',str(OUT/('bgm_'+name+'.ogg'))],check=True)
    print(name,round(length,2),'seconds')
score('admissions',60,[38,34,41,36],[[50,57,64],[46,53,60],[53,60,67],[48,55,62]],[62,65,64,57,0,69,65,64,62,0,60,57,65,64,62,0])
score('surgery',72,[36,32,39,34],[[48,55,62],[44,51,58],[51,58,65],[46,53,60]],[72,74,75,67,70,0,74,72,67,70,74,0,75,74,70,67])
score('warehouse',66,[28,29,34,31],[[52,59,65],[53,60,66],[58,65,71],[55,62,68]],[64,65,70,0,67,65,64,0,76,70,65,64,0,67,65,64])
def effect(name,seconds,fn):
    t=np.arange(round(seconds*RATE))/RATE;x=fn(t);edge=min(round(.012*RATE),len(x)//4);x[:edge]*=np.linspace(0,1,edge);x[-edge:]*=np.linspace(1,0,edge);save_wav(OUT/(name+'.wav'),x)
effect('hai_clap',.5,lambda t:rng.normal(0,1,len(t))*np.exp(-t*32)*.45+np.sin(2*np.pi*190*t)*np.exp(-t*50)*.08)
effect('hai_rewind',.85,lambda t:(rng.normal(0,1,len(t))*.13+np.sin(2*np.pi*(620*t-260*t*t))*.16)*np.sin(np.pi*t/.85)**1.5)
effect('hai_guard',.55,lambda t:(rng.normal(0,1,len(t))*.15+np.sin(2*np.pi*91*t)*.2)*np.exp(-t*12))
effect('hai_fall',.7,lambda t:(rng.normal(0,1,len(t))*.15+np.sin(2*np.pi*62*t)*.28)*np.exp(-t*7))
effect('run_whoosh',.65,lambda t:rng.normal(0,1,len(t))*.18*np.sin(np.pi*t/.65)**2)
print('Original floor scores and five character effects generated')
