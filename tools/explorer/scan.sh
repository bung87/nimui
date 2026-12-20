#!/bin/bash
# Runs every component-explorer view XML through nimui's builder (tools/render_xml) and summarises
# crashes + "unknown component/property" warnings.   usage: scan.sh <component-explorer dir> [render_xml binary]
EXP=${1:?component-explorer dir}; BIN=${2:-/tmp/render_xml}; OUT=/tmp/scan; rm -rf $OUT; mkdir -p $OUT
export LD_LIBRARY_PATH=${SDL_LIB:-/home/claude/work/sdl3/sdl3-3.4.16-linux-x64/lib}
for f in $EXP/assets/views/*.xml; do n=$(basename $f .xml)
  timeout 30 $BIN $f $OUT/$n.png 900 700 >$OUT/$n.out 2>$OUT/$n.err; echo $? > $OUT/$n.rc; done
python3 - <<'PY'
import glob,collections,os,re
rc=collections.Counter(); warns=collections.Counter(); crashed=[]
for f in sorted(glob.glob('/tmp/scan/*.rc')):
    n=os.path.basename(f)[:-3]; code=open(f).read().strip(); rc[code]+=1
    err=open(f'/tmp/scan/{n}.err').read()
    if code!='0': crashed.append((n,(err.strip().split('\n') or [''])[-1][:120]))
    for w in re.findall(r"WARNING: ([^\n]*)",err): warns[w]+=1
print('views:',sum(rc.values()),' ok:',rc.get('0',0),' crashed:',len(crashed))
for c in crashed: print('  CRASH',c)
print('distinct warnings:',len(warns))
for w,c in warns.most_common(60): print(f'  {c:3d} {w}')
PY
