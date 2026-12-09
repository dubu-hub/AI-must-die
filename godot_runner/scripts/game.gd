extends Node

const SAVE_PATH := 'user://save.cfg'
const ORDER := ['whale', 'claude', 'gpt']
const CHARS := {
    'whale': {
        'name': '鲸鱼娘', 'title': '深海女仆', 'skill': '潮汐冲击', 'cd': 8.0,
        'desc': '向前冲刺并撞碎障碍，冲刺期间无敌',
        'head': 'res://assets/ui/head_whale.png',
        'tex': 'res://assets/characters/whale_game.png',
        'color': Color(0.29, 0.64, 1.0),
    },
    'claude': {
        'name': '克劳德大小姐', 'title': '向日葵书记官', 'skill': '阳光书页', 'cd': 10.0,
        'desc': '吸附全屏金币，并让接下来 6 秒的金币翻倍',
        'head': 'res://assets/ui/head_claude.png',
        'tex': 'res://assets/characters/claude_game.png',
        'color': Color(0.91, 0.47, 0.23),
    },
    'gpt': {
        'name': 'GPT娘', 'title': '银龙术士', 'skill': '龙翼滑翔', 'cd': 9.0,
        'desc': '展开龙翼缓降，并获得额外一次空中跳跃',
        'head': 'res://assets/ui/head_gpt.png',
        'tex': 'res://assets/characters/gpt_game.png',
        'color': Color(0.72, 0.61, 0.94),
    },
}

var selected: String = 'whale'
var best: int = 0
var coins: int = 0
var last: Dictionary = {}


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _setup_input()
    _setup_theme()
    load_save()


func _setup_input() -> void:
    _act('jump', [KEY_SPACE, KEY_W, KEY_UP])
    _act('slide', [KEY_S, KEY_DOWN, KEY_SHIFT])
    _act('attack', [KEY_J, KEY_X])
    _act('skill', [KEY_K, KEY_C])
    _act('pause', [KEY_ESCAPE, KEY_P])


func _act(action: String, keys: Array) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    for k in keys:
        var e := InputEventKey.new()
        e.physical_keycode = k
        InputMap.action_add_event(action, e)


func _setup_theme() -> void:
    var f := SystemFont.new()
    f.font_names = PackedStringArray(['Microsoft YaHei UI', 'Microsoft YaHei', 'PingFang SC', 'Noto Sans CJK SC', 'WenQuanYi Micro Hei', 'SimHei'])
    f.font_weight = 700
    var th := Theme.new()
    th.default_font = f
    th.default_font_size = 22
    get_tree().root.theme = th


func load_save() -> void:
    var cf := ConfigFile.new()
    if cf.load(SAVE_PATH) == OK:
        best = int(cf.get_value('p', 'best', 0))
        coins = int(cf.get_value('p', 'coins', 0))
        selected = str(cf.get_value('p', 'selected', 'whale'))
        if not CHARS.has(selected):
            selected = 'whale'


func save_game() -> void:
    var cf := ConfigFile.new()
    cf.set_value('p', 'best', best)
    cf.set_value('p', 'coins', coins)
    cf.set_value('p', 'selected', selected)
    cf.save(SAVE_PATH)


func goto(path: String) -> void:
    get_tree().paused = false
    get_tree().change_scene_to_file(path)


func finish_run(score: int, dist: int, got: int) -> void:
    var nb := score > best
    if nb:
        best = score
    coins += got
    last = {'score': score, 'dist': dist, 'coins': got, 'new_best': nb}
    save_game()


func style_box(bg: Color, border: Color, radius: int = 12, bw: int = 3) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(bw)
    s.set_corner_radius_all(radius)
    s.content_margin_left = 12.0
    s.content_margin_right = 12.0
    s.content_margin_top = 6.0
    s.content_margin_bottom = 6.0
    return s


func make_button(text: String, min_size: Vector2, accent: Color) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = min_size
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override('font_size', 30)
    b.add_theme_color_override('font_color', Color(1, 0.96, 0.88))
    b.add_theme_stylebox_override('normal', style_box(Color(0.04, 0.09, 0.2, 0.9), accent))
    b.add_theme_stylebox_override('hover', style_box(Color(0.12, 0.2, 0.38, 0.95), accent.lightened(0.35)))
    b.add_theme_stylebox_override('pressed', style_box(accent.darkened(0.45), Color(1, 0.9, 0.5)))
    return b
