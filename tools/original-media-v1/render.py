"""OverDogs original score/sound bank v1. Python 3 + NumPy + FFmpeg/libvorbis.
No remote files, microphones, sample packs, soundfonts or borrowed melodies."""
import json, subprocess, pathlib, hashlib
import numpy as np
ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / 'prototypes/p0a5-04/presentation/audio'
SR = 24000
PI = 2*np.pi

def hz(n): return 440*2**((n-69)/12)
def note(inst,n,dur,seed):
    t=np.arange(round(SR*dur))/SR
    f=hz(n); wave=lambda ratio: np.sin(PI*f*ratio*t)
    attack,decay=.007,4
    if inst=='silk': # plucked string, decaying pick harmonics
        s=(wave(1)+.46*wave(2)*np.exp(-3*t)+.22*wave(3.005)*np.exp(-8*t)+.12*wave(5.01)*np.exp(-11*t))
        decay=4.1
    elif inst=='air': # breathy reed: warm vowel with subtle delayed vibrato
        p=PI*f*t+.11*(1-np.exp(-8*t))*np.sin(PI*4.8*t)
        s=np.sin(p)+.21*np.sin(2*p)+.09*np.sin(3*p)
        attack,decay=.065,2.7
    elif inst=='bowl':
        s=wave(1)+.37*wave(2.67)*np.exp(-3*t)+.18*wave(4.38)*np.exp(-7*t)
        decay=5.6
    elif inst=='wood':
        s=wave(1)+.64*wave(2.41)+.20*wave(4.02)
        attack,decay=.002,25
    elif inst=='hide':
        s=np.sin(PI*(f*t+f*.027*(1-np.exp(-24*t))))+.17*wave(2.18)
        attack,decay=.003,14
    elif inst=='brush':
        r=np.random.default_rng(seed).normal(0,1,len(t))
        s=np.convolve(r,np.array([1,1,.1,-1,-1])/3,mode='same')
        attack,decay=.012,19
    else:
        s=wave(1)+.28*wave(2)+.11*wave(3)
        attack,decay=.024,3.4
    return s*np.minimum(1,t/attack)*np.exp(-decay*t)*np.minimum(1,(dur-t)/min(.09,dur/3)).clip(0,1)

def loop(place):
    # Two four-bar phrases. Each answers a different rhythmic question.
    bpm={'yard':84,'map':76,'battle':112}[place]; beat=60/bpm
    out=np.zeros(round(32*beat*SR))
    seed=0
    def add(at,ins,p,length,vol):
        nonlocal seed
        seed+=1
        sig=note(ins,p,length*beat,seed)*vol; start=round(at*beat*SR)%len(out)
        end=min(len(sig),len(out)-start)
        out[start:start+end]+=sig[:end]
        if end<len(sig):out[:len(sig)-end]+=sig[end:]
    melody={
      'yard':[(0.5,69),(1.5,72),(2,74),(3.5,76),(4.5,74),(6,69),(7,67),(8.75,64),(9.5,67),(10.25,69),(12.5,67),(14,64),(16.5,69),(17.5,72),(18,74),(19.5,79),(20.5,76),(22,74),(23,72),(24.75,69),(25.5,67),(27,64),(29,62)],
      'map':[(1.5,67),(3,69),(4.75,72),(6,74),(9,72),(10.75,67),(12.5,64),(15,62),(17.5,67),(19,69),(20.75,76),(22,74),(23.5,72),(26,69),(28,67),(30,64)],
      'battle':[(.5,62),(1,65),(1.75,67),(2.5,69),(4,72),(4.75,69),(6,67),(7,65),(8.5,62),(9,65),(10,69),(11.5,67),(13,65),(14.5,62),(16.5,62),(17,65),(17.75,67),(18.5,72),(20,74),(20.75,72),(22,69),(23,67),(24.5,65),(25,67),(26,69),(27.5,72),(29,67),(30.5,65)]}[place]
    for i,(at,n) in enumerate(melody):
        ins='air' if place=='map' or (place=='yard' and at>=16) else 'silk'
        add(at,ins,n,1.5 if ins=='air' else 1.2,.42+.03*(i%3))
        if i%3==1:add(at+.355,'silk',n,.75,.065)
    roots=([50,53,48,50,50,53,55,50] if place=='battle' else [50,55,52,50,50,55,57,50])
    for bar,r in enumerate(roots):
        t=4*bar
        add(t+.025,'bass',r-12,2.05,.38);add(t+2.1,'bass',r-5,1.65,.25)
        for j,offset in enumerate([.53,1.52,2.55,3.48]):
            add(t+offset,'silk',r+[12,19,12,16 if r!=50 else 14][j],.83,.13 if place!='battle' else .16)
        if place=='battle':
            for o in ([0,1.54,2.75] if bar%2 else [0,2,3.5]):
                add(t+o,'hide',44,.51,.44)
            for o in [1,3]:add(t+o,'wood',66,.36,.19)
            for o in [.5,2.5]:add(t+o,'brush',60,.30,.16)
        elif bar%2==0:add(t+3.04,'wood',62,.45,.13)
        if place=='map':add(t+2.75,'bowl',r+24,1.0,.095)
    return out

def effect(name):
    # An independent seed on every tap, fixed for deterministic renders.
    scores={
      'feed':[(0,'wood',73,.12,.6),(.065,'brush',52,.17,.28),(.15,'bowl',81,.26,.45)],
      'equip':[(0,'brush',40,.10,.41),(.05,'wood',74,.12,.47),(.085,'bowl',88,.31,.40)],
      'ball':[(0,'hide',62,.12,.71),(.13,'hide',68,.08,.46),(.22,'wood',66,.09,.28),(.285,'brush',55,.14,.18)],
      'hit':[(0,'hide',54,.12,.63),(.008,'brush',51,.12,.24),(.028,'wood',64,.11,.24)],
      'windup':[(0,'bass',47,.70,.51),(.09,'bowl',62,.52,.31),(.27,'wood',52,.15,.30),(.46,'bowl',67,.6,.38)],
      'victory':[(0,'silk',69,.47,.48),(.12,'silk',74,.47,.55),(.25,'silk',76,.50,.49),(.43,'bowl',81,.75,.53),(.43,'bass',50,.8,.45)],
      'defeat':[(0,'air',69,.51,.43),(.22,'air',65,.50,.43),(.48,'silk',62,.67,.56),(.48,'bass',50,.66,.30)]}
    events=scores[name];out=np.zeros(round((max(at+l for at,_,_,l,_ in events)+.035)*SR))
    for i,(at,k,n,ln,v) in enumerate(events):
        sig=note(k,n,ln,i+21)*v;start=round(at*SR);out[start:start+len(sig)]+=sig
    return out

def export(label,pcm,is_loop):
    pcm*= (.75 if is_loop else .68)/max(abs(pcm))
    dest=OUT/(label+'.ogg')
    cmd=['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','pipe:','-map_metadata','-1','-c:a','libvorbis','-q:a','3','-fflags','+bitexact','-flags:a','+bitexact','-metadata','title='+label,'-f','ogg',str(dest)]
    subprocess.run(cmd,input=pcm.astype('<f4').tobytes(),check=True)
    return dict(file=dest.name,frames=len(pcm),sample_rate=SR,loop=is_loop,bytes=dest.stat().st_size,sha256=hashlib.sha256(dest.read_bytes()).hexdigest())

if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    bank={name:export(name,loop(name),True) for name in ['yard','map','battle']}
    for n in ['feed','equip','ball','hit','windup','victory','defeat']:bank[n]=export(n,effect(n),False)
    (OUT/'manifest.json').write_text(json.dumps(bank,indent=2)+'\n')
    print(f'{len(bank)} tracks; {sum(x["bytes"] for x in bank.values())} encoded bytes')
