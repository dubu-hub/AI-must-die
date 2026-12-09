extends RefCounted
## 地图、编队与小怪行为共用同一份配置。

const PRICE := 2000
const DEFAULT := 'ember'
const ORDER := ['ember', 'lantern', 'snow', 'moon', 'ink']
const MAPS := {
    'ink': {'name':'烟渡砚山','number':'05','difficulty':'普通','rank':2,'speed':480.0,
        'traps':0.2,'enemies':['ink_crab','ink_raven'],'accent':Color('#cc9571'),
        'ground':Color('#344844'),'platform':'墨岸','note':'砚壳冲锋 · 飞墨掠袭'},
    'ember': {
        'name': '赤岩熔谷', 'number': '03', 'difficulty': '入门', 'rank': 1,
        'speed': 440.0, 'traps': 0.18, 'enemies': ['claw', 'crab'],
        'accent': Color('#ffb16c'), 'ground': Color('#886664'),
        'platform': '岩台', 'note': '裂隙伏击 · 岩蟹冲锋',
    },
    'lantern': {
        'name': '晚照灯廊', 'number': '01', 'difficulty': '普通', 'rank': 2,
        'speed': 475.0, 'traps': 0.24, 'enemies': ['spider', 'moth'],
        'accent': Color('#ffd88e'), 'ground': Color('#b18b6b'),
        'platform': '木桥', 'note': '蛛丝垂降 · 飞蛾弧袭',
    },
    'snow': {
        'name': '雪峡松渡', 'number': '02', 'difficulty': '困难', 'rank': 3,
        'speed': 510.0, 'traps': 0.30, 'enemies': ['ferret', 'raven'],
        'accent': Color('#b6efff'), 'ground': Color('#8cb9cc'),
        'platform': '雪台', 'note': '雪貂突进 · 霜鸦俯冲',
    },
    'moon': {
        'name': '月下城楼', 'number': '04', 'difficulty': '挑战', 'rank': 4,
        'speed': 550.0, 'traps': 0.36, 'enemies': ['beast', 'crescent'],
        'accent': Color('#d1d6ff'), 'ground': Color('#657d9f'),
        'platform': '屋檐', 'note': '伏兽冲锋 · 月镖直行',
    },
}

const ENEMIES := {
    'ink_crab': {'name':'砚背蟹','behavior':'charge','size':Vector2(89,58),'count':Vector2i(1,2),'groups':Vector2i(1,2),'spacing':75.0},
    'ink_raven': {'name':'飞墨鸦','behavior':'arc','size':Vector2(80,51),'count':Vector2i(1,1),'groups':Vector2i(1,2),'spacing':75.0},
    'claw': {'name': '裂隙鬼爪', 'behavior': 'emerge', 'size': Vector2(44, 68), 'count': Vector2i(4, 5), 'groups': Vector2i(2, 3), 'spacing': 52.0},
    'crab': {'name': '炉背岩蟹', 'behavior': 'charge', 'size': Vector2(74, 48), 'count': Vector2i(1, 2), 'groups': Vector2i(2, 3), 'spacing': 94.0},
    'spider': {'name': '灯穗蛛', 'behavior': 'descend', 'size': Vector2(58, 48), 'count': Vector2i(3, 4), 'groups': Vector2i(1, 2), 'spacing': 64.0},
    'moth': {'name': '吞灯蛾', 'behavior': 'arc', 'size': Vector2(64, 54), 'count': Vector2i(1, 1), 'groups': Vector2i(3, 4), 'spacing': 0.0},
    'ferret': {'name': '松针雪貂', 'behavior': 'charge', 'size': Vector2(70, 44), 'count': Vector2i(1, 2), 'groups': Vector2i(2, 3), 'spacing': 90.0},
    'raven': {'name': '霜刃鸦', 'behavior': 'arc', 'size': Vector2(70, 48), 'count': Vector2i(1, 1), 'groups': Vector2i(3, 4), 'spacing': 0.0},
    'beast': {'name': '瓦脊伏兽', 'behavior': 'charge', 'size': Vector2(76, 54), 'count': Vector2i(1, 2), 'groups': Vector2i(2, 3), 'spacing': 98.0},
    'crescent': {'name': '月牙镖灵', 'behavior': 'straight', 'size': Vector2(58, 58), 'count': Vector2i(1, 1), 'groups': Vector2i(3, 4), 'spacing': 0.0},
}
