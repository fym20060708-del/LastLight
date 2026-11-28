"""Cache the official CustomVoice model for local, offline GPU synthesis."""
import json,urllib.request,concurrent.futures,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'.runtime/qwen-model';DEST.mkdir(exist_ok=True)
REPO='Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice'
files=json.load(urllib.request.urlopen('https://huggingface.co/api/models/'+REPO+'/tree/main?recursive=true',timeout=60))
def download(item):
    name=item['path'];size=item['size'];target=DEST/name
    if target.exists() and target.stat().st_size==size:return
    target.parent.mkdir(exist_ok=True,parents=True)
    temporary=target.with_suffix(target.suffix+'.partial')
    for attempt in range(10):
        try:
            offset=temporary.stat().st_size if temporary.exists() else 0
            if offset==size:
                temporary.replace(target);print(name,size,flush=True);return
            url='https://huggingface.co/'+REPO+'/resolve/main/'+name+'?download=true&cache='+str(time.time_ns())
            request=urllib.request.Request(url,headers={'Range':f'bytes={offset}-'})
            with urllib.request.urlopen(request,timeout=45) as source:
                append=offset>0 and source.status==206
                if offset and not append:raise RuntimeError('Server did not honor resume range')
                print('Downloading',name,'from byte',offset,flush=True)
                with temporary.open('ab' if append else 'wb') as output:
                    while chunk:=source.read(256*1024):output.write(chunk)
            if temporary.stat().st_size!=size:raise RuntimeError('size mismatch')
            temporary.replace(target)
            print(name,size,flush=True);return
        except Exception as exc:
            print('Retry',name,type(exc).__name__,str(exc),flush=True)
            if attempt==9:raise
            time.sleep(2)
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
    list(pool.map(download,[i for i in files if i['type']=='file' and i['path']!='.gitattributes']))
print('MODEL COMPLETE',flush=True)
