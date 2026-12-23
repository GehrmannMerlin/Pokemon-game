extends SceneTree
const Manager := preload("res://scripts/maps/map_manager.gd")
const ROAD := &"route_111_south"
var m: MapManager
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	m=Manager.new()
	root.add_child(m)
	m.set_physics_process(false)
	if not await m.open_map_at_cell(ROAD,Vector2i(31,18),Vector2i.UP):
		quit(1)
		return
	var rooms := ["entrance","1f","2f","3f","4f","roof","elevator"]
	var doors := [Vector2i(31,18),Vector2i(9,2),Vector2i(12,2),Vector2i(12,2),Vector2i(12,2),Vector2i(12,2),Vector2i(15,6)]
	var landings := [Vector2i(9,15),Vector2i(2,2),Vector2i(2,2),Vector2i(2,2),Vector2i(2,2),Vector2i(9,6),Vector2i(2,5)]
	for i in rooms.size():
		if not _walk(doors[i]):
			push_error("No route to "+rooms[i])
			quit(1)
			return
		if not await _cross(doors[i],Vector2i.UP,"trainer_hill_"+rooms[i],landings[i]):
			quit(1)
			return
	if not await _cross(Vector2i(2,3),Vector2i.UP,"trainer_hill_entrance",Vector2i(17,9)):
		quit(1)
		return
	if not _walk(Vector2i(9,15)) or not _walk(Vector2i(17,9)):
		push_error("Lobby elevator is cut off")
		quit(1)
		return
	if not await _cross(Vector2i(17,9),Vector2i.UP,"trainer_hill_elevator",Vector2i(2,4)):
		quit(1)
		return
	for i in range(6,-1,-1):
		var target: String = "trainer_hill_"+rooms[i-1] if i>0 else String(ROAD)
		if not await _cross(landings[i],Vector2i.DOWN if i in [0,6] else Vector2i.UP,target,doors[i]):
			quit(1)
			return
	print("All 16 crossings passed")
	m.queue_free()
	await process_frame
	quit()

func _cross(cell:Vector2i,dir:Vector2i,id:String,landing:Vector2i) -> bool:
	var hero := m.player
	hero.snap_to_cell(cell,dir)
	if hero.try_move(dir) and is_instance_valid(hero): hero.advance(1.0)
	for frame in 100:
		await process_frame
		if m.current_map_id==StringName(id) and not m.is_transitioning():
			print(id," ",m.get_current_cell())
			return m.get_current_cell()==landing
	push_error("Failed crossing from %s at %s to %s"%[m.current_map_id,cell,id])
	return false

# Walk the actual Normal course, including southbound one-way rails.
func _walk(goal:Vector2i) -> bool:
	var hero := m.player
	var start := hero.cell
	var queue: Array[Vector2i]=[start]
	var parent := {start:start}
	var head := 0
	while head<queue.size() and not parent.has(goal):
		var p := queue[head]
		head+=1
		for d:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
			var next := p+d
			if hero.can_jump(p,d): next=p+d*2
			elif not hero.can_enter(p,next): continue
			if parent.has(next): continue
			var warp := false
			for event in m.current_map_view.map_data.warp_events:
				if next==Vector2i(event.cell.x,event.cell.y): warp=true
			if warp: continue
			parent[next]=p
			queue.append(next)
	if not parent.has(goal): return false
	var path: Array[Vector2i]=[]
	var pos := goal
	while pos!=start:
		path.push_front(pos)
		pos=parent[pos]
	for cell in path:
		if not hero.try_move((cell-hero.cell).sign()): return false
		hero.advance(1.0)
		if hero.cell!=cell: return false
	print("Walked ",path.size()," moves in ",m.current_map_id)
	return true
