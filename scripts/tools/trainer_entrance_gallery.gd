extends SceneTree
## 遍历全部候选素材的真实渲染定格，用于人工检查切片、脚底锚点、构图与透明边缘。
## godot --path . --script res://scripts/tools/trainer_entrance_gallery.gd -- <输出目录>

const BattleScene = preload("res://scenes/playtest/battle.tscn")
const Catalog = preload("res://scripts/playtest/trainer_catalog.gd")

var _out := "res://previews/trainer_entrance/closeups"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: _out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(896, 640)
	var index := 0
	for entry: Dictionary in Catalog.all():
		index += 1
		var battle: Node = BattleScene.instantiate()
		battle.opponent_trainer_id = String(entry.id)
		root.add_child(battle)
		battle.set_physics_process(false)
		battle.setup(252, 257)
		battle.arena.dusk = index % 2 == 0
		for step in 2:
			await process_frame
		var hold_time: float = 2.08 + float(entry.action_duration) + 0.10
		battle._entrance_time = hold_time
		battle._update_entrance_view()
		for step in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.save_png(_out.path_join("%02d-%s.png" % [int(entry.order), String(entry.id)]))
		battle.queue_free()
		await process_frame
	print("gallery captured ", index, " assets")
	quit(0)

