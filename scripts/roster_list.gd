extends Control
## Clip the roster to its viewport. The soft edge appears only where more rows exist.

var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var edges: Array[ColorRect] = []
var finger := -1
var press_y := 0.0
var press_scroll := 0
var dragged := false
var last_touch_y := 0.0


func _ready() -> void:
    add_child(scroll)
    scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    scroll.follow_focus = true
    scroll.scroll_deadzone = 8
    scroll.add_child(rows)
    scroll.gui_input.connect(_touch_start)
    rows.child_entered_tree.connect(func(row: Node): row.gui_input.connect(_touch_start))
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override('separation', 7)
    for at_top in [true, false]:
        var edge := ColorRect.new()
        edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(edge)
        edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if at_top else Control.PRESET_BOTTOM_WIDE)
        edge.offset_top = 0 if at_top else -23
        edge.offset_bottom = 23 if at_top else 0
        var material := ShaderMaterial.new()
        material.shader = preload('res://scripts/roster_edge.gdshader')
        material.set_shader_parameter('at_top', at_top)
        edge.material = material
        edges.append(edge)
    var bar := scroll.get_v_scroll_bar()
    bar.changed.connect(_update_edges)
    bar.value_changed.connect(func(_value): _update_edges())
    _update_edges.call_deferred()


func _update_edges() -> void:
    var bar := scroll.get_v_scroll_bar()
    edges[0].visible = bar.value > 0.5
    edges[1].visible = bar.value + bar.page < bar.max_value - 0.5


func _touch_start(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed and finger < 0:
        finger = event.index
        press_y = last_touch_y
        press_scroll = scroll.scroll_vertical
        dragged = false


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        last_touch_y = make_input_local(event).position.y
    if finger < 0:
        return
    if event is InputEventScreenDrag and event.index == finger:
        var travel: float = press_y - make_input_local(event).position.y
        if dragged or absf(travel) > scroll.scroll_deadzone:
            if not dragged:
                rows.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
            dragged = true
            scroll.scroll_vertical = press_scroll + roundi(travel)
            get_viewport().set_input_as_handled()
    elif event is InputEventScreenTouch and event.index == finger and not event.pressed:
        finger = -1
        if dragged:
            rows.propagate_notification(Control.NOTIFICATION_SCROLL_END)
            get_viewport().set_input_as_handled()


func reveal(row: Control) -> void:
    await get_tree().process_frame
    if is_instance_valid(row):
        scroll.ensure_control_visible(row)

