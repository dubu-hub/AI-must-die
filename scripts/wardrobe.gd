extends Control

const UI := preload('res://scripts/menu_art.gd')
const MOON := preload('res://assets/ui/scenery/moon.webp')
var cid := ''
var choice := 'default'
var cards := {}
var preview := preload('res://scripts/idle_portrait.gd').new()
var stage := Node2D.new()
var skin_name: Label
var detail: Label
var balance: Label
var apply: Button
var jump_tween: Tween


func _ready() -> void:
    ScreenLayout.fit_page(self)
    cid = Game.inspecting if Game.CHARS.has(Game.inspecting) else Game.selected
    ScreenLayout.bleed(UI.picture(self, MOON, Rect2(0,0,1280,720), true))
    ScreenLayout.bleed(UI.rule(self, Rect2(0,0,1280,720), Color('#17283d88')))
    ScreenLayout.bleed(UI.wash(self, Rect2(0,415,1280,305), Color('#10213c00'), Color('#101c32ef'), true), true,false,true,true)
    balance = UI.header(self, '试衣间', _back)
    var platform := UI.foot_shadow(self, Rect2(155,509,299,42))
    ScreenLayout.pin_to_safe(platform, Vector2(0.23,0.70))
    var area := UI.section(self, Vector2(0.23,0.70))
    area.add_child(stage)
    stage.position = Vector2(299,525)
    preview.size = Vector2(396,396)
    preview.position = Vector2(-198,-396)
    stage.add_child(preview)
    var cycle := UI.button(self, '预览跳跃', Rect2(213,548,167,43), _jump)
    ScreenLayout.pin_to_safe(cycle,Vector2(0.23,0.70))
    var gallery := UI.section(self, Vector2(0.82,0.42))
    var skins: Array[String] = ['default']
    for skin: String in Game.SKINS:
        if Game.SKINS[skin].owner == cid:
            skins.append(skin)
    for i in skins.size():
        var skin := skins[i]
        var card := UI.button(gallery,'',Rect2(820+(i-(skins.size()-1)*0.5)*221,122,210,408),_select.bind(skin))
        card.pivot_offset = card.size * 0.5
        var warm := skin != 'default'
        var scene := UI.picture(card,preload('res://assets/ui/scenery/lantern.webp') if warm else MOON,Rect2(4,4,202,400),true)
        scene.modulate = Color('#c5ae8e') if warm else Color('#9fb8cf')
        UI.wash(card,Rect2(4,4,202,400),Color('#1422300a'),Color('#151921bf'),true)
        UI.picture(card, UI.portrait(cid, skin), Rect2(9,25,192,296))
        UI.rule(card,Rect2(16,323,178,1),UI.GOLD)
        var title := _name_of(skin)
        UI.label(card,title,27,Vector2(16,331),UI.PAPER,true)
        var state := UI.label(card,'',16,Vector2(17,371),UI.GOLD)
        card.accessibility_name = title
        cards[skin] = [card,state]
    var footer := Game.panel_box(self,Vector2(33,610),Vector2(1214,83),Color('#69818c'),Color('#0b1b2cf2'),3,1)
    ScreenLayout.span_safe(footer,Vector2.DOWN,Vector2.ONE)
    skin_name = UI.label(footer,'',30,Vector2(24,17),UI.PAPER,true)
    UI.rule(footer,Rect2(221,17,1,48),Color('#627d88'))
    detail = UI.label(footer,'',19,Vector2(243,25),UI.MIST)
    apply = UI.button(footer,'',Rect2(922,14,272,55),_wear,true)
    ScreenLayout.anchor_in(apply,Vector2(1214,83),Vector2.ONE,Vector2.ONE)
    _select(Game.skin_of(cid))


func _name_of(skin: String) -> String:
    return '初始皮肤' if skin == 'default' else str(Game.SKINS[skin].name)


func _select(skin: String) -> void:
    choice = skin
    if jump_tween:
        jump_tween.kill()
    stage.position.y = 525
    stage.scale = Vector2.ONE
    preview.show_character(cid, '', choice)
    _refresh()


func _refresh() -> void:
    var current := Game.skin_of(cid)
    for skin: String in cards:
        var card: Button = cards[skin][0]
        var state: Label = cards[skin][1]
        UI.selected(card,skin == choice)
        card.scale = Vector2.ONE if skin == choice else Vector2.ONE * 0.89
        state.text = '已穿戴' if skin == current else '已拥有' if skin == 'default' or Game.owned_skins.has(skin) else '%d 金币' % Game.SKINS[skin].price
        UI.set_coin_font(state, skin != 'default' and not Game.owned_skins.has(skin))
    balance.text = str(Game.coins)
    skin_name.text = _name_of(choice)
    detail.text = Game.CHARS[cid].name + '  ·  ' + ('初始装束' if choice == 'default' else '专属皮肤')
    apply.disabled = true
    UI.set_coin_font(apply, Game.owns(cid) and choice != 'default' and not Game.owned_skins.has(choice))
    if not Game.owns(cid):
        apply.text = '角色未解锁'
    elif current == choice:
        apply.text = '已穿戴'
    elif choice == 'default' or Game.owned_skins.has(choice):
        apply.text = '穿戴'
        apply.disabled = false
    else:
        var price: int = Game.SKINS[choice].price
        apply.text = '购买并穿戴  ·  %d 金币' % price
        apply.disabled = Game.coins < price
        if apply.disabled:
            detail.text += '    还差 %d 金币' % (price - Game.coins)


func _wear() -> void:
    if Game.wear_skin(cid,choice):
        _refresh()
    else:
        detail.text = '穿戴未保存，请重试。'


func _jump() -> void:
    if jump_tween and jump_tween.is_running():
        return
    jump_tween = create_tween().set_trans(Tween.TRANS_SINE)
    jump_tween.tween_property(stage,'scale',Vector2(1.04,0.94),0.09)
    jump_tween.tween_property(stage,'position:y',449.0,0.22).set_ease(Tween.EASE_OUT)
    jump_tween.parallel().tween_property(stage,'scale',Vector2.ONE,0.12)
    jump_tween.tween_property(stage,'position:y',525.0,0.25).set_ease(Tween.EASE_IN)
    jump_tween.tween_property(stage,'scale',Vector2(1.03,0.96),0.06)
    jump_tween.tween_property(stage,'scale',Vector2.ONE,0.09)


func _back() -> void:
    Game.inspecting = cid
    Game.goto('res://scenes/character_select.tscn')


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed('ui_cancel'):
        _back()

