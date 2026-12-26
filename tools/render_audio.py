"""Original sound-design source; no samples or third-party music. Requires numpy/scipy/ffmpeg."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
import subprocess, tempfile, wave
RATE=24000
RNG=np.random.default_rng(18231)
OUT=Path(__file__).resolve().parents[1]/"art"/"audio"
OUT.mkdir(exist_ok=True)
def time(d): return np.arange(round(RATE*d))/RATE
def noise(t,lo,hi):
    n=sosfilt(butter(2,[lo,hi],btype="bandpass",fs=RATE,output="sos"),RNG.normal(0,1,t.size))
    return n/(np.std(n)+1e-9)
def env(t,a,d): return np.minimum(t/a,1)*np.exp(-t/d)
def ring(t,fs,decay):
    return sum(np.sin(2*np.pi*f*t+RNG.uniform(0,2*np.pi))*np.exp(-t/(decay*(1-i*.11)))/(i+1) for i,f in enumerate(fs))
def sweep(t,f0,f1):
    return np.sin(2*np.pi*(f0*t+(f1-f0)*t*t/(2*t[-1])))
def make(name,d,x):
    x=np.tanh(x); x*=np.minimum(1,np.arange(x.size)/80)*np.minimum(1,np.arange(x.size)[::-1]/150)
    x=x*.85/(np.max(np.abs(x))+1e-9)
    with tempfile.NamedTemporaryFile(suffix=".wav") as h:
        with wave.open(h.name,"wb") as f:
            f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes((x*32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg","-y","-loglevel","error","-i",h.name,"-c:a","libvorbis","-q:a","4",str(OUT/(name+".ogg"))],check=True)
for n in ("step1","step2","step3"):
    t=time(.21); make(n,.21,noise(t,100,900)*env(t,.008,.037)*.55 + noise(t,1500,5400)*env(t,.020,.06)*.15)
t=time(.47);make("steel",.47,noise(t,400,5500)*env(t,.075,.07)*.65 + ring(t,[625,1107,2025,3108],.09)*.25)
t=time(.57);make("fire",.57,noise(t,110,2500)*env(t,.06,.15)*.65 + noise(t,2200,6800)*env(t,.015,.15)*(.19+.12*np.sin(t*330))+.17*sweep(t,195,65)*env(t,.02,.12))
t=time(.67);make("ice",.67,noise(t,1600,9000)*env(t,.025,.12)*.42 + ring(t,[881,1459,2371,4223],.19)*.45 + noise(t,80,700)*env(t,.02,.11)*.30)
t=time(.45);make("lightning",.45,noise(t,250,6000)*env(t,.004,.12)*(0.34+.28*np.sign(np.sin(2*np.pi*49*t)))+.30*sweep(t,150,55)*env(t,.01,.12))
t=time(.72);make("void",.72,noise(t,55,950)*env(t,.12,.23)*.45 + sweep(t,170,38)*env(t,.035,.24)*.48+ring(t,[243,353,576],.15)*.12)
t=time(.38);make("hit",.38,noise(t,140,1450)*env(t,.003,.06)*.58+noise(t,2100,6300)*env(t,.006,.025)*.20+.36*sweep(t,110,36)*env(t,.006,.08))
t=time(.61);make("slam",.61,noise(t,45,600)*env(t,.008,.18)*.48+.5*sweep(t,105,36)*env(t,.004,.15)+noise(t,2400,6500)*env(t,.005,.065)*.12)
t=time(.35);make("dash",.35,noise(t,450,2500)*env(t,.08,.065)*.67 + .18*sweep(t,400,90)*env(t,.04,.08))
t=time(.33);make("loot",.33,ring(t,[1320,1991,2687,4134],.095)*.55+noise(t,1900,6800)*env(t,.005,.05)*.16)
t=time(.82);make("unique",.82,ring(t,[344,721,1157,1799,2831],.26)*.68+noise(t,900,6000)*env(t,.025,.14)*.08)
t=time(.26);make("craft",.26,ring(t,[810,1220,2395,3911],.065)*.35+noise(t,450,7000)*env(t,.004,.035)*.26)
t=time(1.4);make("portal",1.4,noise(t,50,600)*env(t,.18,.42)*.35+ring(t,[92,157,278,427],.6)*env(t,.12,.8)*.5)
t=time(.48);make("tonic",.48,noise(t,700,2800)*env(t,.04,.11)*(.21+.14*np.sin(t*88))+.25*ring(t,[580,976,1502],.12))
t=time(8); wind=noise(t,42,550)*.22 + noise(t,500,1700)*.035
wind*=.45+.45*np.sin(2*np.pi*t/8)**2
make("ambience",8,wind)
