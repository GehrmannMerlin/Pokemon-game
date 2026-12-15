extends "res://scenes/story/sunlit_town.gd"

const INK := Color("45465c")
const IVORY := Color("e6e4ce")
const STEEL := Color("9699ab")
const WOOD := Color("936b52")
const GOLD := Color("c7a232")
const LEAF := Color("60bd52")
const PAPER := Color("fffefa")

func _box(p:Vector3,size:Vector3,tint:Color,face:=Rect2()) -> void:
	var a := p-size*.5
	var b := a+Vector3.RIGHT*size.x
	var c := b+Vector3.BACK*size.z
	var d := a+Vector3.BACK*size.z
	var h := Vector3.UP*size.y
	var white := Rect2(221,1,1,1)
	_patch(white,a+h,b+h,c+h,d+h,tint)
	_patch(white,b+h,a+h,a,b,tint.darkened(.2))
	_patch(white,a+h,d+h,d,a,tint.darkened(.12))
	_patch(white,c+h,b+h,b,c,tint.darkened(.22))
	_patch(white,d,c,b,a,tint.darkened(.35))
	if face.has_area(): _patch(face,d+h,c+h,c,d)
	else: _patch(white,d+h,c+h,c,d,tint.darkened(.09))
