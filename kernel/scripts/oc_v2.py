# OC v2: A53 1574.4 MHz only (A72 stays stock 1804.8 - hw-capped), PMIC max 1225 mV
import struct
SRC='kernel/dtcmp/rom'; OUT='kernel/oc/v2'
def blk(t,h): i=t.index(h); return i,t.index('\n\t\t};',i)
def rep(s,a,b): assert s.count(a)==1,(a,s.count(a)); return s.replace(a,b)
for n in ('00','01','02'):
    t=open(f'{SRC}/{n}.dts').read()
    i,j=blk(t,'regulator@b018000 {'); b=t[i:j]
    b=rep(b,'0x09 0x55d4a800>','0x09 0x5dd77000>')
    b=rep(b,'max-corners = <0x00 0x00 0x02 0x04 0x08>','max-corners = <0x00 0x00 0x02 0x04 0x09>')
    b=rep(b,'ceiling = <0xe7ef0 0x100590 0x11c6c8>','ceiling = <0xe7ef0 0x100590 0x12b128>')
    b=rep(b,'quotient-adjustment = <0x7d 0x7d 0x7d>','quotient-adjustment = <0x7d 0x7d 0x16f>')
    b=rep(b,'0xe6b68 0xe6b68 0xf1b30 0xf1b30 0xf1b30>','0xe6b68 0xe6b68 0xf1b30 0xf1b30 0x118c30>')
    t=t[:i]+b+t[j:]
    t=rep(t,'0x538ab800 0x08>;','0x538ab800 0x08 0x5dd77000 0x09>;')
    t=rep(t,'0x156300 0x15f900>;','0x156300 0x180600>;')
    for name in ('pm8004_s2','pm8950_s5'):
        k=t.index(f'regulator-name = "{name}";'); m=t.rindex('regulator-max-microvolt = <0x11c6c8>;',0,k); assert k-m<400
        t=t[:m]+'regulator-max-microvolt = <0x12b128>;'+t[m+37:]
    open(f'{OUT}/{n}.dts','w').write(t)
k=bytearray(open('kernel/unpack/kernel','rb').read())
assert struct.unpack_from('<Q',k,0x14d6e98)[0]==1478400000
struct.pack_into('<Q',k,0x14d6e98,1574400000); open(f'{OUT}/kernel','wb').write(k)
# overrides for source build
a=open(f'{SRC}/00.dts').read().split('\n'); b=open(f'{OUT}/00.dts').read().split('\n')
def node(L,ln):
    st=[]
    for l in L[:ln]:
        s=l.strip()
        if s.endswith('{'): st.append(s[:-1].strip())
        elif s.startswith('}'): st.pop()
    return st[-1]
g={}
for i,(x,y) in enumerate(zip(a,b)):
    if x!=y: g.setdefault(node(b,i),[]).append(y.strip())
lab={'regulator@b018000':'&apc0_vreg_corner','qcom,cpu-clock-8976@b016000':'&clock_cpu','spm-regulator@1700':'&pm8004_s2','spm-regulator@2000':'&pm8950_s5'}
o=[]
for nd,ls in g.items():
    if nd=='qcom,msm-cpufreq': o.append('/ {\n\tsoc {\n\t\tqcom,msm-cpufreq {\n'+'\n'.join('\t\t\t'+l for l in ls)+'\n\t\t};\n\t};\n};')
    else: o.append(f'{lab[nd]} {{\n'+'\n'.join('\t'+l for l in ls)+'\n};')
open(f'{OUT}/override.dtsi','w').write('\n'.join(o)+'\n'); print(open(f'{OUT}/override.dtsi').read())
