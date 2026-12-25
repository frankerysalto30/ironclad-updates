import os; ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
import numpy as np, wave
sr=22050; n=sr*8; r=np.random.default_rng(3)
def shape(f): # Rauschen mit Spektrum f, nahtlos schleifbar
    s=np.fft.rfft(r.standard_normal(n)); q=np.fft.rfftfreq(n,1/sr); x=np.fft.irfft(s*f(q),n); return x/np.abs(x).max()
rain=0.55*shape(lambda q:np.exp(-((np.log2(q+1)-11.6)/1.5)**2))+0.4*shape(lambda q:np.exp(-((np.log2(q+1)-8.5)/1.2)**2))
for i in range(900): # einzelne Tropfen
    a=r.integers(n); L=int(sr*0.012); t=np.arange(L)/sr; k=np.sin(2*np.pi*r.uniform(1200,4200)*t)*np.exp(-t*r.uniform(250,600))*r.uniform(.03,.16); rain[(a+np.arange(L))%n]+=k
t=np.arange(n)/n*2*np.pi
g=0.55+0.25*np.sin(t*2+1)+0.2*np.sin(t*5)
wind=g*shape(lambda q:np.exp(-((np.log2(q+1)-8.3)/1.0)**2))+0.35*g**2*shape(lambda q:np.exp(-((q-620)/90)**2))
for nme,x in(("rain",rain),("wind",wind)):
    x=x/np.abs(x).max()*0.85; w=wave.open(ROOT+f"/assets/wetter/{nme}.wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
