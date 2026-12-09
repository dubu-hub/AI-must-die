"""Articulate the supplied side elevation for the runner's fixed side camera."""
from math import pi, cos, sin
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageEnhance

SIZE = (448, 1004)
SIDE = None


def outline(points, feather=1.2):
    mask = Image.new('L', SIZE)
    # Closed Catmull-Rom curve preserves the rounded fingertips and joints.
    pts = np.asarray(points, dtype=float)
    path = []
    for i in range(len(pts)):
        a,b,c,d = [pts[(i+k)%len(pts)] for k in (-1,0,1,2)]
        for t in np.arange(0,1,.1):
            path.append(tuple(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3)))
    ImageDraw.Draw(mask).polygon(path, fill=255)
    return mask.filter(ImageFilter.GaussianBlur(feather))


def layer(im, mask):
    out = im.copy()
    out.putalpha(ImageChops.multiply(im.getchannel('A'), mask))
    return out


def prepare(reference):
    global SIDE
    side = reference.crop((0,0,*SIZE)).convert('RGBA')
    arr = np.array(side)
    chroma = np.ptp(arr[:,:,:3].astype(float),axis=2)
    alpha = np.clip((chroma-15)/16,0,1)*255
    alpha[:150]=0
    alpha[:,430:]=0
    alpha[992:]=0
    alpha[212:240,169:186]=255
    side.putalpha(Image.fromarray(alpha.astype('uint8')))
    arm_mask=outline([(275,387),(316,394),(339,425),(347,454),(338,499),(318,557),(282,620),
                      (254,668),(247,686),(246,709),(233,722),(210,719),(198,710),(194,693),
                      (199,659),(212,607),(224,565),(235,527),(230,486),(217,452),(224,413)])
    leg_mask=outline([(207,713),(248,699),(305,722),(316,748),(307,790),(306,848),
                      (298,910),(296,937),(306,957),(306,975),(281,982),(208,986),
                      (163,992),(135,988),(131,981),(148,968),(196,956),(241,941),
                      (257,922),(247,886),(224,838),(211,798),(201,758)])
    arm=layer(side,arm_mask)
    leg=layer(side,leg_mask)
    # Reconstruct the small area behind the swinging arm from the same scanline.
    pixels=np.asarray(side).copy()
    mask=np.asarray(arm_mask)
    for y in range(383,727):
        inside=np.flatnonzero(mask[y]>10)
        if not len(inside): continue
        lo,hi=max(0,inside[0]-5),min(425,inside[-1]+6)
        n=hi-lo+1
        weight=np.linspace(0,1,n)[:,None]
        left=pixels[y,lo,:3].astype(float)
        right=pixels[y,hi,:3].astype(float)
        fill=left*(1-weight)+right*weight
        blend=(mask[y,lo:hi+1]/255.)[:,None]
        pixels[y,lo:hi+1,:3]=fill*blend+pixels[y,lo:hi+1,:3]*(1-blend)
    body_mask=outline([(238,150),(326,168),(391,302),(430,476),(437,599),(408,687),
                       (366,731),(315,748),(271,758),(222,752),(193,741),(155,727),
                       (103,680),(67,597),(61,453),(120,278),(162,174)])
    body=layer(Image.fromarray(pixels),body_mask)
    SIDE=(body,arm,leg)


def translation(x,y):
    return np.array([[1,0,x],[0,1,y],[0,0,1.]])


def rotate(degrees,x,y):
    a=degrees*pi/180
    return translation(x,y)@np.array([[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1.]])@translation(-x,-y)


def composite(canvas,part,transform):
    box=part.getbbox()
    tex=part.crop(box)
    transform=transform@translation(box[0],box[1])
    inv=np.linalg.inv(transform)
    result=tex.transform(canvas.size,Image.Transform.AFFINE,tuple(inv[:2].flat),Image.Resampling.BICUBIC)
    canvas.alpha_composite(result)


def smooth(value):
    value=max(0.0,min(1.0,value))
    return value*value*(3.0-2.0*value)


def rope_tuck(progress):
    return smooth(min(progress,1.0-progress)/.32)


def rope_frame(frame, progress, curl, phase=0.0, hanging=False):
    """Round the folded pose along its silhouette, then carry it across the rope."""
    left,top,right,bottom=frame.getbbox()
    actor=frame.crop((left,top,right,bottom))
    if curl:
        alpha=np.asarray(actor.getchannel('A'))>8
        occupied=alpha.any(axis=1)
        row=np.arange(actor.height)
        l=np.interp(row,row[occupied],alpha[occupied].argmax(axis=1))
        r=np.interp(row,row[occupied],actor.width-alpha[occupied,::-1].argmax(axis=1))
        # Equalise the row widths to a circular chord while retaining the eye and bib.
        chord=np.sqrt(np.maximum(0,1-((row+.5)/actor.height*2-1)**2))
        span=(r-l)*(1-curl)+actor.width*chord*curl
        mid=(l+r)*.5*(1-curl)+actor.width*.5*curl
        factor=(r-l)/np.maximum(span,.1)
        u=(l+r)*.5-mid*factor
        mesh=[]
        for y in range(0,actor.height,2):
            end=min(actor.height,y+2)
            j=min(end,actor.height-1)
            mesh.append(((0,y,actor.width,end),(u[y],y,u[j],end,u[j]+actor.width*factor[j],end,u[y]+actor.width*factor[y],y)))
        actor=actor.transform(actor.size,Image.Transform.MESH,mesh,Image.Resampling.BICUBIC)
        # At 2x export resolution the curled silhouette is 144 pixels across.
        size=np.rint(np.array(actor.size)*(1-curl)+144*curl).astype(int)
        actor=actor.resize(tuple(size),Image.Resampling.LANCZOS)
    # Change to the opposite side view while tightly curled. After the half-turn
    # this leaves the feet above the head and the face pointing along the rope.
    side_change = smooth((progress - .4) / .2)
    if side_change:
        actor = Image.blend(actor, actor.transpose(Image.Transpose.FLIP_LEFT_RIGHT), side_change)
    sway=2.0*sin(2*pi*phase) if hanging else 0.0
    rotation=180*progress+sway
    actor=actor.rotate(rotation,Image.Resampling.BICUBIC,expand=True)
    cx=(left+right)/2
    cy=(top+bottom)/2
    orbit=pi*progress
    x=cx-11*sin(orbit)
    y=468+(cy-468)*cos(orbit)
    if progress == 1.0:
        # Keep the supporting foot on the rope throughout the hanging stride.
        y = 468 + actor.height / 2 - actor.getbbox()[1]
    side_frame=Image.new('RGBA',(512,1024))
    side_frame.alpha_composite(actor,(round(x-actor.width/2),round(y-actor.height/2)))
    return side_frame,np.array([x/2,y/2])


def pose(clip,t,rope_progress=None,curl=0.):
    body,arm,leg=SIDE
    ph=t*2*pi
    s=sin(ph)
    wave=sin(pi*t)
    run=clip in ('run','rope_hang','rope_down','rope_up')
    jump=clip in ('jump','djump','tjump','fall')
    slide=clip.startswith('dive_') or clip=='plunge'
    glide=clip.startswith('glide')
    guard=clip=='guard'
    strike=clip in ('attack','voice')
    dash_amount=smooth(t) if clip=='dive_in' else 1-smooth(t) if clip=='dive_out' else 1.0 if clip=='dive_loop' else 0.0
    torso=body
    if guard:
        mesh=[]
        for y in range(0,1004,12):
            end=min(1004,y+12)
            def edges(h):
                stretch=1+(.33+.04*cos(ph))*np.exp(-((h-562)/128)**2)
                return 374+(np.array([0,448])-374)/stretch
            a,b=edges(y);c,d=edges(end)
            mesh.append(((0,y,448,end),(a,y,c,end,d,end,b,y)))
        torso=body.transform(SIZE,Image.Transform.MESH,mesh,Image.Resampling.BICUBIC)
    elif clip=='voice':
        torso=body.copy()
        d=ImageDraw.Draw(torso)
        d.ellipse((145,260-5*wave,167,267+18*wave),fill='#593c23')
        d.arc((146,260,166,268+17*wave),5,120,fill='#d39a59',width=2)
    # Source faces left. Reflect the assembled body into the game's forward direction.
    lean=-6 if run else 8 if guard else -48 if glide else 13*wave if clip=='hurt' else -8*wave if jump else 0
    if slide:
        lean=-6*(1-dash_amount)+90*dash_amount
    if jump:
        lean={'jump':-6-8*wave,'djump':-14-10*wave,'tjump':-8+5*wave,'fall':-6+3*t}[clip]
        if clip in ('djump', 'tjump'):
            lean -= 360 * t
    lift=14*abs(cos(ph)) if run else 2*(1-cos(ph)) if clip=='idle' else 0
    mat=translation(132,234)@np.diag([-.245,.245,1])@translation(-258,-986-lift)
    mat=mat@rotate(lean,257,570)
    canvas=Image.new('RGBA',(512,512))
    view=np.diag([2.,2.,1.])@mat
    for far in [True,False]:
        side=-1 if far else 1
        stride=side*s
        leg_angle=32*stride if run else side*17+19*wave if jump else -32-side*14 if glide else side*15 if guard else 0
        arm_angle=-30*stride+8 if run else side*25+31*wave if jump else -97+side*14+4*s if glide else 32+side*7 if guard else 68*wave if strike and not far else 0
        if slide:
            leg_angle=leg_angle*(1-dash_amount)+(side*16+34+3*s)*dash_amount
            arm_angle=arm_angle*(1-dash_amount)+(side*6+35+3*s)*dash_amount
        if clip=='djump':
            leg_angle=side*24+28+42*wave
            arm_angle=side*19+15+45*wave
        elif clip=='tjump':
            leg_angle=side*18+62-96*t
            arm_angle=side*13+28+79*wave
        if curl:
            leg_angle=leg_angle*(1-curl)+(149+side*9)*curl
            arm_angle=arm_angle*(1-curl)+(40+side*6)*curl
        if far:
            dark=ImageEnhance.Brightness(leg).enhance(.82)
            composite(canvas,dark,view@translation(-12,-5)@rotate(leg_angle,257,729))
            composite(canvas,ImageEnhance.Brightness(arm).enhance(.85),view@translation(-9,-6)@rotate(arm_angle,276,429))
        else:
            composite(canvas,leg,view@rotate(leg_angle,257,729))
            composite(canvas,torso,view)
            composite(canvas,arm,view@rotate(arm_angle,276,429))
    if clip in ('idle','run','guard','voice','attack','dive_loop','dive_in','dive_out','rope_down','rope_up','rope_hang'):
        bottom=canvas.getbbox()[3]
        grounded=Image.new('RGBA',canvas.size)
        grounded.alpha_composite(canvas,(0,468-bottom))
        canvas=grounded
    if rope_progress is not None:
        return rope_frame(canvas,rope_progress,curl,t,clip=='rope_hang')
    return canvas,np.array([132,130])


def rebuild_rope_sheets():
    root=Path(__file__).resolve().parents[1]
    art=root/'assets'
    reference=Image.open(root.parent/'角色'/'奶蛙三视图.jpg').convert('RGB')
    prepare(reference)
    for clip,count in [('rope_down',12),('rope_hang',16),('rope_up',12)]:
        height=512
        sheet=Image.new('RGBA',(1024,height*((count+3)//4)))
        for index in range(count):
            t=index/count if clip=='rope_hang' else index/(count-1)
            if clip=='rope_down':
                progress=smooth(t)
                curl=rope_tuck(t)
                phase=0.0
            elif clip=='rope_up':
                progress=smooth(1-t)
                curl=rope_tuck(1-t)
                phase=0.0
            else:
                progress=1.0
                curl=0.0
                phase=t
            frame,_=pose(clip,phase,progress,curl)
            tile=frame.resize((256,height),Image.Resampling.LANCZOS)
            sheet.alpha_composite(tile,((index%4)*256,(index//4)*height))
        sheet.save(art/'anim'/'milkfrog'/(clip+'.webp'),lossless=True,method=3)


def rebuild_dash_sheets():
    root=Path(__file__).resolve().parents[1]
    art=root/'assets'
    reference=Image.open(root.parent/'角色'/'奶蛙三视图.jpg').convert('RGB')
    prepare(reference)
    for clip,count,loop in [('dive_in',6,False),('dive_loop',8,True),('dive_out',6,False)]:
        sheet=Image.new('RGBA',(1024,256*((count+3)//4)))
        for index in range(count):
            t=index/(count if loop else count-1)
            frame,_=pose(clip,t)
            tile=frame.resize((256,256),Image.Resampling.LANCZOS)
            sheet.alpha_composite(tile,((index%4)*256,(index//4)*256))
        sheet.save(art/'anim'/'milkfrog'/(clip+'.webp'),lossless=True,method=3)


if __name__=='__main__':
    import sys
    if sys.argv[1:] == ['--dash']:
        rebuild_dash_sheets()
    else:
        rebuild_rope_sheets()

