extends RefCounted

var game
var records: Array = []
var remaining := 120.0
var haste := 0.0
var bodies := {}

func _init(owner_game):
	game = owner_game

func clear_visuals():
	for body in bodies.values():
		if is_instance_valid(body):
			body.hide()
			body.queue_free()
	bodies.clear()
	game.world.interactables = game.world.interactables.filter(func(item): return item.kind != "prize_balloon")

func reset():
	clear_visuals()
	records.clear()
	remaining = 120.0
	haste = 0.0

func tick(dt: float):
	haste = maxf(0, haste - dt)
	if records.size() >= 2: return
	remaining -= dt
	if remaining > 0: return
	remaining = 120.0
	var choices = game.map.books.filter(func(b): return b.cell.y == game.floor_index and not records.any(func(r): return int(r.id) == b.id))
	if choices.is_empty(): return
	var book = choices[game.arcade.rng.randi_range(0, choices.size()-1)]
	records.append({"id":book.id, "floor":game.floor_index, "x":book.cell.x, "z":book.cell.z})
	rebuild()

func rebuild():
	clear_visuals()
	for r in records:
		if int(r.floor) != game.floor_index: continue
		var center = game.map.world(Vector3i(int(r.x),int(r.floor),int(r.z))) + Vector3.UP*1.65
		var body = Node3D.new()
		game.world.add_child(body)
		body.position = center
		bodies[int(r.id)] = body
		var colors = [Color("fb4775"), Color("ffcf54"), Color("43dfdf")]
		for i in range(3):
			var orb = MeshInstance3D.new()
			var mesh = SphereMesh.new()
			mesh.radius = .23
			mesh.height = .58
			mesh.radial_segments = 12
			mesh.rings = 6
			orb.mesh = mesh
			var material = StandardMaterial3D.new()
			material.albedo_color = colors[i]
			material.emission_enabled = true
			material.emission = colors[i]*.32
			orb.material_override = material
			body.add_child(orb)
			orb.position = Vector3((i-1)*.24,.16 if i==1 else 0.0,0)
			var string = MeshInstance3D.new()
			var thread = CylinderMesh.new()
			thread.top_radius = .009
			thread.bottom_radius = .009
			thread.height = .55
			string.mesh = thread
			body.add_child(string)
			string.position = orb.position - Vector3.UP*.51
		game.world.interactables.append({"kind":"prize_balloon","id":int(r.id),"pos":center})

func shot(origin: Vector3, direction: Vector3, limit: float) -> bool:
	var chosen := -1
	for id in bodies:
		var center: Vector3 = bodies[id].position
		var t = (center-origin).dot(direction)
		if t > 0 and t < limit and center.distance_to(origin+t*direction) < .48:
			chosen = id
			limit = t
	return pop(chosen) if chosen >= 0 else false

func pop(id: int) -> bool:
	if not bodies.has(id) or game.arcade.cursed: return false
	records = records.filter(func(r): return int(r.id) != id)
	rebuild()
	var message: String
	match game.arcade.rng.randi_range(0,3):
		0:
			haste = 60
			message = game.text("DOUBLE SPEED · 60s","移动速度翻倍 · 60秒")
		1:
			game.arcade.grape_left = maxf(180,game.arcade.grape_left)
			message = game.text("ENEMY MAP · 180s","敌情地图 · 180秒")
		2:
			var count := 0
			for kind in ["ordinary","special"]:
				for b in game.map.books:
					if (b.kind in ["blue","red"]) != (kind=="special") or game.collected.has(b.id): continue
					game.collected.append(b.id)
					if game.world.book_nodes.has(b.id):
						game.world.book_nodes[b.id].queue_free()
						game.world.book_nodes.erase(b.id)
					count += 1
					if count == 20: break
				if count == 20: break
			game.arcade.on_book()
			game.threats.check_threshold()
			message = game.text("+%d BOOKS","+%d 本书") % count
			if game.collected.size()==150: message += game.text(" · RETURN TO ENTRANCE"," · 返回入口")
		3:
			game.frozen = maxf(30,game.frozen)
			message = game.text("ALL ENEMIES FROZEN · 30s","全体怪物冻结 · 30秒")
	game.notify(message)
	game.sound("reveal",-7)
	game.save_run()
	return true

