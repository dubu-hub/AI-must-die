extends RefCounted
## 把导出的 PNG 帧序列组装成 SpriteFrames，并给出每一帧的位置补偿。

const AnimData := preload('res://scripts/anim_data.gd')
const CANVAS := 256.0
const BASE_Y := 234.0
# 原始 GIF 第 66–87 帧，每帧 40 ms；第 77 帧球心第一次越过绳线。
const ROPE_UP_FRAMES := 22
const ROPE_UP_FPS := 25.0
# 落绳时接到对应支撑脚的跑步相位。
const ROPE_UP_RUN_FRAME := {'whale': 17, 'claude': 7, 'gpt': 17, 'doubao': 0}
# 豆包下翻原片第 8–23 帧，每帧 30 毫秒。片段第 8 帧（从 0 计）中心下穿绳面。
const DOUBAO_DOWN_FRAMES := 16
const DOUBAO_DOWN_FPS := 1.0 / 0.03
const DOUBAO_CLIPS := {
    # 一段跳在物理顶点切换到下落。二段跳的 29 个姿势在 0.7 秒内播完。
    'run': [16, 20], 'jump': [14, 38], 'fall': [10, 27], 'djump': [29, 42],
    'hurt': [10, 20], 'dive_in': [6, 1.0 / 0.03], 'dive_loop': [8, 25], 'dive_out': [8, 25],
    'attack': [8, 21], 'rope_down': [DOUBAO_DOWN_FRAMES, DOUBAO_DOWN_FPS],
    'rope_up': [ROPE_UP_FRAMES, ROPE_UP_FPS], 'rope_hang': [16, 20],
}


static var cached := {}


static func build(cid: String, weapon := '', preview_skin := '') -> SpriteFrames:
    var appearance := Game.appearance(cid) if preview_skin == '' else cid if preview_skin == 'default' else preview_skin
    if appearance in ['milkfrog', 'soymilk']:
        return load('res://assets/anim/%s/%s.tres' % [appearance, appearance])
    var with_axe := cid == 'grok' and weapon == 'grok_axe'
    var key := weapon if with_axe else cid
    if cached.has(key):
        return cached[key]
    if cid == 'hornet':
        cached.clear()
        cached[cid] = load('res://assets/anim/hornet/hornet.tres')
        return cached[cid]
    if cid == 'grok':
        var authored: SpriteFrames = load('res://assets/anim/grok/grok.tres')
        if with_axe:
            authored = authored.duplicate()
            var sheet: Texture2D = load('res://assets/anim/grok/run_axe.webp')
            for i in authored.get_frame_count(&'run'):
                var tile: AtlasTexture = authored.get_frame_texture(&'run', i).duplicate()
                tile.atlas = sheet
                authored.set_frame(&'run', i, tile, authored.get_frame_duration(&'run', i))
        cached.clear()
        cached[key] = authored
        return authored
    var sf := SpriteFrames.new()
    sf.remove_animation('default')
    cached.clear()
    cached[cid] = sf
    if cid == 'doubao':
        for an in DOUBAO_CLIPS:
            var clip: Array = DOUBAO_CLIPS[an]
            var height := 512 if String(an).begins_with('rope_') else 256
            var sheet: Texture2D = load('res://assets/anim/doubao/%s.webp' % an)
            sf.add_animation(an)
            sf.set_animation_loop(an, an in ['run','rope_hang','dive_loop'])
            sf.set_animation_speed(an, clip[1])
            for i in range(clip[0]):
                var tile := AtlasTexture.new()
                tile.atlas = sheet
                tile.region = Rect2(i % 4 * 256, floori(i / 4.0) * height, 256, height)
                tile.filter_clip = true
                sf.add_frame(an, tile)
        return sf
    var anims: Dictionary = AnimData.DATA[cid]
    for an in anims:
        var d: Dictionary = anims[an]
        sf.add_animation(an)
        sf.set_animation_speed(an, float(d['fps']))
        sf.set_animation_loop(an, bool(d['loop']))
        for i in range(int(d['s']), int(d['e']) + 1):
            var path := 'res://assets/anim/%s/%s_%02d.png' % [cid, d['a'], i]
            sf.add_frame(an, load(path) as Texture2D)
    var rope_sheet: Texture2D = load('res://assets/anim/rope/%s.png' % cid)
    var hang_start := 16 + ROPE_UP_FRAMES
    var rope_animations := {'rope_down': [0, 16, 34.0, false], 'rope_up': [16, hang_start, ROPE_UP_FPS, false], 'rope_hang': [hang_start, hang_start + 8, 14.0, true]}
    for an in rope_animations:
        var data: Array = rope_animations[an]
        sf.add_animation(an)
        sf.set_animation_speed(an, data[2])
        sf.set_animation_loop(an, data[3])
        for index in range(data[0], data[1]):
            var frame := AtlasTexture.new()
            frame.atlas = rope_sheet
            frame.region = Rect2((index % 8) * 256, floori(index / 8.0) * 512, 256, 512)
            sf.add_frame(an, frame)
    return sf


## 返回该帧需要的补偿：x 为向右的像素，y 为向下的像素（均为 256 画布像素，使用前乘以缩放）。
static func shift(cid: String, an: StringName, frame: int) -> Vector2:
    if cid in ['doubao', 'grok', 'hornet', 'milkfrog'] or String(an).begins_with('rope_'):
        return Vector2.ZERO
    var d: Dictionary = AnimData.DATA[cid][String(an)]
    var dx: Array = d['dx']
    var lf: Array = d['lift']
    var x: float = float(dx[frame]) if frame < dx.size() else 0.0
    var y: float = float(lf[frame]) if frame < lf.size() else 0.0
    return Vector2(x, y)
