import wave,struct,math,random
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'assets'
random.seed(41)
for name,duration,freq in [('step',.16,85),('touch',.35,420)]:
    rate=22050
    buf=bytearray()
    for i in range(int(rate*duration)):
        t=i/rate
        amp=math.exp(-t*(35 if name=='step' else 18))
        v=(random.uniform(-.25,.25)+.25*math.sin(t*math.tau*freq))*amp
        buf+=struct.pack('<h',int(v*32760))
    with wave.open(str(root/(name+'.wav')),'wb') as f:
        f.setparams((1,2,rate,0,'NONE','not compressed'));f.writeframes(buf)
