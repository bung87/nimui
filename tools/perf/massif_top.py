#!/usr/bin/env python3
"""usage: massif_top.py <massif.out> [N]  -- peak-snapshot allocation summary: top toolkit functions (inclusive bytes), mesa/SDL share."""
import re,sys,subprocess,collections
t=subprocess.run(['ms_print',sys.argv[1]],capture_output=True,text=True).stdout
N=int(sys.argv[2]) if len(sys.argv)>2 else 25
L=t.split('\n'); num=int(re.search(r'(\d+) \(peak\)',t).group(1))
st=[i for i,l in enumerate(L) if re.match(r'^\s*%d\s+'%num,l) and len(l.split())==6][0]
tot=int(L[st].split()[2].replace(',',''))
agg=collections.Counter(); mesa=sdl=0
std=('malloc.nim','alloc.nim','arc.nim','seqs.nim','strs.nim','system.nim','memalloc.nim','tables.nim','tableimpl.nim','hashes.nim','sysstr.nim','assertions.nim','sequtils.nim','strutils.nim','comparisons.nim','seqs_v2.nim','strs_v2.nim','options.nim','algorithm.nim','dollars.nim','typedthreads.nim','typeinfo.nim','parseutils.nim','os.nim','macros.nim')
for l in L[st+1:]:
    if re.match(r'^\s*\d+\s+[\d,]+\s+[\d,]+',l): break
    m=re.match(r'^([| ]*)->(\d+\.\d+)% \(([\d,]+)B\) 0x[0-9A-F]+: (.*)$',l)
    if not m: continue
    b=int(m.group(3).replace(',','')); d=len(m.group(1).replace(' ','')); txt=m.group(4)
    if d==0:
        if 'gallium' in txt or 'mesa' in txt.lower() or 'libGL' in txt or 'libLLVM' in txt: mesa+=b
        elif 'libSDL' in txt: sdl+=b
    fms=re.findall(r'\(([\w.]+\.nim):(\d+)\)',txt); fm=None
    if fms:
        class _M:
            def __init__(s,a): s.a=a
            def group(s,i): return s.a[i-1]
        fm=_M(fms[-1])
    if fm and fm.group(1) not in std:
        name=re.sub(r'ref<[^<>]*(?:<[^<>]*>[^<>]*)*>','ref',txt.split(' (')[0].split('(')[0])[:70]
        agg[f'{name} ({fm.group(1)}:{fm.group(2)})']=max(agg[f'{name} ({fm.group(1)}:{fm.group(2)})'],b)
print(f'peak heap {tot/1e6:.1f} MB; mesa/GL top-level {mesa/1e6:.1f} MB, SDL {sdl/1e6:.1f} MB')
for k,v in agg.most_common(N): print(f'{v/1e6:7.2f} MB  {k}')
