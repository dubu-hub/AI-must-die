extends Node
## Godot uses logical canvas units. The web shell reports insets as viewport fractions.

signal changed

const DESIGN := Vector2(1280, 720)
var viewport_size := DESIGN
var safe := Rect2(Vector2.ZERO, DESIGN)
var factor := 1.0
var origin := Vector2.ZERO
var _fractions := Vector4.ZERO
var _web_callback: JavaScriptObject


func _ready() -> void:
    if OS.has_feature("web"):
        var win := JavaScriptBridge.get_interface("window")
        _web_callback = JavaScriptBridge.create_callback(_on_web_insets)
        win.onToyGameInsets = _web_callback
        var insets = win.toyGameInsets
        if insets != null:
            _on_web_insets([insets[0], insets[1], insets[2], insets[3]])
    get_viewport().size_changed.connect(_measure)
    _measure()


func _on_web_insets(values: Array) -> void:
    _fractions = Vector4(values[0], values[1], values[2], values[3])
    _measure()


func _measure() -> void:
    var view := get_viewport().get_visible_rect().size
    var start := view * Vector2(_fractions.x, _fractions.y)
    var end := view * (Vector2.ONE - Vector2(_fractions.z, _fractions.w))
    var area := Rect2(start, end - start)
    if area.size.x <= 0 or area.size.y <= 0 or (safe == area and viewport_size == view):
        return
    viewport_size = view
    safe = area
    factor = minf(safe.size.x / DESIGN.x, safe.size.y / DESIGN.y)
    origin = safe.get_center() - DESIGN * factor * 0.5
    changed.emit()


func fit_page(page: Control) -> void:
    page.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    page.size = DESIGN
    var update := func():
        page.scale = Vector2.ONE * factor
        page.position = origin
    _watch(page, update)


## Position a group within the expanded safe area while keeping its original proportions.
func pin_to_safe(control: Control, alignment: Vector2) -> void:
    var design_position := control.position
    var update := func():
        var extra := safe.size / factor - DESIGN
        control.position = design_position + extra * (alignment - Vector2(0.5, 0.5))
    _watch(control, update)


## Each corner takes its own share of the additional safe width and height.
func span_safe(control: Control, start: Vector2, end: Vector2) -> void:
    var design_rect := Rect2(control.position, control.size)
    var update := func():
        var extra := safe.size / factor - DESIGN
        control.position = design_rect.position + extra * (start - Vector2(0.5, 0.5))
        control.size = design_rect.size + extra * (end - start)
    _watch(control, update)


## Anchor children using the parent's authored dimensions, even after a runtime resize.
func anchor_in(control: Control, design_parent: Vector2, start: Vector2, end: Vector2) -> void:
    var rect := Rect2(control.position, control.size)
    control.set_anchor(SIDE_LEFT, start.x)
    control.set_anchor(SIDE_TOP, start.y)
    control.set_anchor(SIDE_RIGHT, end.x)
    control.set_anchor(SIDE_BOTTOM, end.y)
    control.offset_left = rect.position.x - design_parent.x * start.x
    control.offset_top = rect.position.y - design_parent.y * start.y
    control.offset_right = rect.end.x - design_parent.x * end.x
    control.offset_bottom = rect.end.y - design_parent.y * end.y


## Extend decorative artwork in page coordinates. Controls keep their design dimensions.
func bleed(art: Control, left := true, top := true, right := true, bottom := true) -> void:
    var rect := Rect2(art.position, art.size)
    art.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    var update := func():
        var start := rect.position
        var end := rect.end
        var view_start := -origin / factor
        var extra := (viewport_size - origin) / factor - DESIGN
        if left: start.x += view_start.x
        if top: start.y += view_start.y
        if right: end.x += extra.x
        if bottom: end.y += extra.y
        art.position = start
        art.size = end - start
    _watch(art, update)


func _watch(control: Control, update: Callable) -> void:
    update.call()
    changed.connect(update)
    control.tree_exiting.connect(func(): changed.disconnect(update), CONNECT_ONE_SHOT)
