"""Complete the approved Serena voice set with local Qwen GPU inference."""
import os,json,wave,time,faulthandler
faulthandler.dump_traceback_later(45,repeat=True)
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
os.environ['HF_HOME']=str(ROOT/'.runtime/qwen-hf')
os.environ['HF_HUB_OFFLINE']='1'
os.environ['TRANSFORMERS_OFFLINE']='1'
os.environ['TOKENIZERS_PARALLELISM']='false'
print('Loading local GPU environment',flush=True)
import torch
print('Torch loaded:',torch.__version__,flush=True)
import torch._library.utils
if hasattr(torch._library.utils,'get_source'):
    torch._library.utils.get_source=lambda *a,**k:'local_voice.py:1'
if hasattr(torch.library,'get_source'):
    torch.library.get_source=lambda *a,**k:'local_voice.py:1'
import numpy as np
from qwen_tts import Qwen3TTSModel
from make_expressive_voice import style
torch.set_num_threads(4)
if not torch.cuda.is_available():raise RuntimeError('CUDA unavailable; refusing accidental slow CPU batch')
print(torch.__version__,torch.cuda.get_device_name(0),flush=True)
model=Qwen3TTSModel.from_pretrained(str(ROOT/'.runtime/qwen-model'),device_map='cuda:0',dtype=torch.bfloat16,attn_implementation='sdpa',local_files_only=True)
print('Model loaded',flush=True)
faulthandler.cancel_dump_traceback_later()
out=ROOT/'assets/voice_v3';out.mkdir(exist_ok=True)
lines=json.loads((ROOT/'data/voice_lines.json').read_text(encoding='utf8'))
pending=[(key,text) for key,text in lines.items() if not (out/(key+'.wav')).exists()]
batch_size=4
while pending:
    batch=pending[:batch_size]
    start=time.time()
    print('Synthesizing batch:',[key for key,_ in batch],flush=True)
    try:
        with torch.inference_mode():
            audio,sr=model.generate_custom_voice(text=[text for _,text in batch],language=['Chinese']*len(batch),speaker=['Serena']*len(batch),instruct=[style(key) for key,_ in batch],non_streaming_mode=True,max_new_tokens=600)
    except torch.cuda.OutOfMemoryError:
        if batch_size==1:raise
        batch_size=max(1,batch_size//2)
        torch.cuda.empty_cache()
        print('Reducing GPU batch size to',batch_size,flush=True)
        continue
    for (key,text),waveform in zip(batch,audio):
        samples=np.asarray(waveform,dtype=np.float32)
        if len(samples)<sr//2 or float(np.abs(samples).max())<0.005:raise RuntimeError('Invalid audio: '+key)
        target=out/(key+'.wav');temp=target.with_suffix('.tmp')
        with wave.open(str(temp),'wb') as output:
            output.setparams((1,2,sr,0,'NONE','not compressed'))
            output.writeframes((np.clip(samples,-1,1)*32760).astype('<i2').tobytes())
        temp.replace(target)
        print(key,round(len(samples)/sr,2),'seconds audio',flush=True)
    pending=pending[len(batch):]
    print('Batch complete in',round(time.time()-start,2),'seconds;',len(pending),'remaining',flush=True)
print('ALL VOICES COMPLETE',flush=True)
