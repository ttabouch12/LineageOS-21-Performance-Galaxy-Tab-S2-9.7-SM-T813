import numpy as np
fs=48000
def pk(f,g,q):
    A=10**(g/40);w=2*np.pi*f/fs;a=np.sin(w)/2/q;c=np.cos(w)
    b=[1+a*A,-2*c,1-a*A];d=[1+a/A,-2*c,1-a/A];return np.r_[b,d[1:]]/d[0]
def hp(f,q=.707):
    w=2*np.pi*f/fs;a=np.sin(w)/2/q;c=np.cos(w);return np.r_[(1+c)/2,-(1+c),(1+c)/2,-2*c,1-a]/(1+a)
def lp(f,q=.707):
    w=2*np.pi*f/fs;a=np.sin(w)/2/q;c=np.cos(w);return np.r_[(1-c)/2,1-c,(1-c)/2,-2*c,1-a]/(1+a)
main=[hp(150),pk(300,3,.8),pk(2000,2,1.2),pk(6000,-7,.8)]
bs=[hp(50),lp(170),hp(190),lp(600)]
fmt=lambda L:'{'+','.join('{'+','.join(f'{x:.9g}f' for x in r)+'}' for r in L)+'}'
open('coef.h','w').write(f'#define NM {len(main)}\nstatic const float CM[NM][5]={fmt(main)};\nstatic const float CB[4][5]={fmt(bs)};\n')
f=np.array([60,100,160,250,400,630,1000,2000,3000,4000,6000,8000,12000]);z=np.exp(-2j*np.pi*f/fs);h=1
for b0,b1,b2,a1,a2 in main: h=h*(b0+b1*z+b2*z*z)/(1+a1*z+a2*z*z)
print(dict(zip(f,(20*np.log10(abs(h))).round(1))))
