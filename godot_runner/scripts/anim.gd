extends RefCounted
## 把导出的 PNG 帧序列组装成 SpriteFrames，并给出每一帧的位置补偿。

const AnimData := preload('res://scripts/anim_data.gd')
const CANVAS := 256.0
const BASE_Y := 234.0


static func build(cid: String) -> SpriteFrames:
    var sf := SpriteFrames.new()
    sf.remove_animation('default')
    var anims: Dictionary = AnimData.DATA[cid]
    for an in anims:
        var d: Dictionary = anims[an]
        sf.add_animation(an)
        sf.set_animation_speed(an, float(d['fps']))
        sf.set_animation_loop(an, bool(d['loop']))
        for i in range(int(d['s']), int(d['e']) + 1):
            var path := 'res://assets/anim/%s/%s_%02d.png' % [cid, d['a'], i]
            sf.add_frame(an, load(path) as Texture2D)
    return sf


## 返回该帧需要的补偿：x 为向右的像素，y 为向下的像素（均为 256 画布像素，使用前乘以缩放）。
static func shift(cid: String, an: StringName, frame: int) -> Vector2:
    var d: Dictionary = AnimData.DATA[cid][String(an)]
    var dx: Array = d['dx']
    var lf: Array = d['lift']
    var x: float = float(dx[frame]) if frame < dx.size() else 0.0
    var y: float = float(lf[frame]) if frame < lf.size() else 0.0
    return Vector2(x, y)
