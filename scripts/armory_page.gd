extends Control

const UI := preload('res://scripts/menu_art.gd')
const BossData := preload('res://scripts/boss_data.gd')
const Portrait := preload('res://scripts/idle_portrait.gd')
const RosterList := preload('res://scripts/roster_list.gd')
@export var challenges := false
var cur := ''
var chain := false
var scene_art: TextureRect
var illustration: TextureRect
var portrait: Portrait
var heading: Label
var owner_label: Label
var description: Label
var detail: Label
var icon: TextureRect
var primary: Button
var secondary: Button
var terms: Label
var rows := {}
var states := {}


func _ready() -> void:
    ScreenLayout.fit_page(self)
    var order: Array = Game.MapData.ORDER if challenges else Game.Arsenal.ITEMS.keys()
    cur = Game.selected_map if challenges else (Game.inspecting if order.has(Game.inspecting) else Game.selected)
    if challenges and order.has(Game.challenge_focus):
        cur = Game.challenge_focus
        chain = Game.chain_mode
    Game.inspecting = ''
    scene_art = UI.picture(self, null, Rect2(0, 0, 1280, 720), true)
    ScreenLayout.bleed(scene_art)
    ScreenLayout.bleed(UI.wash(self, Rect2(0, 0, 600, 720), Color('#061927ce'), Color('#0b213200')), true, true, false, true)
    ScreenLayout.bleed(UI.wash(self, Rect2(0, 530, 1280, 190), Color('#09172100'), Color('#06131ef2'), true), true, false, true, true)
    UI.header(self, '首领挑战' if challenges else '武器图鉴', _back).text = str(Game.coins)
    var roster: RosterList
    if not challenges:
        roster = RosterList.new()
        roster.position = Vector2(30,96)
        roster.size = Vector2(260,525)
        add_child(roster)
        ScreenLayout.span_safe(roster,Vector2.ZERO,Vector2(0.17,1))
    for i in order.size():
        var id: String = order[i]
        var rect := Rect2(30, 122 + 99 * i, 260, 86)
        if not challenges:
            rect = Rect2(0, 0, 260, 78)
        var b: Button
        if challenges:
            b = UI.button(self, '', rect, _select.bind(id))
            var img := UI.picture(b, load('res://assets/ui/scenery/%s.webp' % id), Rect2(Vector2(3,3), rect.size - Vector2(6,6)), true)
            img.modulate = Color(0.51, 0.56, 0.58)
            ScreenLayout.anchor_in(img, rect.size, Vector2.ZERO, Vector2.ONE)
        else:
            b = UI.roster_button(roster.rows, Game.Arsenal.owner_of(id), rect, _select.bind(id))
            b.custom_minimum_size.y = 78
            b.mouse_filter = Control.MOUSE_FILTER_PASS
        var name_text: String = BossData.BOSSES[id].name if challenges else Game.Arsenal.ITEMS[id][0]
        UI.label(b, name_text, 21, Vector2(15, 13))
        b.accessibility_name = name_text
        states[id] = UI.label(b, '', 15, Vector2(16, 48), UI.GOLD)
        rows[id] = b
        var row := (i + 1.0) / (order.size() + 1.0)
        if challenges:
            ScreenLayout.span_safe(b, Vector2(0,row), Vector2(0.17,row))
    if not challenges:
        roster.reveal(rows[cur])
    ScreenLayout.pin_to_safe(UI.foot_shadow(self, Rect2(408, 583, 190, 37)), Vector2(0.43,0.82))
    if challenges:
        illustration = UI.picture(self, null, Rect2(302,164,419,415))
        ScreenLayout.span_safe(illustration, Vector2(0.22,0.10), Vector2(0.65,0.80))
    else:
        portrait = Portrait.new()
        portrait.position = Vector2(307,104)
        portrait.size = Vector2(405,508)
        add_child(portrait)
        ScreenLayout.span_safe(portrait, Vector2(0.22,0.08), Vector2(0.66,0.82))
    var sheet := Game.panel_box(self, Vector2(728,103), Vector2(515,519), Color('#566f79'), Color('#0a1b27f0'),3,1)
    ScreenLayout.pin_to_safe(sheet, Vector2(1,0.46))
    UI.rule(sheet,Rect2(0,0,95,3),UI.GOLD)
    owner_label = UI.label(sheet,'',17,Vector2(26,19),UI.GOLD)
    heading = UI.label(sheet,'',52,Vector2(24,44),UI.PAPER,true)
    UI.rule(sheet,Rect2(26,119,464,1),Color('#566672'))
    description = UI.label(sheet,'',22,Vector2(26,143))
    description.size = Vector2(460,102)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    UI.rule(sheet,Rect2(26,249,464,1),Color('#435663'))
    detail = UI.label(sheet,'',19,Vector2(26,269),UI.MIST)
    detail.size = Vector2(460,239)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_theme_constant_override('line_spacing', 5)
    if challenges:
        terms = UI.label(self, '', 18, Vector2(32, 616), UI.GOLD)
        ScreenLayout.pin_to_safe(terms, Vector2.DOWN)
    else:
        icon = UI.picture(sheet,null,Rect2(280,297,188,160))
    primary = UI.button(self, '',Rect2(990,644,253,52),_primary,true)
    if challenges:
        UI.set_coin_font(terms)
        UI.set_coin_font(primary)
    secondary = UI.button(self,'',Rect2(728,644,249,52),_secondary)
    ScreenLayout.pin_to_safe(primary,Vector2.ONE)
    ScreenLayout.pin_to_safe(secondary,Vector2.ONE)
    _select(cur)


func _select(id: String) -> void:
    cur = id
    scene_art.texture = load('res://assets/ui/scenery/%s.webp' % (id if challenges else 'snow'))
    for key in rows:
        UI.selected(rows[key],key == id)
        states[key].text = Game.MapData.MAPS[key].name if challenges else _weapon_state(key)
    if challenges:
        var boss: Dictionary = BossData.BOSSES[id]
        owner_label.text = Game.MapData.MAPS[id].name
        heading.text = boss.name
        illustration.texture = load('res://assets/bosses/%s.webp' % id)
        description.text = boss.lore + '\n' + boss.opening
        var moves := PackedStringArray()
        for move in boss.moves:
            moves.append('%s   ·   %s' % [move[0],move[2]])
        detail.text = '\n\n'.join(moves)
        var fee := Game.CHAIN_FEE if chain else Game.SINGLE_FEE
        var reward := Game.CHAIN_REWARD if chain else Game.SINGLE_REWARD
        var goal := '随机连战五位首领' if chain else '击败所选首领'
        terms.text = '%s  ·  通关奖励 %d 金币\n战败或退出奖励为 0' % [goal,reward]
        primary.text = '挑战费  %d 金币' % fee
        primary.disabled = Game.coins < fee
        if primary.disabled:
            terms.text += '    ·    还差 %d 金币' % (fee - Game.coins)
        secondary.text = '连战模式  ·  开' if chain else '连战模式  ·  关'
        UI.selected(secondary,chain)
    else:
        var item: Array = Game.Arsenal.ITEMS[id]
        var character := Game.Arsenal.owner_of(id)
        portrait.show_character(character,id)
        heading.text = item[0]
        owner_label.text = Game.CHARS[character].name + '   /   专属武器'
        description.text = item[1] + '\n' + item[2]
        detail.text = '%s\n\n伤害  %d\n冷却  %.1f 秒' % [_weapon_state(id), Game.Arsenal.damage(id,Game.stars_of(id)),item[4]]
        icon.texture = Game.Arsenal.texture(id)
        primary.disabled = not Game.owns(character) or Game.stars_of(id) == 0
        primary.text = '武器未获得' if Game.stars_of(id) == 0 else '角色未解锁' if not Game.owns(character) else '卸下武器' if Game.is_equipped(id) else '装备武器'
        secondary.text = '前往武器召唤'


func _weapon_state(id: String) -> String:
    var stars := Game.stars_of(id)
    if stars == 0:
        return '未获得'
    return '%d 星  ·  %s' % [stars,'已装备' if Game.is_equipped(id) else '已获得']


func _primary() -> void:
    if challenges:
        if Game.start_challenge(cur,chain) != OK:
            _select(cur)
            terms.text = '挑战未开启，请检查余额并重试。'
    elif Game.equip(cur,not Game.is_equipped(cur)):
        _select(cur)
    else:
        detail.text = '装备状态未保存，请重试。'


func _secondary() -> void:
    if challenges:
        chain = not chain
        _select(cur)
    else:
        var banner: Variant = Game.FEATURED_WEAPONS.find_key(cur)
        Game.summon_focus = Game.WEAPON_POOL if banner == null else str(banner)
        Game.inspecting = cur
        Game.goto('res://scenes/summon.tscn')


func _back() -> void:
    if challenges:
        Game.challenge_focus = cur
        Game.goto('res://scenes/map_select.tscn')
    else:
        Game.inspecting = Game.Arsenal.owner_of(cur)
        Game.goto('res://scenes/character_select.tscn')


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed('ui_cancel'):
        _back()
