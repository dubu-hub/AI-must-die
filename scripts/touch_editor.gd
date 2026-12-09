extends CanvasLayer

signal closed
const Layout := preload("res://scripts/touch_layout.gd")
const UI := preload("res://scripts/menu_art.gd")
var show_scenery := false
var area := Control.new()
var background := Control.new()
var bar: Panel
var size_label: Label
var slider: HSlider
var buttons := {}
var draft := {}
var placed := {}
var selected := "jump"
var pointer := -2
var grab_offset := Vector2.ZERO
var closing := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 20
    draft = Game.touch_layout.duplicate()
    add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if show_scenery:
        var art := UI.picture(background, preload("res://assets/ui/scenery/ember.webp"), Rect2(), true)
        art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := UI.rule(background, Rect2(), Color("#06101a99"))
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.add_child(area)
    area.mouse_filter = Control.MOUSE_FILTER_IGNORE
    for action in Layout.ACTIONS:
        buttons[action] = Layout.create_button(area, action)
    _build_toolbar()
    ScreenLayout.changed.connect(_fit)
    _fit()


func _build_toolbar() -> void:
    bar = Game.panel_box(area, Vector2(14, 10), Vector2(1252, 90), UI.MIST.darkened(0.45), Color("#0c202df5"), 4, 1)
    UI.label(bar, "按键设置", 26, Vector2(20, 8), UI.GOLD)
    UI.label(bar, "点选按键，滑动调整位置", 18, Vector2(20, 48), UI.PAPER)
    size_label = UI.label(bar, "", 20, Vector2(327, 12))
    slider = HSlider.new()
    slider.position = Vector2(327, 46)
    slider.size = Vector2(330, 32)
    slider.min_value = Layout.MIN_SCALE * 100
    slider.max_value = Layout.MAX_SCALE * 100
    slider.step = 5
    slider.accessibility_name = "按键大小"
    bar.add_child(slider)
    ScreenLayout.anchor_in(size_label, Vector2(1252, 90), Vector2(0.25, 0), Vector2(0.25, 0))
    ScreenLayout.anchor_in(slider, Vector2(1252, 90), Vector2(0.25, 0), Vector2(0.60, 0))
    slider.value_changed.connect(_zoom)
    for item in [["重置布局", 460, 145, _reset], ["取消", 299, 114, _close], ["保存", 165, 143, _save]]:
        var button := UI.button(bar, item[0], Rect2(1252 - item[1], 18, item[2], 54), item[3], item[0] == "保存")
        button.set_anchor(SIDE_LEFT, 1)
        button.set_anchor(SIDE_RIGHT, 1)


func _fit() -> void:
    pointer = -2
    area.scale = Vector2.ONE * ScreenLayout.factor
    area.position = ScreenLayout.safe.position
    area.size = ScreenLayout.safe.size / ScreenLayout.factor
    bar.size.x = area.size.x - 28
    placed = Layout.resolve(draft, area.size)
    _refresh()


func _refresh() -> void:
    for action in buttons:
        var button: Layout.ActionButton = buttons[action]
        Layout.apply(button, placed[action])
        button.edit_selected = action == selected
        button.queue_redraw()
    var percent := roundi(placed[selected].z * 100)
    size_label.text = "%s　大小  %d%%" % [Layout.CAPTIONS[selected], percent]
    slider.set_value_no_signal(percent)


func _set_pose(center: Vector2, zoom: float) -> void:
    placed[selected] = Vector3(center.x, center.y, zoom)
    draft[selected] = Vector3(center.x / area.size.x, center.y / area.size.y, zoom)
    _refresh()


func _zoom(percent: float) -> void:
    var pose: Vector3 = placed[selected]
    var zoom := percent / 100
    var point := Layout.nearest_center(Vector2(pose.x, pose.y), area.size, selected, zoom, placed)
    _set_pose(point, zoom)


func _input(event: InputEvent) -> void:
    if closing: return
    if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
        get_viewport().set_input_as_handled()
        _close()
    elif event is InputEventScreenTouch:
        _press(event.index, event.position, event.pressed)
    elif event is InputEventScreenDrag:
        _drag(event.index, event.position)
    elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
        _press(-1, event.position, event.pressed)
    elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
        _drag(-1, event.position)


func _press(id: int, at: Vector2, down: bool) -> void:
    if not down:
        if pointer == id:
            pointer = -2
            get_viewport().set_input_as_handled()
        return
    if pointer != -2: return
    var local := area.get_global_transform_with_canvas().affine_inverse() * at
    for action in buttons:
        var pose: Vector3 = placed[action]
        var center := Vector2(pose.x, pose.y)
        if local.distance_to(center) <= Layout.radius(action) * pose.z + 4:
            selected = action
            pointer = id
            grab_offset = center - local
            _refresh()
            get_viewport().set_input_as_handled()
            return


func _drag(id: int, at: Vector2) -> void:
    if pointer != id: return
    var local := area.get_global_transform_with_canvas().affine_inverse() * at
    var zoom: float = placed[selected].z
    var point := Layout.bounded(local + grab_offset, area.size, Layout.radius(selected) * zoom)
    if Layout.clear_of_buttons(point, Layout.radius(selected) * zoom, selected, placed):
        _set_pose(point, zoom)
    get_viewport().set_input_as_handled()


func _reset() -> void:
    draft.clear()
    _fit()


func _save() -> void:
    var previous := Game.touch_layout
    Game.touch_layout = draft.duplicate()
    if Game.save_game() != OK:
        Game.touch_layout = previous
        size_label.text = "保存失败，请重试"
        return
    _close()


func _close() -> void:
    if closing: return
    closing = true
    closed.emit()
    queue_free()
