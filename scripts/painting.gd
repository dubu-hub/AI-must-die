extends Control

const UI := preload('res://scripts/menu_art.gd')
var cid: String
var book: Array
var rank: int
var buttons: Array[Button] = []
var title: Label
var body: Label
var modal: Control
var detail: Label
var chosen := 1

func _ready() -> void:
    ScreenLayout.fit_page(self)
    cid = Game.inspecting if Game.CHARS.has(Game.inspecting) else Game.selected
    book = Game.Paint.BOOKS[cid]
    rank = Game.rank_of(cid)
    ScreenLayout.bleed(UI.rule(self, Rect2(0,0,1280,720), UI.INK))
    UI.header(self, '角色影画', _back).text = str(Game.coins)
    ScreenLayout.pin_to_safe(UI.label(self, Game.CHARS[cid]['name'], 20, Vector2(820,30)), Vector2.RIGHT)
    var list := Game.panel_box(self, Vector2(32,107), Vector2(216,550), UI.MIST, UI.INK, 3, 1)
    ScreenLayout.span_safe(list, Vector2.ZERO, Vector2(0.18, 1))
    ScreenLayout.pin_to_safe(UI.label(self, book[0], 29, Vector2(50,132), UI.PAPER, true), Vector2.ZERO)
    ScreenLayout.pin_to_safe(UI.label(self, '已显影  %d / 6' % rank, 17, Vector2(52,183), UI.GOLD), Vector2.ZERO)
    for i in 6:
        buttons.append(UI.button(self, '%02d   %s   %s' % [i+1, book[1][i][0], '已开' if i<rank else '锁定'], Rect2(43,229+i*64,193,48), _select.bind(i+1)))
        var row := (i + 1.0) / 7
        ScreenLayout.span_safe(buttons[-1], Vector2(0, row), Vector2(0.18, row))
    var art := UI.picture(self, load('res://assets/paint/%s.webp' % cid), Rect2(280,107,960,425))
    ScreenLayout.span_safe(art, Vector2(0.18, 0), Vector2.ONE)
    var shader := Shader.new()
    shader.code = """shader_type canvas_item;
uniform float level;
void fragment(){
    vec4 p=texture(TEXTURE,UV);
    float zone=floor(clamp((UV.x+(1.-UV.y)*.22)/1.22,0.,.999)*6.);
    float order=zone==3.?1.:zone==2.?2.:zone==4.?3.:zone==1.?4.:zone==5.?5.:6.;
    float gray=dot(p.rgb,vec3(.3,.59,.11));
    COLOR=vec4(mix(mix(vec3(.06,.13,.16),vec3(.48,.57,.56),gray),p.rgb,step(order,level)),p.a);
}"""
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.set_shader_parameter('level', float(rank))
    art.material = mat
    title = UI.label(self, '', 27, Vector2(280,546), UI.GOLD)
    body = UI.label(self, '', 20, Vector2(280,597), UI.MIST)
    body.size = Vector2(735,100)
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ScreenLayout.pin_to_safe(title, Vector2(0.18, 1))
    ScreenLayout.span_safe(body, Vector2(0.18, 1), Vector2.ONE)
    ScreenLayout.pin_to_safe(UI.button(self,'技能详情',Rect2(1032,612,207,58),_details,true), Vector2.ONE)
    modal = Control.new()
    add_child(modal)
    modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var shade := ColorRect.new()
    shade.color = Color('#06131de8')
    modal.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ScreenLayout.bleed(shade)
    UI.dialog_panel(modal)
    ScreenLayout.pin_to_safe(UI.label(modal,'影画详情',42,Vector2(90,101),UI.GOLD,true), Vector2.ZERO)
    var illustration := UI.picture(modal, art.texture, Rect2(90,198,520,362))
    illustration.material = mat
    ScreenLayout.span_safe(illustration, Vector2(0, 0.12), Vector2(0.5, 0.85))
    detail = UI.label(modal,'',24,Vector2(674,205))
    detail.size = Vector2(500,284)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ScreenLayout.span_safe(detail, Vector2(0.5, 0.18), Vector2(1, 0.80))
    ScreenLayout.pin_to_safe(UI.button(modal,'返回',Rect2(992,555,188,52),_close,true), Vector2.ONE)
    modal.hide()
    _select(maxi(1,rank))

func _select(n: int) -> void:
    chosen = n
    for i in buttons.size():
        UI.selected(buttons[i], i+1 == n)
    title.text = '第 %d 幅 · %s' % [n,book[1][n-1][0]]
    body.text = book[1][n-1][1]

func _details() -> void:
    detail.text = title.text + '\n\n' + body.text + '\n\n' + ('已生效' if chosen<=rank else '累计获得该角色 %d 只解锁' % (chosen+1))
    modal.show()
    modal.get_child(-1).grab_focus()

func _close() -> void:
    modal.hide()
    buttons[chosen-1].grab_focus()

func _back() -> void:
    if modal.visible:
        _close()
    else:
        Game.inspecting = cid
        Game.goto('res://scenes/character_select.tscn')

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed('ui_cancel'):
        _back()

