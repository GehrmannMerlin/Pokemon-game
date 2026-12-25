extends SceneTree

const Actor = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Body = preload("res://scripts/playtest/starter_body_scale.gd")
const Metrics = preload("res://assets/pokemon/data/starter_body_metrics.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func actor(id: int):
	var e := Roster.get_species(id)
	var f := Actor.new()
	root.add_child(f)
	f.configure(e, Roster.stats(e), Roster.loadout(e), Color.WHITE)
	return f

# Read the actual engine-selected idle atlas, not a guessed filename. The independent
# authoring audit also samples with the real Sprite3D alpha discard threshold (0.18).
func native_height(f) -> float:
	var image: Image = f.idle.get_image()
	var measurements: Array[int] = []
	for row in 8:
		for col in range(image.get_width() / Actor.CELL):
			var tile := image.get_region(Rect2i(col*128,row*128,128,128))
			var bounds := tile.get_used_rect()
			if not bounds.has_area(): return -1
			measurements.append(bounds.size.y)
	measurements.sort()
	var n := measurements.size()
	return 0.5 * (measurements[(n-1)/2]+measurements[n/2])

func measured(f) -> float:
	return float(f.visual.scale.y) * Layout.GROUND_PROJECTION.y

# Measure real side-facing right idle frame used in fixed-camera review. Alpha<0.18
# is discarded by Sprite3D; a 128px transparent frame is not a 128px body.
func side_shape_px(f) -> Vector2:
	var tile: Image = f.idle.get_image().get_region(Rect2i(0, 6*128, 128, 128))
	var bounds := Rect2i()
	for y in 128:
		for x in 128:
			if tile.get_pixel(x,y).a >= 0.18:
				var pt := Rect2i(x,y,1,1)
				bounds = pt if not bounds.has_area() else bounds.merge(pt)
	# 73 opaque native pixels at 1.512 = reference Ash's 36.079px screenshot.
	return Vector2(bounds.size) * measured(f) * (36.079/(73.0*1.512))

func run() -> void:
	var reference = actor(65802)
	var ref_px := native_height(reference)
	ck(is_equal_approx(measured(reference),1.512) and ref_px==74.0, "unchanged Ash actual atlas and transform")
	var units_per_m: float = ref_px * measured(reference) / 1.5
	var ids: Array = Metrics.ROWS.keys()
	ck(ids.size()==72,"exactly 72 normal roster starters")
	ids.append(49701)
	# V3 is a uniform multiplier on V2 for each species. Check against actual atlases.
	var finals := [3,6,9,154,157,160,254,257,260,389,392,395,
		497,500,503,652,655,658,724,727,730,812,815,818,49701]
	var grown_count := 0
	var first_extent := 0.0
	var middle_extent := 0.0
	var early_count := 0
	var final_count := 0
	for id: int in ids:
		var f = actor(id)
		var row: Vector3 = Metrics.ROWS[int(f.species.id)]
		var native := native_height(f)
		var height_u: float = native * measured(f)
		ck(native==row.y,"actual selected atlas height #%s" % id)
		var old: float = Actor.ARENA_SPRITE_SCALE*float(f.species.get("visual_scale",1))
		var base_texel := old
		var base_socket := old
		if finals.has(id):
			ck(int(f.species.get("stage",0))==3,"final evolution confirmed #%s"%id)
			base_texel = units_per_m * row.x / 10.0 / row.z
			base_socket = base_texel * row.y/74.0
			final_count += 1
		else:
			ck(int(f.species.get("stage",0)) in [1,2],"early/middle evolution confirmed #%s"%id)
			early_count += 1
		var gain: float = f.atlas_pixel_scale/base_texel
		var side := side_shape_px(f)
		var extent := maxf(side.y, side.x*0.82)
		ck(gain>=0.99999,"no shrink vs V2 #%s"%id)
		ck(is_equal_approx(f.sprite_scale/base_socket,gain),"body and source-authored anchors use same multiplier #%s"%id)
		if gain>1.0001: grown_count+=1
		var stage := int(f.species.stage)
		if stage==1:
			ck(extent>=22.95 and extent<=27.1,"small readable silhouette #%s"%id)
			first_extent=extent
		elif stage==2:
			ck(extent>=29.90 and extent<=38.1 and extent>first_extent+1.0,"mid-stage readable, visibly larger than first #%s"%id)
			middle_extent=extent
		elif id!=49701:
			ck(extent>=36.0 and extent>middle_extent+1.0,"final silhouette exceeds intermediate #%s"%id)
		if id in [6,160,389,497,818,49701]:
			ck(is_equal_approx(gain,1.0),"already-readable final exact V2 #%s"%id)
		match id:
			816: ck(absf(side.y-24.0)<0.06,"Sobble approximately 24px rather than under 20")
			817: ck(absf(side.y-30.0)<0.06,"Drizzile approximately 30px")
			818: ck(absf(side.y-44.964)<0.06,"Inteleon exactly retained")
			156: ck(side.x<39.5 and side.y<24 and extent>=29.9,"horizontal Quilava not stretched into a tall vertical silhouette")
		ck((f.visual.transform * Actor.ANCHOR).length() < 0.01, "unchanged foot anchor #%s" % id)
		print("METRIC ",id," ",row.x," ",native," ",row.z," ",old," ",f.atlas_pixel_scale," ",f.sprite_scale," ",height_u)
		var sg: float = f.atlas_pixel_scale
		for dir in 8:
			f.facing = Vector2.from_angle(dir*PI/4.0)
			f.idle_tick = dir * 9
			f.refresh_pose(dir)
			ck(is_equal_approx(measured(f),sg),"facing/breath scale stable #%s" % id)
			ck(is_equal_approx(f.visual.scale.x * Layout.GROUND_PROJECTION.x,sg),"aspect preserved #%s" % id)
		f.moving=true;f.walked=27.0;f.refresh_pose(42)
		ck(f.frame.atlas==f.walk and is_equal_approx(measured(f),sg),"walk retains same base scale #%s" % id)
		ck(f.position==Vector2.ZERO and is_zero_approx(f.height),"pose never moves combat coordinates #%s" % id)
		ck(f.visual_socket("test-no-socket", Vector2(10,-32)).is_equal_approx(Vector2(10,-32)*f.sprite_scale),"generic VFX socket #%s"%id)
		if f.species.has("hydro_muzzle"):
			ck(f.visual_socket("hydro_muzzle",Vector2.ZERO).is_equal_approx(Vector2(f.species.hydro_muzzle)*sg),"authored atlas pixel socket #%s"%id)
		f.free()
	ck(early_count==48 and final_count==25,"48 early/mid, 24 finals and 1 shiny assessed")
	ck(grown_count>=48 and grown_count<73,"majority enlarged; approved references remain steady")
	ck(Body.resolve(Roster.get_species(497),1.35).is_equal_approx(Body.resolve(Roster.get_species(49701),1.35)),"shiny serpent identical geometry")
	# The frozen V3 baseline still leaves all non-starters untouched. The live battle resolver
	# now adds their independently reviewed gains; see roster_visual_scale_test.gd.
	ck(Body.resolve({"id":6,"form":99,"visual_scale":1.7},1.35).is_equal_approx(Vector2.ONE * 2.295),"future nonstandard form not captured by normal dex ID")
	var untouched := 0
	for e: Dictionary in Roster.all():
		if ids.has(Roster.playtest_id(e)): continue
		var baseline := Actor.ARENA_SPRITE_SCALE * float(e.get("visual_scale",1))
		ck(Body.resolve(e,Actor.ARENA_SPRITE_SCALE).is_equal_approx(Vector2(baseline,baseline)),"V3 base transform only #%s"%Roster.playtest_id(e))
		untouched+=1
	print("legacy nonstarter baselines checked: ",untouched)
	reference.free()
	var b=Battle.instantiate()
	root.add_child(b); b.set_physics_process(false)
	var team: Array[int] = [658,816]
	var enemy_team: Array[int] = [389]
	b.setup_teams(team,enemy_team,Roster.DEFAULT_NATURE)
	b.finish_entrance()
	var f=b.player
	f.ability_id=210
	b._begin_mega_evolution()
	var key=InputEventKey.new(); key.pressed=true; key.physical_keycode=KEY_E
	for i in 500:
		if not b.is_mega_evolving(): break
		b._unhandled_key_input(key)
		b._step_mega_evolution()
	ck(Roster.playtest_id(f.species)==65802 and is_equal_approx(measured(f),1.512),"actual battle bond transforms to unchanged Ash")
	var foot:Vector2=f.position
	b._begin_swap(0,1)
	for i in 100: b._step_swaps()
	ck(b.player.species.id==816 and absf(side_shape_px(b.player).y-24.0)<0.06,"real swap to readable Sobble without old smaller atlas scale")
	ck(b.player.position.is_equal_approx(foot),"same swap landing")
	var mover=b.player
	var h:Dictionary={"source":mover,"target":b.enemy,"direction":Vector2.RIGHT,"move":Roster.get_move("hyper_voice"),"height":0.0,"position":mover.position}
	b._prepare_ranged_visuals(h)
	ck(Vector2(h.voice_collision_origin).is_equal_approx(mover.position+Vector2.RIGHT*13.0*Actor.ARENA_SPRITE_SCALE),"Hyper Voice retains old authoritative contact origin")
	ck(not Vector2(h.voice_collision_origin).is_equal_approx(h.voice_origin) and Vector2(h.voice_origin).is_equal_approx(mover.position+Vector2.RIGHT*13*mover.sprite_scale),"enlarged middle/early rendered mouth follows new body, not collision")
	var hf:Dictionary={"source":b.enemy,"target":mover,"direction":Vector2.LEFT,"move":Roster.get_move("hyper_voice"),"height":0.0,"position":b.enemy.position}
	b._prepare_ranged_visuals(hf)
	ck(Vector2(hf.voice_collision_origin).is_equal_approx(b.enemy.position+Vector2.LEFT*13.0*Actor.ARENA_SPRITE_SCALE),"final evolution Hyper Voice collision unchanged")
	ck(not Vector2(hf.voice_collision_origin).is_equal_approx(hf.voice_origin),"final evolution V1 mouth stays calibrated")
	var m := {"reach":60.0,"width":28.0}
	ck(b._direction_contact(mover.position,mover.position+Vector2.RIGHT*59,Vector2.RIGHT,m) and not b._direction_contact(mover.position,mover.position+Vector2.RIGHT*61,Vector2.RIGHT,m),"reach unchanged either side of boundary")
	b.queue_free()
	await process_frame
	print("starter_body_scale: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
