"""Right-facing, layered poses for Hornet's run, ground dash and rope roll."""

from math import atan2, cos, degrees, hypot, pi, sin, sqrt, tau

import numpy as np
from PIL import Image, ImageColor, ImageDraw


CLIPS = {"run", "dive_in", "dive_loop", "dive_out", "rope_down", "rope_up", "rope_hang"}
BASELINE = 234
SCALE = 3
INK = "#251a28"


def mix(a, b, weight):
    return a + (b - a) * weight


def contour(draw, transform, color, start, *segments, rim=0):
    """Draw a closed cubic outline in the part's local coordinates."""
    points = [start]
    for segment in segments:
        if len(segment) == 2:
            points.append(segment)
            continue
        x0, y0 = points[-1]
        x1, y1, x2, y2, x3, y3 = segment
        for step in range(1, 17):
            t = step / 16
            s = 1 - t
            points.append((s**3*x0 + 3*s*s*t*x1 + 3*s*t*t*x2 + t**3*x3,
                           s**3*y0 + 3*s*s*t*y1 + 3*s*t*t*y2 + t**3*y3))
    pixels = [tuple(round(v*SCALE) for v in transform(x, y)) for x, y in points]
    draw.polygon(pixels, fill=color)
    if rim:
        draw.line(pixels + pixels[:1], fill=INK, width=round(rim*SCALE), joint="curve")


def draw_mask(draw, neck, angle, size=1):
    # The two swept horns share a continuous outer shell and a deep open notch.
    def shell(x, y):
        x, y = x*size, y*size
        return (neck[0] + x*cos(angle) - y*sin(angle),
                neck[1] + x*sin(angle) + y*cos(angle))

    contour(draw, shell, "#f5f0e6", (-54,-101),
            (-39,-84, -7,-47, 19,-29), (6,-52, -20,-90, -35,-100),
            (-15,-96, 32,-48, 47,-11), (57,12, 55,25, 44,32),
            (33,39, 12,25, -4,7), (-27,-18, -47,-71, -54,-101), rim=3.1)
    contour(draw, shell, "#d5cfd1", (-52,-95),
            (-38,-60, -19,-13, 6,9), (18,21, 33,33, 44,31),
            (33,35, 14,24, -2,6), (-26,-18, -42,-59, -52,-95))
    contour(draw, shell, "#fffaf0", (-30,-96),
            (-8,-81, 21,-51, 37,-23), (22,-43, 0,-66, -17,-77), (-30,-96))
    contour(draw, shell, "#211e26", (24,5),
            (30,2, 40,14, 40,22), (40,29, 31,26, 26,19), (22,13, 21,7, 24,5))
    contour(draw, shell, "#29232c", (50,13),
            (53,12, 53,18, 50,23), (48,23, 48,18, 50,13))


def draw_cloak(draw, neck, dash, cycle):
    # The collar leads. A travelling wave grows toward each free end of the hem.
    def cloth(x, y):
        hem = min(1, max(0, -x/95))
        ripple = sin(tau*cycle + 1.9*hem + y*.019)
        return (neck[0] + x*(1 + .13*dash) + 2.2*hem*ripple,
                neck[1] + y*(.88 + .12*dash) + hem*(9 - 9*dash + 4*ripple))

    contour(draw, cloth, "#802138", (8,14),
            (-12,4, -42,-42, -56,-53), (-68,-65, -81,-54, -76,-36),
            (-94,-42, -95,-25, -87,-12), (-104,-12, -105,5, -96,14),
            (-90,23, -82,24, -79,23), (-85,43, -64,45, -48,36),
            (-25,25, -11,15, 8,18), (8,14), rim=3)
    contour(draw, cloth, "#ad2c42", (-2,6),
            (-21,-8, -49,-46, -65,-54), (-78,-61, -80,-44, -73,-35),
            (-55,-27, -29,-3, -2,6), rim=2.4)
    contour(draw, cloth, "#c7394c", (1,10),
            (-26,0, -56,-36, -79,-40), (-97,-42, -95,-25, -85,-14),
            (-62,-8, -36,-4, 1,10), rim=2.6)
    contour(draw, cloth, "#dc494f", (3,14),
            (-28,1, -65,-11, -88,-13), (-105,-14, -104,7, -95,14),
            (-80,27, -50,13, -30,12), (-17,11, -6,13, 3,14), rim=2.7)
    contour(draw, cloth, "#bd3345", (7,17),
            (-20,8, -47,13, -70,18), (-81,22, -86,30, -79,37),
            (-66,48, -46,35, -31,27), (-13,18, -4,18, 7,17), rim=2.5)
    contour(draw, cloth, "#ee6763", (-92,-8),
            (-76,-9, -53,-4, -41,1), (-66,-4, -83,-5, -94,-4), (-92,-8))
    contour(draw, cloth, "#98283b", (-72,34),
            (-49,32, -32,19, -17,18), (-37,24, -56,39, -72,34))


def draw_leg(draw, hip, knee, foot, color):
    # A tapered shin and a pointed toe retain their silhouette at game scale.
    for start, end, r1, r2 in ((hip, knee, 5, 3.2), (knee, foot, 3.2, .2)):
        x, y = start
        ex, ey = end
        length = max(1, hypot(ex-x, ey-y))
        nx, ny = (y-ey)/length, (ex-x)/length
        points = [(x+r1*nx, y+r1*ny), (ex+r2*nx, ey+r2*ny),
                  (ex-r2*nx, ey-r2*ny), (x-r1*nx, y-r1*ny)]
        draw.polygon([(round(px*SCALE), round(py*SCALE)) for px, py in points], fill=color)
    x, y = knee
    draw.ellipse(tuple(round(v*SCALE) for v in (x-3.2, y-3.2, x+3.2, y+3.2)), fill=color)


def running_leg(hip, phase):
    # The support foot sweeps back along the surface while the other lifts.
    swing = max(0, -sin(tau*phase))
    foot = (106 + 65*cos(tau*phase), BASELINE - 31*swing**1.4)
    dx, dy = foot[0] - hip[0], foot[1] - hip[1]
    span = hypot(dx, dy)
    bend = sqrt(max(0, 44**2 - (span/2)**2))
    knee = (hip[0] + dx/2 + dy/span*bend, hip[1] + dy/2 - dx/span*bend)
    return knee, foot


def motion(clip, phase):
    # Non-looping clips match the first frame of both adjoining loops exactly.
    dash = 0.0
    turn = 0.0
    stride = phase if clip in {"run", "rope_hang"} else 0.0
    flutter = stride
    if clip.startswith("dive_"):
        travel = {"dive_in": phase, "dive_loop": 1, "dive_out": 1-phase}[clip]
        dash = travel*travel*(3-2*travel)
        flutter = phase if clip == "dive_loop" else travel
    if clip.startswith("rope_"):
        turn = {"rope_down": phase, "rope_up": 1-phase, "rope_hang": 1}[clip]
    return stride, flutter, dash, turn


def neck_position(stride, flutter, dash):
    return (mix(156 + 1.8*sin(2*tau*stride), 169, dash),
            mix(175 + 3*cos(2*tau*stride), 195 + 1.4*sin(tau*flutter), dash))


def grip(clip, phase):
    stride, flutter, dash, turn = motion(clip, phase)
    x, y = neck_position(stride, flutter, dash)
    tilt = (mix(22, 18, dash) + 2*sin(tau*flutter))*pi/180
    roll = cos(pi*turn)
    return (round(x-72-4*dash), round(BASELINE + (y-9-BASELINE)*roll),
            round(degrees(atan2(sin(tilt)*roll, cos(tilt)))),
            round(130*hypot(cos(tilt), sin(tilt)*roll)) * (1 if roll >= 0 else -1))


def roll_part(part, turn, thickness, edge_color):
    # Each material has a separate edge profile. Sliding the face of the part
    # over that edge keeps the horns, cloth folds and bent knees continuous.
    baseline = BASELINE*SCALE
    left, top, right, bottom = part.getbbox()
    src = np.asarray(part.crop((left, top, right, bottom)))
    height, width = src.shape[:2]
    roll = cos(pi*turn)
    edge = thickness*SCALE*sin(pi*turn) * np.sin(pi*(np.arange(width)+.5)/width)**.7
    center = baseline + (top-baseline)*roll
    y0 = int(np.floor(min(center, center + height*roll) - edge.max())) - 1
    y1 = int(np.ceil(max(center, center + height*roll) + edge.max())) + 1
    y = np.arange(y0, y1)[:, None] + .5
    # Scan the projected thickness for occupied pixels, retaining holes between horns.
    inverse = 1/roll if abs(roll) > .0001 else 10000
    a = (y - center - edge)*inverse
    b = (y - center + edge)*inverse
    first = np.floor(np.minimum(a,b)).astype(int).clip(0, height)
    last = (np.floor(np.maximum(a,b)).astype(int) + 1).clip(0, height)
    occupied = np.pad((src[:,:,3] > 127).cumsum(axis=0), ((1,0),(0,0)))
    cols = np.arange(width)
    pixels = np.zeros((y1-y0, width, 4), dtype="uint8")
    pixels[occupied[last, cols] > occupied[first, cols]] = ImageColor.getcolor(edge_color, "RGBA")
    rows = np.floor(b).astype(int)
    front = src[rows.clip(0, height-1), cols]
    visible = (rows >= 0) & (rows < height) & (front[:,:,3] > 127)
    pixels[visible] = front[visible]
    return Image.fromarray(pixels), (left, y0)


def pose(clip, phase):
    stride, flutter, dash, turn = motion(clip, phase)
    neck = neck_position(stride, flutter, dash)
    parts = []
    for leg, color in enumerate(("#433541", "#211d28")):
        limb = Image.new("RGBA", (256*SCALE, 256*SCALE))
        hip = (neck[0]-40+leg*6, neck[1]+10)
        knee, foot = running_leg(hip, stride + .5*leg)
        dash_knee, dash_foot = [((75,179), (19,185)), ((76,224), (49,208))][leg]
        breeze = (2+leg)*sin(tau*flutter + leg)
        draw_leg(ImageDraw.Draw(limb), hip,
                 (mix(knee[0], dash_knee[0], dash), mix(knee[1], dash_knee[1]+breeze, dash)),
                 (mix(foot[0], dash_foot[0], dash), mix(foot[1], dash_foot[1]+breeze, dash)), color)
        parts.append((limb, 3, color))
    cloak = Image.new("RGBA", limb.size)
    draw_cloak(ImageDraw.Draw(cloak), neck, dash, flutter)
    parts.append((cloak, 17, "#942c41"))
    mask = Image.new("RGBA", limb.size)
    draw_mask(ImageDraw.Draw(mask), neck, (-6 - dash*9 + 1.5*sin(tau*flutter))*pi/180)
    parts.append((mask, 13, "#d9cfd0"))

    height = 512 if clip.startswith("rope_") else 256
    body = Image.new("RGBA", (256*SCALE, height*SCALE))
    for part, thickness, edge_color in parts:
        if turn == 0:
            body.alpha_composite(part)
        elif turn == 1:
            body.alpha_composite(part.transpose(Image.Transpose.FLIP_TOP_BOTTOM),
                                 (0, (2*BASELINE-256)*SCALE))
        else:
            projected, xy = roll_part(part, turn, thickness, edge_color)
            body.alpha_composite(projected, xy)
    return body.resize((256, height), Image.Resampling.LANCZOS)
