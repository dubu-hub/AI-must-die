"""Split the painted scenery into editable Godot sprites in the source image coordinates."""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SCENERY = ROOT / "assets/ui/scenery"
LAYERS = SCENERY / "layers"


def symmetric(center, half_outline):
    return [(center + width, y) for y, width in half_outline] + [
        (center - width, y) for y, width in reversed(half_outline)
    ]


def pavilion(x, ridge, eaves, floor, width):
    rise = eaves - ridge
    return symmetric(x, [
        (ridge, width*.12), (ridge+3, width*.14), (ridge+rise*.46, width*.49),
        (ridge+rise*.82, width*.77), (eaves, width*.96), (eaves-4, width),
        (eaves+5, width*.95), (eaves+9, width*.7), (floor, width*.7),
    ])


def pagoda(x, top, width, height):
    shape = [(0,.01),(.13,.018),(.15,.045),(.18,.041),(.21,.24),(.2,.34),
             (.23,.29),(.235,.115),(.31,.115),(.39,.42),(.38,.5),(.41,.45),
             (.425,.22),(.51,.22),(.6,.64),(.59,.7),(.63,.64),(.645,.34),
             (.72,.34),(.8,.69),(.86,.96),(.85,1),(.89,.95),(.90,.63),(1,.63)]
    return symmetric(x,[(top+y*height, width*w) for y,w in shape])


def scenery_shapes(map_id):
    # Back to front. Overlapping layers are lifted in reverse order.
    shapes = []
    def put(name, depth, points):
        shapes.append((name, depth, points))
    if map_id == "snow":
        put("snow_pavilion", 5, symmetric(1327,[(487,1),(514,2),(524,22),(526,31),
            (531,27),(532,16),(537,16),(548,32),(549,41),(554,35),(555,26),(569,26)]))
    if map_id == "ink":
        put("ink_far_tower", 3, pagoda(1063,237,38,67))
        put("ink_pavilion", 9, symmetric(1001,[(190,1),(208,4),(218,23),(218,28),
            (222,9),(239,9),(250,23),(254,41),(259,36),(260,23),(276,23),
            (285,42),(289,51),(294,46),(295,38),(307,38),(323,58),(328,72),
            (336,64),(337,46),(354,46)]))
    if map_id == "moon":
        for n,(x,t,w,h) in enumerate([(27,564,31,45),(255,526,33,68),(710,518,40,77),(910,533,34,63),(1537,450,34,62)]):
            put(f"moon_horizon_{n+1}", 2+n*.24, pagoda(x,t,w,h))
        for n,(x,t,e,f,w) in enumerate([(133,580,613,654,75),(481,579,610,659,84),(205,589,617,660,69),
              (364,595,624,659,64),(700,623,651,692,64),(447,637,665,708,72),(318,641,669,705,57)]):
            put(f"moon_distant_hall_{n+1}",4+n*.18,pavilion(x,t,e,f,w))
        put("moon_tower", 10, symmetric(1240,[(65,1),(119,2),(122,5),(126,3),(132,9),(136,6),
             (139,16),(143,11),(153,27),(164,52),(168,73),(164,82),(174,76),(178,52),
             (183,48),(220,48),(222,65),(234,65),(234,22),(250,44),(261,76),
             (267,104),(259,114),(273,105),(279,70),(282,75),(296,75),(299,90),
             (302,90),(302,80),(316,80),(316,90),(327,90),(327,29),(344,52),(361,89),
             (372,132),(375,152),(365,162),(382,153),(390,139),(395,97),(410,97),
             (408,128),(413,128),(413,115),(423,115),(423,128),(434,128),(434,31),
             (451,54),(479,112),(496,168),(504,209),(491,223),(511,210),(522,190),
             (528,150),(598,150),(598,182),(691,178)]))
        for n,(x,t,e,f,w) in enumerate([(966,620,661,711,106),(28,606,654,715,98),
              (116,628,670,722,111),(213,631,674,733,119),(346,642,675,722,105),
              (572,600,654,718,145),(773,599,639,699,101),(681,680,729,814,133),
              (996,551,603,690,137),(1167,681,723,803,122),(1504,495,549,648,159),
              (1390,664,722,805,160),(925,688,746,826,164),(451,704,757,808,139),
              (207,690,742,807,139),(1580,644,716,808,182),(-25,690,753,810,132)]):
            name = "moon_left_pavilion" if x==681 else "moon_right_pavilion" if x==1504 else f"moon_hall_{n+1}"
            put(name,7+(e-600)*.075+n*.15,pavilion(x,t,e,f,w))
        put("moon_wall",23,[(0,794),(170,784),(320,786),(520,803),(691,819),(855,823),
              (1020,815),(1180,793),(1322,786),(1480,785),(1600,789),(1600,900),(0,900)])
    if map_id == "lantern":
        for n,(x,t,w,h) in enumerate([(165,525,41,80),(532,447,54,118),(847,482,46,91),(1031,497,39,70),(1554,384,58,91)]):
            put(f"lantern_distant_tower_{n+1}",3+n*.5,pagoda(x,t,w,h))
        for n,(x,t,e,f,w) in enumerate([(95,609,655,714,126),(305,631,667,705,98),
              (726,626,661,707,104),(949,615,655,705,115),(1110,605,637,697,57)]):
            put(f"lantern_pavilion_{n+1}",7+n*.5,pavilion(x,t,e,f,w))
        put("lantern_hall",13,pavilion(1319,391,507,717,319))
        put("lantern_right_hall",14,pavilion(1572,451,504,714,101))
        for x,name in [(128,"left"),(1570,"right")]:
            put("lantern_gate_"+name,20,symmetric(x,[(105,20),(130,20),(133,62),(139,62),
                (140,22),(144,52),(150,52),(152,20),(162,20),(162,114),(172,114),
                (181,88),(206,70),(218,43),(234,27),(861,27)]))
        put("lantern_roof",20,[(0,0),(1600,0),(1600,39),(1360,79),(1040,112),(824,128),
              (579,141),(362,142),(162,134),(0,121)])
        # The terrace railing stays in front of the columns.
        put("lantern_balcony",22,[(0,790),(1600,790),(1600,900),(0,900)])
    return shapes


def mask_for(size, outline):
    scale = 3
    mask = Image.new("L", (size[0]*scale, size[1]*scale))
    ImageDraw.Draw(mask).polygon([(round(x*scale),round(y*scale)) for x,y in outline],fill=255)
    return mask.resize(size,Image.Resampling.LANCZOS)


def follow_edges(rgb, rough):
    # Refine only the narrow border. Opaque windows and low-contrast interiors survive.
    a = np.asarray(rough)
    hard = (a>120).astype("uint8")
    kernel = np.ones((9,9),np.uint8)
    outer = cv2.dilate(hard,kernel)
    inner = cv2.erode(hard,kernel)
    x,y,w,h = cv2.boundingRect(outer)
    x0,y0 = max(0,x-8),max(0,y-8)
    box = np.s_[y0:min(rgb.shape[0],y+h+8),x0:min(rgb.shape[1],x+w+8)]
    labels = np.where(hard,cv2.GC_PR_FGD,cv2.GC_PR_BGD).astype("uint8")
    labels[outer==0] = cv2.GC_BGD
    labels[inner!=0] = cv2.GC_FGD
    local = labels[box].copy()
    if np.any(local==cv2.GC_BGD) and np.any(local==cv2.GC_FGD):
        cv2.grabCut(rgb[box].copy(),local,None,np.zeros((1,65)),np.zeros((1,65)),2,cv2.GC_INIT_WITH_MASK)
        hard[box] = local % 2
    return Image.fromarray(hard*255).filter(ImageFilter.GaussianBlur(.55))


def lift_buildings(map_id):
    rgb = np.array(Image.open(SCENERY/(map_id+".webp")).convert("RGB"))
    size = (rgb.shape[1],rgb.shape[0])
    sprites = []
    for name,depth,outline in reversed(scenery_shapes(map_id)):
        mask = follow_edges(rgb,mask_for(size,outline))
        bounds = mask.getbbox()
        if bounds is None:
            raise ValueError(name)
        x0,y0,x1,y1=bounds
        pad=12
        crop=(x0-pad,y0-pad,x1+pad,y1+pad)
        art=Image.fromarray(rgb).convert("RGBA")
        art.putalpha(mask)
        art.crop(crop).save(LAYERS/(name+".webp"),lossless=True,method=3)
        shade=Image.new("RGBA", (x1-x0+2*pad,y1-y0+2*pad),(10,15,28))
        shade.putalpha(mask.crop(crop).filter(ImageFilter.GaussianBlur(3)).point(lambda a: round(a*.38)))
        shade.save(LAYERS/(name+"_shadow.webp"),lossless=True,method=3)
        sprites.append((name,depth,crop[0],crop[1]))
        # Inpaint only the exposed plate. The lifted sprite restores the surface
        # on top and hides the filled area except along a moving silhouette.
        erase=cv2.dilate((np.asarray(mask)>12).astype("uint8"),np.ones((3,3),np.uint8))
        rgb=cv2.inpaint(rgb,erase,5,cv2.INPAINT_TELEA)
    Image.fromarray(rgb).save(LAYERS/(map_id+"_base.webp"),quality=94,method=4)
    return list(reversed(sprites))


def save_scene(map_id, sprites):
    refs=[map_id+"_base"]+[suffix for name,*_ in sprites for suffix in (name,name+"_shadow")]
    lines=['[gd_scene format=3]', '']
    for key in refs:
        lines.append(f'[ext_resource type="Texture2D" path="res://assets/ui/scenery/layers/{key}.webp" id="{key}"]')
    lines+=['', f'[node name="{map_id}" type="Node2D"]','',
            '[node name="Sky" type="Sprite2D" parent="."]','centered = false',
            f'texture = ExtResource("{map_id}_base")']
    for name,depth,x,y in sprites:
        lines+=['',f'[node name="{name}" type="Node2D" parent="."]',f'position = Vector2({x}, {y})',
                f'metadata/parallax = {depth:.2f}','',
                f'[node name="Art" type="Sprite2D" parent="{name}"]','centered = false',f'texture = ExtResource("{name}")','',
                f'[node name="Shadow" type="Sprite2D" parent="{name}/Art"]','centered = false','show_behind_parent = true',
                f'position = Vector2({depth*.18:.2f}, {depth*.24:.2f})',f'texture = ExtResource("{name}_shadow")']
    (LAYERS/(map_id+".tscn")).write_text("\n".join(lines)+"\n",encoding="utf-8")


def split_ember_gate():
    ledge = Image.open(ROOT / "assets/bg/ember/ledge.webp").convert("RGBA")
    # Include both feet of the gate along the sloping rock.
    footprint = Image.new("L", ledge.size)
    ImageDraw.Draw(footprint).polygon(
        [(1027,434),(1117,434),(1117,499),(1101,503),
         (1099,506),(1041,508),(1027,505)], fill=255)
    pixels = np.array(ledge)
    gate = ledge.copy()
    gate.putalpha(Image.fromarray(np.minimum(pixels[:,:,3], np.asarray(footprint))))
    pixels[:,:,3][np.asarray(footprint)>0] = 0
    gate.save(LAYERS/"ember_gate.webp",lossless=True)
    Image.fromarray(pixels).save(LAYERS/"ember_ledge.webp",lossless=True)
    shadow = Image.new("RGBA", ledge.size, (15,8,20))
    shadow.putalpha(gate.getchannel("A").filter(ImageFilter.GaussianBlur(2)).point(lambda a: round(a*.4)))
    shadow.save(LAYERS/"ember_gate_shadow.webp",lossless=True)


if __name__=="__main__":
    LAYERS.mkdir(parents=True,exist_ok=True)
    cv2.setRNGSeed(7)
    split_ember_gate()
    for key in ["moon","lantern","snow","ink"]:
        save_scene(key,lift_buildings(key))

