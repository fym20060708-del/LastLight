import sys,os,json
import faulthandler
faulthandler.dump_traceback_later(45,repeat=True)
print('Loading installed Torch',flush=True)
import torch
import torch._library.utils
# Source-location introspection in this Torch build scans installed modules on
# Windows. Only debug labels are bypassed; operators and inference are unchanged.
torch._library.utils.get_source=lambda *args,**kwargs: 'voice_inference.py:1'
torch.library.get_source=lambda *args,**kwargs: 'voice_inference.py:1'
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'.runtime/tts'))
sys.path.insert(0,str(ROOT/'.runtime/voice-compat'))
os.environ['HF_HOME']=str(ROOT/'.runtime/hf')
os.environ['HF_HUB_DISABLE_XET']='1'
import types
# Load the Chinese inference path without importing unused English/spaCy pipelines.
package=types.ModuleType('kokoro')
package.__path__=[str(ROOT/'.runtime/tts/kokoro')]
sys.modules['kokoro']=package
print('Loading Chinese model',flush=True)
from kokoro.model import KModel
from loguru import logger
logger.disable('kokoro')
from misaki.zh import ZHG2P
import wave
import numpy as np
repo='hexgrad/Kokoro-82M-v1.1-zh'
torch.set_num_threads(4)
model=KModel(repo_id=repo,config=str(ROOT/'.runtime/models/config.json'),model=str(ROOT/'.runtime/models/kokoro.pth')).eval()
g2p=ZHG2P(version='1.1')
pack=torch.load(ROOT/'.runtime/models/zf_001.pt',weights_only=True)
print('Model ready',flush=True)
faulthandler.cancel_dump_traceback_later()
out=ROOT/'assets/voice';out.mkdir(exist_ok=True)
items=list(json.loads((ROOT/'data/voice_lines.json').read_text(encoding='utf8')).items())
if '--reverse' in sys.argv:items.reverse()
for key,line in items:
    target=out/(key+'.wav')
    if target.exists():continue
    import re
    waves=[]
    for sentence in re.split(r'(?<=[。？！])',line):
        if not sentence.strip():continue
        phonemes,_=g2p(sentence)
        phonemes=phonemes[:500]
        if not phonemes:continue
        waves.append(model(phonemes,pack[min(len(phonemes)-1,len(pack)-1)],speed=0.95).numpy())
        waves.append(np.zeros(5000,dtype=np.float32))
    samples=np.clip(np.concatenate(waves),-1,1)
    with wave.open(str(target),'wb') as output:
        output.setparams((1,2,24000,0,'NONE','not compressed'))
        output.writeframes((samples*32760).astype('<i2').tobytes())
    print(key,flush=True)
