#!/usr/bin/env python3
# closure + undefined-symbol check. args: sysroot lib|lib64 file...   (search order vendor then system)
import sys,subprocess,os,re
root,l=sys.argv[1:3]
D=[f"{root}/system/{l}",f"{root}/system/system_ext/{l}",f"{root}/system/vendor/{l}",f"{root}/system/vendor/{l}/hw"]
import glob
D+=glob.glob(f"{root}/system/apex/*/{l}/bionic")+glob.glob(f"{root}/system/apex/*/{l}")+glob.glob(f"{root}/apex/*/{l}/bionic")+glob.glob(f"{root}/apex/*/{l}")
def find(n):
    for d in D:
        p=f"{d}/{n}"
        if os.path.exists(p): return p
def needed(p):
    o=subprocess.run(["readelf","-dW",p],capture_output=True,text=True).stdout
    return re.findall(r"NEEDED.*\[(.*?)\]",o)
def syms(p):
    o=subprocess.run(["readelf","--dyn-syms","-W",p],capture_output=True,text=True).stdout
    U=set();X=set()
    for ln in o.replace("<OS specific>: 10","IFUNC").splitlines():
        f=ln.split()
        if len(f)>=8 and f[0].endswith(":") and f[4] in("GLOBAL","WEAK"):
            n=f[7].split("@")[0]
            if f[6]=="UND":
                if f[4]=="GLOBAL": U.add(n)
            else: X.add(n)
    return U,X
for t in sys.argv[3:]:
    seen={};q=[t];miss=[]
    while q:
        p=q.pop(0)
        if p in seen: continue
        seen[p]=needed(p)
        for n in seen[p]:
            r=find(n)
            if r is None: miss.append((os.path.basename(p),n))
            elif r not in seen: q.append(r)
    exp=set();und={}
    for p in seen:
        U,X=syms(p);exp|=X;und[p]=U
    print("##",t.replace(root,""),"closure",len(seen),"missing libs",miss)
    for p in seen:
        b=sorted(und[p]-exp)
        if b: print("  UNRESOLVED",p.replace(root,""),b[:25])
    if os.environ.get("LIST"):
        print("\n".join("  "+p.replace(root,"") for p in seen))