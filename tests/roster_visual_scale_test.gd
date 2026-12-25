extends SceneTree
const Actor := preload("res://scenes/playtest/fighter.gd")
const Layout := preload("res://scenes/playtest/arena_art.gd")
const Roster := preload("res://scripts/playtest/roster.gd")
const Body := preload("res://scripts/playtest/battle_body_scale.gd")
const V3 := preload("res://scripts/playtest/starter_body_scale.gd")
const Data := preload("res://assets/pokemon/data/roster_visual_metrics.gd")
const Scene := preload("res://scenes/playtest/battle.tscn")
var checks := 0
var failures := 0

func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", msg)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var entries := Roster.all().duplicate()
	entries.append(Roster.get_species(49701))
	entries.append(Roster.get_species(65802))
	var seen := {}
	var protected_count := 0
	var increased := 0
	var retained := 0
	ck(entries.size() == 536, "534 selectable + 2 hidden reference forms")
	for e: Dictionary in entries:
		var key := Roster.playtest_id(e)
		var stem := String(e.get("asset_stem", "%04d" % int(e.id)))
		ck(not seen.has(key), "unique form key %s" % key)
		seen[key] = true
		var result := Body.resolve(e, Actor.ARENA_SPRITE_SCALE)
		var base := V3.resolve(e, Actor.ARENA_SPRITE_SCALE)
		if key in [49701,65802] or V3.REVIEW.has(key):
			protected_count += 1
			ck(not Data.FORMS.has(key) and result == base, "protected V3 form exactly unchanged %s" % key)
			continue
		ck(Data.FORMS.has(key), "real roster form has audited entry %s" % key)
		if not Data.FORMS.has(key): continue
		var row: Dictionary = Data.FORMS[key]
		var factor := float(row.factor)
		ck(is_finite(factor) and factor >= 1.0, "gain finite, no shrink %s" % key)
		ck(row.stem == stem and row.native_w > 0 and row.native_h > 0, "measured actual art stem %s" % key)
		ck(result.is_equal_approx(base * factor) and result.x >= base.x and result.y >= base.y,
				"render texels + body sockets share one gain %s" % key)
		ck(Body.resolve(e,0.9).is_equal_approx(V3.resolve(e,0.9)*factor),
				"no dependence on viewport/time or default scale %s" % key)
		if factor > 1.00001: increased += 1
		else: retained += 1
	ck(protected_count == 74 and Data.FORMS.size() == 462 and increased+retained == 462,
			"full active roster partitioned once")
	var unknown := {"id":25, "form":77, "visual_scale":1.4}
	var bad_key := {"id":25, "form":77, "playtest_id":25, "visual_scale":1.4}
	ck(Body.resolve(bad_key,1.35)==V3.resolve(bad_key,1.35),"alternate form may not reuse its base ID")
	var new_asset := Roster.get_species(25).duplicate()
	new_asset.asset_stem = "0025-new-unaudited-art"
	ck(Body.resolve(unknown,1.35)==V3.resolve(unknown,1.35) and Body.resolve(new_asset,1.35)==V3.resolve(new_asset,1.35),
			"unmeasured alternate form or changed asset stem never inherits old gain")
	var b = Scene.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var team_a:Array[int] = [25,132]
	var team_b:Array[int] = [143,208]
	b.setup_teams(team_a, team_b, Roster.DEFAULT_NATURE)
	b.finish_entrance()
	var actor = b.player
	var foot: Vector2 = actor.position
	var camera: Transform3D = b.world_camera.transform
	for id: int in [25,10,169,208,143,321,384,25]:
		var e := Roster.get_species(id)
		if e.is_empty(): continue
		actor.change_form(e, Roster.stats(e), Roster.loadout(e))
		var gain := Body.resolve(e,Actor.ARENA_SPRITE_SCALE)
		ck(is_equal_approx(actor.atlas_pixel_scale,gain.x) and is_equal_approx(actor.sprite_scale,gain.y), "live form scale reset %s" % id)
		for i in 8:
			actor.facing = Vector2.from_angle(i * PI/4)
			actor.idle_tick = i*9
			actor.refresh_pose(i)
			var size: Vector2 = actor.visual.scale * Layout.GROUND_PROJECTION
			ck(size.is_equal_approx(Vector2.ONE * gain.x), "8-way frame never stretches or changes scale #%s/%s" % [id,i])
			ck((actor.visual.transform * Actor.ANCHOR).length() < 0.001 and actor.position == foot, "same heel and world foot %s" % id)
		b.world_view.sync_fighter(actor)
		var proxy: Sprite3D = b.world_view.sprite_for(actor)
		var origin3: Vector3 = b.world_view.world_point(foot, 0.0)
		var native_span := 32.0
		var on_screen_old: Vector2 = b.world_camera.unproject_position(origin3)
		var on_screen_p: Vector2 = b.world_camera.unproject_position(proxy.position)
		var on_screen_q: Vector2 = b.world_camera.unproject_position(proxy.position + proxy.basis.x*native_span)
		var on_screen_expected: Vector2 = b.world_camera.unproject_position(origin3 + b.world_camera.basis.x*gain.x*native_span)
		ck(proxy.texture == actor.frame and proxy.flip_h == actor.visual.flip_h, "same atlas and direction in 3D %s" % id)
		ck(on_screen_old.distance_to(on_screen_p)<0.01 and absf(on_screen_q.distance_to(on_screen_p)-on_screen_expected.distance_to(on_screen_old))<0.02,
				"2D and floor-safe perspective proxy agree at heel and over 32 atlas pixels #%s" % id)
		ck(b.world_camera.transform==camera and actor.height==0.0,"camera and ground level unchanged %s" % id)
		ck(actor.visual_socket("test",Vector2(10,-32)).is_equal_approx(Vector2(10,-32)*gain.y), "live fallback socket %s" % id)
		if e.has("hydro_muzzle"):
			ck(actor.visual_socket("hydro_muzzle",Vector2.ZERO).is_equal_approx(Vector2(e.hydro_muzzle)*gain.x),"artist-authored socket uses texel scale %s"%id)
		var shot := {"source":actor,"target":b.enemy,"direction":Vector2.RIGHT,"move":Roster.get_move("hyper_voice"),"height":0.0,"position":actor.position}
		b._prepare_ranged_visuals(shot)
		var original_origin: Vector2 = actor.position + Vector2.RIGHT*13.0*Actor.ARENA_SPRITE_SCALE*float(e.get("visual_scale",1))
		ck(Vector2(shot.voice_collision_origin).is_equal_approx(original_origin) and Vector2(shot.voice_origin).is_equal_approx(actor.position + Vector2.RIGHT*13.0*gain.y),
				"visual mouth moves while collision stays original %s" % id)
		var move := {"reach":60.0,"width":28.0}
		ck(b._direction_contact(foot,foot+Vector2.RIGHT*59,Vector2.RIGHT,move) and not b._direction_contact(foot,foot+Vector2.RIGHT*61,Vector2.RIGHT,move),
				"reach unchanged at its actual boundary %s"%id)
		b.enemy.height=23.0
		ck(b._height_contact(actor,b.enemy),"inside original height boundary %s"%id)
		b.enemy.height=25.0
		ck(not b._height_contact(actor,b.enemy),"outside original height boundary %s"%id)
		b.enemy.height=0.0
	b._begin_swap(0,1)
	for i in 100: b._step_swaps()
	var copy = b.player
	ck(copy.species.id == 132 and copy.position.is_equal_approx(foot),"switch to Ditto keeps floor anchor")
	b._copy_form(copy,b.enemy)
	ck(copy.species.id == b.enemy.species.id and is_equal_approx(copy.atlas_pixel_scale,b.enemy.atlas_pixel_scale),"Ditto copies target appearance scale once")
	b._restore_form(copy)
	ck(copy.species.id == 132 and is_equal_approx(copy.atlas_pixel_scale,Body.resolve(Roster.get_species(132),Actor.ARENA_SPRITE_SCALE).x),"outgoing copy restores own scale")
	b.queue_free()
	await process_frame
	print("ROSTER VISUAL SCALE: %d checks, %d failures; %d increased, %d already readable, %d protected." % [checks,failures,increased,retained,protected_count])
	quit(1 if failures else 0)
