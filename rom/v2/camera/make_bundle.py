#!/usr/bin/env python3
# Build the TWRP bundle from out/ (files new or changed by the camera port, against the pre-camera build).
import os,re,shutil,hashlib,subprocess
O="/root/los21/out/target/product/gts210vewifi"; W="/root/cam_work"
B="/path/to/T813-Tune/build2/camera/bundle"
def load(p): return dict(reversed(l.rstrip("\n").split("  ",1)) for l in open(p))
def sha(p): return hashlib.sha256(open(p,"rb").read()).hexdigest()
base=load(W+"/base.sha")
cur={}
for r,ds,fs in os.walk(O+"/system"):
    for f in fs:
        p=os.path.join(r,f)
        if not os.path.islink(p): cur[os.path.relpath(p,O)]=p
pat=re.compile(r"camera|Aperture|aperture|libexif|libjpeg|libyuv|android\.hidl\.allocator@1\.0|libqomx_core")
new=[f for f in cur if f not in base]
files=[f for f in new if pat.search(f)]+["system/lib/libqomx_core.so","system/vendor/etc/media_profiles_V1_0.xml"]
other=[f for f in new if not pat.search(f)]
print("new but not bundled:",other)
files=sorted(set(files))
for x in ("system/vendor/lib/hw/camera.msm8952.so","system/lib/libshims_camera.so","system/product/app/Aperture/Aperture.apk"): assert x in files,x
assert not [f for f in files if "/vendor/lib64/" in f]
# labels: last match wins inside a file; vendor file is loaded after plat
rules=[]
for c in ("system/etc/selinux/plat_file_contexts","system/system_ext/etc/selinux/system_ext_file_contexts","system/product/etc/selinux/product_file_contexts","system/vendor/etc/selinux/vendor_file_contexts"):
    if not os.path.exists(f"{O}/{c}"): continue
    for l in open(f"{O}/{c}"):
        l=l.split("#")[0].split()
        if len(l)>=2: rules.append((l[0],l[1] if len(l)==3 else None,l[-1]))
meta=re.compile(r"(?<!\\)[.^$?*+|\[({]")
def label(path,isdir):
    a=[r for r in rules if (r[1] is None or r[1]==("-d" if isdir else "--")) and re.fullmatch(r[0],path)]
    assert a,path
    # libselinux: exact paths beat regexes, otherwise the last match wins
    def key(i):
        m=meta.search(a[i][0]); return (m is None, i)
    return a[max(range(len(a)),key=key)][2]
if os.path.isdir(B+"/system"): shutil.rmtree(B+"/system")
if os.path.isdir(B+"/policy"): shutil.rmtree(B+"/policy")
basedirs={os.path.dirname(f) for f in base}; 
for x in list(basedirs):
    while x: basedirs.add(x); x=os.path.dirname(x)
dirs=set()
for f in files:
    x=os.path.dirname(f)
    while x and x not in basedirs: dirs.add(x); x=os.path.dirname(x)
L=["# path mode owner:group label"]
for x in sorted(dirs): L.append(f"{x} d755 0:0 {label('/'+x,True)}")
for f in files:
    os.makedirs(os.path.dirname(f"{B}/{f}"),exist_ok=True); shutil.copyfile(cur[f],f"{B}/{f}")
    ex="/bin/" in f
    L.append(f"{f} {'755' if ex else '644'} {'0:2000' if ex else '0:0'} {label('/'+f,False)}")
open(B+"/files.list","w",newline="\n").write("\n".join(L)+"\n")
PF=["system/vendor/etc/selinux/precompiled_sepolicy","system/vendor/etc/selinux/vendor_sepolicy.cil"]
# the platform half must be the same, otherwise the new vendor half may not fit
CH=PF+["system/etc/selinux/plat_sepolicy.cil","system/etc/selinux/plat_sepolicy_and_mapping.sha256"]
for f in PF: os.makedirs(os.path.dirname(f"{B}/policy/{f}"),exist_ok=True); shutil.copyfile(cur[f],f"{B}/policy/{f}")
for f in CH[2:]: assert sha(cur[f])==base[f],("platform policy changed",f)
open(B+"/policy/base.sha256","w",newline="\n").write("".join(f"{base[f]}  {f}\n" for f in CH))
open(B+"/magiskpolicy.txt","w",newline="\n").write("""# Only needed when the installer says "policy: left alone". As root on the running tablet:
magiskpolicy --live "allow cameraserver vendor_file file { read open getattr map execute }"
magiskpolicy --live "allow cameraserver same_process_hal_file file { read open getattr map execute }"
# then: stop cameraserver; start cameraserver
""")
S=[]
for r,ds,fs in os.walk(B):
    for f in fs:
        p=os.path.join(r,f); q=os.path.relpath(p,B)
        if q!="SHA256SUMS": S.append(f"{sha(p)}  {q}\n")
open(B+"/SHA256SUMS","w",newline="\n").write("".join(sorted(S,key=lambda x:x.split()[1])))
print("\n".join(L)); print(subprocess.run(["du","-sh",B],capture_output=True,text=True).stdout)