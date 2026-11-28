import json,wave,array,hashlib
from pathlib import Path
root=Path(__file__).resolve().parents[1]
expected=json.loads((root/'data/voice_lines.json').read_text(encoding='utf8'))
records={}
compared=0
for key in expected:
    path=root/'assets/voice_v3'/(key+'.wav')
    assert path.is_file(),f'missing {key}'
    content=path.read_bytes()
    old=root/'assets/voice'/(key+'.wav')
    if old.exists():
        assert hashlib.sha256(content).digest()!=hashlib.sha256(old.read_bytes()).digest(),f'old audio reused: {key}'
        compared+=1
    with wave.open(str(path)) as stream:
        duration=stream.getnframes()/stream.getframerate()
        assert stream.getsampwidth()==2 and stream.getnchannels()==1,f'unsupported format {key}'
        samples=array.array('h',stream.readframes(stream.getnframes()))
        peak=max(map(abs,samples),default=0)
        assert peak>100 and 0.5<duration<100,f'invalid or silent audio {key}'
        records[key]={'sha256':hashlib.sha256(content).hexdigest(),'seconds':round(duration,3),'sample_rate':stream.getframerate()}
manifest={'model':'Qwen3-TTS-12Hz-1.7B-CustomVoice','speaker':'Serena','count':len(records),'records':records}
(root/'data/voice_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf8')
print('PASS',len(records),'replacement files;',compared,'old files compared;',round(sum(r['seconds'] for r in records.values()),1),'seconds')
