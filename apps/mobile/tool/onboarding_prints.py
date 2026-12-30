"""Gera as impressões do onboarding: fundos, cartazes e tiras em retícula de
duas tintas, em assets/img/onboarding/. Só precisa rodar de novo para trocar uma
foto ou uma tinta: `python3 tool/onboarding_prints.py` (pede numpy e pillow).

`screen.png` é a retícula sozinha, usada em tempo real sobre a foto dos eventos
da API (widgets/onboarding/halftone_photo.dart).
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
R=np.random.default_rng(11); B=str(Path(__file__).resolve().parents[2])+'/'
OUT=Path(__file__).resolve().parents[1]/'assets/img/onboarding'; OUT.mkdir(parents=True,exist_ok=True)
F={'festa':'landing-page/public/vibe-story-5.png','amigos':'landing-page/public/vibe-story-2.png','banda':'landing-page/public/vibe-story-3.png','mesa':'landing-page/public/vibe-story-6.png','drink':'mobile/assets/img/bares.jpg','pista':'mobile/assets/img/baladas.jpg','prato':'mobile/assets/img/restaurantes.jpg'}
hx=lambda h:np.array([int(h[i:i+2],16) for i in (1,3,5)],'f4')/255
N,NV,AM,BR,PA,VI=map(hx,('#0C0910','#17112A','#F88806','#FF4D1C','#F3EDF2','#4A2BD0'))
def blur(a,b): 
    m,M=a.min(),a.max(); return np.asarray(Image.fromarray(((a-m)/(M-m)*255).astype('u1')).filter(ImageFilter.GaussianBlur(b)),'f4')
def noise(w,h,b):
    a=blur(R.random((h,w)).astype('f4'),b); return (a-a.mean())/(a.std()+1e-6)
def clouds(w,h,sx,sy):
    a=R.random((max(2,h//sy+2),max(2,w//sx+2))).astype('f4'); a=np.asarray(Image.fromarray((a*255).astype('u1')).resize((w,h),3),'f4'); return (a-a.mean())/(a.std()+1e-6)
def folds(w,h,n):
    im=Image.new('L',(w,h),128); d=ImageDraw.Draw(im)
    for _ in range(n):
        x,y=R.random()*w,R.random()*h; a=R.random()*6.28; p=[(x,y)]
        for _ in range(int(R.integers(8,26))): a+=R.normal(0,.28); x+=np.cos(a)*22; y+=np.sin(a)*22; p.append((x,y))
        d.line(p,fill=30,width=2); d.line([(q[0]+2,q[1]+2) for q in p],fill=225,width=2)
    return (np.asarray(im.filter(ImageFilter.GaussianBlur(1)),'f4')-128)/128
def scr(w,h,P,ang):
    Y,X=np.mgrid[0:h,0:w]; t=np.deg2rad(ang); u=(X*np.cos(t)+Y*np.sin(t))*np.pi/P*1.0; v=(-X*np.sin(t)+Y*np.cos(t))*np.pi/P
    return (np.cos(u)*np.cos(v)+1)/2
def dots(l,P,ang,k=5): h,w=l.shape; return np.clip((l-scr(w,h,P,ang))*k*P/9+.5,0,1)
def gray(n,w,h,cx,cy,zoom=1):
    im=Image.open(B+F[n]).convert('L'); W,H=im.size; s=max(w/W,h/H)*zoom; cw,ch=w/s,h/s
    x=(W-cw)*cx; y=(H-ch)*cy; a=np.asarray(im.crop((int(x),int(y),int(x+cw),int(y+ch))).resize((w,h),3),'f4')/255
    lo,hi=np.percentile(a,3),np.percentile(a,98.5); a=np.clip((a-lo)/(hi-lo),0,1)
    b=blur(a,14); b=b/255*(a.max()-a.min())+a.min(); return np.clip(a+(a-b)*.55,0,1)
def mix(a,b,t): return a+(b-a)*t[...,None]
def print_(l,dark,midc,light,P,g=.72,out=None,split=.62):
    """duas tintas sobre papel: tinta clara em pontos, tinta escura em pontos por cima"""
    h,w=l.shape; l=l**g
    pap=dots(np.clip((l-split)/(1-split),0,1)*.98,P,75,3.8); base=mix(np.ones((h,w,3),'f4')*midc,light,pap)
    # um pouco da foto continua embaixo dos pontos: rosto não se perde
    ink=np.clip(l/split,0,1); d=dots(ink,P,30,3.8)*.66+np.clip(ink*1.15-.08,0,1)*.34
    z=mix(np.ones((h,w,3),'f4')*dark,base,d)
    n=noise(w,h,.6); m=noise(w,h,2); z=z+(n*.022+m*.014)[...,None]+folds(w,h,int(w*h/60000))[...,None]*.09
    gap=np.clip((n*.6+m*.8+clouds(w,h,90,90)*.5-2.7)*1.4,0,1); return mix(z,PA,gap*.6)
NAMES={'g-amb3':'ground_amber','g-bra3':'ground_ember','g-not3':'ground_night','h13':'hero_party','h43':'hero_friends',**{f'p{i}':f'wall_{i}' for i in range(1,7)}}
# os ids do app não batem com os rótulos (ver interest_model.dart)
IDS={'Bares':'bars','Restaurantes':'restaurantes','Baladas':'cafes','Games':'sushi','Parques':'churrasco','Carros':'vegano','Shows':'sobremesas'}
for k,v in IDS.items(): NAMES['i3-'+k]=f'interest_{v}'; NAMES['x3-'+k]=f'interest_{v}_off'
def save(z,n): Image.fromarray((np.clip(z,0,1)*255).astype('u1')).save(OUT/f'{NAMES[n]}.webp',quality=72,method=6)
def ground(name,base,tint,deep,photo,cx,amt,fade,P=13):
    w,h=780,1688; Y=np.linspace(0,1,h)[:,None]*np.ones((1,w))
    z=np.ones((h,w,3),'f4')*base
    # tinta mal espalhada: nuvens, rolo vertical e respingo
    c=clouds(w,h,260,300)*.5+clouds(w,h,70,520)*.35; z=mix(z,tint,np.clip(.20+c*.17,0,.6))
    # outro cartaz impresso por baixo, fantasma em retícula grossa
    l=gray(photo,w,h,cx,.5); f=np.interp(Y,[0,*fade,1],[0,0,1,1]) if fade else np.ones_like(Y)
    z=mix(z,deep,(1-dots(l**.75,P,30))*amt*f)
    n=noise(w,h,.6); m=noise(w,h,2.2); z=z+(n*.028+m*.02)[...,None]+folds(w,h,30)[...,None]*.10
    gap=np.clip((n*.5+m*.8+clouds(w,h,60,60)*.7-2.5)*1.2,0,1); z=mix(z,PA,gap*.45)
    save(z,name+'3')
ground('g-amb',AM,BR,BR*.86,'festa',.6,.62,(.30,.62))
ground('g-bra',BR,AM,BR*.62,'pista',.5,.55,(.55,.95))
ground('g-not',N,NV*1.05,NV*1.45,'banda',.5,.55,None)
save(print_(gray('festa',780,1016,.62,.35),N,BR,AM*.55+PA*.45,9),'h13')
for k,(n,w,h,cx,cy,a,b,g) in {'p1':('banda',460,344,.75,.4,NV,VI,.58),'p2':('pista',420,316,.5,.25,N,BR,.68),'p3':('prato',380,316,.5,.45,N,BR,.62),'p4':('mesa',520,316,.6,.65,NV,AM,.6),'p5':('amigos',520,272,.4,.72,NV,AM,.6),'p6':('drink',400,312,.5,.4,NV,VI,.6)}.items(): save(print_(gray(n,w,h,cx,cy),a,b,PA,7.5,g),k)
save(print_(gray('amigos',780,904,.55,.75),NV,AM,PA,8,.62),'h43')
# interesses
w,h=780,148; Y,X=np.mgrid[0:h,0:w]
games=np.where(((X//37)+(Y//37))%2,.86,.22)*np.interp(X,[0,w],[.55,1.1])
parq=np.clip(.5+.5*np.sin((Y+34*np.sin(X/95)+16*np.sin(X/31))/9.5),0,1)*np.interp(X,[0,w],[.6,1.05])
car=np.clip(.5+.55*np.sin((X*1.0+Y*1.5)/21),0,1)*np.interp(X,[0,w],[.45,1.1])
src={'Bares':gray('drink',w,h,.5,.30),'Restaurantes':gray('prato',w,h,.5,.45),'Baladas':gray('pista',w,h,.5,.62),'Games':games,'Parques':parq,'Carros':car,'Shows':gray('banda',w,h,.5,.45)}
G=hx('#2FB56A'); Q={'Bares':(NV,AM),'Restaurantes':(N,BR),'Baladas':(NV,VI),'Games':(N,VI),'Parques':(NV,AM),'Carros':(N,BR),'Shows':(NV,AM)}
for n,l in src.items():
    l=np.clip(l,0,1).astype('f4'); save(print_(np.clip(l*.95+.10,0,1),*Q[n],PA,7.5,.55),'i3-'+n); save(print_(l*.8,N,hx('#55505F'),hx('#A7A2B0'),7.5,.95),'x3-'+n)

# retícula que repete sem emenda: dois pontos por lado
t=48; Y,X=np.mgrid[0:t,0:t]*2*np.pi/(t/2)
Image.fromarray((((np.cos(X)*np.cos(Y)+1)/2)*255).astype('u1')).convert('RGB').save(OUT/'screen.png')
