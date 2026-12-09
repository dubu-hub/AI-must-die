"""Bake the milk cast's orthographic poses (numpy, Pillow, moderngl)."""
from math import sin, cos, pi, radians
from pathlib import Path
import wave
import numpy as np
import moderngl
import milkfrog_puppet
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets"
DESIGN = ROOT.parent / "角色" / "奶蛙设定"
DESIGN.mkdir(exist_ok=True)
V = np.array
TAU = 2*pi
GOLD, CREAM, TOE = (1,.80,.19), (1,.91,.75), (.43,.32,.18)
REFERENCE = Image.open(ROOT.parent / '角色' / '奶蛙三视图.jpg').convert('RGB')
milkfrog_puppet.prepare(REFERENCE)
GL = moderngl.create_standalone_context()
GL.enable(moderngl.DEPTH_TEST)
PROGRAM = GL.program(vertex_shader="""#version 330
in vec3 pos, normal, tint;
uniform mat3 view;
out vec3 n, rgb;
void main(){
 vec3 p=view*(pos-vec3(0,1.57,0));
 gl_Position=vec4(p.x/1.92,p.y/1.92-.045,-p.z/9.,1.);
 n=view*normal; rgb=tint;
}""",fragment_shader="""#version 330
in vec3 n,rgb;out vec4 frag;
void main(){
 vec3 N=normalize(n), L=normalize(vec3(-.49,.72,.73));
 float d=max(0.,dot(L,N)),rim=pow(1.-max(0.,N.z),2.);
 float s=pow(max(0.,dot(N,normalize(L+vec3(0,0,1)))),30.);
 frag=vec4(rgb*(.70+.30*d)+vec3(.07,.045,.012)*s+vec3(.06,.048,.025)*rim,1.);
}""")
BUF = GL.buffer(reserve=12*1024*1024)
VAO = GL.vertex_array(PROGRAM, [(BUF,'3f 3f 3f','pos','normal','tint')])
FBO = GL.simple_framebuffer((768,768),components=4)
FBO.use()
meshes = []


def unit(v):
    return v / np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-8)


def surface(p, color):
    ring = np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)
    n = unit(np.cross(np.gradient(p,axis=0),ring))
    if np.mean(np.sum(n*(p-p.mean(axis=1,keepdims=True)),axis=2)) < 0:
        n = -n
    c = np.broadcast_to(color,p.shape)
    grid = np.concatenate([p,n,c],axis=2)
    other = np.roll(grid,-1,axis=1)
    meshes.append(np.stack([grid[:-1],grid[1:],other[1:],grid[:-1],other[1:],other[:-1]],axis=2).reshape(-1,9))


def ell(center,radius,color):
    # Longitude increases from the forward axis towards the character's right.
    t=np.linspace(-pi/2+.0001,pi/2-.0001,16)[:,None]
    a=np.arange(36)[None,:]*TAU/36
    p=np.stack(np.broadcast_arrays(np.cos(t)*np.sin(a),np.sin(t),np.cos(t)*np.cos(a)),axis=2)
    surface(p*radius+center,color)


def limb(a,b,c,radii,color):
    a,b,c=map(V,(a,b,c))
    t=np.linspace(0,1,21)[:,None]
    spine=(1-t)**2*a+2*(1-t)*t*b+t*t*c
    tangent=unit(np.gradient(spine,axis=0))
    u=unit(np.cross(tangent,np.broadcast_to([1,0,0],tangent.shape)))
    v=unit(np.cross(u,tangent))
    ang=np.arange(24)*TAU/24
    radius=np.interp(t[:,0],[0,.15,.52,.82,1],radii)
    p=spine[:,None,:]+radius[:,None,None]*(u[:,None,:]*np.cos(ang)[None,:,None]+v[:,None,:]*np.sin(ang)[None,:,None])
    surface(p,color)


def smooth_profile(keys):
    keys=V(keys); ys=keys[:,0]; vals=keys[:,1:]
    slopes=np.gradient(vals,ys,axis=0)
    y=np.linspace(ys[0],ys[-1],88)
    k=np.minimum(len(ys)-2,np.searchsorted(ys,y,side='right')-1)
    h=(ys[k+1]-ys[k])[:,None]; t=(y[:,None]-ys[k,None])/h
    v=(2*t**3-3*t*t+1)*vals[k]+(t**3-2*t*t+t)*h*slopes[k]+(-2*t**3+3*t*t)*vals[k+1]+(t**3-t*t)*h*slopes[k+1]
    return y,v


def torso():
    keys=[(.70,.04,.05,0),(.74,.21,.21,0),(.84,.43,.40,0),
          (1.04,.57,.49,.014),(1.24,.60,.52,.046),(1.48,.54,.47,.04),
          (1.73,.43,.35,.012),(1.86,.36,.28,0),(2.02,.17,.15,0),(2.18,.15,.15,0)]
    y,profile=smooth_profile(keys);w,d,cz=profile.T
    a=np.arange(120)[None,:]*TAU/120
    front=np.cos(a)
    x=w[:,None]*np.sin(a)
    z=cz[:,None]+d[:,None]*front
    p=np.stack(np.broadcast_arrays(x,y[:,None],z),axis=2)
    ang=np.arccos(np.clip(front,-1,1))
    patch=np.clip((1-(ang/1.18)**2-((y[:,None]-1.35)/.44)**2)*5,0,1)[:,:,None]
    surface(p,V(GOLD)*(1-patch)+V(CREAM)*patch)


def rot_x(angle):
    c,s=cos(angle),sin(angle)
    return V([[1,0,0],[0,c,-s],[0,s,c]])


def rot_y(angle):
    c,s=cos(angle),sin(angle)
    return V([[c,0,s],[0,1,0],[-s,0,c]])


def soy_head():
    """Use the front reference for the face and construct the depth of the bob."""
    photo = np.asarray(Image.open(ROOT.parent/'角色'/'豆奶2.jpg').convert('RGB').resize((577,620)),dtype=float)/255
    a = np.linspace(-pi,pi,224,endpoint=False)[None,:]
    knots = [68,92,132,170,204,225,250,270,285,296,298]
    row_axis,dimensions=smooth_profile(list(zip(knots,[12,65,94,103,106,103,92,72,49,19,3],
                                                 [12,63,88,94,91,83,74,62,43,16,3])))
    rows=row_axis[::-1,None]
    width,depth=dimensions[::-1].T[:,:,None]
    x = width*np.sin(a)
    z = depth*np.cos(a)
    nose = np.exp(-((x/17)**2+((rows-230)/15)**2))
    z += 15*nose*np.maximum(0,np.cos(a))**4
    y = 2.05+(298-rows)*.0051
    p = np.stack(np.broadcast_arrays(x*.0051,y,z*.0051+.014),axis=2)
    u=(296+x).round().astype(int)
    face = photo[rows.round().astype(int),u]
    forward = np.clip((np.cos(a)-.02)*4,0,1)[:,:,None]
    surface(p,face*forward+V(GOLD)*(1-forward))
    for side in (-1,1):
        ell((side*.522,2.43,-.015),(.12,.147,.092),(.99,.73,.17))
        ell((side*.611,2.44,-.003),(.029,.075,.044),(.88,.53,.14))

    # Angular hairline: the long lock covers one cheek, the short lock exposes the ear.
    angles = [-180,-125,-95,-73,-59,-51,-42,-29,-12,9,21,42,60,75,87,104,126,180]
    hairline = [299,302,299,301,297,224,161,126,103,95,108,145,177,209,188,255,297,299]
    hem = np.interp(np.degrees(a),angles,hairline)
    s = np.linspace(.0001,1,88)[:,None]
    row=30+(hem-30)*s
    radius=np.sqrt(np.clip(1-((row-172)/142)**2,0,1))
    radius=np.where(row<168,radius,1-.04*np.clip((row-168)/128,0,1))
    radius *= 1+.018*np.cos(3*a+.6)+.012*np.sin(8*a+s)
    hx=radius*.634*np.sin(a)
    hz=radius*.571*np.cos(a)-.047
    hy=2.05+(298-row)*.0051
    tex_x=(295+hx/.0051).round().astype(int)
    sample=photo[row.round().astype(int),tex_x]
    brown=(sample[:,:,0] > sample[:,:,2]*1.18) & (sample[:,:,1]<.68*sample[:,:,0]+.04) & (sample[:,:,1]<.44)
    strand=.5+.5*np.cos(11*a-1.4*s+.25*np.sin(5*a))
    highlight=np.exp(-((s-.37)/.22)**2)*(.58+.42*np.cos(a+.8)**2)
    tint=V([.218,.111,.058])+strand[:,:,None]*V([.042,.024,.011])+highlight[:,:,None]*V([.14,.083,.038])
    weight=np.clip(np.cos(a)*1.25,0,.65)[:,:,None]*brown[:,:,None]
    color=tint*(1-weight)+sample*weight
    surface(np.stack([hx,hy,hz],axis=2),color)
    # Close the lower hair edge so the cut remains solid during upside-down poses.
    rim=np.stack([hx[-1],hy[-1],hz[-1]],axis=1)
    inner=rim.copy()
    inner[:,[0,2]]*=.80
    inner[:,1]+=.023
    surface(np.stack([rim,inner]),(.20,.103,.062))


def smooth(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)


def motion(clip,t,side):
    """Hip, knee, foot, upper arm and forearm pitch in the sagittal plane."""
    stride=side*cos(TAU*t)
    run=V([12+42*stride, -12-47*max(0,-stride), 5+17*stride,
           -10-41*stride, 58+15*stride])
    rest=V([5+side*5,-7,0,-8,34])
    takeoff=V([30+side*37,-27-side*15,22+side*8,12-side*33,47-side*23])
    tuck=V([71+side*15,-65+side*12,26+side*13,23-side*20,73-side*9])
    fall=V([23+side*20,-18+side*9,-6,-20-side*21,27+side*13])
    if clip=='run': return run
    if clip=='jump': return takeoff*(1-smooth(t))+tuck*smooth(t)
    if clip=='fall': return tuck*(1-smooth(t))+fall*smooth(t)
    if clip=='djump': return fall+(tuck-fall)*sin(pi*t)**.65
    if clip.startswith('dive_'):
        k=smooth(t) if clip=='dive_in' else 1-smooth(t) if clip=='dive_out' else 1.
        dash=V([-94+side*7,-85-side*8,26+side*5,66+side*14,87+side*8])
        dash=dash+V([3,-4,2,3,-2])*sin(TAU*t)
        return run*(1-k)+dash*k
    if clip.startswith('rope_'):
        under=V([26+side*32,-22+side*18,11+side*9,-23-side*28,34-side*12])
        if clip=='rope_hang':
            return under+V([15*stride,-9*stride,7*stride,-17*stride,-7*stride])
        progress=t if clip=='rope_down' else 1-t
        endpoint=motion('run',0,side)*(1-progress)+(under+V([15,-9,7,-17,-7])*side)*progress
        k=rope_tuck(progress)
        flip=V([119+6*side,-63+8*side,62,27-side*9,113+side*10])
        return endpoint*(1-k)+flip*k
    if clip=='attack' and side==1:
        return rest+V([8,-7,0,88,19])*sin(pi*t)
    if clip=='hurt': return rest+V([20,-23,15,-45,7])*sin(pi*t)
    return rest+V([0,0,0,2,3])*sin(TAU*t)


def down_link(origin,length,degrees):
    a=radians(degrees)
    return origin+V([0,-length*cos(a),length*sin(a)])


def rotate_meshes(first,rotation,pivot):
    for m in meshes[first:]:
        m[:,:3]=(m[:,:3]-pivot)@rotation.T+pivot
        m[:,3:6]=m[:,3:6]@rotation.T


def rope_tuck(progress):
    # Hold the curled silhouette through the crossing, unfold on the far side.
    return smooth(min(progress,1-progress)/.32)


def soy_pose(clip,t,yaw):
    meshes.clear()
    near_palm=None
    rope=clip.startswith('rope_')
    dash=clip.startswith('dive_')
    pressure=smooth(t) if clip=='dive_in' else 1-smooth(t) if clip=='dive_out' else 1 if dash else 0
    angle=8+82*pressure if dash else 8 if clip=='run' else 11*sin(pi*t) if clip in ('jump','djump','attack') else -13*sin(pi*t) if clip=='hurt' else 0
    curl=0.
    if clip in ('rope_up','rope_down'):
        progress=t if clip=='rope_down' else 1-t
        curl=rope_tuck(progress)
        angle=8*(1-progress)+57*curl
    pitch=rot_x(radians(angle))
    hip_center=V([0,.88,0])
    torso()
    if not HEAD:
        start=len(meshes)
        soy_head()
        HEAD.extend(meshes[start:])
        del meshes[start:]
    head_start=len(meshes)
    meshes.extend(m.copy() for m in HEAD)
    if pressure or curl:
        rotate_meshes(head_start,rot_x(radians(-61*pressure+42*curl)),V([0,2.04,0]))
    rotate_meshes(0,pitch,hip_center)
    feet=[]
    for side in (-1,1):
        hip_angle,shin_angle,sole_angle,upper,lower=motion(clip,t,side)
        hip=V([side*.29,.98,-.04])
        knee=down_link(hip,.47,hip_angle)
        ankle=down_link(knee,.43,shin_angle)
        # Overlap the two rounded segments at the bend instead of stretching the whole leg.
        limb(hip,(hip+knee)/2,knee,[.185,.206,.183,.141,.136],GOLD)
        ell(knee,(.14,.14,.14),GOLD)
        limb(knee,(knee+ankle)/2,ankle,[.139,.148,.138,.107,.102],GOLD)
        first=len(meshes)
        foot=ankle+V([0,-.018,.096])
        ell(foot,(.143,.109,.228),GOLD)
        rotate_meshes(first,rot_x(radians(sole_angle)),ankle)
        feet.append(meshes[-1][:,1].min())
        shoulder=(V([side*.32,1.81,0])-hip_center)@pitch.T+hip_center
        elbow=down_link(shoulder,.405,upper-angle*.27)+V([side*.105,0,0])
        hand=down_link(elbow,.385,lower)+V([side*.045,0,0])
        ell(shoulder,(.151,.143,.142),GOLD)
        limb(shoulder,(shoulder+elbow)/2,elbow,[.141,.155,.144,.129,.123],GOLD)
        ell(elbow,(.122,.125,.122),GOLD)
        limb(elbow,(elbow+hand)/2,hand,[.121,.131,.123,.099,.089],GOLD)
        ell(hand,(.109,.108,.111),TOE)
        for j in (-1,0,1):
            ell(hand+V([j*.048,-.025,.062]),(.036,.054,.057),TOE)
        if side==1: near_palm=hand
    data=np.concatenate(meshes)
    if pressure:
        # Set the belly and forearms down and keep the nose inside the frame.
        data[:,1]*=1-.19*pressure
        data[:,2]-=.68*pressure
        data[:,4]/=1-.19*pressure
        near_palm[1]*=1-.19*pressure
        near_palm[2]-=.68*pressure
    ground=clip in ('idle','run','hurt','attack') or dash or rope
    if ground:
        lift=-data[:,1].min() if pressure else -min(feet)
        data[:,1]+=lift
        near_palm[1]+=lift
    rotation=np.eye(3)
    center=V([0,1.62,0])
    shift=V([0.,0.,0.])
    if clip=='djump':
        rotation=rot_x(TAU*smooth(t))
    if rope:
        p=t if clip=='rope_down' else 1-t if clip=='rope_up' else 1
        a=pi*smooth(p)
        # Roll around the line of travel; pull the body in near the rope at mid-turn.
        rotation=V([[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1]])
        center=V([0,1.42,0])
        shift=V([-.19*sin(a),1.42*(cos(a)-1),0])
        if curl:
            # Curl the posed mesh around the belly. Preserve its colours and the
            # palm attachment while rounding the outer contour into a small ball.
            core=V([0.,1.38,.30])
            radii=V([.80,1.20,1.03])
            def roll(points):
                local=(points-core)/radii
                depth=np.linalg.norm(local,axis=-1,keepdims=True)
                ball=center+.64*unit(local)*np.tanh(3.5*depth)
                return points*(1-curl)+ball*curl
            outward=unit((data[:,:3]-core)/radii)
            data[:,3:6]=unit(data[:,3:6]*(1-curl*.85)+outward*curl*.85)
            data[:,:3]=roll(data[:,:3])
            near_palm=roll(near_palm)
            if curl>.65:
                # Fill the space between limbs with the rounded suit as they close.
                radius=.61*smooth((curl-.65)/.35)
                ell(center,(radius,radius,radius),GOLD)
                data=np.concatenate([data,meshes[-1]])
    data[:,:3]=(data[:,:3]-center)@rotation.T+center+shift
    data[:,3:6]=data[:,3:6]@rotation.T
    palm=(near_palm-center)@rotation.T+center+shift
    camera=np.diag([-1.,1,1])@rot_y(-radians(yaw))
    # The game draws at (132,234). Project around that same anchor, including tall rope frames.
    height=512 if rope else 256
    screen_scale=61.0
    cam_points=data[:,:3]@camera.T
    data[:,:3]=cam_points
    data[:,3:6]=data[:,3:6]@camera.T
    data[:,0]=(data[:,0]*screen_scale+4)/128*1.92
    data[:,1]=((data[:,1]*screen_scale+height/2-234)/(height/2)+.045)*1.92+1.57
    raw=data.astype('f4').tobytes()
    if len(raw)>BUF.size: BUF.orphan(len(raw))
    BUF.write(raw)
    PROGRAM['view'].write(np.eye(3,dtype='f4').tobytes())
    fbo=ROPE_FBO if rope else FBO
    fbo.use()
    fbo.clear(0,0,0,0)
    VAO.render(vertices=len(data))
    im=Image.frombytes('RGBA',fbo.size,fbo.read(components=4)).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    pp=camera@palm
    return im,V([132+pp[0]*screen_scale,234-pp[1]*screen_scale])


HEAD=[]
ROPE_FBO=GL.simple_framebuffer((768,1536),components=4)


def pose(cid,clip,t,yaw=48):
    if cid=='milkfrog':
        if clip.startswith('rope_'):
            progress=t if clip=='rope_down' else 1-t if clip=='rope_up' else 1.
            # Use the same ingress and egress in reverse to support mid-flip input.
            phase=t if clip=='rope_hang' else 0.
            return milkfrog_puppet.pose(clip,phase,smooth(progress),rope_tuck(progress))
        return milkfrog_puppet.pose(clip,t)
    return soy_pose(clip,t,yaw)


def font(size,latin=False):
    return ImageFont.truetype('C:/Windows/Fonts/'+('arial.ttf' if latin else 'msyh.ttc'),size)


def plate():
    canvas=Image.new('RGB',(1728,910),'#f4f1e6');d=ImageDraw.Draw(canvas)
    d.rectangle((0,0,1728,12),fill='#c4973f')
    d.text((65,50),'奶蛙',font=font(66),fill='#26372e')
    d.text((67,151),'角色三视图',font=font(24),fill='#626d5a')
    for i,(box,label) in enumerate([((439,155,921,999),'正面'),((73,155,432,999),'侧面'),((923,155,1421,999),'背面')]):
        x=318+546*i
        d.line((x-245,733,x+245,733),fill='#cecbb9',width=2)
        img=ImageOps.contain(cutout(REFERENCE.crop(box)),(470,515))
        canvas.paste(img,(x-img.width//2,733-img.height),img)
        d.text((x,793),label,font=font(29),anchor='mm',fill='#465747')
    canvas.save(DESIGN/'奶蛙_人物三视图.png')


CLIPS={'idle':(12,10,True),'run':(16,22,True),'jump':(10,26,False),'fall':(8,17,False),
       'djump':(16,24,False),'hurt':(8,19,False),'attack':(10,26,False),
       'dive_in':(6,30,False),'dive_loop':(8,16,True),'dive_out':(6,26,False),
       'rope_down':(12,30,False),'rope_up':(12,30,False),'rope_hang':(16,22,True)}
FROG={'tjump':(14,26,False),'glide_in':(5,25,False),'glide':(12,18,True),'plunge':(7,22,False),'guard':(12,18,True),'voice':(9,24,False)}


def resource(cid):
    target=ART/'anim'/cid
    target.mkdir(parents=True,exist_ok=True)
    ext=[];subs=[];anims=[]
    clips=CLIPS| (FROG if cid=='milkfrog' else {})
    samples={}
    for clip,(count,fps,loop) in clips.items():
        height=512 if clip.startswith('rope_') else 256
        sheet=Image.new('RGBA',(1024,height*((count+3)//4)))
        frames=[]
        for i in range(count):
            t=i/(count if loop else count-1)
            large,palm=pose(cid,clip,t)
            frame=large.resize((256,height),Image.Resampling.LANCZOS)
            x=i%4*256;y=i//4*height
            sheet.alpha_composite(frame,(x,y))
            name=f'{clip}_{i}'
            subs.append(f'[sub_resource type="AtlasTexture" id="{name}"]\natlas = ExtResource("{clip}")\nregion = Rect2({x}, {y}, 256, {height})\nfilter_clip = true\nmetadata/palm = Vector2({palm[0]:.2f}, {palm[1]:.2f})\n')
            if cid=='soymilk' and clip in ('rope_down','rope_up'):
                subs[-1]+=f'metadata/weapon_scale = {1-rope_tuck(t):.4f}\n'
            frames.append('{"duration": 1.0, "texture": SubResource("'+name+'")}')
            if i==count//3:samples[clip]=frame
        sheet.save(target/(clip+'.webp'),lossless=True,method=3)
        ext.append(f'[ext_resource type="Texture2D" path="res://assets/anim/{cid}/{clip}.webp" id="{clip}"]')
        anims.append('{"frames": ['+', '.join(frames)+'], "loop": '+str(loop).lower()+', "name": &"'+clip+'", "speed": '+str(fps)+'.0}')
    (target/(cid+'.tres')).write_text('[gd_resource type="SpriteFrames" format=3]\n\n'+'\n'.join(ext)+'\n\n'+'\n'.join(subs)+'\n[resource]\nanimations = ['+',\n'.join(anims)+']\n',encoding='utf-8')
    return samples


def circular_portrait(cid, body):
    # Frame each bust by its face center, with room above the hair or eyes.
    center_x, width_factor, headroom = {
        'soymilk': (0.53, 1.32, 0.06),
        'milkfrog': (0.505, 1.13, 0.17),
    }[cid]
    side = round(body.width * width_factor)
    left = round(body.width * center_x - side / 2)
    top = -round(side * headroom)
    bust = body.crop((left, top, left + side, top + side))
    icon = Image.new('RGBA', (160, 160), '#263846')
    icon.alpha_composite(bust.resize(icon.size, Image.Resampling.LANCZOS))

    mask = Image.new('L', (icon.width * 4, icon.height * 4))
    ImageDraw.Draw(mask).ellipse((0, 0, mask.width - 1, mask.height - 1), fill=255)
    icon.putalpha(mask.resize(icon.size, Image.Resampling.LANCZOS))
    return icon


def portraits(cid):
    im,_=pose(cid,'idle',0,27 if cid=='milkfrog' else 12)
    body=im.crop(im.getbbox())
    if cid=='milkfrog':
        body=cutout(REFERENCE.crop((439,155,921,999)))
    else:
        original=Image.open(ROOT.parent/'角色'/'豆奶.jpg').convert('RGB')
        body=cutout(original.crop((898,35,1402,952)))
    body.save(ART/'characters'/(cid+'.png'))
    if cid=='soymilk':
        front=Image.new('RGBA',(256,256))
        still=ImageOps.contain(body,(206,211))
        front.alpha_composite(still,(132-still.width//2,234-still.height))
        front.save(ART/'ui/idle/soymilk_front.webp',lossless=True)
    circular_portrait(cid, body).save(ART/'ui'/('head_'+cid+'.png'))
    strip=Image.new('RGB',(600,160),'#31423c');large=ImageOps.contain(body,(270,435))
    strip.paste(large,(335,-12),large);strip.save(ART/'ui'/'lobby'/(cid+'_strip.webp'),quality=92)
    if cid=='milkfrog':
        skill=body.crop((body.width*.13,0,body.width*.87,body.height*.46))
        ImageOps.fit(skill,(160,160),centering=(.5,.22)).save(ART/'ui'/'skill_milkfrog.png')
        sc=ImageOps.fit(Image.open(ART/'ui/scenery/moon.webp').convert('RGB'),(1120,510))
        standing=ImageOps.contain(body,(460,400))
        sc.paste(standing,(650-standing.width//2,477-standing.height),standing);sc.save(ART/'paint/milkfrog.webp',quality=93)


def cutout(im):
    rgb=np.asarray(im).astype(float)
    saturation=rgb.max(2)-rgb.min(2)
    mask=np.clip((saturation-11)/19,0,1)
    # Keep neutral facial highlights inside the connected silhouette.
    matte=Image.fromarray((mask*255).astype('uint8'))
    flood=matte.point(lambda v: 255 if v>120 else 0)
    ImageDraw.floodfill(flood,(0,0),128)
    values=np.asarray(matte).copy()
    upper=values.shape[0]//2
    values[:upper]=np.where(np.asarray(flood)[:upper]==0,255,values[:upper])
    values[rgb.max(2)<100]=255
    floor=values.shape[0]*9//10
    values[floor:]=np.minimum(values[floor:],np.clip((saturation[floor:]-38)*9,0,255))
    matte=Image.fromarray(values)
    result=im.convert('RGBA');result.putalpha(matte)
    return result.crop(result.getbbox())


def wave_icons():
    t=np.arange(22050*0.58)/22050
    phase=TAU*(175*t+29*(1-np.exp(-9*t))+2*t*t)
    tone=(np.sin(phase)+.35*np.sin(phase*2)+.21*np.sin(phase*3))*(.80+.20*np.cos(TAU*18*t))
    env=np.minimum(t/.022,1)*np.minimum((t[-1]-t)/.13,1)*np.exp(-3*t)
    with wave.open(str(ART/'audio/voice.wav'),'wb') as audio:
        audio.setparams((1,2,22050,0,'NONE','not compressed'))
        audio.writeframes((tone*env*12500).astype('<i2').tobytes())
    for tag in ['','_cast','_hit','_fade']:
        im=Image.new('RGBA',(288,256));d=ImageDraw.Draw(im)
        if tag=='':
            d.ellipse((24,8,264,248),fill='#243c36',outline='#e4bd64',width=7)
        for i in range(3):
            x=65+i*38;r=38+i*15
            box=(x-r,128-r,x+r,128+r)
            d.arc(box,-60,60,fill='#b7853f',width=13)
            d.arc(box,-60,60,fill='#ffea9e',width=7)
        im.save(ART/'weapons'/('milkfrog'+tag+'.png'))


if __name__=='__main__':
    plate()
    for character in ['milkfrog','soymilk']:
        portraits(character)
        samples=resource(character)
        if character=='milkfrog':
            choice=[('run','跑步'),('jump','起跳'),('djump','二段跳'),('tjump','三段跳'),('glide','滑翔'),('plunge','俯冲'),('guard','顶肚格挡'),('voice','金嗓子')]
            sheet=Image.new('RGB',(1280,706),'#f4f1e6');d=ImageDraw.Draw(sheet)
            d.text((38,18),'奶蛙  /  动作设定',font=font(33),fill='#26372e')
            for i,(clip,label) in enumerate(choice):
                tile=samples[clip];x=(i%4)*320;y=(i//4)*305+68
                sheet.paste(tile,(x+32,y),tile);d.text((x+160,y+260),label,font=font(22),anchor='mt',fill='#465747')
            sheet.save(DESIGN/'奶蛙_动作图.png')
    wave_icons()
