extends RefCounted

const COLORS := {"electric":Color("#ffcc28"),"grass":Color("#4ce873"),"fairy":Color("#ffa1cd"),"psychic":Color("#c780ff")}

static func draw(c: CanvasItem, floor_rect: Rect2, field, frame: int) -> void:
	var key: String = field.kind
	var hue: Color = COLORS[key]
	var t: float = (frame-field.start_frame)/60.0
	var fade := 1.0
	var center := floor_rect.get_center()
	var r := floor_rect.grow(-56)
	c.draw_rect(floor_rect,Color(hue,0.32*fade))
	for i in 12:
		c.draw_rect(floor_rect.grow(-i*4),Color(hue,fade*0.32*(1-i/12.0)),false,4)
	if key == "psychic":
		for i in 4:
			var phase := fposmod(t*0.17+i*0.25,1)
			c.draw_set_transform(center,0,Vector2(1,0.59))
			c.draw_arc(Vector2.ZERO,phase*740+1,0,TAU,112,Color(hue.lightened(0.5),sin(PI*phase)*0.85*fade),5)
		c.draw_set_transform(Vector2.ZERO)
	for i in 108:
		var phase := fposmod(i*0.618+t*(0.78 if key=="electric" else 0.24),1)
		var a := sin(phase*PI)*fade
		var p := r.position+r.size*Vector2(fposmod(i*0.754877+0.13,1),fposmod(i*0.56984+0.27,1))
		var ink := Color(hue.lightened(0.68),a*0.9)
		match key:
			"electric":
				if i%3 == 0:
					var v := Vector2.from_angle(i*4.7+floor(t*5+i)*0.25)
					var n := v.orthogonal()
					var path := PackedVector2Array([p-v*44,p-v*15+n*7,p-v*4-n*8,p+v*9+n*6,p+v*44])
					c.draw_polyline(path,Color(hue,0.5*a),14)
					c.draw_polyline(path,ink,4.5)
					c.draw_line(path[2],p+v*13-n*21,ink,3.2)
				else:
					c.draw_rect(Rect2(p,Vector2.ONE*(2+4*a)),ink)
			"grass":
				var wind := sin(t*2+p.x*0.014)*5
				for j in range(-1,2):
					var tip := p+Vector2(j*17+wind,-23-8*cos(i+j))
					c.draw_colored_polygon(PackedVector2Array([p-Vector2(7,0),tip,p+Vector2(7,0)]),Color(Color("#259449") if j else hue,a*0.9))
					c.draw_line(p,tip,ink,2.6)
				p += Vector2(wind*4,-50*phase)
				c.draw_set_transform(p,t+i,Vector2(1,0.42))
				c.draw_circle(Vector2.ZERO,11,Color(hue.lightened(0.38),a))
				c.draw_line(Vector2(-6,0),Vector2(6,0),ink,1.3)
				c.draw_set_transform(Vector2.ZERO)
			"fairy":
				p += Vector2(24*sin(t+i),-30*phase)
				c.draw_set_transform(p,0,Vector2(1,0.21))
				for j in 6:
					c.draw_circle(Vector2.ZERO,135-j*17,Color(Color("#ffe4fa"),0.085*a))
				c.draw_set_transform(p,i+t,Vector2.ONE)
				for j in 4:
					c.draw_circle(Vector2.from_angle(j*PI/2)*6,5.0,ink)
				c.draw_set_transform(Vector2.ZERO)
			"psychic":
				var d := 4+14*a
				var diamond := PackedVector2Array([p-Vector2(0,d),p+Vector2(d*0.6,0),p+Vector2(0,d),p-Vector2(d*0.6,0),p-Vector2(0,d)])
				c.draw_polyline(diamond,Color(hue,0.45*a),6)
				c.draw_polyline(diamond,ink,3.6)
				if i%4 == 0:
					c.draw_arc(p,18+22*phase,t+i,t+i+4,24,ink,2)
