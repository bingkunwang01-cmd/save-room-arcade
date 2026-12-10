extends SceneTree
func _initialize() -> void:
	var map=load("res://scripts/ward_map.gd").new()
	var remaining=map.books.duplicate()
	var current: Vector3i=map.entry
	var distance=0.0
	var stair_seconds=0.0
	while not remaining.is_empty():
		var best=INF
		var chosen=0
		var chosen_path=PackedInt64Array()
		for i in range(remaining.size()):
			var b=remaining[i]
			var route=map.path(current,b.cell)
			var cost=0.0
			for j in range(1,route.size()):
				cost+=map.TILE if map.key(route[j]).y==map.key(route[j-1]).y else 14.0
			if cost<best:best=cost;chosen=i;chosen_path=route
		for j in range(1,chosen_path.size()):
			if map.key(chosen_path[j]).y==map.key(chosen_path[j-1]).y:distance+=map.TILE
			else:stair_seconds+=3
		current=remaining[chosen].cell;remaining.remove_at(chosen)
	var exit_route=map.path(current,map.entry)
	for j in range(1,exit_route.size()):
		if map.key(exit_route[j]).y==map.key(exit_route[j-1]).y:distance+=map.TILE
		else:stair_seconds+=3
	print("Unopposed greedy route: ",snappedf(distance,0.1)," metres, ",snappedf((distance/4.4+stair_seconds)/60,0.1)," minutes before exploration/turning/chases")
	map=null;quit()
