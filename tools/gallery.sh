#!/bin/bash
# usage: run.sh name1 name2 ...  -> renders those samples into /tmp/gal/sel.png contact sheet
cd /home/claude/work/nimui
python3 - "$@" <<'PY'
import sys,subprocess,json
from PIL import Image, ImageDraw
names=sys.argv[1:]
S=json.load(open('/tmp/gal/samples.json'))
cols=4; cw,ch=300,190
rows=(len(names)+cols-1)//cols
W=Image.new('RGB',(cols*cw,rows*ch),'white'); d=ImageDraw.Draw(W)
for i,n in enumerate(names):
    open(f'/tmp/gal/{n}.xml','w').write(f'<vbox style="padding:10px;width:280px;">{S[n]}</vbox>')
    r=subprocess.run(['/tmp/render_xml',f'/tmp/gal/{n}.xml',f'/tmp/gal/{n}.png',str(cw),str(ch-18)],capture_output=True,text=True,timeout=30)
    err=[l for l in (r.stdout+r.stderr).splitlines() if 'Error' in l or 'WARNING' in l]
    x,y=(i%cols)*cw,(i//cols)*ch
    try: W.paste(Image.open(f'/tmp/gal/{n}.png').convert('RGB'),(x,y+16))
    except Exception: pass
    d.text((x+3,y+2),n+(' !! '+err[0][:60] if err else ''),fill='red'); d.rectangle((x,y,x+cw-1,y+ch-1),outline='#ccc')
W.save('/tmp/gal/sel.png')
PY
