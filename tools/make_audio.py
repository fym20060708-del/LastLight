"""Original synthesized ambience; no third-party recordings."""
import math, random, struct, wave
from pathlib import Path
root = Path(__file__).resolve().parents[1] / 'assets'
random.seed(17)
rate = 22050
def save(name, seconds, sampler, loop=False):
    samples = bytearray()
    for n in range(int(rate * seconds)):
        t = n / rate
        v = max(-1, min(1, sampler(t, n)))
        samples.extend(struct.pack('<h', int(v * 32700)))
    with wave.open(str(root / name), 'wb') as w:
        w.setparams((1, 2, rate, 0, 'NONE', 'not compressed'))
        w.writeframes(samples)
save('rain.wav', 12, lambda t,n: random.uniform(-.45,.45) + .035*math.sin(t*2*math.pi*73))
notes = [220,261.6256,329.6276,293.6648,220,196,164.8138,196]
def memory(t,n):
    k = int(t/3)
    age = t%3
    f = notes[k%8]
    return (.16*math.sin(2*math.pi*f*t)+.045*math.sin(2*math.pi*f*2*t))*math.exp(-age*1.6)*min(1,age*40)
save('memory.wav',24,memory)
def scare(t,n):
    if t < 1.7:
        return random.uniform(-.07,.07)*(t/1.7)+.04*math.sin(2*math.pi*65*t)
    u=t-1.7
    return (random.uniform(-.35,.35)+.2*math.sin(2*math.pi*(90+u*120)*u))*math.exp(-u*7)
save('scare.wav',3,scare)
for name in ['rain.wav','memory.wav']:
    (root/(name+'.import')).write_text('[remap]\nimporter="wav"\ntype="AudioStreamWAV"\n\n[params]\nloop/mode=1\nloop/begin=0\nloop/end=-1\n',encoding='utf-8')
