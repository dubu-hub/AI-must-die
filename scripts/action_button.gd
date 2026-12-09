extends Control
## 触控按钮只负责绘制，按键和多点触控由 World 统一处理。

var action := 'skill'
var caption := '技能'
var accent := Color.WHITE
var cooldown := 0.0
var cooldown_max := 1.0
var highlighted := false
var edit_selected := false
var icon: Texture2D
var label: Label
var countdown: Label
var cooldown_cover: Control


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    if icon != null:
        var art := TextureRect.new()
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.texture = icon
        art.position = Vector2(size.x * 0.23, size.y * 0.13)
        art.size = size * 0.54
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(art)
    label = Game.text_label(caption, 21, Color('#fff3df'), Vector2.ZERO, self, 3)
    label.size = size
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    if icon != null:
        label.position.y = size.y * 0.31
    cooldown_cover = Control.new()
    cooldown_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cooldown_cover.draw.connect(_draw_cooldown)
    add_child(cooldown_cover)
    countdown = Game.text_label('', 29, Color.WHITE, Vector2.ZERO, self, 4)
    countdown.size = size
    countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func refresh(text: String, remaining := 0.0, duration := 1.0) -> void:
    if caption == text and is_equal_approx(remaining,cooldown) and label.text == text:
        return
    caption = text
    cooldown = remaining
    cooldown_max = maxf(duration, 0.01)
    label.text = text
    countdown.text = str(ceili(remaining)) if remaining > 0.0 else ''
    cooldown_cover.queue_redraw()


func _draw() -> void:
    var center := size * 0.5
    var radius := size.x * 0.5 - 3.0
    draw_circle(center, radius, Color('#102333b8'))
    draw_arc(center, radius, 0, TAU, 64, accent.lightened(0.3) if highlighted else accent, 3.0, true)
    draw_arc(center, radius - 6, 0, TAU, 64, Color(accent, 0.18), 1.0, true)
    if edit_selected:
        draw_arc(center, radius + 3, 0, TAU, 64, Color("#ffe2a3"), 4, true)


func _draw_cooldown() -> void:
    if cooldown <= 0.0:
        return
    var points := PackedVector2Array([size * 0.5])
    var sweep := TAU * clampf(cooldown / cooldown_max, 0, 1)
    for i in 65:
        var angle := -PI * 0.5 + sweep * i / 64.0
        points.append(size * 0.5 + Vector2.from_angle(angle) * (size.x * 0.5 - 6.0))
    cooldown_cover.draw_colored_polygon(points, Color('#50545bcb'))
