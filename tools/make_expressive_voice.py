"""Generate game voice assets using the official Qwen3-TTS demo API.
Original fictional dialogue only; a built-in voice, no voice cloning.
"""
import json,time,urllib.request,urllib.error
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BASE='https://qwen-qwen3-tts.hf.space'
OUT=ROOT/'assets/voice_v3';OUT.mkdir(exist_ok=True)
lines=json.loads((ROOT/'data/voice_lines.json').read_text(encoding='utf8'))
def style(key):
    base='自然的中文年轻女性说话，像电影中的人物，不要播音腔，不要念书。保持同一个人的音色，重音随意思变化，语句间自然换气。'
    if key.startswith(('final','mirror','frame')):return base+'压低声音，恐惧中努力保持镇定，有迟疑和紧张，但不要尖叫。'
    if key.startswith('mailbox'):return base+'克制的愤怒和受伤，质问家人的隐瞒，句尾有力量，不要大喊。'
    if key.startswith('good'):return base+'温柔而悲伤，终于释然，像在给姐姐说心里话，避免夸张哭腔。'
    if key.startswith('bad'):return base+'犹豫、不安，努力说服自己，最后一句轻而诡异。'
    return base+'带一点疑惑和思索，像独自调查时低声自言自语，避免每句话同一种升降调。'
def generate(key,text):
    target=OUT/(key+'.wav')
    if target.exists():return
    body=json.dumps({'data':[text,'Chinese','Serena',style(key),'1.7B']}).encode()
    request=urllib.request.Request(BASE+'/gradio_api/call/generate_custom_voice',body,{'Content-Type':'application/json'})
    event=json.load(urllib.request.urlopen(request,timeout=60))['event_id']
    state=''
    result=None
    with urllib.request.urlopen(BASE+'/gradio_api/call/generate_custom_voice/'+event,timeout=240) as stream:
        for raw in stream:
            line=raw.decode('utf8').strip()
            if line.startswith('event:'):state=line[6:].strip()
            if line.startswith('data:') and state in ('complete','error'):
                result=json.loads(line[5:]);break
    if state!='complete' or not result or not result[0]:raise RuntimeError(str(result))
    url=result[0]['url']
    if url.startswith('/'):url=BASE+url
    with urllib.request.urlopen(url,timeout=90) as source:audio=source.read()
    if audio[:4] not in (b'RIFF',b'fLaC'):raise RuntimeError('Invalid audio response')
    target.write_bytes(audio)
    print(key,result[1] if len(result)>1 else '',flush=True)
if __name__=='__main__':
    import sys
    keys=list(lines)
    if '--sample' in sys.argv:keys=['intro_2','mirror_3','good_3']
    failed=[]
    for key in keys:
        try:generate(key,lines[key])
        except Exception as exc:
            print('FAILED',key,str(exc),flush=True);failed.append(key)
            if len(failed)>=2:break
    if failed:raise SystemExit(1)
