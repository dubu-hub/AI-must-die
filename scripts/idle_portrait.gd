extends Control

var animation := AnimatedSprite2D.new()
const HeldWeapon := preload("res://scripts/held_weapon.gd")
var weapon: HeldWeapon
var portrait_bounds := Rect2()
var character_id := ""


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    animation.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    add_child(animation)
    resized.connect(_fit)


func show_character(id: String, preview_weapon := '', preview_skin := '') -> void:
    var active := preview_weapon
    if active == '' and preview_skin == '':
        active = Game.equipped_weapon(id)
    var appearance := Game.appearance(id) if preview_skin == '' else id if preview_skin == 'default' else preview_skin
    if character_id == appearance and (id == 'hornet' or weapon.weapon_id == active):
        return
    character_id = appearance
    var idle_id := 'milkfrog_front' if appearance == 'milkfrog' else appearance
    animation.sprite_frames = load('res://assets/ui/idle/%s.tres' % idle_id)
    animation.play(&'idle')
    if id == 'hornet':
        if weapon:
            weapon.suppressed = true
            weapon.hide()
        portrait_bounds = Rect2(Vector2.ZERO, animation.sprite_frames.get_frame_texture(&"idle", 0).get_size())
    else:
        if not weapon:
            weapon = HeldWeapon.new()
        weapon.bind(animation, id, active)
        portrait_bounds = weapon.idle_bounds()
    accessibility_name = Game.CHARS[id]['name']
    _fit()


func _fit() -> void:
    if animation.sprite_frames == null or not animation.sprite_frames.has_animation(&"idle"):
        return
    var frame_size := animation.sprite_frames.get_frame_texture(&"idle", 0).get_size()
    var factor := minf(size.x / portrait_bounds.size.x, size.y / portrait_bounds.size.y)
    animation.scale = Vector2.ONE * factor
    var origin := Vector2((size.x - portrait_bounds.size.x * factor) * 0.5, size.y - portrait_bounds.size.y * factor)
    animation.position = origin + (frame_size * 0.5 - portrait_bounds.position) * factor
