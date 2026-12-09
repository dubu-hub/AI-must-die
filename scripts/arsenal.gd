extends RefCounted

const AXE := 'grok_axe'
const ITEMS := {
    'milkfrog': ['金嗓子', '蛙鸣回响', '奶蛙张口长鸣，金色音波飞向远处的目标。', 24, 5.0],
    'whale': ['回潮鲸锚', '推锚叠潮', '锚头合拢两股水流，向前推出一道叠浪。', 22, 5.0],
    'claude': ['葵印裁页书', '翻页寄印', '带着葵印的书页折成尖角，沿浅弧飞出。', 18, 4.0],
    'gpt': ['银翼星梭', '三轨合星', '三片飞羽展开，在前方交汇成一道银白星芒。', 25, 5.5],
    'doubao': ['赤练环刀', '撩刀回锋', '环首短刀向上撩起，红绦卷出一弯刀光。', 16, 3.5],
    'grok': ['绯缎晚钟', '递腕鸣铃', '轻叩铃舌，三段金弧送出同一道声波。', 20, 4.5],
    AXE: ['交锋双刃斧', '交刃斩', '挥动双刃，向前斩出交错的金色弧光。', 26, 5.5],
    'hornet': ['苍白蜂钢织针', '穿丝投针', '将环首织针沿着银丝掷出，刺穿前方的目标。', 24, 5.0],
}

static func owner_of(id: String) -> String:
    return 'grok' if id == AXE else id

static func damage(id: String, stars: int) -> int:
    return roundi(ITEMS[id][3] * (1.0 + 0.25 * (clampi(stars, 1, 5) - 1)))

static func texture(id: String) -> Texture2D:
    return load('res://assets/weapons/%s.png' % id)
