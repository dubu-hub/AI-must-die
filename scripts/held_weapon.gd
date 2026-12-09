extends Node2D
## Weapon coordinates are relative to the untrimmed body frame, including rope flips.

const Data := preload("res://scripts/weapon_tracks.gd")
const ATTACK_ANGLES := {
    "grok_axe": [26, -54, 35, 95, 26],
    "whale": [18, -24, 17, 22, 19],
    "claude": [-4, -31, 12, -5, 4],
    "gpt": [15, -38, 14, 18, 17],
    "doubao": [65, 91, -43, -62, 22],
    "grok": [6, 58, -39, -52, 9],
}
const PHASES := [0.0, 0.19, 0.43, 0.66, 1.0]
const RELEASE_OFFSET := {"whale": 73, "claude": 34, "gpt": 70, "doubao": 11, "grok": 27, "hornet": 63}
const HORNET_CARRY_CLIPS := [&"run", &"dive_in", &"dive_loop", &"dive_out", &"rope_down", &"rope_up", &"rope_hang"]

var actor: AnimatedSprite2D
var cid := ""
var weapon_id := ""
var item := Sprite2D.new()
var trail := Sprite2D.new()
var fingers := Sprite2D.new()
var finger_region := AtlasTexture.new()
var held: Texture2D
var folded: Texture2D
var cast: Texture2D
var scatter: Texture2D
var impact: Texture2D
var skill_phase := -1.0
var followup := false
var connected_hit := false
var equipped := false
var suppressed := false


func bind(body: AnimatedSprite2D, character: String, active: String) -> void:
    suppressed = false
    if actor == null:
        actor = body
        body.add_child(self)
        for part: Sprite2D in [trail, item, fingers]:
            add_child(part)
        item.centered = false
        fingers.centered = false
        finger_region.filter_clip = true
        fingers.texture = finger_region
        actor.frame_changed.connect(refresh)
        actor.animation_changed.connect(refresh)
    cid = character
    weapon_id = active
    equipped = active != ''
    if equipped and cid == 'milkfrog':
        cast = preload('res://assets/weapons/milkfrog_cast.png')
        scatter = preload('res://assets/weapons/milkfrog_fade.png')
        impact = preload('res://assets/weapons/milkfrog_hit.png')
    elif equipped:
        var axe := active == Game.Arsenal.AXE
        held = load("res://assets/weapons/%s.png" % (active + "_held" if axe or active == "hornet" else active))
        folded = preload("res://assets/weapons/gpt_folded.png") if active == "gpt" else held
        cast = load("res://assets/weapons/%s_cast.png" % active)
        scatter = load("res://assets/weapons/%s_fade.png" % active)
        impact = load("res://assets/weapons/%s_hit.png" % active)
        item.offset = -Vector2(58,158) if axe else -Vector2(Data.GRIPS[cid])
    elif cid == "hornet":
        held = preload("res://assets/anim/hornet/basic_needle.png")
        folded = held
        item.offset = -Vector2(Data.GRIPS[cid])
    refresh()


func start_swing(strong: bool) -> void:
    followup = strong
    connected_hit = false
    refresh()


func set_skill_phase(value: float) -> void:
    if skill_phase != value:
        skill_phase = value
        refresh()


func _angle(phase: float) -> float:
    var values: Array = ATTACK_ANGLES[weapon_id]
    if followup and cid == "doubao" and phase > 0.48:
        if phase < 0.77:
            return lerpf(-52, 42, smoothstep(0.48, 0.77, phase))
        return lerpf(42, 18, smoothstep(0.77, 1.0, phase))
    for i in range(1, PHASES.size()):
        if phase <= PHASES[i]:
            return lerpf(values[i - 1], values[i], smoothstep(PHASES[i - 1], PHASES[i], phase))
    return values.back()


func refresh() -> void:
    if suppressed:
        hide()
        return
    if cid == 'milkfrog' or (not equipped and cid != "hornet"):
        hide()
        return
    var action := actor.animation
    show_behind_parent = cid == "hornet" and action in HORNET_CARRY_CLIPS
    if cid == "hornet":
        # Grip the shaft nearer the blade while carrying it under the cloak.
        item.offset = -Vector2(111, 25) if show_behind_parent else -Vector2(Data.GRIPS[cid])
    if action == &"run" and weapon_id == Game.Arsenal.AXE:
        hide() # The axe and gripping hand are painted into this run cycle.
        return
    var clips: Dictionary = Data.TRACKS.get(cid, {})
    if not clips.has(action) or not actor.sprite_frames.has_animation(action):
        hide()
        return
    var index := actor.frame
    # animation_changed may arrive before the old frame index is reset.
    if index >= actor.sprite_frames.get_frame_count(action):
        hide()
        return
    var poses: PackedInt32Array = clips[action]
    var body := actor.sprite_frames.get_frame_texture(action, index)
    var track_index := index
    if body.has_meta('palm'):
        var last := maxi(actor.sprite_frames.get_frame_count(action) - 1, 1)
        track_index = roundi(float(index) / last * (poses.size() / 4 - 1))
    if track_index * 4 + 3 >= poses.size():
        hide()
        return
    if poses[track_index * 4 + 3] == 0:
        hide() # The thrown needle is already travelling as a separate projectile.
        return
    show()
    position = actor.offset - (body.get_size() * 0.5 if actor.centered else Vector2.ZERO)
    var p := track_index * 4
    var palm := Vector2(poses[p], poses[p + 1])
    palm = body.get_meta('palm', palm)
    var degrees := float(poses[p + 2])
    var size_factor := absf(poses[p + 3] / 100.0)
    size_factor *= float(body.get_meta('weapon_scale', 1.0))
    var orientation := signf(poses[p + 3])
    var phase := -1.0
    if action == &"attack":
        phase = float(index) / maxi(actor.sprite_frames.get_frame_count(action) - 1, 1)
    if skill_phase >= 0.0 and action in [&"attack", &"glide", &"dive_loop"]:
        phase = skill_phase
    if phase >= 0 and cid != "hornet":
        degrees = _angle(phase)
    item.texture = held if action == &"glide" or (phase >= 0.25 and phase < 0.86) else folded
    item.position = palm
    item.rotation_degrees = degrees
    item.scale = Vector2(1.0, orientation) * size_factor * 0.5
    if cid == "claude" and phase >= 0:
        # Tip the open ledger edge-on during the wind-up, then reveal its pages.
        item.scale.x *= 1.0 - 0.44 * sin(PI * clampf(phase / 0.5, 0, 1))
    _place_trail(phase if equipped else -1.0, palm)
    # Redraw a few pixels of the original fingers over the handle. Resolve a sheet
    # region to the underlying texture so the patch also works with Web atlases.
    var extent := Vector2(6, 5) * size_factor
    var region := Rect2((palm - extent * 0.5).round(), extent.round().max(Vector2.ONE))
    fingers.position = region.position
    if body is AtlasTexture:
        region.position += body.region.position
        finger_region.atlas = body.atlas
    else:
        finger_region.atlas = body
    finger_region.region = region


func _place_trail(phase: float, palm: Vector2) -> void:
    trail.visible = phase >= 0.27 and phase <= 0.91
    if not trail.visible:
        return
    var travel := inverse_lerp(0.27, 0.91, phase)
    var second_cut := followup and cid == "doubao" and phase >= 0.58
    var dissolving := travel > 0.66 and not connected_hit and not second_cut
    trail.texture = scatter if dissolving else cast
    if cid == "doubao" and not second_cut:
        trail.texture = scatter # single rising blade trail
    var width := lerpf(28, 87, smoothstep(0, 0.7, travel))
    if second_cut:
        width *= 0.7
    var reach := float(RELEASE_OFFSET[cid])
    trail.position = palm + Vector2(reach + travel * 15.0 + width * 0.42, -8)
    if cid == "grok":
        trail.position.y += 11
    trail.scale = Vector2.ONE * width / trail.texture.get_width()
    trail.modulate.a = sin(PI * travel) * 0.95


func copy_item_to(ghost: Sprite2D) -> void:
    if not visible:
        return
    var copy := Sprite2D.new()
    copy.texture = item.texture
    copy.centered = false
    copy.offset = item.offset
    copy.transform = transform * item.transform
    copy.visible = visible
    copy.show_behind_parent = show_behind_parent
    ghost.add_child(copy)


func idle_bounds() -> Rect2:
    var bounds := Rect2(Vector2.ZERO, actor.sprite_frames.get_frame_texture(&"idle", 0).get_size())
    if cid == 'milkfrog' or (not equipped and cid != "hornet"):
        return bounds
    var poses: PackedInt32Array = Data.TRACKS[cid]["idle"]
    if Game.appearance(cid) == 'soymilk':
        return bounds.grow(32)
    for p in range(0, poses.size(), 4):
        var factor := poses[p + 3] / 200.0
        var pose := Transform2D(deg_to_rad(poses[p + 2]), Vector2.ONE * factor, 0, Vector2(poses[p], poses[p + 1]))
        bounds = bounds.merge(pose * Rect2(item.offset, folded.get_size()))
    return bounds
