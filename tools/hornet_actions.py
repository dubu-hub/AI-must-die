"""Authored combat, aerial and portrait poses in the running sprite's ink palette."""

from dataclasses import astuple, dataclass, replace
from math import cos, pi, radians, sin, tau

from PIL import Image, ImageDraw

from hornet_locomotion import BASELINE, INK, SCALE, contour, draw_leg, draw_mask, mix


@dataclass(frozen=True)
class Pose:
    neck: tuple = (132, 129)
    pitch: float = 25            # mask angle relative to the running mask
    cape: tuple = (-8, 1, 1)     # hem displacement, breadth and length
    canopy: float = 0            # air caught under the lower hem
    rear: tuple = (114,202, 105,234)   # knee and toe, in frame coordinates
    lead: tuple = (145,200, 150,234)
    hand: tuple = (146,170)
    blade: float = 24
    spin: float = 0


READY = Pose()
COIL = replace(READY, neck=(146,156), pitch=-5, cape=(-38,1.08,.85),
               rear=(100,210,70,234), lead=(167,202,155,234), hand=(131,182))
RISE = replace(READY, neck=(139,123), pitch=15, cape=(-40,.84,1.12),
               rear=(100,182,69,191), lead=(161,168,141,201), hand=(117,163), blade=43)
APEX = replace(RISE, neck=(138,125), pitch=24, cape=(-23,1.13,.82),
               rear=(105,182,87,206), lead=(155,180,144,212), hand=(138,164), blade=32)
FALL = replace(APEX, neck=(137,134), pitch=10, cape=(-26,1.27,.62),
               rear=(115,193,102,219), lead=(146,195,137,229), hand=(148,171), blade=40)
TUCK = replace(APEX, neck=(143,151), pitch=3, cape=(-20,.84,.65),
               rear=(115,164,124,187), lead=(157,165,143,189), hand=(130,173), blade=137)
OPEN = replace(FALL, neck=(132,130), pitch=23, cape=(-2,1.37,1.13), canopy=1,
               rear=(121,191,110,222), lead=(142,191,130,231), hand=(112,172), blade=37)
PLUNGE = replace(FALL, neck=(158,163), pitch=-3, cape=(-77,.70,-.67),
                 rear=(96,121,65,86), lead=(104,114,91,84), hand=(153,181), blade=73)
DRAW = replace(COIL, neck=(125,148), pitch=15, cape=(8,1.10,.83),
               rear=(105,209,80,234), lead=(161,201,165,234), hand=(108,155), blade=-110)
CUT = replace(COIL, neck=(160,159), pitch=-22, cape=(-63,1.08,.69),
              rear=(96,213,59,234), lead=(185,199,181,234), hand=(186,154), blade=-12)
FOLLOW = replace(CUT, neck=(157,153), pitch=-15, cape=(-50,1.18,.71),
                 hand=(177,169), blade=24)
GUARD = replace(READY, neck=(129,143), pitch=16, cape=(-16,1.03,.92),
                rear=(105,203,87,234), lead=(158,197,163,234), hand=(161,161), blade=-66)
COUNTER = replace(CUT, neck=(169,161), pitch=-33, cape=(-77,1.03,.50),
                  rear=(87,211,47,234), lead=(190,202,177,234), hand=(203,149), blade=-6)
CAST = replace(CUT, neck=(153,145), pitch=-14, cape=(-55,1.05,.81),
               rear=(104,209,75,234), lead=(167,200,181,234), hand=(199,154), blade=0)
FLINCH = replace(READY, neck=(123,142), pitch=-21, cape=(31,1.18,.75),
                 rear=(110,183,92,205), lead=(154,179,165,201), hand=(117,159), blade=63)
FALTER = replace(COIL, neck=(111,159), pitch=-14, cape=(10,1.13,.81),
                 rear=(95,207,80,232), lead=(146,208,152,226), hand=(118,185), blade=39)
KNEEL = replace(FALTER, neck=(133,177), pitch=-35, cape=(22,1.20,.75),
                rear=(111,224,77,233), lead=(144,226,158,233), hand=(139,214), blade=13)
DOWN = replace(KNEEL, neck=(135,203), pitch=-62, cape=(51,.93,.29),
               rear=(151,224,166,233), lead=(159,229,183,233), hand=(142,230), blade=1)


KEYS = {
    "jump": [(0,COIL), (.24,RISE), (.66,replace(RISE, neck=(138,120), cape=(-47,.80,1.15))), (1,APEX)],
    "fall": [(0,APEX), (.45,replace(FALL, cape=(-31,1.22,.70))), (1,FALL)],
    "djump": [(0,APEX), (.16,replace(TUCK, spin=24)), (.43,replace(TUCK, spin=169)),
              (.68,replace(TUCK, spin=292)), (.87,replace(APEX, spin=351)), (1,replace(APEX, spin=360))],
    "glide_in": [(0,FALL), (.28,replace(FALL, cape=(-10,1.30,.72), canopy=.26)),
                 (.76,replace(OPEN, cape=(0,1.49,1.08), canopy=1.06)), (1,OPEN)],
    "attack": [(0,COIL), (.16,DRAW), (.30,replace(DRAW, hand=(123,137), blade=-82)),
               (.46,CUT), (.64,FOLLOW), (.84,replace(FOLLOW, hand=(156,170), blade=37)), (1,COIL)],
    "parry": [(0,replace(GUARD, hand=(143,174), blade=-29)), (.24,GUARD),
              (.64,replace(GUARD, neck=(127,146), cape=(-21,1.02,.90), blade=-69)), (1,GUARD)],
    "riposte": [(0,GUARD), (.14,replace(DRAW, blade=-41)), (.31,COUNTER),
                (.49,replace(COUNTER, hand=(201,145), blade=-10)),
                (.70,replace(FOLLOW, hand=(172,163), blade=-22)), (1,COIL)],
    "throw": [(0,CAST), (.22,replace(CAST, hand=(205,152), cape=(-61,1.10,.78))),
              (.51,replace(FOLLOW, hand=(172,155))), (.78,replace(COIL, hand=(139,168))), (1,COIL)],
    "hurt": [(0,replace(COIL, neck=(131,151))), (.18,FLINCH),
             (.44,replace(FLINCH, neck=(121,140), rear=(111,179,100,198), blade=78)),
             (.73,FALTER), (1,COIL)],
    "defeat": [(0,FLINCH), (.28,FALTER), (.58,KNEEL), (.82,DOWN),
               (1,replace(DOWN, neck=(135,205), hand=(143,231)))],
}


def interpolate(a, b, t):
    if isinstance(a, tuple):
        return tuple(mix(x,y,t) for x,y in zip(a,b))
    return mix(a,b,t)


def sample(clip, phase):
    wave = sin(tau*phase)
    if clip == "idle":
        return replace(READY, neck=(132+wave,129-2*wave), pitch=25+1.5*wave,
                       cape=(-8+3*wave,1+.018*wave,1), hand=(146,170-wave), blade=24+2*wave)
    if clip == "glide":
        return replace(OPEN, neck=(132+wave,130-2*wave), pitch=23+2*wave,
                       cape=(-2+4*wave,1.37+.045*wave,1.13-.035*wave),
                       rear=(121,191,110-3*wave,222), lead=(142,191,130+3*wave,231),
                       hand=(112,172+2*wave), blade=37+3*wave)
    if clip == "plunge":
        return replace(PLUNGE, cape=(-77+4*wave,.70+.045*wave,-.67+.045*wave),
                       rear=(96,121,65-3*wave,86), blade=73+1.5*wave)
    keys = KEYS[clip]
    for (start,a), (end,b) in zip(keys, keys[1:]):
        if phase <= end:
            u = (phase-start)/(end-start)
            u = u*u*(3-2*u)
            return Pose(*(interpolate(x,y,u) for x,y in zip(astuple(a),astuple(b))))
    return keys[-1][1]


def draw_mantle(draw, pose, wave):
    sweep, width, length = pose.cape
    open_air = pose.canopy
    def cloth(x,y):
        hem = max(0, y/65)
        fullness = 1 + open_air*.64*(1-min(1,hem))
        return (pose.neck[0] + x*width*fullness + sweep*hem,
                pose.neck[1] + y*length + hem**2*(2.3*sin(wave+x*.032)
                    - open_air*(13-abs(x)*.18)))
    def panel(color, start, *curves, rim=0):
        contour(draw, cloth, color, start, *curves, rim=rim)

    panel("#67243a", (-49,61), (-34,38,23,35,48,58), (46,74,17,78,-4,74),
          (-25,75,-43,70,-49,61), rim=2.4)
    panel("#ae3044", (-9,2), (-29,11,-46,32,-49,61), (-39,53,-30,57,-24,59),
          (-15,62,-8,65,-3,62), (3,60,9,57,16,58), (27,58,40,63,48,58),
          (44,28,27,10,8,2), (-9,2), rim=3)
    panel("#c6394b", (-5,4), (-16,19,-25,39,-27,58), (-21,59,-12,66,-4,63),
          (1,42,1,19,4,5), (-5,4))
    panel("#de494f", (3,4), (4,23,1,45,-4,62), (2,61,7,57,16,58),
          (22,57,29,60,36,60), (29,35,17,13,8,4), (3,4))
    panel("#ee6763", (11,9), (21,18,30,31,34,41), (29,36,22,25,19,23), (11,9))
    panel("#98283b", (-8,6), (-22,19,-35,38,-42,53), (-38,42,-26,18,-8,6))
    panel("#742238", (-4,8), (-11,23,-22,43,-27,58), (-25,40,-13,18,-4,8))
    panel("#762238", (4,7), (5,27,1,50,-4,62), (2,57,8,28,4,7))
    panel("#a72d42", (10,10), (21,25,30,44,36,59), (32,42,21,21,10,10))
    panel("#8f293e", (-12,-4), (-6,-1,4,-2,13,-5), (12,1,9,5,6,7),
          (2,9,-5,8,-9,6), (-12,-4), rim=2)


def draw_front_head(draw, neck, wave):
    def shell(x,y):
        return (neck[0] + x + y*.014*wave, neck[1] + y)
    contour(draw,shell,"#f5f0e6",(-20,-109),(-18,-90,-20,-54,-8,-39),
            (-4,-34,1,-33,6,-42),(17,-61,16,-92,18,-110),
            (29,-97,37,-66,36,-46),(35,-23,24,-3,8,0),(-7,6,-25,-9,-32,-29),
            (-39,-51,-32,-91,-20,-109),rim=3)
    contour(draw,shell,"#d5cfd1",(-20,-101),(-32,-64,-37,-30,-12,-8),
            (-6,-3,1,-2,6,0),(-12,2,-25,-12,-31,-31),(-36,-50,-30,-83,-20,-101))
    for sign in (-1,1):
        def eye(x,y):
            return shell(sign*x,y)
        contour(draw,eye,"#211e26",(7,-7),(8,-18,19,-29,24,-27),
                (28,-23,18,-9,11,-6),(8,-5,7,-5,7,-7))


def render(p, phase, front=False, size=256):
    body = Image.new("RGBA",(256*SCALE,256*SCALE))
    draw = ImageDraw.Draw(body)
    nx,ny = p.neck
    hip = (nx + .44*p.cape[0], ny+31*p.cape[2])
    for joints, offset, color in ((p.rear,-5,"#423642"), (p.lead,4,"#221e28")):
        draw_leg(draw, (hip[0]+offset, hip[1]), joints[:2], joints[2:], color)
    # The arm reaches from underneath the mantle. Its drawn hand and weapon
    # attachment share the same point, including during the aerial rotation.
    hx,hy = p.hand
    shoulder = (nx+4,ny+15)
    elbow = (mix(shoulder[0],hx,.50)-5, mix(shoulder[1],hy,.50)+12)
    draw_leg(draw, shoulder, elbow, p.hand, "#2b222d")
    draw_mantle(draw,p,tau*phase)
    if not front:
        # The forearm emerges through the wrap and meets the tracked needle grip.
        wrist = (mix(elbow[0],hx,.32), mix(elbow[1],hy,.32))
        draw.line([tuple(round(v*SCALE) for v in pt) for pt in (wrist,p.hand)],
                  fill="#2b222d", width=round(3.3*SCALE))
    if front:
        draw_front_head(draw,p.neck,sin(tau*phase))
    else:
        angle = radians(p.pitch)
        # Locate the jaw at the collar for every pitch, using the running mask.
        mask_size = .78
        dx,dy = 28*mask_size, 23*mask_size
        origin = (nx-dx*cos(angle)+dy*sin(angle), ny-dx*sin(angle)-dy*cos(angle))
        draw_mask(draw,origin,angle,mask_size)
    radius = 3.1
    draw.ellipse(tuple(round(v*SCALE) for v in (hx-radius,hy-radius,hx+radius,hy+radius)),fill=INK)
    if p.spin % 360:
        body = body.rotate(-p.spin,Image.Resampling.BICUBIC,center=(132*SCALE,138*SCALE))
    return body.resize((size,size),Image.Resampling.LANCZOS)


def grip(p, clip, phase):
    angle = radians(p.spin)
    dx,dy = p.hand[0]-132,p.hand[1]-138
    size = 0 if clip == "throw" and phase < .79 else 100
    return (round(132+dx*cos(angle)-dy*sin(angle)),round(138+dx*sin(angle)+dy*cos(angle)),
            round(p.blade+p.spin),size)


def front_frame(phase):
    wave = sin(tau*phase)
    p = replace(sample("idle",phase), neck=(128+1.1*wave,128-2.2*wave),
                cape=(3*wave,1.15+.025*wave,1.02), rear=(132,197,139,BASELINE),
                lead=(129-wave,195,119,BASELINE), hand=(86+wave,189-wave))
    body = render(p,phase,front=True,size=512)
    # The front portrait carries its needle across the body in the same hand.
    needle = Image.new("RGBA",(256*SCALE,256*SCALE))
    draw = ImageDraw.Draw(needle)
    angle = radians(154+2*wave)
    def along(x,y):
        return (p.hand[0]+x*cos(angle)-y*sin(angle),p.hand[1]+x*sin(angle)+y*cos(angle))
    contour(draw,along,"#c6bbc0",(-21,-1.4),(12,-1.6),(19,-3.4),(91,0),
            (19,3.3),(12,1.5),(-21,1.4),rim=1.1)
    contour(draw,along,"#fff7e6",(17,-2.6),(88,0),(18,0))
    cx,cy = along(-24,0)
    draw.ellipse(tuple(round(v*SCALE) for v in (cx-4,cy-4,cx+4,cy+4)),
                 fill="#bfb5b6",outline=INK,width=SCALE)
    draw.ellipse(tuple(round(v*SCALE) for v in (cx-1.7,cy-1.7,cx+1.7,cy+1.7)),fill=(0,0,0,0))
    needle = needle.resize(body.size,Image.Resampling.LANCZOS)
    needle.alpha_composite(body)
    return needle
