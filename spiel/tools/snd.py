import os as _o; ROOT=_o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))
import subprocess,numpy as np,glob,os
from scipy.signal import butter,sosfilt,fftconvolve,resample
from scipy.io import wavfile
SR=44100; S=ROOT+'/.quellen/snd/'; O=ROOT+'/assets/snd/'; R=np.random.default_rng(4)
def load(f):
    d=subprocess.run(['ffmpeg','-v','error','-i',S+f,'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout; return np.frombuffer(d,'f4').astype('f8')
def bp(a,lo=None,hi=None,o=2):
    if lo: a=sosfilt(butter(o,lo,'high',fs=SR,output='sos'),a)
    if hi: a=sosfilt(butter(o,hi,'low',fs=SR,output='sos'),a)
    return a
def pit(a,r): return resample(a,int(len(a)/r)) if r!=1 else a
def pad(a,n): return np.pad(a,(0,max(0,n-len(a))))[:n]
def save(n,a,peak=.92,fo=.05):
    a=a.copy(); k=min(int(fo*SR),len(a)); a[-k:]*=np.linspace(1,0,k); a-=a.mean()*0; a=a/np.abs(a).max()*peak; wavfile.write(O+n+'.wav',SR,(a*32767).astype('i2'))
def cut(a,t,l):
    i=int(t*SR)-2205; j=i+np.argmax(np.abs(a[i:i+6615])>.12*np.abs(a[i:i+6615]).max()); s=a[max(0,j-40):j+int(l*SR)].copy(); s[:20]*=np.linspace(0,1,20); return s/np.abs(s).max()
g='gunshot-sounds/sounds/sounds/'
sks=load(g+'sks.wav');mos=load(g+'mosin.wav');cz=load(g+'cz.wav');sh=load(g+'shotty.wav')
SKS=[cut(sks,t,1.1) for t in(3.3,6.0,7.7,9.7)]; MOS=[cut(mos,t,1.1) for t in(1.65,3.55,5.95)]; CZ=[cut(cz,t,1.1) for t in(2.8,4.05,5.5)]; SH=[cut(sh,max(.06,np.argmax(np.abs(sh))/SR),.55)]
def ir(T,lo,hi,early=True):
    n=int(T*SR); x=R.standard_normal(n)*np.exp(-6.9*np.arange(n)/n); x=bp(x,lo,hi); x/=np.sqrt((x**2).sum())
    if early:
        for d,a in((.031,.5),(.057,.4),(.093,.32),(.142,.26),(.211,.2)): x[int(d*SR):int(d*SR)+30]+=R.standard_normal(30)*a*.12
    x[:int(.012*SR)]=0; return x
IRo=ir(1.7,150,4200); IRd=ir(2.6,60,1100)
def thump(f0,f1,d,n):
    t=np.arange(n)/SR; f=f1+(f0-f1)*np.exp(-t*28); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/d)
def crack(n,d=.006): 
    t=np.arange(n)/SR; return bp(R.standard_normal(n),1800,12000)*np.exp(-t/d)
def comp(a,dr): return np.tanh(a*dr)/np.tanh(dr)
def gun(name,src,p,sub,cr,tail,ln,dr=2.2,lo=35,hi=15000,body=.9):
    for v in range(3):
        n=int(ln*SR); s=pad(pit(src[v%len(src)],p*(1+(v-1)*.018)),n); s=bp(s,lo,hi)
        x=s*body+thump(sub[0]*(1+.03*v),sub[1],sub[2],n)*sub[3]+crack(n)*cr
        x=comp(x,dr); w=fftconvolve(x[:int(.25*SR)],IRo)[:n]; w=pad(w,n); x=x+w/np.abs(w).max()*tail
        save(f'fire_{name}_{v}',comp(x,1.2))
    d=bp(x,None,900,2); n=int(2.4*SR); w=pad(fftconvolve(pad(d,n),IRd),n); save(f'far_{name}',pad(bp(x,None,1400),n)*.5+w/np.abs(w).max()*.9,.8,.4)
gun('rifle',SKS,1.06,(150,55,.055,.7),.35,.30,1.1)
gun('ak',SKS,.9,(130,48,.07,.85),.3,.32,1.2)
gun('battle',MOS,1.08,(125,45,.08,.8),.35,.34,1.3)
gun('smg',CZ,1.12,(190,75,.04,.55),.3,.22,.8)
gun('pistol',CZ,.98,(170,65,.05,.6),.35,.26,.9)
gun('sniper',MOS,.88,(110,38,.13,1.0),.4,.45,1.7,2.6)
gun('heavy',MOS,.72,(95,30,.2,1.3),.45,.55,2.0,3.2)
gun('shotgun',SH+MOS[:2],.85,(115,40,.11,1.1),.25,.38,1.3,2.8)
for v in range(3):
    n=int(.45*SR); x=bp(pad(pit(CZ[v],1.2),n),200,2600)*.8+thump(180,90,.03,n)*.5+bp(R.standard_normal(n),900,5000)*np.exp(-np.arange(n)/SR/.03)*.25; save(f'fire_supp_{v}',x,.55)
# explosion
for v in range(2):
    n=int(3.6*SR); t=np.arange(n)/SR; ex=pad(load(['chunky-explosion/Chunky Explosion.mp3','explosions-4/explosion1_0.ogg'][v]),n); ex/=np.abs(ex).max()
    nz=bp(R.standard_normal(n),None,700)*np.exp(-t/.35); nz/=np.abs(nz).max(); x=comp(ex*.7+thump(90,26,.45,n)*1.1+nz*.8+crack(n,.012)*.5,2.8); w=fftconvolve(x[:SR],IRd)[:n]; w=pad(w,n); save(f'explosion_{v}',x+w/np.abs(w).max()*.5,.95,.8)
save('explosion_far',load('muffled-distant-explosion/NenadSimic - Muffled Distant Explosion.wav'),.8,.5)
# reload foley
def tr(a): 
    i=np.where(np.abs(a)>.03*np.abs(a).max())[0]; return a[i[0]:i[-1]]
save('mag_out',tr(load('gun-reload-sound-effects/clipload1.wav')),.6,.02); save('mag_in',tr(load('gun-reload-sound-effects/clipload2.wav')),.7,.02)
save('shell_in',tr(load('gun-reload-sound-effects/singlebullet1.wav')),.6,.02); save('pump',tr(load('gun-reload-sounds/shotguncock_0.wav')),.7,.02)
save('bolt',tr(load('2-gun-reloads/gun_reload_-_starninjas/gun_reload.1.ogg')),.6,.02); save('dry',tr(load('gun-reload-lock-or-click-sound/gun_reload_lock_or_click_sound.mp3')),.5,.02)
ks=sorted(glob.glob(S+'k/**/footstep0*.ogg',recursive=True)); 
for i,f in enumerate(ks[:10]): save(f'step_{i}',bp(load(os.path.relpath(f,S)),60,7000),.6,.02)
ms=sorted(glob.glob(S+'k/**/impactMetal*.ogg',recursive=True)); 
for i,f in enumerate(ms[:5]):
    a=tr(load(os.path.relpath(f,S))); save(f'imp_metal_{i}',a,.6,.03)
print(len(ks),len(ms))
for i in range(1,12): save(f'death_{i-1}',load(f'death-sounds-0/exewinDeathSoundsPack/exewinDeathSoundsPack/{i}.ogg'),.6,.02)
for v in range(4):
    n=int(.35*SR);t=np.arange(n)/SR
    x=bp(R.standard_normal(n),700,6000)*np.exp(-t/.018)+bp(R.standard_normal(n),200,1500)*np.exp(-t/.05)*1.4; k=(R.random(n)<.0025*np.exp(-t/.12)*8)*R.standard_normal(n); x+=bp(k,1500,9000)*2; save(f'imp_conc_{v}',x,.6)
    n=int(.2*SR);t=np.arange(n)/SR; x=thump(140+20*v,60,.03,n)+bp(R.standard_normal(n),300,2500)*np.exp(-t/.022)*.8; save(f'imp_flesh_{v}',x,.7,.02)
    n=int(.28*SR);t=np.arange(n)/SR; e=np.exp(-((t-.05)/.035)**2); f=3800-7000*t; x=bp(R.standard_normal(n),1500,9000)*e+np.sin(2*np.pi*np.cumsum(np.clip(f,900,None))/SR)*e*.12; save(f'whiz_{v}',x,.5)
    n=int(.5*SR);t=np.arange(n)/SR; x=sum(np.exp(-t/(.09/(k+1)))*np.sin(2*np.pi*fq*(1+.03*v)*t) for k,fq in enumerate((3100,5270,7400))); y=x.copy(); 
    for d,a in((.11,.6),(.19,.4),(.25,.25)): y[int(d*SR):]+=x[:n-int(d*SR)]*a
    save(f'shell_{v}',y,.25)
# UI
def tone(fs,d,n,a=.002): 
    t=np.arange(n)/SR; return sum(np.sin(2*np.pi*f*t)*w for f,w in fs)*np.exp(-t/d)*np.clip(t/a,0,1)
n=int(.09*SR); save('hit',bp(R.standard_normal(n),2500,9000)*np.exp(-np.arange(n)/SR/.008)+tone([(1900,.5),(2700,.3)],.014,n),.7,.01)
n=int(.3*SR); save('kill',np.pad(tone([(880,.6),(1320,.5),(2640,.2)],.05,n),(0,0))+tone([(140,.8)],.05,n)+bp(R.standard_normal(n),2500,9000)*np.exp(-np.arange(n)/SR/.008)*.6,.75,.02)
n=int(.35*SR); save('headshot',tone([(1560,.6),(3120,.5),(4687,.35)],.08,n)+bp(R.standard_normal(n),2000,9000)*np.exp(-np.arange(n)/SR/.01),.75,.02)
n=int(.05*SR); save('ui_hover',tone([(1400,1)],.01,n),.25,.01); n=int(.16*SR); save('ui_click',tone([(520,1),(1040,.5)],.035,n)+bp(R.standard_normal(n),1500,6000)*np.exp(-np.arange(n)/SR/.006)*.5,.45,.02)
n=int(.7*SR); a=np.zeros(n)
for i,f in enumerate((523,659,784,1046)): a[int(i*.07*SR):]+=tone([(f,.6),(f*2,.25)],.16,n-int(i*.07*SR))
save('streak',a,.5,.05)
n=int(.5*SR); save('beep',tone([(1046,1),(2093,.3)],.12,n),.4)
# heartbeat, swish, slide, throw
n=int(.9*SR); h=np.zeros(n); q=thump(75,42,.07,int(.35*SR)); h[:len(q)]+=q; h[int(.26*SR):int(.26*SR)+len(q)]+=q*.7; save('heart',h,.8)
n=int(.3*SR); t=np.arange(n)/SR; save('swing',bp(R.standard_normal(n),500,3500)*np.exp(-((t-.1)/.05)**2),.5)
n=int(.7*SR); t=np.arange(n)/SR; save('slide',bp(R.standard_normal(n),250,2600)*np.clip(t/.05,0,1)*np.exp(-t/.28)*(1+.4*np.sin(2*np.pi*31*t)),.5)
n=int(.18*SR); t=np.arange(n)/SR; save('cloth',bp(R.standard_normal(n),900,4500)*np.exp(-((t-.06)/.035)**2),.3); 
n=int(.25*SR); save('pin',tone([(4200,.5),(6100,.4)],.04,n)+crack(n,.004),.4)
n=int(.12*SR); save('nade_bounce',tone([(900,.6),(2300,.5),(3900,.3)],.02,n)+crack(n,.004)*.4,.5)
# ambience 16s loop: wind + distant rumble
n=16*SR; f=np.fft.rfftfreq(n,1/SR); 
def loopn(sh): X=(R.standard_normal(len(f))+1j*R.standard_normal(len(f)))*sh; X[0]=0; y=np.fft.irfft(X,n); return y/np.abs(y).max()
t=np.arange(n)/SR; w1=loopn(1/(1+(f/280)**2)*(f>40)); w2=loopn(np.exp(-((f-650)/260)**2)); r=loopn(np.exp(-((f-48)/20)**2)); a=w1*(.6+.25*np.sin(2*np.pi*2*t/16))+w2*.25*(.5+.5*np.sin(2*np.pi*3*t/16+1))**2+r*.35; a=a/np.abs(a).max()*.5; wavfile.write(O+'ambience.wav',SR,(a*32767).astype('i2'))
# jet flyby
n=int(6*SR);t=np.arange(n)/SR; e=np.exp(-((t-2.6)/.9)**2)+.5*np.exp(-np.clip(t-2.6,0,None)/1.2)*(t>2.6); x=bp(R.standard_normal(n),80,1500)*e+bp(R.standard_normal(n),2000,7000)*np.exp(-((t-2.4)/.5)**2)*.6; save('jet',x,.9,1)
# menu / match music: dark pulse 90bpm loop, 8 bars
bpm=92; b=60/bpm; bars=8; n=int(bars*4*b*SR); m=np.zeros(n+SR*3); chords=[(55,82.4,110,130.8),(43.65,87.3,110,130.8),(49,73.4,98,123.5),(41.2,82.4,103.8,123.5)]
def add(at,x): i=int(at*SR); m[i:i+len(x)]+=x
for ba in range(bars):
    c=chords[(ba//2)%4]; L=int(4*b*SR*1.15); t=np.arange(L)/SR; pad_=np.zeros(L)
    for fq in c:
        for det in(-.004,0,.0037):
            ph=R.random()*6; pad_+=sum(np.sin(2*np.pi*fq*(1+det)*h*t+ph*h)/h**1.4 for h in range(1,8))
    add(ba*4*b,bp(pad_,None,650)*np.clip(t/.5,0,1)*np.clip((L/SR-t)/.5,0,1)*.045)
    for s in range(16):
        L2=int(.16*SR); t2=np.arange(L2)/SR; add(ba*4*b+s*b/4,bp(sum(np.sin(2*np.pi*c[0]*2*h*t2)/h for h in range(1,12)),None,500+500*np.sin(ba+s*.4)**2)*np.exp(-t2/.06)*(.16 if s%4 else .24))
    for s in(0,6,8,14): add(ba*4*b+s*b/4,thump(120,42,.12,int(.4*SR))*(.55 if s in(0,8) else .3))
    for s in(4,12): add(ba*4*b+s*b/4,bp(R.standard_normal(int(.3*SR)),900,5000)*np.exp(-np.arange(int(.3*SR))/SR/.05)*.22)
m[:SR*3]+=m[n:n+SR*3]; m=comp(m[:n],1.4); m=m/np.abs(m).max()*.6; wavfile.write(''+ROOT+'/.ausgabe/music.wav',SR,(m*32767).astype('i2')); subprocess.run(['ffmpeg','-v','error','-y','-i',''+ROOT+'/.ausgabe/music.wav','-c:a','libvorbis','-q:a','5',O+'music.ogg'])
