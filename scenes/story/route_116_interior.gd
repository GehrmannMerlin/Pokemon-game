extends "res://scenes/story/oldale_interior.gd"
## Texture and furniture bounds come from the 10×9 rest-house plan, not
## the 12×9 Briney cabin. Two tables, five cushions and a centred exit.
const TATAMI_GOLD := Color("d5c54a")
const OCHRE := Color("bdac52")
const POST := Color("ad8c41")
const NAVY := Color("414a6a")
const WALNUT := Color("ac8b39")

func _prepare_art() -> void:
	super()
	for u in [56,88]:
		for z in range(-7,7):
			for x in range(-7,7):
				if Vector2(x+.5,z+.5).length()>5.8:
					art.set_pixel(u+x,16+z,Color.TRANSPARENT)

func _shell() -> void:
	_box(Vector3(5,-.19,5),Vector3(10.4,.35,8.34),BEECH)
	for z in range(1,9):
		for x in 10:
			var sample := Vector2(4,3) if x>0 else Vector2(0,3)
			if z==2: sample.y = 2
			if z>=7: sample = Vector2(x,z)
			if z==8 and x in [4,5]: sample.x = 6
			_top(Rect2(sample*16,Vector2(16,16)),x,z,1,1,0)
	_top(Rect2(64,128,32,16),4,8,2,1,.015)
	_box(Vector3(5,.031,7.08),Vector3(10,.062,.17),TATAMI_GOLD)
	for x in [2,8]:
		_box(Vector3(x,.04,9.06),Vector3(4,.10,.18),TATAMI_GOLD)
	_box(Vector3(5,-.055,9.11),Vector3(2,.135,.24),POST)
	_box(Vector3(5,1.38,.79),Vector3(10.4,2.76,.47),TATAMI_GOLD)
	for x in 10:
		_strip(Rect2(66,9,13,14),x+.002,.996,Vector2(2.48,1.028),Vector2(.48,1.028))
	_box(Vector3(5,.23,1.052),Vector3(10,.46,.104),POST)
	_box(Vector3(5,.47,1.071),Vector3(10,.058,.12),Color("83ac4a"))
	_box(Vector3(5,2.59,.85),Vector3(10.42,.21,.62),Color("d5b483"))
	_box(Vector3(5,2.76,.83),Vector3(10.47,.13,.65),PAPER)
	for x: float in [.15,9.85]:
		_box(Vector3(x,1.34,1.16),Vector3(.36,2.68,.31),POST,Rect2(1,4,6,31))
		_box(Vector3(x,2.68,1.19),Vector3(.42,.15,.4),TATAMI_GOLD)
		_box(Vector3(x,.18,1.185),Vector3(.42,.34,.43),BEECH)
	for x: float in [-.105,10.105]:
		_box(Vector3(x,.22,5.57),Vector3(.24,.44,6.89),TATAMI_GOLD)
		_box(Vector3(x,.46,5.57),Vector3(.26,.083,6.89),BEECH)
		for i in 3:
			var h := 2.62-i*.61
			_box(Vector3(x,h*.5,1.13+.34*i),Vector3(.24,h,.35),POST)
			_box(Vector3(x,h,1.13+.34*i),Vector3(.27,.09,.36),TATAMI_GOLD)

func _house() -> void:
	for x: float in [3.5,5.5]:
		var p := Vector3(x,1.70,1.033)
		var uv := Vector2(x*16,16)
		for i in 16:
			var theta := i*TAU/16
			var a := Vector3(cos(theta),sin(theta),0)
			var b := Vector3(cos(theta+TAU/16),sin(theta+TAU/16),0)
			var lip := p+Vector3.BACK*.052
			_patch(SOLID,p+a*.391,p+b*.391,lip+b*.362,lip+a*.362,BEECH)
			_patch(SOLID,lip+a*.37,lip+b*.37,lip+b*.341,lip+a*.341,LEMON if i<8 else OCHRE)
		_strip(Rect2(uv-Vector2(6,6),Vector2(12,12)),x-.357,.714,Vector2(2.057,1.077),Vector2(1.343,1.077))
	_group("Portholes")
	_box(Vector3(1.75,.92,1.57),Vector3(1.42,1.84,.76),WALNUT,Rect2(17,17,23,23))
	_box(Vector3(1.75,1.89,1.57),Vector3(1.47,.14,.85),PINE)
	for j in 3:
		for dx: float in [-.39,0,.39]:
			_box(Vector3(1.75+dx,.51+j*.39,1.99),Vector3(.085,.075,.079),TATAMI_GOLD)
	_box(Vector3(8,1.02,1.57),Vector3(1.91,2.04,.78),WALNUT,Rect2(113,17,30,24))
	_box(Vector3(8,2.06,1.57),Vector3(1.99,.15,.87),LACQUER)
	_box(Vector3(8,1.25,1.975),Vector3(.076,1.3,.074),BEECH)
	_box(Vector3(8,.68,1.975),Vector3(1.86,.08,.075),POST)
	_group("Cabinets")
	_table_at(2)
	_group("LeftDining",Rect2(1.11,3.28,1.78,.88))
	_table_at(8)
	_group("RightDining",Rect2(7.11,3.28,1.78,.88))
	for position: Vector2i in [Vector2i(0,4),Vector2i(3,5),Vector2i(6,5),Vector2i(9,4),Vector2i(9,5)]:
		var p := Vector3(position.x+.5,0,position.y+.5)
		seats[position] = true
		_bevel(p+Vector3.UP*.165,Vector3(.87,.33,.82),BEECH,.14)
		_bevel(p+Vector3.UP*.35,Vector3(.82,.165,.79),TATAMI_GOLD,.15)
		_top(Rect2(position.x*16+3,position.y*16+5,10,8),position.x+.18,position.y+.23,.64,.54,.437)
	_group("Cushions")

func _table_at(x: float) -> void:
	for dx: float in [-.73,.73]:
		for z: float in [4.25,5.75]:
			_box(Vector3(x+dx,.39,z),Vector3(.14,.78,.14),BEECH)
	_box(Vector3(x,.72,5),Vector3(1.66,.18,1.62),BEECH)
	_bevel(Vector3(x,.89,5),Vector3(1.77,.20,1.75),OCHRE,.105)
	_top(Rect2((x-1)*16+4,68,10,11),x-.75,4.22,1.5,1.56,.992)
	_bevel(Vector3(x+.19,1.127,4.93),Vector3(.34,.28,.34),LILAC,.10)
	_bevel(Vector3(x+.19,1.268,4.93),Vector3(.24,.029,.24),NAVY,.077)
	_box(Vector3(x+.40,1.134,4.93),Vector3(.15,.12,.07),PEARL)
