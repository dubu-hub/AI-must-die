extends RefCounted

const ActionButton := preload("res://scripts/action_button.gd")
const ACTIONS := ["slide", "skill", "attack", "jump", "weapon"]
const CAPTIONS := {"slide": "冲刺", "skill": "技能", "attack": "攻击", "jump": "跳跃", "weapon": "武器"}
const MIN_SCALE := 0.70
const MAX_SCALE := 1.50
const TOP_MARGIN := 114.0
const EDGE := 10.0


static func radius(action: String) -> float:
    return 65.0 if action in ["slide", "jump"] else 53.0


static func create_button(parent: Control, action: String) -> ActionButton:
    var button := ActionButton.new()
    button.name = "Action_" + action
    button.action = action
    button.caption = CAPTIONS[action]
    button.size = Vector2.ONE * radius(action) * 2
    button.pivot_offset = button.size * 0.5
    match action:
        "slide": button.accent = Color(0.4, 0.65, 1.0)
        "attack": button.accent = Color(0.9, 0.3, 0.3)
        "jump": button.accent = Color(0.95, 0.55, 0.2)
        "weapon":
            button.accent = Color('#f8cd83')
            var active := Game.equipped_weapon(Game.selected)
            button.icon = Game.Arsenal.texture(active if active != '' else Game.selected)
        "skill":
            button.accent = Game.CHARS[Game.selected]["color"]
            button.icon = load(Game.CHARS['grok'].head) if Game.selected == 'grok' else load("res://assets/ui/skill_%s.png" % Game.selected)
    parent.add_child(button)
    return button


static func default_center(action: String, area: Vector2) -> Vector2:
    match action:
        "slide": return Vector2(96, area.y - 85)
        "skill": return Vector2(244, area.y - 76)
        "attack": return area - Vector2(244, 76)
        "weapon": return area - Vector2(193, 196)
        _: return area - Vector2(96, 85)


static func bounded(point: Vector2, area: Vector2, r: float) -> Vector2:
    return point.clamp(Vector2(EDGE + r, TOP_MARGIN + r), area - Vector2.ONE * (EDGE + r))


static func clear_of_buttons(point: Vector2, r: float, action: String, placed: Dictionary) -> bool:
    for other in placed:
        if other == action: continue
        var pose: Vector3 = placed[other]
        if point.distance_to(Vector2(pose.x, pose.y)) < r + radius(other) * pose.z + 8:
            return false
    return true


static func nearest_center(point: Vector2, area: Vector2, action: String, zoom: float, placed: Dictionary) -> Vector2:
    var r := radius(action) * zoom
    var wanted := bounded(point, area, r)
    if clear_of_buttons(wanted, r, action, placed):
        return wanted
    # Reconcile saved positions on a new aspect ratio or when a circle grows near another.
    for ring in range(1, ceili(area.length() / 16) + 1):
        for i in 24:
            var candidate := bounded(wanted + Vector2.from_angle(TAU * i / 24) * ring * 16.0, area, r)
            if clear_of_buttons(candidate, r, action, placed):
                return candidate
    return wanted


static func resolve(saved: Dictionary, area: Vector2) -> Dictionary:
    var placed := {}
    for action in ACTIONS:
        var point := default_center(action, area)
        var zoom := 1.0
        if saved.has(action):
            var value: Vector3 = saved[action]
            point = Vector2(value.x, value.y) * area
            zoom = clampf(value.z, MIN_SCALE, MAX_SCALE)
        point = nearest_center(point, area, action, zoom, placed)
        placed[action] = Vector3(point.x, point.y, zoom)
    return placed


static func apply(button: ActionButton, pose: Vector3) -> void:
    button.scale = Vector2.ONE * pose.z
    button.position = Vector2(pose.x, pose.y) - button.size * 0.5

