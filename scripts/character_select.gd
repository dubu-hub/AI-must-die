extends Control

const UI := preload("res://scripts/menu_art.gd")
const RosterList := preload("res://scripts/roster_list.gd")
const STAT_KEYS := ["速度", "跳跃", "技能", "生存"]
const SCENE := preload("res://assets/ui/scenery/snow.webp")

var cur := "whale"
var art: TextureRect
var hornet_idle := preload("res://scripts/idle_portrait.gd").new()
var name_lb: Label
var title_lb: Label
var skill_lb: Label
var cd_lb: Label
var desc_lb: Label
var story_lb: Label
var owned_lb: Label
var coin_lb: Label
var use_btn: Button
var summon_btn: Button
var stat_fills: Dictionary = {}
var stat_vals: Dictionary = {}
var card_btns: Dictionary = {}
var card_states: Dictionary = {}


func _ready() -> void:
    ScreenLayout.fit_page(self)
    cur = Game.inspecting if Game.CHARS.has(Game.inspecting) else Game.selected
    Game.inspecting = ''
    ScreenLayout.bleed(UI.picture(self, SCENE, Rect2(0, 0, 1280, 720), true))
    ScreenLayout.bleed(UI.wash(self, Rect2(0, 0, 650, 720), Color("#061927c4"), Color("#0b213200")), true, true, false, true)
    ScreenLayout.bleed(UI.wash(self, Rect2(0, 540, 1280, 180), Color("#09172100"), Color("#06131ef2"), true), true, false, true, true)
    coin_lb = UI.header(self, "角色图鉴", _back)
    owned_lb = UI.label(self, "", 18, Vector2(835, 32), UI.PAPER)
    ScreenLayout.pin_to_safe(owned_lb, Vector2.RIGHT)
    _build_cards()
    ScreenLayout.pin_to_safe(UI.foot_shadow(self, Rect2(427, 590, 154, 32)), Vector2(0.43, 0.82))
    art = UI.picture(self, null, Rect2(315, 109, 380, 510))
    ScreenLayout.span_safe(art, Vector2(0.22, 0.08), Vector2(0.66, 0.82))
    art.add_child(hornet_idle)
    hornet_idle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_info()
    ScreenLayout.pin_to_safe(UI.button(self, '专属武器', Rect2(30, 645, 196, 51), _open_weapon), Vector2.DOWN)
    ScreenLayout.pin_to_safe(UI.button(self, '角色影画', Rect2(240, 645, 196, 51), _open_paint), Vector2(0.2, 1))
    ScreenLayout.pin_to_safe(UI.button(self, '试衣间', Rect2(450, 645, 196, 51), _open_wardrobe), Vector2(0.4, 1))
    _refresh()


func _unhandled_input(e: InputEvent) -> void:
    if e.is_action_pressed("ui_cancel"):
        _back()


func _build_cards() -> void:
    var list := RosterList.new()
    list.position = Vector2(30, 103)
    list.size = Vector2(260, 515)
    add_child(list)
    ScreenLayout.span_safe(list, Vector2.ZERO, Vector2(0.17, 1))
    for i in Game.ORDER.size():
        var id: String = Game.ORDER[i]
        var b := UI.roster_button(list.rows, id, Rect2(0, 0, 260, 82), _select.bind(id))
        b.custom_minimum_size.y = 82
        b.mouse_filter = Control.MOUSE_FILTER_PASS
        UI.label(b, Game.CHARS[id]['name'], 21, Vector2(15, 15))
        card_states[id] = UI.label(b, "", 15, Vector2(16, 48), UI.GOLD)
        card_btns[id] = b
    list.reveal(card_btns[cur])


func _build_info() -> void:
    var sheet := Game.panel_box(self, Vector2(728, 103), Vector2(515, 519), Color("#566f79"), Color("#0a1b27f0"), 3, 1)
    UI.rule(sheet, Rect2(0, 0, 95, 3), UI.GOLD)
    title_lb = UI.label(sheet, "", 17, Vector2(26, 19), UI.GOLD)
    name_lb = UI.label(sheet, "", 56, Vector2(24, 44), UI.PAPER, true)
    UI.rule(sheet, Rect2(26, 119, 464, 1), Color("#566672"))
    skill_lb = UI.label(sheet, "", 26, Vector2(26, 140))
    cd_lb = UI.label(sheet, "", 17, Vector2(312, 148), UI.GOLD)
    desc_lb = UI.label(sheet, "", 19, Vector2(26, 188), UI.MIST)
    desc_lb.size = Vector2(460, 52)
    desc_lb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
    UI.rule(sheet, Rect2(26, 248, 464, 1), Color("#435663"))
    UI.label(sheet, "能力评估", 19, Vector2(26, 263), UI.GOLD)
    for i in STAT_KEYS.size():
        var key: String = STAT_KEYS[i]
        var x := 26 + (i % 2) * 246
        var y := 302 + floori(i / 2.0) * 37
        UI.label(sheet, key, 16, Vector2(x, y), UI.MIST)
        UI.rule(sheet, Rect2(x + 49, y + 11, 132, 6), Color("#314753"))
        stat_fills[key] = UI.rule(sheet, Rect2(x + 49, y + 11, 132, 6), UI.GOLD)
        stat_vals[key] = UI.label(sheet, "", 17, Vector2(x + 192, y - 2))
    UI.rule(sheet, Rect2(26, 383, 464, 1), Color("#435663"))
    UI.label(sheet, "背景故事", 18, Vector2(26, 398), UI.GOLD)
    story_lb = UI.label(sheet, "", 17, Vector2(26, 435), UI.MIST)
    story_lb.size = Vector2(466, 74)
    story_lb.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
    use_btn = UI.button(self, "选择出战", Rect2(728, 644, 249, 52), _use, true)
    summon_btn = UI.button(self, "前往召唤", Rect2(989, 644, 254, 52), _to_summon)
    ScreenLayout.pin_to_safe(sheet, Vector2(1, 0.46))
    ScreenLayout.pin_to_safe(use_btn, Vector2.ONE)
    ScreenLayout.pin_to_safe(summon_btn, Vector2.ONE)


func _refresh() -> void:
    var c: Dictionary = Game.CHARS[cur]
    var owned := Game.owns(cur)
    hornet_idle.visible = cur == 'hornet'
    if hornet_idle.visible:
        art.texture = null
        art.accessibility_name = ''
        hornet_idle.show_character(cur)
    else:
        art.texture = UI.portrait(cur, Game.skin_of(cur))
        art.accessibility_name = c['name']
    name_lb.text = c['name']
    title_lb.text = "%s   /   %s   ·   %s" % [c['title'], c['role'], c['rarity']]
    skill_lb.text = c['skill']
    cd_lb.text = '影画被动  ·  %d / 6' % Game.rank_of(cur) if cur == 'doubao' else 'K / C   ·   冷却 %d 秒' % int(c['cd'])
    desc_lb.text = c['desc']
    story_lb.text = c['story']
    owned_lb.text = "已获得   %d / %d" % [Game.owned_count(), Game.ORDER.size()]
    coin_lb.text = str(Game.coins)
    for key in STAT_KEYS:
        var score := int(c['stats'][key])
        stat_fills[key].size.x = 132.0 * score / 10
        stat_vals[key].text = str(score)
    for id in card_btns:
        UI.selected(card_btns[id], id == cur)
        card_states[id].text = "出战中" if id == Game.selected else "已获得" if Game.owns(id) else "未解锁"
    use_btn.disabled = not owned or cur == Game.selected
    use_btn.text = "未解锁" if not owned else "出战中" if cur == Game.selected else "选择出战"
    summon_btn.text = "角色召唤" if owned else "前往召唤"


func _select(id: String) -> void:
    cur = id
    _refresh()


func _use() -> void:
    if not Game.owns(cur):
        return
    Game.selected = cur
    Game.save_game()
    _refresh()


func _to_summon() -> void:
    Game.summon_focus = cur if Game.BANNERS.has(cur) else ''
    Game.goto('res://scenes/summon.tscn')


func _open_paint() -> void:
    Game.inspecting = cur
    Game.goto('res://scenes/painting.tscn')


func _open_weapon() -> void:
    Game.inspecting = cur
    Game.goto('res://scenes/weapon_select.tscn')


func _open_wardrobe() -> void:
    Game.inspecting = cur
    Game.goto('res://scenes/wardrobe.tscn')


func _back() -> void:
    Game.goto('res://scenes/main_menu.tscn')
