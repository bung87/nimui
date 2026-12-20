#!/usr/bin/env python3
"""usage: native_bench.py <explorer release binary> [--update]   CPU time + peak RSS of the native explorer showing a few views.
The CPU time is normalised by a calibration loop in this interpreter's own process, so budgets roughly travel between machines.
Needs Xvfb (DISPLAY=:99) and the SDL3 library on LD_LIBRARY_PATH (SDL_LIB). Budgets: tools/perf/native_budgets.json."""
import subprocess,resource,time,sys,os,json,statistics
binp=sys.argv[1]; update='--update' in sys.argv
here=os.path.dirname(os.path.abspath(__file__)); bf=os.path.join(here,'native_budgets.json')
env=dict(os.environ,LD_LIBRARY_PATH=os.environ.get('SDL_LIB','/home/claude/work/sdl3/sdl3-3.4.16-linux-x64/lib'),DISPLAY=os.environ.get('DISPLAY',':99'),SDL_VIDEODRIVER='x11')
def calib():
    t=time.process_time(); a=[]
    for i in range(300000):
        a.append({'k':'node%d'%(i%97),'v':[i,'x%d'%i]})
        if len(a)>5000: a=[]
    return (time.process_time()-t)
cal=statistics.median([calib() for _ in range(3)])
def run(view):
    cpu=[];rss=[]
    for _ in range(3):
        e=dict(env,EXPLORER_VIEW=str(view),EXPLORER_SHOT='/tmp/bench.png')
        r0=resource.getrusage(resource.RUSAGE_CHILDREN)
        p=subprocess.run([binp],env=e,capture_output=True,timeout=60)
        r1=resource.getrusage(resource.RUSAGE_CHILDREN)
        cpu.append((r1.ru_utime-r0.ru_utime)+(r1.ru_stime-r0.ru_stime)); rss.append(r1.ru_maxrss/1024)
    return statistics.median(cpu),max(rss)
out={}
for v in (0,32,41):
    c,m=run(v); out[f'view{v}']={'cpu_s':round(c,2),'cpu_norm':round(c/cal,2),'rss_mb':round(m)}
# steady-state render cost (tools/perf/render_bench.nim built next to the explorer: <binary dir>/render_bench)
rb=os.path.join(os.path.dirname(binp),'render_bench')
if os.path.exists(rb):
    xmls=os.path.join(here,'..','..','examples','explorer','assets','views')
    for name in ('buttons','listviews','tableviews'):
        o=subprocess.run([rb,os.path.join(xmls,name+'.xml'),'120'],env=env,capture_output=True,text=True).stdout.strip().splitlines()[-1]
        ms=float(o.split(':')[1].split('ms')[0]); out['render_'+name]={'ms':ms,'norm':round(ms/1000/cal,3)}
print(json.dumps({'calib_s':round(cal,3),**out}))
if update:
    b={f'view{v}':{'cpu_norm':round(out[f'view{v}']['cpu_norm']*1.5,2),'rss_mb':round(out[f'view{v}']['rss_mb']*1.25)} for v in (0,32,41)}
    for k in out:
        if k.startswith('render_'): b[k]={'norm':round(out[k]['norm']*1.6,3)}
    json.dump(b,open(bf,'w'),indent=1); print('budgets written',b); sys.exit(0)
if not os.path.exists(bf): print('no native_budgets.json (run with --update)'); sys.exit(0)
b=json.load(open(bf)); bad=0
for v in (0,32,41):
    k=f'view{v}'
    for name,key in (('cpu (x calib)','cpu_norm'),('peak RSS MB','rss_mb')):
        ok=out[k][key]<=b[k][key]; bad+=not ok
        print(('PASS ' if ok else 'FAIL ')+f'{k} {name} {out[k][key]} (budget {b[k][key]})')
for k in out:
    if k.startswith('render_') and k in b:
        ok=out[k]['norm']<=b[k]['norm']; bad+=not ok
        print(('PASS ' if ok else 'FAIL ')+f"{k} ms/frame {out[k]['ms']} (norm {out[k]['norm']}, budget {b[k]['norm']})")
sys.exit(1 if bad else 0)
