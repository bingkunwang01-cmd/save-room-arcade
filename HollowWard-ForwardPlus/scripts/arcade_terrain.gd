extends RefCounted
var game
var opened=false
var original_grids: Array=[]
var original_graph: AStar3D
var original_clown: AStar3D
var original_partitions: Dictionary={}
func _init(g) -> void:
	game=g;original_grids=game.map.grids.duplicate(true);original_graph=copy_nav(game.map.graph);original_clown=copy_nav(game.map.clown_graph);original_partitions=game.map.partitions.duplicate(true)
func copy_nav(source: AStar3D) -> AStar3D:
	var result=AStar3D.new()
	for n in source.get_point_ids():result.add_point(n,source.get_point_position(n));result.set_point_disabled(n,source.is_point_disabled(n))
	for n in source.get_point_ids():
		for other in source.get_point_connections(n):result.connect_points(n,other,true)
	return result
func reset() -> void:
	if not opened:return
	game.world.layout_grids=[]
	opened=false;game.map.grids=original_grids.duplicate(true);game.map.graph=copy_nav(original_graph);game.map.clown_graph=copy_nav(original_clown);game.map.partitions=original_partitions.duplicate(true)
	if game.worm:game.worm.build_nav()
	if game.arcade and game.arcade.extra_worm:game.arcade.extra_worm.build_nav()
func open_interior() -> void:
	if opened:return
	game.world.layout_grids=original_grids
	opened=true;game.map.grids=original_grids.duplicate(true);game.map.partitions={}
	# Retain the outermost corridor envelope and duct shells; remove internal maze walls.
	for f in range(3):
		for x in range(2,game.map.W-2):
			for z in range(2,game.map.W-2):
				var c=Vector2i(x,z)
				if not game.map.inside(c,f):continue
				var protected=game.map.vent_cells[f].has(c)
				for d in game.map.DIRS:
					if game.map.vent_cells[f].has(c+d):protected=true
				if not protected:game.map.grids[f][c]=true
	game.map.graph=AStar3D.new()
	for f in range(3):
		for cell in game.map.grids[f]:
			var c=Vector3i(cell.x,f,cell.y);game.map.graph.add_point(game.map.id(c),game.map.world(c)+Vector3.UP*f*42)
	for f in range(3):
		for cell in game.map.grids[f]:
			for d in game.map.DIRS:
				if game.map.grids[f].has(cell+d):game.map.graph.connect_points(game.map.id(Vector3i(cell.x,f,cell.y)),game.map.id(Vector3i(cell.x+d.x,f,cell.y+d.y)),true)
	for stair in game.map.stairs:game.map.graph.connect_points(game.map.id(stair.a),game.map.id(stair.b),true)
	game.map.clown_graph=AStar3D.new();game.map.build_clown_graph();game.map.apply_barriers(game.survival.broken);game.map.secret_lock(not game.secret_room.opened);game.enemy_motion.point_cache.clear()
	if game.worm:game.worm.build_nav()
	if game.arcade.extra_worm:game.arcade.extra_worm.build_nav()
