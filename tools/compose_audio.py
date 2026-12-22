"""Original Bell Tower Bounce audio. Rebuild with Python, numpy, scipy, ffmpeg."""
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write
from pathlib import Path
import subprocess
SR=44100
rng=np.random.default_rng(908)
out=Path(__file__).resolve().parents[1]/"audio"
def t(d): return np.arange(round(d*SR))/SR
def hz(n): return 440*2**((n-69)/12)
def env(x,attack,decay,tail=.05):
    return np.minimum(x/attack,1)*np.exp(-x/decay)*np.minimum((x[-1]-x)/tail,1)
def sine(p): return np.sin(2*np.pi*p)
def noise(x,lo,hi):
    return sosfilt(butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),rng.normal(0,1,len(x)))
def note(n,d,kind):
    x=t(d); f=hz(n)
    if kind=='pad':
        a=np.sin(np.pi*np.minimum(x/.8,1)/2)**2
        r=np.sin(np.pi*np.minimum((d-x)/1.25,1)/2)**2
        return (sine(f*x)+.25*sine(f*1.003*x)+.24*sine(f*1.997*x)+.08*sine(3*f*x))*a*r*(.9+.1*sine(.17*x))
    if kind=='harp':
        return (sine(f*x)+.34*sine(2.002*f*x)*np.exp(-x*2)+.13*sine(3.01*f*x)*np.exp(-x*5))*env(x,.013,.61,.15)
    return (sine(f*x)+.28*sine(2.003*f*x)*np.exp(-x*2.4)+.12*sine(3.008*f*x)*np.exp(-x*4)+.032*sine(5.97*f*x)*np.exp(-x*7)+.018*noise(x,1200,3300)*np.exp(-x*35))*env(x,.009,1.0,.22)
beat=60/68
N=round(64*beat*SR)
mix=np.zeros((N,2))
def add(sig, seconds, gain, pan=0):
    i=(np.arange(len(sig))+round(seconds*SR))%N
    mix[i,0]+=gain*sig*np.sqrt((1-pan)/2)
    mix[i,1]+=gain*sig*np.sqrt((1+pan)/2)
chords=[(45,57,60,64,71),(41,53,57,60,64),(48,55,60,64,67),(43,55,57,62,67),
        (45,52,57,60,64),(41,53,57,60,67),(50,57,60,65,69),(43,55,59,62,67),
        (48,55,60,64,71),(43,55,59,62,69),(45,57,60,64,67),(41,53,57,60,64),
        (50,57,62,65,69),(41,53,57,60,67),(43,55,57,62,67),(45,52,57,60,64)]
melodies=[[(0,76),(1.5,74),(2.75,72)],[(.5,69),(2,72)],[(0,74),(2,76),(3,79)],[(0,74),(2.5,71)],
          [(0,76),(1.5,79),(3,81)],[(0,79),(2,76)],[(0,74),(1.75,77),(3,76)],[(0,74),(2.5,71)],
          [(0,79),(1.5,76),(3,74)],[(0,71),(2,74)],[(0,76),(1.5,72),(3,69)],[(0,72),(2.5,76)],
          [(0,77),(1.5,74),(3,69)],[(0,72),(2,76)],[(0,74),(2.5,71)],[(0,69),(2,72)]]
for b,chord in enumerate(chords):
    start=b*4*beat
    for i,n in enumerate(chord[:4]):
        add(note(n,4*beat+1.8,'pad'),start-.8,.027 if i==0 else .018,[-.22,-.6,.45,.16][i])
    add(note(chord[0],3,'keys'),start,.16,-.08)
    for k,n in enumerate([chord[1],chord[2],chord[3],chord[4],chord[2],chord[3]]):
        add(note(n,2.1,'harp'),start+(.5+k*.55)*beat,.07*(.85+.15*rng.random()),-.4+(.8*k/5))
    for k,n in melodies[b]:
        add(note(n,3.6,'keys'),start+k*beat,.15,.18)
# Circular ambience wraps tails naturally into track start, so loop never clicks.
wet=mix.copy()
for delay,gain in [(.091,.12),(.157,.14),(.239,.12),(.327,.10),(.49,.07),(.67,.045),(.97,.027)]:
    wet+=gain*np.roll(mix[:,::-1],round(delay*SR),axis=0)
wet*=.73/max(np.max(abs(wet)),.73)
def wav(name,sig):
    sig=np.asarray(sig); peak=np.max(abs(sig))
    if peak>.88: sig=sig*.88/peak
    write(out/name,SR,(sig*32767).astype(np.int16))
wav("music-master.wav",wet)
subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(out/'music-master.wav'),'-c:a','libvorbis','-q:a','5',str(out/'music.ogg')],check=True)
(out/'music-master.wav').unlink()
def sweep(d,f0,f1,decay,amp=.6,no=0,harm=.17):
    x=t(d); f=f0*(f1/f0)**(x/d); ph=np.cumsum(f)/SR
    return amp*(sine(ph)+harm*sine(2*ph)+no*noise(x,450,3300))*env(x,.013,decay,.08)
def bell(d,f,amp=.8):
    x=t(d); s=0*x
    for ratio,weight,decay in [(1,1,.85),(2.003,.42,.45),(2.76,.19,.32),(4.07,.10,.15),(5.42,.055,.09)]:
        s+=weight*sine(f*ratio*x)*env(x,.005,decay,.15)
    return amp*s
def place(base,s,at,amp=1):
    i=round(at*SR); end=min(len(base)-i,len(s))
    if end>0: base[i:i+end]+=amp*s[:end]
wav('jump.wav',sweep(.25,270,740,.12,.55,.16)+sweep(.25,500,960,.09,.16))
x=t(.24); wav('land.wav',(.53*sine(100*x)*np.exp(-x*25)+.7*noise(x,160,1100)*np.exp(-x*18))*env(x,.005,.30,.05))
x=t(.85); spring=sweep(.85,140,1030,.26,.60,.14,.32)
for a,f in [(0,330),(.11,494),(.22,659),(.35,880)]:
    place(spring,bell(.46,f,.24),a)
wav('spring.wav',spring)
wav('boost.wav',sweep(.55,240,1050,.22,.48,.38)+sweep(.55,430,1400,.18,.16,0,.09))
wav('bell.wav',bell(2.4,293.66,.72))
x=t(.75); star=0*x
for a,f in [(0,659.25),(.09,880),(.18,1046.5)]: place(star,bell(.56,f,.36),a)
wav('star.wav',star)
x=t(.30); wav('hit.wav',(.6*sine(97*x)*np.exp(-x*23)+.7*noise(x,240,2500)*np.exp(-x*17))*env(x,.005,.3,.05))
x=t(1.05); splash=(noise(x,170,4500)*.8+noise(x,70,450)*.4)*env(x,.027,.23,.13)
for a in [.12,.21,.39,.52]: place(splash,sweep(.15,340,100,.10,.11,.36),a)
wav('splash.wav',splash)
x=t(2.4); defeat=0*x
for a,n in [(0,69),(.32,64),(.75,60),(.99,57)]: place(defeat,note(n,1.38,'keys'),a,.50)
wav('out.wav',defeat)
wav('oil.wav',bell(.7,523.25,.35))
wav('ui.wav',sweep(.105,460,550,.065,.23,0,.09))
