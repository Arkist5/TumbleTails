extends RefCounted
## A candle for each chapter. Both players protect the same cake.
## Returning a wish lights a wick once per shower, even if the other
## player was the one who fell. The last flame cannot be revived.

const COUNT := 5
const SPACE := 227.
const WAX := Color("ff6c81")
const SHADOW := Color("6379a3")
const FLAME := Color("ffae3c")
const TIPS := Color("ffffc9")

var lit := COUNT
var saved := 0
var _spent := false
var changed_at := -INF
var _slot := -1


func reset() -> void:
	lit = COUNT
	saved = 0
	_spent = false
	changed_at = -INF
	_slot = -1


func shower() -> void:
	_spent = false


func lose(time: float) -> void:
	if lit>0:
		lit -= 1
		_slot = lit
		changed_at = time


func wish(time: float) -> bool:
	if _spent or lit<=0 or lit>=COUNT:
		return false
	_spent = true
	_slot = lit
	changed_at = time
	lit += 1
	saved += 1
	return true


func draw(c: Hud, time: float) -> void:
	var box := Rect2((c.size.x-SPACE)*.5-506.,27.,SPACE-13.,78.)
	var warning := lit==1
	c.plate(box,Color("722b52") if warning else Look.DEEP)
	var middle := box.get_center()
	for i in COUNT:
		var pos := middle+Vector2((i-2)*37.,.0)
		var t := time-changed_at if i==_slot else INF
		var on := i<lit
		if t<.62 and on:
			c.draw_arc(pos,12.+t*45.,.0,TAU,30,Color(Look.TEAL,.95*(1.-t/.62)),3.,true)
		var bright := WAX if on else SHADOW
		var wick := pos+Vector2(0.,-4.)
		c.draw_line(wick,wick+Vector2(0.,6.),Look.CREAM if on else SHADOW,4.,true)
		c.draw_style_box(Look.box(bright,5,0),Rect2(pos+Vector2(-9.,1.),Vector2(18.,27.)))
		for k in 2:
			var mark := pos+Vector2(-8.,11.+11.*k)
			c.draw_line(mark,mark+Vector2(16.,-7.),Look.CREAM if on else Color("8092b6"),5.,true)
		if on:
			var beat := time*6.+i*1.31
			var reach := (1.5+.75*sin(time*6.)) if warning else 1.
			if t<.5:
				reach += 1.25*sin(PI*t/.5)
			var base := wick-Vector2(0.,8.)
			var peak := base+Vector2(sin(beat)*3.4,-13.-(2.13+1.34*sin(beat+.31))*reach)
			var edge := PackedVector2Array([base+Vector2(-9.,.0),base+Vector2(-7.,-6.),
					peak,base+Vector2(7.,-6.),base+Vector2(9.,.0)])
			c.draw_colored_polygon(edge,FLAME)
			c.draw_circle(base,9.,FLAME,true,-1.,true)
			c.draw_circle(base+Vector2(0.,1.),5.,TIPS,true,-1.,true)
			c.draw_line(base+Vector2(0.,1.),base.lerp(peak,.461),TIPS,4.,true)
		elif t<.84:
			for k in 3:
				var age := clampf(t*1.54-k*.13,.0,1.)
				var puff := wick+Vector2(5.*sin(7.*age),-5.-25.*age)
				c.draw_circle(puff,2.+3.*age,Color(Look.FOAM,.67*(1.-age)),true,-1.,true)
