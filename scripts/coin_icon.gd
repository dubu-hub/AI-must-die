extends Control
## 纯代码绘制的金币图标，召唤结果、仓库余额等界面共用。

var radius: float = 18.0
var tint: Color = Color(1.0, 0.76, 0.2)


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
    var c := size * 0.5
    var r: float = minf(radius, minf(size.x, size.y) * 0.5)
    if r <= 0.0:
        return
    draw_circle(c, r, tint.darkened(0.18))
    draw_circle(c, r * 0.88, tint)
    draw_arc(c, r, 0.0, TAU, 40, Color(1.0, 0.95, 0.62), maxf(2.0, r * 0.1))
    draw_arc(c, r * 0.62, 0.0, TAU, 30, tint.darkened(0.28), maxf(1.5, r * 0.07))
    draw_circle(c, r * 0.4, Color(1.0, 0.9, 0.48))
