extends Node

const SAVE_PATH := 'user://save.cfg'
const MapData := preload('res://scripts/map_data.gd')
const ORDER := ['whale', 'claude', 'gpt', 'doubao', 'grok', 'hornet', 'milkfrog']
const BANNERS := ['claude', 'gpt', 'doubao', 'grok', 'hornet', 'milkfrog', 'whale']
const STANDARD_WEAPONS := ['whale', 'claude', 'gpt', 'doubao', 'grok']
const WEAPON_POOL := 'weapons'
const AXE_POOL := 'axe_banner'
const NEEDLE_POOL := 'needle_banner'
const VOICE_POOL := 'voice_banner'
const WEAPON_BANNERS := [WEAPON_POOL, AXE_POOL, NEEDLE_POOL, VOICE_POOL]
const Arsenal := preload('res://scripts/arsenal.gd')
const FEATURED_WEAPONS := {AXE_POOL: Arsenal.AXE, NEEDLE_POOL: 'hornet', VOICE_POOL: 'milkfrog'}
const SKINS := {'soymilk': {'owner': 'doubao', 'name': '豆奶', 'price': 648}}
const Paint := preload('res://scripts/paint_data.gd')
## 局内每拾取 1 枚金币，结算时按 1 : 10 存入仓库。
const COIN_RATE := 10
const MONSTER_REWARD := 10
const PULL_COST := 120
const PITY_MAX := 50
## 重复角色转化成的金币，与最高档金币奖励相同。
const DUPE_COINS := 888
const CHARS := {
    'milkfrog': {
        'name': '奶蛙', 'title': '金声鼓手', 'role': '格挡型', 'rarity': '限定',
        'skill': '肚皮格挡', 'cd': 8.0, 'desc': '天生三段跳。鼓起肚皮，格挡正面攻击 1.2 秒。',
        'story': '奶蛙把肚皮一挺，稳稳接住迎面的一击。回声还在山谷里打转，它已经跳过第三道山梁。',
        'stats': {'速度': 7, '跳跃': 10, '技能': 8, '生存': 9},
        'head': 'res://assets/ui/head_milkfrog.png', 'tex': 'res://assets/characters/milkfrog.png',
        'color': Color('#ffca56'),
    },
    'hornet': {
        'name': '大黄蜂', 'title': '针与丝之女', 'role': '弹反型', 'rarity': '限定',
        'skill': '十字绣', 'cd': 6.0, 'desc': '架针接招，命中时交叉反刺。二段跳结束后长按跳跃，展开斗篷缓降。',
        'story': '穿过远野的风口，她收紧披风。敌人的锋刃刚一抬起，针尖已沿着银丝折回。',
        'stats': {'速度': 8, '跳跃': 9, '技能': 9, '生存': 8},
        'head': 'res://assets/ui/head_hornet.png', 'tex': 'res://assets/characters/hornet.png',
        'color': Color('#e36b73'),
    },
    'grok': {
        'name': 'Grok', 'title': '晚钟司仪', 'role': '防护型', 'rarity': '限定',
        'skill': '绯幕', 'cd': 11.0, 'desc': '展开绯幕，短时间内免受伤害。',
        'story': 'Grok 守着城楼最后一声晚钟。听见脚步逼近时，她提起裙摆，先一步踏进夜色。',
        'stats': {'速度': 7, '跳跃': 8, '技能': 8, '生存': 9},
        'head': 'res://assets/ui/head_grok.png', 'tex': 'res://assets/characters/grok.png',
        'color': Color('#c87589'),
    },
    'doubao': {
        'name': '唐·豆包', 'title': '围巾客', 'role': '近战型', 'rarity': '限定',
        'skill': '赤练回锋', 'cd': 0.0, 'desc': '影画被动。普攻击破目标，强化下一次挥击。',
        'story': '她在雪渡口系紧红围巾。桥已经断了，她数好最后两步，借一记回身跃向对岸。',
        'stats': {'速度': 8, '跳跃': 7, '技能': 8, '生存': 7},
        'head': 'res://assets/ui/head_doubao.png', 'tex': 'res://assets/characters/doubao.png',
        'color': Color('#d25b53'),
    },
    'whale': {
        'name': '鲸鱼娘', 'title': '深海女仆', 'role': '冲刺型', 'rarity': '初始',
        'skill': '潮汐冲击', 'cd': 8.0,
        'desc': '向前冲刺并撞碎障碍，冲刺期间无敌',
        'story': '从深海一路游到月下的女仆。鲸尾一拍，浪头便推着她向前冲——谁说女仆不能撞碎一切障碍？',
        'stats': {'速度': 7, '跳跃': 7, '技能': 9, '生存': 8},
        'head': 'res://assets/ui/head_whale.png',
        'tex': 'res://assets/characters/whale_game.png',
        'color': Color(0.29, 0.64, 1.0),
    },
    'claude': {
        'name': '克劳德大小姐', 'title': '向日葵书记官', 'role': '辅助型', 'rarity': '限定',
        'skill': '阳光书页', 'cd': 10.0,
        'desc': '吸附全屏金币，并让接下来 6 秒的金币翻倍',
        'story': '把每一次冒险都写成规整注脚的书记官。书页翻动时，金色阳光会替她收拢散落在全场的金币。',
        'stats': {'速度': 6, '跳跃': 6, '技能': 10, '生存': 6},
        'head': 'res://assets/ui/head_claude.png',
        'tex': 'res://assets/characters/claude_game.png',
        'color': Color(0.91, 0.47, 0.23),
    },
    'gpt': {
        'name': 'GPT娘', 'title': '银龙术士', 'role': '机动型', 'rarity': '限定',
        'skill': '龙翼滑翔', 'cd': 9.0,
        'desc': '展开龙翼缓降，并获得额外一次空中跳跃',
        'story': '银龙与代码的混血术士，能在空中展开龙翼滑翔。她自称能预测每一次跳跃的落点——偶尔也会算错。',
        'stats': {'速度': 8, '跳跃': 10, '技能': 8, '生存': 6},
        'head': 'res://assets/ui/head_gpt.png',
        'tex': 'res://assets/characters/gpt_game.png',
        'color': Color(0.72, 0.61, 0.94),
    },
}

## 玩家数据。owned 里的角色才能选择出战，初始只有鲸鱼娘。
var selected: String = 'whale'
var best: int = 0
var coins: int = 0
var last: Dictionary = {}
var owned: Array = ['whale']
var pity: Dictionary = {'claude': 0, 'gpt': 0}
var ranks: Dictionary = {}
var weapon_stars := {}
var equipped := {}
var owned_skins := {}
var worn_skins := {}
var wish := 'whale'
var challenge_map := ''
var challenge_focus := ''
var chain_mode := false
const BOSS_INTERVAL := 600
const SINGLE_FEE := 1000
const SINGLE_REWARD := 1500
const CHAIN_FEE := 2000
const CHAIN_REWARD := 3000
var inspecting := ''
var sound_enabled := true
var music_volume := 0.75
var effects_volume := 0.85
var total_pulls: int = 0
## 是否已经通过「关注UP主解锁全部功能」的校验。角色 / 召唤入口以此为准。
var followed: bool = false
## 从角色图鉴点「前往召唤」时记录要聚焦的卡池，召唤界面读取后清空。
var summon_focus: String = ''
var selected_map: String = MapData.DEFAULT
var touch_layout := {}
var owned_maps: Array = [MapData.DEFAULT]


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_window().title = "AI必须死"
    _setup_input()
    _setup_theme()
    load_save()


func _setup_input() -> void:
    _act('jump', [KEY_SPACE, KEY_W, KEY_UP])
    _act('slide', [KEY_S, KEY_DOWN, KEY_SHIFT])
    _act('attack', [KEY_J, KEY_X])
    _act('skill', [KEY_K, KEY_C])
    _act('weapon', [KEY_L, KEY_V])
    _act('pause', [KEY_ESCAPE, KEY_P])


func _act(action: String, keys: Array) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    for k in keys:
        var e := InputEventKey.new()
        e.physical_keycode = k
        InputMap.action_add_event(action, e)


func _setup_theme() -> void:
    var font: Font = load('res://assets/fonts/MaShanZheng-Regular.ttf') as Font
    var fallback: Font = load('res://assets/fonts/NotoSansSC-Bold-subset.otf') as Font
    if font == null:
        font = fallback
    fallback.fallbacks = [preload('res://assets/fonts/hornet_glyphs.otf')]
    font.fallbacks = [fallback]
    var th := Theme.new()
    th.default_font = font
    th.default_font_size = 22
    get_tree().root.theme = th


func load_save() -> void:
    owned_skins.clear()
    worn_skins.clear()
    touch_layout.clear()
    weapon_stars.clear()
    equipped.clear()
    wish = 'whale'
    pity[WEAPON_POOL] = 0
    for banner in FEATURED_WEAPONS:
        pity[banner] = 0
    selected_map = MapData.DEFAULT
    owned_maps = [MapData.DEFAULT]
    var cf := ConfigFile.new()
    if cf.load(SAVE_PATH) != OK:
        return
    if cf.has_section('touch'):
        for action in cf.get_section_keys('touch'):
            var pose: Variant = cf.get_value('touch', action)
            if action in ['slide', 'skill', 'attack', 'jump', 'weapon'] and pose is Vector3 and pose.is_finite():
                touch_layout[action] = pose
    best = int(cf.get_value('p', 'best', 0))
    coins = int(cf.get_value('p', 'coins', 0))
    total_pulls = int(cf.get_value('p', 'pulls', 0))
    followed = bool(cf.get_value('p', 'followed', false))
    var raw: Variant = cf.get_value('p', 'owned', PackedStringArray(['whale']))
    owned = ['whale']
    if typeof(raw) == TYPE_PACKED_STRING_ARRAY or typeof(raw) == TYPE_ARRAY:
        for v in raw:
            var id := str(v)
            if CHARS.has(id) and not owned.has(id):
                owned.append(id)
    owned.sort_custom(func(a, b): return ORDER.find(a) < ORDER.find(b))
    for skin: String in SKINS:
        var owner: String = SKINS[skin].owner
        if owns(owner) and cf.get_value('skins', skin, false) == true:
            owned_skins[skin] = true
            if cf.get_value('worn', owner, 'default') == skin:
                worn_skins[owner] = skin
    for b in BANNERS + WEAPON_BANNERS:
        pity[b] = clampi(int(cf.get_value('pity', b, 0)), 0, PITY_MAX - 1)
    var saved_wish := str(cf.get_value('arsenal', 'wish', 'whale'))
    if STANDARD_WEAPONS.has(saved_wish):
        wish = saved_wish
    for id in Arsenal.ITEMS:
        weapon_stars[id] = clampi(int(cf.get_value('stars', id, 0)), 0, 5)
        equipped[id] = weapon_stars[id] > 0 and owns(Arsenal.owner_of(id)) and bool(cf.get_value('equipped', id, false))
    if is_equipped(Arsenal.AXE):
        equipped['grok'] = false
    ranks.clear()
    for id in owned:
        ranks[id] = clampi(int(cf.get_value('paint', id, 0)), 0, 6)
    sound_enabled = bool(cf.get_value('sound', 'enabled', true))
    music_volume = clampf(float(cf.get_value('sound', 'music', 0.75)), 0.0, 1.0)
    effects_volume = clampf(float(cf.get_value('sound', 'effects', 0.85)), 0.0, 1.0)
    selected = str(cf.get_value('p', 'selected', 'whale'))
    if not CHARS.has(selected) or not owns(selected):
        selected = 'whale'
    var saved_maps: Variant = cf.get_value('maps', 'owned', PackedStringArray([MapData.DEFAULT]))
    if saved_maps is Array or saved_maps is PackedStringArray:
        for value in saved_maps:
            var id := str(value)
            if MapData.MAPS.has(id) and not owned_maps.has(id):
                owned_maps.append(id)
    selected_map = str(cf.get_value('maps', 'selected', MapData.DEFAULT))
    if not owns_map(selected_map):
        selected_map = MapData.DEFAULT


func save_game() -> Error:
    var cf := ConfigFile.new()
    for skin in owned_skins:
        cf.set_value('skins', skin, true)
    for owner in worn_skins:
        cf.set_value('worn', owner, worn_skins[owner])
    for action in touch_layout:
        cf.set_value('touch', action, touch_layout[action])
    for id in owned:
        cf.set_value('paint', id, rank_of(id))
    cf.set_value('sound', 'enabled', sound_enabled)
    cf.set_value('sound', 'music', music_volume)
    cf.set_value('sound', 'effects', effects_volume)
    cf.set_value('p', 'best', best)
    cf.set_value('p', 'coins', coins)
    cf.set_value('p', 'selected', selected)
    cf.set_value('p', 'owned', PackedStringArray(owned))
    cf.set_value('p', 'pulls', total_pulls)
    cf.set_value('p', 'followed', followed)
    cf.set_value('maps', 'owned', PackedStringArray(owned_maps))
    cf.set_value('maps', 'selected', selected_map)
    cf.set_value('arsenal', 'wish', wish)
    for id in Arsenal.ITEMS:
        cf.set_value('stars', id, stars_of(id))
        cf.set_value('equipped', id, is_equipped(id))
    for b in BANNERS + WEAPON_BANNERS:
        cf.set_value('pity', b, int(pity.get(b, 0)))
    var err := cf.save(SAVE_PATH + '.tmp')
    if err == OK:
        err = DirAccess.rename_absolute(SAVE_PATH + '.tmp', SAVE_PATH)
    if err != OK:
        push_warning('[save] 无法写入存档：%s' % err)
    return err


func skin_of(id: String) -> String:
    return worn_skins.get(id, 'default')


func appearance(id: String) -> String:
    return worn_skins.get(id, id)


func head_path(id: String) -> String:
    return 'res://assets/ui/head_%s.png' % appearance(id)


func wear_skin(id: String, skin: String) -> bool:
    if not owns(id) or (skin != 'default' and SKINS.get(skin, {}).get('owner') != id):
        return false
    var previous := skin_of(id)
    if previous == skin:
        return true
    var buying := skin != 'default' and not owned_skins.has(skin)
    var price := int(SKINS[skin].price) if buying else 0
    if coins < price:
        return false
    if buying:
        owned_skins[skin] = true
        coins -= price
    if skin == 'default':
        worn_skins.erase(id)
    else:
        worn_skins[id] = skin
    if save_game() == OK:
        return true
    if previous == 'default':
        worn_skins.erase(id)
    else:
        worn_skins[id] = previous
    if buying:
        owned_skins.erase(skin)
        coins += price
    return false


func rank_of(id: String) -> int:
    return int(ranks.get(id, 0))


func stars_of(id: String) -> int:
    return int(weapon_stars.get(id, 0))


func is_equipped(id: String) -> bool:
    return bool(equipped.get(id, false)) and owns(Arsenal.owner_of(id)) and stars_of(id) > 0


func equipped_weapon(character: String) -> String:
    for id: String in Arsenal.ITEMS:
        if Arsenal.owner_of(id) == character and is_equipped(id):
            return id
    return ''


func equip(id: String, on: bool) -> bool:
    var character := Arsenal.owner_of(id)
    if not Arsenal.ITEMS.has(id) or not owns(character) or stars_of(id) < 1:
        return false
    var previous := equipped.duplicate()
    if on:
        var current := equipped_weapon(character)
        if current != '':
            equipped[current] = false
    equipped[id] = on
    if save_game() == OK:
        return true
    equipped = previous
    return false


func choose_wish(id: String) -> bool:
    if not STANDARD_WEAPONS.has(id):
        return false
    if wish == id:
        return true
    var previous := wish
    var count := int(pity.get(WEAPON_POOL, 0))
    wish = id
    pity[WEAPON_POOL] = 0
    if save_game() == OK:
        return true
    wish = previous
    pity[WEAPON_POOL] = count
    return false


func owns(id: String) -> bool:
    return owned.has(id)


func owns_map(id: String) -> bool:
    return MapData.MAPS.has(id) and owned_maps.has(id)


func choose_map(id: String) -> bool:
    if not owns_map(id):
        return false
    selected_map = id
    save_game()
    return true


func buy_map(id: String) -> bool:
    if not MapData.MAPS.has(id):
        return false
    if owns_map(id):
        return choose_map(id)
    if coins < MapData.PRICE:
        return false
    var previous_map := selected_map
    coins -= MapData.PRICE
    owned_maps.append(id)
    selected_map = id
    if save_game() != OK:
        coins += MapData.PRICE
        owned_maps.erase(id)
        selected_map = previous_map
        return false
    return true


## 解锁角色，返回是否为新获得。
func unlock(id: String) -> bool:
    if not CHARS.has(id) or owned.has(id):
        return false
    owned.append(id)
    owned.sort_custom(func(a, b): return ORDER.find(a) < ORDER.find(b))
    return true


func owned_count() -> int:
    return owned.size()


func pity_left(banner: String) -> int:
    return maxi(PITY_MAX - int(pity.get(banner, 0)), 0)


func can_pull(count: int = 1) -> bool:
    return coins >= PULL_COST * count


## 抽一次。调用方负责在合适的时机 save_game()。
## 返回 {ok, banner, kind(char/dupe/coins), amount, char, is_new, forced, pity, cost, balance}
func pull(banner: String) -> Dictionary:
    if banner not in WEAPON_BANNERS and not BANNERS.has(banner):
        return {'ok': false, 'reason': 'banner'}
    if coins < PULL_COST:
        return {'ok': false, 'reason': 'coins'}
    coins -= PULL_COST
    total_pulls += 1
    var count := int(pity.get(banner, 0)) + 1
    pity[banner] = count
    var forced := count >= PITY_MAX
    # 1-2 角色（2%），3-6 888（4%），7-12 666（6%），13-20 66（8%），21-100 6（80%）。
    var roll := 1 if forced else randi_range(1, 100)
    var kind := 'coins'
    var amount := 6
    if roll <= 2:
        kind = 'char'
        amount = 0
    elif roll <= 6:
        amount = 888
    elif roll <= 12:
        amount = 666
    elif roll <= 20:
        amount = 66
    var res := {
        'ok': true, 'banner': banner, 'kind': kind, 'amount': amount,
        'char': '', 'is_new': false, 'forced': forced, 'count': count,
        'pity': int(pity.get(banner, 0)), 'cost': PULL_COST, 'balance': coins,
    }
    if kind == 'char' and banner in WEAPON_BANNERS:
        var id: String = FEATURED_WEAPONS.get(banner, wish)
        if randf() >= 0.5:
            var others := STANDARD_WEAPONS.duplicate()
            others.erase(id)
            id = others.pick_random()
        var previous := stars_of(id)
        weapon_stars[id] = mini(5, previous + 1)
        res.merge({'kind': 'weapon', 'weapon': id, 'stars': stars_of(id), 'is_new': previous == 0, 'pity': 0}, true)
        if previous == 5:
            coins += DUPE_COINS
            res.amount = DUPE_COINS
        pity[banner] = 0
        res.balance = coins
    elif kind == 'char':
        var is_new := unlock(banner)
        res['char'] = banner
        res['is_new'] = is_new
        if is_new:
            ranks[banner] = 0
        elif rank_of(banner) < 6:
            ranks[banner] = rank_of(banner) + 1
            res['kind'] = 'paint'
            res['rank'] = ranks[banner]
        else:
            coins += DUPE_COINS
            res['kind'] = 'dupe'
            res['amount'] = DUPE_COINS
        pity[banner] = 0
        res['pity'] = 0
        res['balance'] = coins
    else:
        coins += amount
        res['balance'] = coins
    return res


## 十连要求有足够金币，按抽出顺序结算后一次保存。
func pull_ten(banner: String) -> Array:
    return summon_batch(banner, 10)


func summon_batch(banner: String, count: int) -> Array:
    if (banner not in WEAPON_BANNERS and not BANNERS.has(banner)) or count not in [1, 10] or not can_pull(count):
        return []
    var old_coins := coins
    var old_pulls := total_pulls
    var old_owned := owned.duplicate()
    var old_ranks := ranks.duplicate()
    var old_stars := weapon_stars.duplicate()
    var old_pity := pity.duplicate()
    var results := []
    for i in count:
        results.append(pull(banner))
    if save_game() == OK:
        return results
    coins = old_coins
    total_pulls = old_pulls
    owned = old_owned
    ranks = old_ranks
    weapon_stars = old_stars
    pity = old_pity
    return []


func start_challenge(id: String, chain: bool) -> Error:
    var fee := CHAIN_FEE if chain else SINGLE_FEE
    if not MapData.MAPS.has(id) or not challenge_map.is_empty() or coins < fee:
        return ERR_UNAVAILABLE
    coins -= fee
    var err := save_game()
    if err != OK:
        coins += fee
        return err
    challenge_map = id
    challenge_focus = id
    chain_mode = chain
    err = goto('res://scenes/game.tscn')
    if err != OK:
        challenge_map = ''
        coins += fee
        save_game()
    return err


func finish_challenge(won: bool) -> Error:
    if challenge_map.is_empty():
        return OK
    if won:
        var reward := CHAIN_REWARD if chain_mode else SINGLE_REWARD
        coins += reward
        var err := save_game()
        if err != OK:
            coins -= reward
            return err
    challenge_map = ''
    return OK


func goto(path: String) -> Error:
    get_tree().paused = false
    return get_tree().change_scene_to_file(path)


func finish_run(score: int, dist: int, got: int, defeated_monsters: int = 0) -> void:
    var combat_coins := defeated_monsters * MONSTER_REWARD
    var gained := got * COIN_RATE + combat_coins
    var nb := score > best
    if nb:
        best = score
    coins += gained
    last = {
        'score': score, 'dist': dist, 'coins': got, 'added': gained,
        'rate': COIN_RATE, 'new_best': nb, 'combat_coins': combat_coins,
    }
    save_game()


func style_box(bg: Color, border: Color, radius: int = 12, bw: int = 3) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(bw)
    s.set_corner_radius_all(radius)
    s.content_margin_left = 12.0
    s.content_margin_right = 12.0
    s.content_margin_top = 6.0
    s.content_margin_bottom = 6.0
    return s


func make_button(text: String, min_size: Vector2, accent: Color) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = min_size
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override('font_size', 30)
    b.add_theme_color_override('font_color', Color(1, 0.96, 0.88))
    b.add_theme_stylebox_override('normal', style_box(Color(0.04, 0.09, 0.2, 0.9), accent))
    b.add_theme_stylebox_override('hover', style_box(Color(0.12, 0.2, 0.38, 0.95), accent.lightened(0.35)))
    b.add_theme_stylebox_override('pressed', style_box(accent.darkened(0.45), Color(1, 0.9, 0.5)))
    b.add_theme_stylebox_override('disabled', style_box(Color(0.04, 0.06, 0.11, 0.82), Color(0.3, 0.36, 0.48, 0.9)))
    b.add_theme_color_override('font_disabled_color', Color(0.58, 0.64, 0.76))
    return b


func text_label(text: String, fsize: int, col: Color, pos: Vector2, parent: Node, outline: int = 6) -> Label:
    var l := Label.new()
    l.text = text
    l.position = pos
    l.add_theme_font_size_override('font_size', fsize)
    l.add_theme_color_override('font_color', col)
    l.add_theme_color_override('font_outline_color', Color(0.02, 0.04, 0.1))
    l.add_theme_constant_override('outline_size', outline)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    if parent != null:
        parent.add_child(l)
    return l


func panel_box(parent: Node, pos: Vector2, sz: Vector2, accent: Color, fill: Color = Color(0.03, 0.07, 0.16, 0.85), radius: int = 12, bw: int = 3) -> Panel:
    var p := Panel.new()
    p.position = pos
    p.size = sz
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_theme_stylebox_override('panel', style_box(fill, accent, radius, bw))
    parent.add_child(p)
    return p
