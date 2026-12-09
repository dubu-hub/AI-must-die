extends Control

const UI := preload("res://scripts/menu_art.gd")
const IdlePortrait := preload("res://scripts/idle_portrait.gd")
const CoinIcon := preload("res://scripts/coin_icon.gd")
const LANTERN := preload("res://assets/ui/scenery/lantern.webp")
const MOON := preload("res://assets/ui/scenery/moon.webp")
const RESULT_PANEL_SIZE := Vector2(1172, 588)
const GRID_SIZE := Vector2(1092, 258)

var cur := "claude"
var pending_wish := ''
var char_tab: Button
var weapon_tab: Button
var wish_button: Button
var book_button: Button
var pool_card: Button
var featured_cards := {}
var pool_icon: TextureRect
var pool_name: Label
var wish_box: Control
var wish_choices := {}
var wish_confirm: Button
var wish_note: Label
var odds_item: Label
var odds_terms: Label
var odds_dupes: Label
var odds_wish: Label
var page: Control
var background: TextureRect
var banner_cards: Dictionary = {}
var roster := preload('res://scripts/roster_list.gd').new()
var banner_pities: Dictionary = {}
var art: IdlePortrait
var char_name: Label
var char_title: Label
var char_state: Label
var coin_lb: Label
var pity_lb: Label
var pity_fill: ColorRect
var pity_hint: Label
var pull1: Button
var pull10: Button
var hint_lb: Label
var odds_box: Control
var odds_btn: Button
var odds_close: Button
var result_ok: Button
var result_box: Control
var result_panel: Panel
var result_title: Label
var result_sub: Label
var result_grid: Control
var result_note: Label


func _ready() -> void:
    ScreenLayout.fit_page(self)
    var calligraphy := Theme.new()
    calligraphy.default_font = UI.BRUSH
    theme = calligraphy
    var requested_wish := ''
    if Game.summon_focus in Game.WEAPON_BANNERS:
        cur = Game.summon_focus
        if cur == Game.WEAPON_POOL and Game.STANDARD_WEAPONS.has(Game.inspecting):
            requested_wish = Game.inspecting
        Game.inspecting = ''
    elif Game.BANNERS.has(Game.summon_focus):
        cur = Game.summon_focus
    else:
        cur = Game.BANNERS[0]
        for id in Game.BANNERS:
            if not Game.owns(id):
                cur = id
                break
    Game.summon_focus = ''
    page = Control.new()
    add_child(page)
    page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background = UI.picture(page, LANTERN, Rect2(0, 0, 1280, 720), true)
    ScreenLayout.bleed(background)
    ScreenLayout.bleed(UI.wash(page, Rect2(0, 0, 445, 720), Color("#091823d0"), Color("#10223300")), true, true, false, true)
    ScreenLayout.bleed(UI.wash(page, Rect2(806, 0, 474, 720), Color("#0a182100"), Color("#071621da")), false, true, true, true)
    ScreenLayout.bleed(UI.wash(page, Rect2(0, 450, 1280, 270), Color("#08162100"), Color("#071520fc"), true), true, false, true, true)
    coin_lb = UI.header(page, "召唤", _back)
    char_tab = UI.button(page, '角色召唤', Rect2(304, 26, 145, 44), _select_banner.bind(Game.BANNERS[0]))
    weapon_tab = UI.button(page, '武器召唤', Rect2(459, 26, 145, 44), _open_pool)
    for tab in [char_tab, weapon_tab]:
        ScreenLayout.pin_to_safe(tab, Vector2(0.36, 0))
    _build_banners()
    ScreenLayout.pin_to_safe(UI.foot_shadow(page, Rect2(454, 589, 169, 32)), Vector2(0.45, 0.80))
    art = IdlePortrait.new()
    art.name = "PoolIdle"
    art.position = Vector2(306, 92)
    art.size = Vector2(465, 513)
    page.add_child(art)
    ScreenLayout.span_safe(art, Vector2(0.2, 0.06), Vector2(0.70, 0.80))
    _build_action()
    _build_odds()
    _build_result()
    _build_wish_picker()
    _refresh()
    if requested_wish != '' and requested_wish != Game.wish:
        _open_wishes(requested_wish)


func _unhandled_input(e: InputEvent) -> void:
    if e.is_action_pressed('ui_cancel'):
        if wish_box.visible:
            _close_wishes()
        elif result_box.visible:
            _close_result()
        elif odds_box.visible:
            _toggle_odds(false)
        else:
            _back()


func _build_banners() -> void:
    roster.position = Vector2(31,103)
    roster.size = Vector2(257,505)
    page.add_child(roster)
    ScreenLayout.span_safe(roster,Vector2.ZERO,Vector2(0.17,1))
    for i in Game.BANNERS.size():
        var id: String = Game.BANNERS[i]
        var rect := Rect2(0,0,257,82)
        var b := UI.roster_button(roster.rows, id, rect, _select_banner.bind(id))
        b.custom_minimum_size.y = rect.size.y
        b.mouse_filter = Control.MOUSE_FILTER_PASS
        UI.label(b, Game.CHARS[id]['name'], 21, Vector2(15, 13))
        banner_pities[id] = UI.label(b, "", 15, Vector2(16, 45), UI.GOLD)
        banner_cards[id] = b
    if banner_cards.has(cur):
        roster.reveal(banner_cards[cur])
    pool_card = UI.button(page, '', Rect2(31,122,257,83), _select_original_pool)
    pool_card.tooltip_text = '选择心仪武器'
    UI.selected(pool_card,true)
    UI.label(pool_card,'专属武器池',21,Vector2(15,10))
    pool_name = UI.label(pool_card,'',16,Vector2(16,47),UI.GOLD)
    pool_icon = UI.picture(pool_card,null,Rect2(166,7,79,69))
    ScreenLayout.anchor_in(pool_icon,pool_card.size,Vector2.RIGHT,Vector2.RIGHT)
    ScreenLayout.span_safe(pool_card,Vector2(0,0.17),Vector2(0.17,0.17))
    for banner: String in Game.FEATURED_WEAPONS:
        var id: String = Game.FEATURED_WEAPONS[banner]
        var index := featured_cards.size() + 1
        var row := (index + 1) / 6.0
        var card := UI.button(page, '', Rect2(31,122 + 99 * index,257,83), _select_banner.bind(banner))
        featured_cards[banner] = card
        card.accessibility_name = {Game.AXE_POOL:'双刃斧专池', Game.NEEDLE_POOL:'织针专池', Game.VOICE_POOL:'金嗓子专池'}[banner]
        UI.label(card,card.accessibility_name,21,Vector2(15,10))
        UI.label(card,Game.Arsenal.ITEMS[id][0],16,Vector2(16,47),UI.GOLD)
        var icon := UI.picture(card,Game.Arsenal.texture(id),Rect2(166,7,79,69))
        ScreenLayout.anchor_in(icon,card.size,Vector2.RIGHT,Vector2.RIGHT)
        ScreenLayout.span_safe(card,Vector2(0,row),Vector2(0.17,row))


func _build_action() -> void:
    var details := Game.panel_box(page, Vector2(821, 161), Vector2(423, 325), Color("#727779"), Color("#10202bea"), 3, 1)
    UI.rule(details, Rect2(0, 0, 106, 3), UI.GOLD)
    char_title = UI.label(details, "", 17, Vector2(25, 26), UI.GOLD)
    char_name = UI.label(details, "", 57, Vector2(23, 54), UI.PAPER, true)
    char_state = UI.label(details, "", 18, Vector2(25, 133), UI.MIST)
    wish_button = UI.button(details, '选择心仪', Rect2(263, 126, 134, 42), _open_wishes)
    UI.rule(details, Rect2(25, 180, 374, 1), Color("#687781"))
    pity_lb = UI.label(details, "", 21, Vector2(25, 201))
    UI.rule(details, Rect2(26, 245, 372, 6), Color("#526169"))
    pity_fill = UI.rule(details, Rect2(26, 245, 0, 6), UI.GOLD)
    pity_hint = UI.label(details, "", 16, Vector2(25, 269), UI.MIST)
    ScreenLayout.pin_to_safe(details, Vector2(1, 0.44))
    book_button = UI.button(page, "角色图鉴", Rect2(33, 636, 139, 48), _to_chars)
    ScreenLayout.pin_to_safe(book_button, Vector2.DOWN)
    odds_btn = UI.button(page, "掉落概率", Rect2(185, 636, 139, 48), _toggle_odds.bind(true))
    hint_lb = UI.label(page, "", 17, Vector2(774, 586), UI.PAPER)
    hint_lb.size = Vector2(466, 36)
    hint_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    pull1 = UI.button(page, "单次召唤   %d" % Game.PULL_COST, Rect2(758, 629, 222, 57), _pull_once)
    pull10 = UI.button(page, "十连召唤   %d" % (Game.PULL_COST * 10), Rect2(994, 629, 249, 57), _pull_ten, true)
    ScreenLayout.pin_to_safe(odds_btn, Vector2.DOWN)
    for item in [hint_lb, pull1, pull10]:
        UI.set_coin_font(item)
        ScreenLayout.pin_to_safe(item, Vector2.ONE)


func _build_odds() -> void:
    odds_box = Control.new()
    add_child(odds_box)
    odds_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := UI.rule(odds_box, Rect2(0, 0, 1280, 720), Color("#05101bdc"))
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    ScreenLayout.bleed(dim)
    UI.dialog_panel(odds_box)
    var table := UI.section(odds_box, Vector2(0, 0.45))
    var terms := UI.section(odds_box, Vector2(1, 0.45))
    ScreenLayout.pin_to_safe(UI.label(odds_box, "掉落概率", 42, Vector2(94, 104), UI.GOLD, true), Vector2.ZERO)
    var rows := [["卡池角色", "2%"], ["888 金币", "4%"], ["666 金币", "6%"], ["66 金币", "8%"], ["6 金币", "80%"]]
    for i in rows.size():
        var y := 215 + i * 62
        var row := UI.label(table, rows[i][0], 24, Vector2(98, y))
        if i == 0:
            odds_item = row
        else:
            UI.set_coin_font(row)
        UI.label(table, rows[i][1], 24, Vector2(490, y), UI.GOLD)
        UI.rule(table, Rect2(98, y + 42, 454, 1), Color("#546773"))
    UI.label(terms, "保底进度", 29, Vector2(706, 220), UI.GOLD)
    odds_terms = UI.label(terms, '', 20, Vector2(684, 287))
    odds_dupes = UI.label(terms, '', 19, Vector2(684, 349), UI.MIST)
    odds_wish = UI.label(terms, '', 19, Vector2(684, 406), UI.GOLD)
    odds_close = UI.button(odds_box, "关闭", Rect2(982, 550, 200, 58), _toggle_odds.bind(false))
    ScreenLayout.pin_to_safe(odds_close, Vector2.ONE)
    odds_box.hide()


func _toggle_odds(on: bool) -> void:
    odds_box.visible = on
    page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED
    if on:
        odds_close.grab_focus()
    else:
        odds_btn.grab_focus()


func _label(text: String, fsize: int, col: Color, pos: Vector2, parent: Node) -> Label:
    return UI.label(parent, text, fsize, pos, col)


func _build_result() -> void:
    result_box = Control.new()
    var result_theme := Theme.new()
    result_theme.default_font = preload("res://assets/fonts/NotoSansSC-Regular-subset.otf")
    result_box.theme = result_theme
    result_box.visible = false
    result_box.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(result_box)
    result_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.02, 0.06, 0.86)
    result_box.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ScreenLayout.bleed(dim)
    result_panel = UI.dialog_panel(result_box)
    result_title = _label('', 44, Color(1, 0.9, 0.6), Vector2(40, 22), result_panel)
    result_title.add_theme_font_override("font", UI.SANS_BOLD)
    result_sub = _label('', 20, Color(0.82, 0.88, 1), Vector2(42, 83), result_panel)
    result_grid = Control.new()
    result_grid.position = Vector2(40, 138)
    result_grid.size = GRID_SIZE
    result_panel.add_child(result_grid)
    ScreenLayout.anchor_in(result_grid, RESULT_PANEL_SIZE, Vector2(0, 0.12), Vector2(1, 0.85))
    result_note = _label('', 19, Color(0.8, 0.86, 0.96), Vector2(40, 448), result_panel)
    result_note.size = Vector2(770, 96)
    result_note.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
    result_note.add_theme_constant_override('line_spacing', 4)
    ScreenLayout.anchor_in(result_note, RESULT_PANEL_SIZE, Vector2.DOWN, Vector2.ONE)
    result_ok = UI.button(result_panel, "确定", Rect2(920, 492, 210, 58), _close_result, true)
    ScreenLayout.anchor_in(result_ok, RESULT_PANEL_SIZE, Vector2.ONE, Vector2.ONE)


func _select_banner(id: String) -> void:
    cur = id
    _refresh()


func _open_pool() -> void:
    _select_banner(Game.WEAPON_POOL)


func _select_original_pool() -> void:
    if cur == Game.WEAPON_POOL:
        _open_wishes()
    else:
        _select_banner(Game.WEAPON_POOL)


func _build_wish_picker() -> void:
    wish_box = Control.new()
    add_child(wish_box)
    wish_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := UI.rule(wish_box, Rect2(0,0,1280,720),Color('#05101be8'))
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    ScreenLayout.bleed(dim)
    var panel := Game.panel_box(wish_box,Vector2(80,128),Vector2(1120,464),UI.GOLD,UI.INK,3,1)
    UI.label(panel,'心仪武器',38,Vector2(34,20))
    for i in Game.STANDARD_WEAPONS.size():
        var id: String = Game.STANDARD_WEAPONS[i]
        var b := UI.button(panel,'',Rect2(36+i*211,106,195,191),_pick_wish.bind(id))
        b.accessibility_name = Game.Arsenal.ITEMS[id][0]
        UI.picture(b,Game.Arsenal.texture(id),Rect2(27,8,141,100))
        for entry in [[Game.Arsenal.ITEMS[id][0],20,113,UI.PAPER],[Game.CHARS[id].name,16,152,UI.MIST]]:
            var line := UI.label(b,entry[0],entry[1],Vector2(0,entry[2]),entry[3])
            line.size.x = 195
            line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        wish_choices[id] = b
    wish_note = UI.label(panel,'',18,Vector2(36,350),UI.GOLD)
    UI.button(panel,'取消',Rect2(710,352,155,57),_close_wishes)
    wish_confirm = UI.button(panel,'确定',Rect2(878,352,200,57),_set_wish,true)
    wish_box.hide()


func _open_wishes(id := '') -> void:
    wish_box.show()
    page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
    _pick_wish(id if Game.STANDARD_WEAPONS.has(id) else Game.wish)
    wish_choices[pending_wish].grab_focus()


func _pick_wish(id: String) -> void:
    pending_wish = id
    for key in wish_choices:
        UI.selected(wish_choices[key],key == id)
    wish_note.text = '当前心仪  ·  ' + Game.Arsenal.ITEMS[id][0] if id == Game.wish else '切换心仪后，当前武器保底 %d / %d 将归零。' % [Game.pity.get(Game.WEAPON_POOL,0),Game.PITY_MAX]


func _close_wishes() -> void:
    wish_box.hide()
    page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
    pool_card.grab_focus()


func _set_wish() -> void:
    if Game.choose_wish(pending_wish):
        _close_wishes()
        _refresh()
    else:
        wish_note.text = '心仪武器未保存，请重试。'


func _pull_once() -> void:
    if result_box.visible or odds_box.visible or wish_box.visible or not Game.can_pull(1):
        return
    _present_pulls(Game.summon_batch(cur, 1))


func _pull_ten() -> void:
    if result_box.visible or odds_box.visible or wish_box.visible or not Game.can_pull(10):
        return
    _present_pulls(Game.pull_ten(cur))


func _present_pulls(results: Array) -> void:
    if results.is_empty():
        hint_lb.text = '召唤未保存，请重试。'
        return
    Sound.effect('summon')
    _refresh()
    _show_results(results)


func _show_results(results: Array) -> void:
    _clear_children(result_grid)
    var got_char := ''
    var upgraded := 0
    var duplicate_coins := 0
    var coin_total := 0
    var forced := false
    for r in results:
        var kind := str(r.get('kind', ''))
        if kind == 'char':
            got_char = str(r.get('char', cur))
        elif kind == 'paint':
            upgraded = int(r.rank)
        elif kind == 'dupe':
            duplicate_coins += int(r.get("amount", Game.DUPE_COINS))
            coin_total += int(r.get('amount', 0))
        else:
            coin_total += int(r.get('amount', 0))
        if bool(r.get('forced', false)):
            forced = true
    if results.size() == 1:
        _build_single_result(results[0])
    else:
        _build_multi_result(results)
    if got_char != '':
        result_title.text = '获得角色！'
        result_title.add_theme_color_override('font_color', Color(1, 0.88, 0.4))
    elif upgraded > 0:
        result_title.text = '影画显影'
        result_title.add_theme_color_override('font_color', UI.GOLD)
    elif duplicate_coins > 0:
        result_title.text = '满影转化' if results.size() == 1 else '召唤结果'
        result_title.add_theme_color_override('font_color', Color(1, 0.72, 0.4))
    else:
        result_title.text = '召唤结果'
        result_title.add_theme_color_override('font_color', Color(1, 0.9, 0.6))
    var parts: Array = []
    if got_char != '':
        parts.append('新角色 · ' + str(Game.CHARS[got_char]['name']))
    if upgraded > 0:
        parts.append('影画 %d / 6' % upgraded)
    if coin_total > 0:
        parts.append('金币 +%d' % coin_total)
    if forced:
        parts.append('50 抽保底')
    if parts.is_empty():
        parts.append('第 %d 抽' % int(results[0].get('count', 1)))
    result_sub.text = ' · '.join(PackedStringArray(parts))
    var note := ''
    if got_char != '':
        note = '%s 已加入角色图鉴，可前往角色界面选择出战。' % str(Game.CHARS[got_char]['name'])
    elif duplicate_coins > 0:
        note = '重复角色已转化为 %d 金币，并存入仓库。' % duplicate_coins
    else:
        note = '获得 %d 金币，已存入仓库。' % coin_total
    if results.size() > 1:
        note = '本次召唤 %d 次，消耗 %d 金币。\n' % [results.size(), results.size() * Game.PULL_COST] + note
    note += '\n本池保底进度 %d / %d' % [int(Game.pity.get(cur, 0)), Game.PITY_MAX]
    if upgraded > 0 and duplicate_coins == 0 and got_char == '':
        note = '已解锁「%s」，被动已生效。\n本池保底进度 %d / %d' % [Game.Paint.BOOKS[cur][1][upgraded-1][0], Game.pity[cur], Game.PITY_MAX]
    result_note.text = note
    if cur in Game.WEAPON_BANNERS:
        var hits := results.filter(func(r): return r.kind == 'weapon').size()
        result_title.text = '获得武器！' if hits > 0 else '召唤结果'
        result_sub.text = '武器 ×%d    ·    金币 +%d' % [hits, coin_total]
        result_note.text = '本次消耗 %d 金币    ·    武器池保底 %d / %d' % [results.size() * Game.PULL_COST, Game.pity[cur], Game.PITY_MAX]
        if forced:
            result_note.text += '    ·    50 抽保底'
    result_box.visible = true
    page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
    result_ok.grab_focus()
    result_panel.pivot_offset = result_panel.size * 0.5
    result_panel.scale = Vector2(0.92, 0.92)
    result_panel.modulate = Color(1, 1, 1, 0)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(result_panel, 'scale', Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tw.tween_property(result_panel, 'modulate:a', 1.0, 0.16)


func _build_single_result(r: Dictionary) -> void:
    var box := Control.new()
    box.size = Vector2(720, 258)
    box.position = Vector2((GRID_SIZE.x - box.size.x) / 2, 0)
    result_grid.add_child(box)
    ScreenLayout.anchor_in(box, GRID_SIZE, Vector2(0.5, 0.5), Vector2(0.5, 0.5))
    var kind := str(r.get('kind', ''))
    if kind == 'weapon':
        UI.picture(box, Game.Arsenal.texture(r.weapon), Rect2(244, 0, 232, 165))
        var nm := _label(Game.Arsenal.ITEMS[r.weapon][0], 36, UI.GOLD, Vector2(0, 170), box)
        nm.size.x = 720
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var tag := _label(_weapon_tag(r), 22, UI.PAPER, Vector2(0, 222), box)
        tag.size.x = 720
        tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    elif kind in ['char', 'paint']:
        var cid := str(r.get('char', cur))
        var c: Dictionary = Game.CHARS[cid]
        var reward_art := IdlePortrait.new()
        reward_art.position = Vector2(254, 0)
        reward_art.size = Vector2(212, 177)
        box.add_child(reward_art)
        reward_art.show_character(cid)
        var nm := _label(str(c['name']), 36, Color(1, 0.9, 0.45), Vector2(0, 180), box)
        nm.size = Vector2(720, 42)
        nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var sk := _label('技能 · ' + str(c['skill']), 22, Color(0.82, 0.9, 1), Vector2(0, 224), box)
        if kind == 'paint':
            sk.text = '影画 %d / 6 · %s' % [r.rank, Game.Paint.BOOKS[cid][1][int(r.rank)-1][0]]
        sk.size = Vector2(720, 28)
        sk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        if bool(r.get('is_new', false)):
            _label('NEW', 22, Color(1, 0.9, 0.4), Vector2(510, 8), box)
    else:
        var amount := int(r.get('amount', 6))
        var icon := CoinIcon.new()
        icon.position = Vector2(300, 4)
        icon.size = Vector2(120, 120)
        icon.radius = 57.0
        box.add_child(icon)
        var amt := _label('+%d' % amount, 56, Color(1, 0.84, 0.32), Vector2(0, 138), box)
        UI.set_coin_font(amt)
        amt.size = Vector2(720, 70)
        amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var sub_text := '金币 · 已存入仓库'
        if kind == 'dupe':
            sub_text = '重复角色转化 · 已存入仓库'
        var sub := _label(sub_text, 22, Color(0.82, 0.88, 1), Vector2(0, 212), box)
        sub.size = Vector2(720, 28)
        sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_multi_result(results: Array) -> void:
    for i in results.size():
        var r: Dictionary = results[i]
        var kind := str(r.get('kind', ''))
        var acc := _result_color(r)
        var cell := Panel.new()
        var col_i := i % 5
        var row_i := int(i / 5.0)
        var step := GRID_SIZE / Vector2(5, 2)
        cell.position = Vector2(col_i, row_i) * step + Vector2(4, 4)
        var base := step - Vector2(8, 8)
        cell.size = base
        cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
        cell.add_theme_stylebox_override('panel', Game.style_box(Color(0.04, 0.08, 0.17, 0.95), acc, 3, 1))
        result_grid.add_child(cell)
        if kind in ['char', 'paint', 'weapon']:
            var id: String = r.weapon if kind == 'weapon' else r.char
            var c: Dictionary = Game.CHARS[Game.Arsenal.owner_of(id)]
            var head := TextureRect.new()
            head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            head.texture = Game.Arsenal.texture(id) if kind == 'weapon' else load(Game.head_path(id))
            head.position = Vector2((base.x - 64) / 2, 6)
            head.size = Vector2(64, 64)
            head.mouse_filter = Control.MOUSE_FILTER_IGNORE
            cell.add_child(head)
            ScreenLayout.anchor_in(head, base, Vector2(0.5, 0.4), Vector2(0.5, 0.4))
            var nm := _label(Game.Arsenal.ITEMS[id][0] if kind == 'weapon' else str(c['name']), 14, Color(1, 0.93, 0.82), Vector2(0, 72), cell)
            nm.size = Vector2(base.x, 22)
            ScreenLayout.anchor_in(nm, base, Vector2.DOWN, Vector2.ONE)
            nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            var tag := _label(_weapon_tag(r) if kind == 'weapon' else '影画 %d / 6' % r.rank if kind == 'paint' else '新角色', 13, acc, Vector2(0, 96), cell)
            tag.size = Vector2(base.x, 20)
            ScreenLayout.anchor_in(tag, base, Vector2.DOWN, Vector2.ONE)
            tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        else:
            var icon := CoinIcon.new()
            icon.position = Vector2((base.x - 42) / 2, 8)
            icon.size = Vector2(42, 42)
            icon.radius = 20.0
            cell.add_child(icon)
            ScreenLayout.anchor_in(icon, base, Vector2(0.5, 0.4), Vector2(0.5, 0.4))
            var amt := _label('+%d' % int(r.get('amount', 6)), 22, acc, Vector2(0, 58), cell)
            UI.set_coin_font(amt)
            amt.size = Vector2(base.x, 30)
            ScreenLayout.anchor_in(amt, base, Vector2.DOWN, Vector2.ONE)
            amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            var tag_text := '重复转化' if kind == 'dupe' else '金币'
            var tag := _label(tag_text, 13, Color(0.8, 0.86, 0.96), Vector2(0, 94), cell)
            tag.size = Vector2(base.x, 20)
            ScreenLayout.anchor_in(tag, base, Vector2.DOWN, Vector2.ONE)
            tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ScreenLayout.anchor_in(cell, GRID_SIZE, Vector2(col_i / 5.0, row_i / 2.0), Vector2((col_i + 1) / 5.0, (row_i + 1) / 2.0))


func _weapon_tag(r: Dictionary) -> String:
    if r.amount > 0:
        return '满星转化 +%d 金币' % r.amount
    return ('首次获得' if r.is_new else '升星') + '  ·  %d 星' % r.stars


func _result_color(r: Dictionary) -> Color:
    match str(r.get('kind', '')):
        'char', 'weapon':
            return Color(1, 0.86, 0.42)
        'dupe':
            return Color(1, 0.72, 0.38)
        _:
            var a := int(r.get('amount', 6))
            if a >= 888:
                return Color(1, 0.8, 0.35)
            if a >= 666:
                return Color(1, 0.66, 0.42)
            if a >= 66:
                return Color(0.66, 0.86, 1)
            return Color(0.76, 0.82, 0.92)


func _close_result() -> void:
    result_box.visible = false
    page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
    odds_btn.grab_focus()
    _clear_children(result_grid)


func _clear_children(node: Node) -> void:
    for ch in node.get_children():
        node.remove_child(ch)
        ch.queue_free()


func _refresh() -> void:
    var weapons := cur in Game.WEAPON_BANNERS
    var featured := Game.FEATURED_WEAPONS.has(cur)
    var id: String = Game.FEATURED_WEAPONS.get(cur, Game.wish) if weapons else cur
    var character := Game.Arsenal.owner_of(id)
    var c: Dictionary = Game.CHARS[character]
    var owned := Game.owns(character)
    background.texture = LANTERN if cur == "claude" else MOON
    art.show_character(character, id if weapons else '')
    char_name.text = Game.Arsenal.ITEMS[id][0] if weapons else c['name']
    char_title.text = c.name + '   /   专属武器' if weapons else "%s   /   %s" % [c['title'], c['rarity']]
    char_state.text = '心仪  ·  ' + Game.Arsenal.ITEMS[Game.wish][0] if weapons else "%s   ·   %s" % [c['skill'], "已获得" if owned else "未获得"]
    if featured:
        char_state.text = '专池武器  ·  命中武器时占 50%'
    wish_button.visible = cur == Game.WEAPON_POOL
    pool_card.visible = weapons
    roster.visible = not weapons
    for banner in featured_cards:
        featured_cards[banner].visible = weapons
        UI.selected(featured_cards[banner], cur == banner)
    if weapons:
        UI.selected(pool_card, not featured)
        pool_icon.texture = Game.Arsenal.texture(Game.wish)
        pool_name.text = Game.Arsenal.ITEMS[Game.wish][0]
        pool_card.accessibility_name = '专属武器池，当前心仪' + pool_name.text
    UI.selected(char_tab, not weapons)
    UI.selected(weapon_tab, weapons)
    book_button.text = '武器图鉴' if weapons else '角色图鉴'
    odds_item.text = '任意专属武器' if weapons else '卡池角色'
    odds_terms.text = '各池独立保底，50 抽内必得一件武器。' if weapons else '各卡池独立保底，50 抽内必得卡池角色。'
    odds_dupes.text = '首件一星，重复升星，满五星后转 888 金币。' if weapons else '重复获得升影画，六级后转为 888 金币。'
    odds_wish.text = '命中时心仪占 50%，其余四件均分 50%。\n切换心仪武器后，武器保底归零。' if weapons else ''
    if featured:
        odds_wish.text = '命中武器时，%s占 50%%。\n原池五件武器各占 10%%。' % Game.Arsenal.ITEMS[id][0]
    var n := int(Game.pity.get(cur, 0))
    pity_lb.text = "保底进度    %d / %d" % [n, Game.PITY_MAX]
    pity_fill.size.x = 372.0 * n / Game.PITY_MAX
    pity_hint.text = ("再抽 %d 次必得武器" if weapons else "再抽 %d 次必得卡池角色") % Game.pity_left(cur)
    coin_lb.text = str(Game.coins)
    pull1.disabled = not Game.can_pull(1)
    pull10.disabled = not Game.can_pull(10)
    if pull1.disabled:
        hint_lb.text = "金币不足，单抽还差 %d 金币" % (Game.PULL_COST - Game.coins)
    elif pull10.disabled:
        hint_lb.text = "十连还差 %d 金币" % (Game.PULL_COST * 10 - Game.coins)
    else:
        hint_lb.text = ""
    for owner in banner_cards:
        banner_cards[owner].visible = not weapons
        UI.selected(banner_cards[owner], cur == owner)
        banner_pities[owner].text = "保底  %d / %d" % [int(Game.pity.get(owner, 0)), Game.PITY_MAX]


func _to_chars() -> void:
    if cur in Game.WEAPON_BANNERS:
        Game.inspecting = Game.FEATURED_WEAPONS.get(cur, Game.wish)
        Game.goto('res://scenes/weapon_select.tscn')
        return
    Game.inspecting = cur
    Game.goto('res://scenes/character_select.tscn')


func _back() -> void:
    Game.goto('res://scenes/main_menu.tscn')
