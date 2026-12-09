extends Control

const UI := preload('res://scripts/menu_art.gd')
const Data := preload('res://scripts/map_data.gd')
const BossData := preload('res://scripts/boss_data.gd')

var preview_id := ''
var cards: Dictionary = {}
var states: Dictionary = {}
var balance: Label
var detail: Label
var action: Button


func _ready() -> void:
    ScreenLayout.fit_page(self)
    preview_id = Game.challenge_focus if Data.MAPS.has(Game.challenge_focus) else Game.selected_map
    Game.challenge_focus = ''
    ScreenLayout.bleed(UI.picture(self, load('res://assets/ui/scenery/%s.webp' % preview_id), Rect2(0, 0, 1280, 720), true))
    ScreenLayout.bleed(UI.rule(self, Rect2(0, 0, 1280, 720), Color('#071521df')))
    balance = UI.header(self, '选择地图', _back)
    ScreenLayout.pin_to_safe(UI.label(self, '选择已解锁地图出发，金币可永久解锁新的冒险。', 19, Vector2(42, 107), UI.MIST), Vector2.ZERO)
    for i in Data.ORDER.size():
        _build_card(Data.ORDER[i], i)
    detail = UI.label(self, '', 19, Vector2(44, 619), UI.MIST)
    detail.size = Vector2(665, 72)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ScreenLayout.span_safe(detail, Vector2.DOWN, Vector2(0.52, 1))
    var challenge_button := UI.button(self, '首领挑战', Rect2(740, 615, 166, 65), _challenge)
    ScreenLayout.pin_to_safe(challenge_button, Vector2.ONE)
    action = UI.button(self, '', Rect2(918, 615, 318, 65), _activate, true)
    action.name = 'EnterMap'
    ScreenLayout.pin_to_safe(action, Vector2.ONE)
    _refresh()


func _build_card(id: String, index: int) -> void:
    var data: Dictionary = Data.MAPS[id]
    var card := UI.button(self, '', Rect2(29 + index * 246, 162, 237, 422), _select.bind(id))
    card.name = 'Map_' + id
    card.clip_contents = true
    card.accessibility_name = data['name'] + '，' + data['difficulty']
    var base := card.size
    var landscape := UI.picture(card, load('res://assets/ui/scenery/%s.webp' % id), Rect2(4, 4, 229, 203), true)
    ScreenLayout.anchor_in(landscape, base, Vector2.ZERO, Vector2.ONE)
    var wash := UI.wash(card, Rect2(4, 118, 229, 90), Color.TRANSPARENT, UI.INK, true)
    ScreenLayout.anchor_in(wash, base, Vector2.DOWN, Vector2.ONE)
    var name_lb := UI.label(card, data['name'], 31, Vector2(16, 166), UI.PAPER)
    var difficulty := UI.label(card, '难度  ' + data['difficulty'] + '   ' + '★'.repeat(data['rank']), 17, Vector2(17, 218), data['accent'])
    var note := UI.label(card, data['note'], 17, Vector2(17, 250), UI.MIST)
    for line in [name_lb, difficulty, note]:
        ScreenLayout.anchor_in(line, base, Vector2.DOWN, Vector2.DOWN)
    var enemies: Array = data['enemies']
    var boss_line := UI.label(card, '首领  ·  ' + BossData.BOSSES[id].name, 17, Vector2(17, 274), UI.GOLD)
    ScreenLayout.anchor_in(boss_line, base, Vector2.DOWN, Vector2.DOWN)
    for i in enemies.size():
        var enemy: String = enemies[i]
        var lane := Vector2((i + 0.5) / enemies.size(), 1)
        var enemy_art := UI.picture(card, load('res://assets/enemies/%s.png' % enemy), Rect2(12 + i * 108, 307, 96, 51))
        ScreenLayout.anchor_in(enemy_art, base, lane, lane)
        var enemy_label := UI.label(card, Data.ENEMIES[enemy]['name'], 16, Vector2(4 + i * 112, 361))
        enemy_label.size.x = 112
        enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        ScreenLayout.anchor_in(enemy_label, base, lane, lane)
    var state := UI.label(card, '', 17, Vector2(17, 392), UI.GOLD)
    cards[id] = card
    states[id] = state
    ScreenLayout.anchor_in(state, base, Vector2.DOWN, Vector2.DOWN)
    var count := float(Data.ORDER.size())
    ScreenLayout.span_safe(card, Vector2(index / count, 0.10), Vector2((index + 1) / count, 0.90))


func _select(id: String) -> void:
    preview_id = id
    if Game.owns_map(id):
        Game.choose_map(id)
    _refresh()


func _refresh() -> void:
    balance.text = str(Game.coins)
    for id in cards:
        UI.selected(cards[id], id == preview_id)
        states[id].text = '当前选择' if id == Game.selected_map else '已解锁' if Game.owns_map(id) else '解锁  %d 金币' % Data.PRICE
        UI.set_coin_font(states[id], not Game.owns_map(id))
    var data: Dictionary = Data.MAPS[preview_id]
    var boss: Dictionary = BossData.BOSSES[preview_id]
    detail.text = '每 %d 米遭遇%s  ·  %s' % [Game.BOSS_INTERVAL, boss.name, boss.lore]
    UI.set_coin_font(action, not Game.owns_map(preview_id))
    if Game.owns_map(preview_id):
        action.text = '开始游戏  ·  ' + data['name']
        action.disabled = false
        detail.text += '\n招式  ·  %s / %s / %s' % [boss.moves[0][0], boss.moves[1][0], boss.moves[2][0]]
    else:
        action.text = '购买并选择  ·  %d 金币' % Data.PRICE
        action.disabled = Game.coins < Data.PRICE
        if Game.coins < Data.PRICE:
            detail.text += '\n地图解锁还差 %d 金币' % (Data.PRICE - Game.coins)


func _challenge() -> void:
    Game.challenge_focus = preview_id
    Game.goto('res://scenes/boss_select.tscn')


func _activate() -> void:
    if Game.owns_map(preview_id):
        Game.choose_map(preview_id)
        Game.goto('res://scenes/game.tscn')
    elif Game.buy_map(preview_id):
        _refresh()
    else:
        detail.text = '购买未完成，请检查金币余额与存档空间后重试。'


func _back() -> void:
    Game.goto('res://scenes/main_menu.tscn')


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed('ui_cancel'):
        _back()
    elif event.is_action_pressed('ui_accept') and get_viewport().gui_get_focus_owner() == null and not action.disabled:
        _activate()
