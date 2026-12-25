extends "res://tests/followup_field_runtime_test.gd"
## Godot X11/GL test: samples the rendered HUD in the old spinner footprint.
## -- --baseline expects the legacy arc. Optional --out=/path saves real frames.
const MARKERS := {"leech_seed": Color("#82ee85"), "fire_spin": Color("#f5a950"), "whirlpool": Color("#f5a950")}
var dump_dir := ""

func _run()->void:
	if DisplayServer.get_name()=="headless":
		print("SKIP INDICATOR_VISUAL: needs a rendering display (X11/GL), not the headless dummy.")
		quit(0)
		return
	var baseline := "--baseline" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):dump_dir=arg.substr(6)
	if not dump_dir.is_empty():DirAccess.make_dir_recursive_absolute(dump_dir)
	root.size=Vector2i(896,640)
	await process_frame
	for k:String in MARKERS:
		var b=fixture(k)
		var t=b.enemy
		var f=b.player
		f.hp-=220
		var key := "寄生种子" if k=="leech_seed" else "束缚"
		var hp0:int=t.hp
		var prev:int=f.hp
		var applied:=-1
		for ti in 720:
			advance(b,[0] if ti==0 else [])
			if applied<0 and t.effects.has(key):applied=b.frame_number
			if applied<0:continue
			var age:int=b.frame_number-applied
			if age in [83,102,615]:
				ck(b._field_moves.attached[t][key].id==CASES[k][1],k+" world art is bound")
				var center:Vector2=b.world_view.screen_point(t.position,t.height+50.0*t.sprite_scale)+Vector2(0,23) if k=="leech_seed" else b.world_view.screen_point(t.bind_position,0)
				center=b.hud.get_global_transform_with_canvas()*center
				var img:Image=await _frame(b)
				var pixels:=_ring_pixels(img,center,14 if k=="leech_seed" else 28,MARKERS[k])
				ck(pixels>12 if baseline else pixels<=4,"%s frame %d legacy arc pixels %d" % [k,age,pixels])
				print("VISUAL ",k," age=",age," old_arc_pixels=",pixels," center=",center," target=",b.world_view.screen_point(t.position,t.height+24.0*t.sprite_scale)," hp=",t.hp," user=",f.hp)
				if not dump_dir.is_empty():ck(img.save_png(dump_dir.path_join(k+"_"+str(age)+".png"))==OK,"write snapshot")
			if age==102:
				var target_px:Vector2=b.world_view.screen_point(t.position,t.height+8.0)
				var painted:Image=await _frame(b)
				b._status_overlay.hide()
				var bare:Image=await _frame(b)
				b._status_overlay.show()
				var n:=_painted_pixels(painted,bare,Rect2i(Vector2i(target_px)-Vector2i(48,42),Vector2i(96,68)))
				ck(n>=18,k+" textured idle art remains on target, changed pixels="+str(n))
				print("IDLE_ART ",k," pixels=",n)
			if age==615:break
		ck(applied>=0 and t.hp<hp0,k+" residual damage")
		if k=="leech_seed":ck(f.hp>prev,"real seed healing")
		dispose(b)
	# Other binding moves without dedicated art keep their original cue, even
	# when this target simultaneously has a dedicated seed attachment.
	var b=fixture("leech_seed")
	var t=b.enemy
	cast(b,"leech_seed")
	t.effects["束缚"]=600
	t.bind_position=t.position+Vector2(0,50)
	var old_center:Vector2=b.hud.get_global_transform_with_canvas()*b.world_view.screen_point(t.bind_position,0)
	var img:Image=await _frame(b)
	ck(_ring_pixels(img,old_center,28,MARKERS.fire_spin)>12,"generic bind cue retained independent of seed")
	dispose(b)
	# Allow the audio mixer to release the last scene's stopped playback.
	await create_timer(0.35).timeout
	print("INDICATOR_VISUAL ",checks," checks; ",failures," failures; baseline=",baseline)
	quit(1 if failures else 0)

func _frame(b)->Image:
	b._sync_view()
	b.hud.refresh()
	# When manually advancing simulation in the fixture, let the real-time
	# impact flash finish normally before measuring the underlying HUD.
	for i in 12:
		if not b.impact_beat.visible:break
		await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _ring_pixels(img:Image,center:Vector2,r:int,tint:Color)->int:
	var count:=0
	for y in range(int(center.y)-r-3,int(center.y)+r+4):
		for x in range(int(center.x)-r-3,int(center.x)+r+4):
			if absf(Vector2(x+.5,y+.5).distance_to(center)-r)>2.8:continue
			var col:=img.get_pixel(x,y)
			if maxi(absi(col.r8-tint.r8),maxi(absi(col.g8-tint.g8),absi(col.b8-tint.b8)))<=3:count+=1
	return count


func _painted_pixels(a:Image,b:Image,roi:Rect2i)->int:
	var count:=0
	for y in range(roi.position.y,roi.end.y):
		for x in range(roi.position.x,roi.end.x):
			var c:=a.get_pixel(x,y)
			var d:=b.get_pixel(x,y)
			if maxi(absi(c.r8-d.r8),maxi(absi(c.g8-d.g8),absi(c.b8-d.b8)))>12:count+=1
	return count
