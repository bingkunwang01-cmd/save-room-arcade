extends RefCounted
## Three distinct braided mazes with irregular wards and shared pursuit graph.
const REVISION: int = 3
const W: int = 37
const TILE: float = 3.6
const DIRS = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
var grids: Array = []
var books: Array = []
var stairs: Array = []
var graph := AStar3D.new()
var entry := Vector3i(17, 0, 35)
var rooms: Array = []
var junctions: Array = []
var ammo: Array=[]
var barriers: Array=[]
var cabinets: Array=[]
var vents: Array=[]
var vent_cells: Array=[{},{},{}]
var clown_graph := AStar3D.new()
var side_rooms: Array=[]
var room_doors: Array=[]
var partitions: Dictionary={}
var puddles: Array=[]
var vaults: Array=[]
var rng := RandomNumberGenerator.new()
var secret: Dictionary={}

func _init() -> void:
	rng.seed = 1502026
	for f in range(3):
		var cells: Dictionary = generate_floor(f)
		# Up and down stairwells have distinct landings on the middle floor.
		var required=[Vector2i(3,3),Vector2i(33,26)] if f==0 else ([Vector2i(3,3),Vector2i(33,26),Vector2i(3,10),Vector2i(33,33)] if f==1 else [Vector2i(3,10),Vector2i(33,33)])
		for landing in required:
			for dx in range(-1,2):
				for dz in range(-1,2):cells[landing+Vector2i(dx,dz)]=true
		if f==0:
			for z in range(31,37):cells[Vector2i(entry.x,z)]=true
		grids.append(cells)
		var forks: Array=[]
		for cell in cells:
			var degree=0
			for d in DIRS:
				if cells.has(cell+d):degree+=1
			if degree>=3:forks.append(Vector3i(cell.x,f,cell.y))
		junctions.append(forks)
		for cell in cells:
			var key := Vector3i(cell.x,f,cell.y)
			graph.add_point(id(key), Vector3(cell.x*TILE,f*42.0,cell.y*TILE))
	for f in range(3):
		for cell in grids[f]:
			for d in DIRS:
				if grids[f].has(cell+d): graph.connect_points(id(Vector3i(cell.x,f,cell.y)),id(Vector3i(cell.x+d.x,f,cell.y+d.y)),true)
	for f in range(2):
		var landings = [Vector2i(3,3),Vector2i(33,26)] if f==0 else [Vector2i(3,10),Vector2i(33,33)]
		for c in landings:
			var a := Vector3i(c.x,f,c.y)
			var b := Vector3i(c.x,f+1,c.y)
			graph.connect_points(id(a),id(b),true)
			stairs.append({"a":a,"b":b})
	var candidates: Array = []
	for f in range(3):
		var pool: Array = grids[f].keys()
		shuffle(pool)
		var chosen: Array = []
		for cell in pool:
			var key := Vector3i(cell.x,f,cell.y)
			if stair_at(key) != null: continue
			if f == 0 and cell.distance_to(Vector2i(entry.x,entry.z)) < 4: continue
			var nearby := false
			for p in chosen:
				if cell.distance_to(p) < 2.6: nearby = true; break
			if nearby: continue
			chosen.append(cell)
			candidates.append(key)
			if chosen.size() == 50: break
	for i in range(candidates.size()):
		var kind := "normal"
		if i == 26 or i == 117: kind = "blue"
		if i == 76: kind = "red"
		books.append({"id":i,"cell":candidates[i],"kind":kind})
	generate_features()
	generate_side_rooms()
	connect_stair_landings()
	generate_puddles()
	generate_vaults()
	generate_secret()
	build_clown_graph()

func generate_secret() -> void:
	# An annex beyond the north boundary preserves every original cell and book ID.
	var x=17
	for candidate in range(10,28):
		if grids[0].has(Vector2i(candidate,1)):x=candidate;break
	var cells: Array=[Vector2i(x,0)]
	for dx in range(-1,2):
		for z in range(-3,0):cells.append(Vector2i(x+dx,z))
	secret={"outer":Vector3i(x,0,1),"inner":Vector3i(x,0,0),"center":Vector3i(x,0,-2),"cells":cells,"door":Vector3(x*TILE,0,TILE*.5),"book":Vector3(x*TILE,0,-TILE*2.4)}
	for cell in cells:
		grids[0][cell]=true;var c=Vector3i(cell.x,0,cell.y);graph.add_point(id(c),world(c))
	for cell in cells:
		for d in DIRS:
			if grids[0].has(cell+d):graph.connect_points(id(Vector3i(cell.x,0,cell.y)),id(Vector3i(cell.x+d.x,0,cell.y+d.y)),true)

func secret_lock(locked: bool) -> void:
	var a=id(secret.outer);var b=id(secret.inner)
	for nav in [graph,clown_graph]:
		if not nav.has_point(a) or not nav.has_point(b):continue
		if locked and nav.are_points_connected(a,b):nav.disconnect_points(a,b,true)
		elif not locked and not nav.are_points_connected(a,b):nav.connect_points(a,b,true)

func generate_vaults() -> void:
	var random := RandomNumberGenerator.new();random.seed=707181
	var pool: Array=grids[2].keys();pool.sort_custom(func(a,b):return a.x+a.y*W<b.x+b.y*W)
	for j in range(pool.size()-1,0,-1):
		var k=random.randi_range(0,j);var value=pool[j];pool[j]=pool[k];pool[k]=value
	for cell in pool:
		var c=Vector3i(cell.x,2,cell.y);var p=world(c);var blocked=false;var neighbors: Array=[]
		for d in DIRS:
			if grids[2].has(cell+d):neighbors.append(d)
		if neighbors.size()!=2 or neighbors[0]+neighbors[1]!=Vector2i.ZERO:continue
		for book in books:
			if book.cell==c:blocked=true
		for item in ammo:
			if item.cell==c:blocked=true
		for stair in stairs:
			for landing in [stair.a,stair.b]:
				if landing.y==2 and p.distance_to(world(landing))<11:blocked=true
		for board in barriers:
			if board.cell.y==2 and p.distance_to(world(board.cell))<8:blocked=true
		for cabinet in cabinets:
			if cabinet.floor==2 and p.distance_to(cabinet.front)<5:blocked=true
		for vent in vents:
			if vent.floor!=2:continue
			for mouth in vent.mouths:
				if p.distance_to(world(Vector3i(mouth.outer.x,2,mouth.outer.y)))<5:blocked=true
		for existing in vaults:
			if p.distance_to(existing.pos)<13:blocked=true
		if blocked:continue
		var axis=Vector3.RIGHT if neighbors[0].x!=0 else Vector3.BACK
		vaults.append({"id":"vault_%d"%vaults.size(),"floor":2,"cell":c,"pos":p,"axis":axis,"height":.95+random.randf()*.12,"depth":.9,"kind":"boxes" if vaults.size()%2==0 else "barricade"})
		if vaults.size()==8:break

func generate_puddles() -> void:
	var random := RandomNumberGenerator.new();random.seed=606150
	var pool: Array=grids[1].keys()
	pool.sort_custom(func(a,b):return a.x+a.y*W<b.x+b.y*W)
	for j in range(pool.size()-1,0,-1):
		var k=random.randi_range(0,j);var value=pool[j];pool[j]=pool[k];pool[k]=value
	for c in pool:
		var p=world(Vector3i(c.x,1,c.y));var blocked=false
		for stair in stairs:
			for landing in [stair.a,stair.b]:
				if landing.y==1 and p.distance_to(world(landing))<9:blocked=true
		for door in room_doors:
			if p.distance_to(door.pos)<4:blocked=true
		for cabinet in cabinets:
			if cabinet.floor==1 and p.distance_to(cabinet.front)<3:blocked=true
		for barrier in barriers:
			if barrier.cell.y==1 and p.distance_to(world(barrier.cell))<2.5:blocked=true
		for existing in puddles:
			if p.distance_to(existing.pos)<12:blocked=true
		if blocked:continue
		p+=Vector3(random.randf_range(-.2,.2),0,random.randf_range(-.2,.2))
		puddles.append({"pos":p,"radii":Vector2(random.randf_range(1.15,1.5),random.randf_range(.85,1.25)),"yaw":random.randf_range(0,TAU),"seed":random.randf()})
		if puddles.size()==24:break

func local_component(start: Vector2i,f: int) -> Dictionary:
	var found: Dictionary={start:true};var queue: Array=[start];var index=0
	while index<queue.size():
		var c: Vector2i=queue[index];index+=1
		for d in DIRS:
			var next=c+d
			if grids[f].has(next) and not found.has(next) and not partition_between(Vector3i(c.x,f,c.y),Vector3i(next.x,f,next.y)):
				found[next]=true;queue.append(next)
	return found

func connect_stair_landings() -> void:
	# Repair isolated stamped landings after book/feature generation so their
	# IDs remain compatible with existing saves.
	for f in range(3):
		var visited: Dictionary={};var core: Dictionary={}
		for cell in grids[f]:
			if visited.has(cell):continue
			var component=local_component(cell,f);visited.merge(component)
			if component.size()>core.size():core=component
		for link in stairs:
			var c: Vector3i=link.a if link.a.y==f else link.b
			if c.y!=f or core.has(Vector2i(c.x,c.z)):continue
			var start=Vector2i(c.x,c.z);var queue: Array=[start];var parent: Dictionary={start:start};var index=0;var end=start
			while index<queue.size():
				var current: Vector2i=queue[index];index+=1
				if core.has(current):end=current;break
				for d in DIRS:
					var next=current+d
					if next.x<1 or next.y<1 or next.x>=W-1 or next.y>=W-1 or vent_cells[f].has(next) or parent.has(next):continue
					parent[next]=current;queue.append(next)
			while end!=start:
				grids[f][end]=true;end=parent[end]
			grids[f][start]=true;core=local_component(start,f)
		for cell in grids[f]:
			var c=Vector3i(cell.x,f,cell.y)
			if not graph.has_point(id(c)):graph.add_point(id(c),Vector3(cell.x*TILE,f*42.0,cell.y*TILE))
		for cell in grids[f]:
			var c=Vector3i(cell.x,f,cell.y)
			for d in DIRS:
				var next=Vector3i(cell.x+d.x,f,cell.y+d.y)
				if grids[f].has(cell+d) and not partition_between(c,next):graph.connect_points(id(c),id(next),true)

func landing_exit(c: Vector3i) -> Vector3:
	var best=-1;var direction=Vector3.FORWARD
	for d in DIRS:
		var next=Vector3i(c.x+d.x,c.y,c.z+d.y)
		if not graph.has_point(id(next)) or graph.is_point_disabled(id(next)) or not graph.are_points_connected(id(c),id(next)):continue
		var degree=graph.get_point_connections(id(next)).size()
		if degree>best:best=degree;direction=Vector3(d.x,0,d.y)
	return direction

func generate_features() -> void:
	var reserved: Dictionary={}
	for b in books:reserved[b.cell]=true
	for f in range(3):
		var pool: Array=grids[f].keys();shuffle(pool)
		var ammunition: Array=[]
		for p in pool:
			var c := Vector3i(p.x,f,p.y)
			if reserved.has(c) or stair_at(c)!=null:continue
			if f==0 and p.distance_to(Vector2i(entry.x,entry.z))<4:continue
			var near=false
			for other in ammunition:
				if p.distance_to(other)<9:near=true
			if near:continue
			ammunition.append(p);reserved[c]=true;ammo.append({"id":ammo.size(),"cell":c})
			if ammunition.size()==3:break
		# Only close passages with a proven alternate route. Every book and stair
		# remains reachable while the boards are intact.
		var count=0
		for p in pool:
			var c := Vector3i(p.x,f,p.y)
			if reserved.has(c) or stair_at(c)!=null:continue
			if f==0 and p.distance_to(Vector2i(entry.x,entry.z))<6:continue
			var neighbors: Array=[]
			for d in DIRS:
				if grids[f].has(p+d):neighbors.append(p+d)
			if neighbors.size()!=2 or neighbors[0]+neighbors[1]!=p*2:continue
			graph.set_point_disabled(id(c),true)
			var a := Vector3i(neighbors[0].x,f,neighbors[0].y)
			var b := Vector3i(neighbors[1].x,f,neighbors[1].y)
			if graph.get_id_path(id(a),id(b)).is_empty():graph.set_point_disabled(id(c),false);continue
			barriers.append({"id":barriers.size(),"cell":c,"along_x":neighbors[0].x!=neighbors[1].x});reserved[c]=true;count+=1
			if count==3:break
		for i in range(mini(4,rooms[f].size())):
			var room=rooms[f][i]
			var p := Vector3(room.cell.x*TILE+room.half.x*TILE-0.75,0,room.cell.y*TILE-room.half.y*TILE+0.9)
			cabinets.append({"id":"cab_%d_%d"%[f,i],"floor":f,"pos":p,"front":p+Vector3(-0.65,1.1,0),"yaw":PI/2})
		generate_vents(f)

func apply_barriers(broken: Array) -> void:
	for b in barriers:
		graph.set_point_disabled(id(b.cell),not broken.has(b.id))
		if clown_graph.has_point(id(b.cell)):clown_graph.set_point_disabled(id(b.cell),not broken.has(b.id))

func edge_key(a: Vector3i,b: Vector3i) -> String:
	return "%d:%d"%[mini(id(a),id(b)),maxi(id(a),id(b))]

func partition_between(a: Vector3i,b: Vector3i) -> bool:
	return partitions.has(edge_key(a,b))

func door_between(a: Vector3i,b: Vector3i):
	for door in room_doors:
		if (door.a==a and door.b==b) or (door.a==b and door.b==a):return door
	return null

func generate_side_rooms() -> void:
	# Reuse the empty south-west corner on F2. Existing book IDs and all
	# original features stay stable for save compatibility.
	var old_cells: Dictionary=grids[1].duplicate()
	var specs=[{"x":1,"z":29,"inner":Vector2i(2,30),"outer":Vector2i(3,30),"title":"RECORDS OFFICE"},{"x":1,"z":33,"inner":Vector2i(2,34),"outer":Vector2i(3,34),"title":"RECOVERY ROOM"},{"x":6,"z":33,"inner":Vector2i(6,34),"outer":Vector2i(5,34),"title":"STERILE STORE"}]
	for z in range(29,36):grids[1][Vector2i(4,z)]=true
	for x in range(4,10):grids[1][Vector2i(x,29)]=true
	for i in range(specs.size()):
		var spec=specs[i];var cells: Array=[]
		for x in range(spec.x,spec.x+2):
			for z in range(spec.z,spec.z+3):
				var c=Vector2i(x,z);cells.append(c);grids[1][c]=true
		grids[1][spec.outer]=true
		var a=Vector3i(spec.inner.x,1,spec.inner.y);var b=Vector3i(spec.outer.x,1,spec.outer.y)
		var door={"id":"room_door_%d"%i,"a":a,"b":b,"pos":(world(a)+world(b))*.5,"yaw":atan2(float(b.x-a.x),float(b.z-a.z)),"title":spec.title}
		room_doors.append(door);side_rooms.append({"id":i,"floor":1,"cells":cells,"door":door,"title":spec.title,"center":Vector3((spec.x+.5)*TILE,0,(spec.z+1)*TILE)})
		for cell in cells:
			for d in DIRS:
				if not grids[1].has(cell+d) or cells.has(cell+d):continue
				var ca=Vector3i(cell.x,1,cell.y);var cb=Vector3i(cell.x+d.x,1,cell.y+d.y)
				if edge_key(ca,cb)!=edge_key(a,b):partitions[edge_key(ca,cb)]=true
	for cell in grids[1]:
		var c=Vector3i(cell.x,1,cell.y)
		if not graph.has_point(id(c)):graph.add_point(id(c),Vector3(c.x*TILE,42,c.z*TILE))
	for cell in grids[1]:
		var c=Vector3i(cell.x,1,cell.y)
		for d in DIRS:
			var next=Vector3i(cell.x+d.x,1,cell.y+d.y)
			if grids[1].has(cell+d) and not partition_between(c,next):graph.connect_points(id(c),id(next),true)
		if not old_cells.has(cell) and graph.get_point_connections(id(c)).size()>=3:junctions[1].append(c)
	# Three ordinary books give the new rooms a reason to explore.
	for i in range(3):
		books[[55,63,89][i]].cell=Vector3i(specs[i].x,1,specs[i].z+1)

func build_clown_graph() -> void:
	for n in graph.get_point_ids():clown_graph.add_point(n,graph.get_point_position(n))
	for n in graph.get_point_ids():
		for next in graph.get_point_connections(n):clown_graph.connect_points(n,next,true)
	for f in range(3):
		for cell in vent_cells[f]:
			var c=Vector3i(cell.x,f,cell.y);clown_graph.add_point(id(c),Vector3(c.x*TILE,f*42,c.z*TILE))
		for cell in vent_cells[f]:
			var c=Vector3i(cell.x,f,cell.y)
			for d in DIRS:
				var next=Vector3i(cell.x+d.x,f,cell.y+d.y)
				if clown_graph.has_point(id(next)) and duct_connected(cell,cell+d,f):clown_graph.connect_points(id(c),id(next),true)
	apply_barriers([])

func clown_cell(p: Vector3,f: int) -> Vector3i:
	var c=cell_at(p,f)
	if clown_graph.has_point(id(c)) and not clown_graph.is_point_disabled(id(c)):return c
	return nearest(p,f)

func generate_vents(f: int) -> void:
	var walls: Array=[]
	for x in range(2,W-2):
		for z in range(2,W-2):
			var p := Vector2i(x,z)
			if not grids[f].has(p) and inside(p,f):walls.append(p)
	shuffle(walls)
	var count=0
	for start in walls:
		if vent_cells[f].has(start):continue
		var entries: Array=[]
		for d in DIRS:
			if grids[f].has(start+d):entries.append(start+d)
		if entries.is_empty():continue
		var entry_cell: Vector2i=entries[0]
		var queue: Array=[start];var parents: Dictionary={start:start};var depth: Dictionary={start:1}
		var end=null
		var exit_cell := Vector2i.ZERO
		var qi=0
		while qi<queue.size() and end==null:
			var p: Vector2i=queue[qi];qi+=1
			if depth[p]>=3:
				for d in DIRS:
					if grids[f].has(p+d) and (p+d).distance_to(entry_cell)>=5:end=p;exit_cell=p+d;break
			if depth[p]>=8:continue
			for d in DIRS:
				var next: Vector2i=p+d
				if inside(next,f) and not grids[f].has(next) and not vent_cells[f].has(next) and not parents.has(next):parents[next]=p;depth[next]=depth[p]+1;queue.append(next)
		if end==null:continue
		var cells: Array=[end]
		while cells.back()!=start:cells.append(parents[cells.back()])
		cells.reverse()
		var vent_id="vent_%d_%d"%[f,count]
		var mouths: Array=[{"inner":cells[0],"outer":entry_cell},{"inner":cells.back(),"outer":exit_cell}]
		for p in cells:
			vent_cells[f][p]=vent_id
		vents.append({"id":vent_id,"floor":f,"cells":cells,"mouths":mouths});count+=1
		if count==3:break

func duct_connected(a: Vector2i,b: Vector2i,f: int) -> bool:
	if vent_cells[f].has(a) and vent_cells[f].has(b):return vent_cells[f][a]==vent_cells[f][b]
	for vent in vents:
		if vent.floor!=f:continue
		for mouth in vent.mouths:
			if (mouth.inner==a and mouth.outer==b) or (mouth.inner==b and mouth.outer==a):return true
	return false

func inside(p: Vector2i,f: int) -> bool:
	if p.x<1 or p.y<1 or p.x>W-2 or p.y>W-2:return false
	if f==0 and p.x>=29 and p.y<=5:return false
	if f==1 and p.x<=7 and p.y>=29:return false
	if f==2 and ((p.x<=5 and p.y<=7) or (p.x>=31 and p.y>=31)):return false
	return true

func shuffle(items: Array) -> void:
	for j in range(items.size()-1,0,-1):
		var k: int=rng.randi_range(0,j)
		var temp=items[j];items[j]=items[k];items[k]=temp

func generate_floor(f: int) -> Dictionary:
	var cells: Dictionary={}
	var start := Vector2i(17,17)
	var stack: Array=[start]
	var visited: Dictionary={start:true}
	cells[start]=true
	# Random-depth passages form winding routes rather than repeating ward blocks.
	while not stack.is_empty():
		var current: Vector2i=stack.back()
		var choices: Array=[]
		for d in DIRS:
			var next: Vector2i=current+d*2
			if inside(next,f) and not visited.has(next):choices.append(d)
		if choices.is_empty():stack.pop_back();continue
		var direction: Vector2i=choices[rng.randi_range(0,choices.size()-1)]
		var next: Vector2i=current+direction*2
		cells[current+direction]=true;cells[next]=true;visited[next]=true;stack.append(next)
	# Connect selected branches into loops so four pursuers can flank and escape
	# routes still exist. Preserve plenty of blind corners and short dead ends.
	var links: Array=[]
	for x in range(2,W-2):
		for z in range(2,W-2):
			var p := Vector2i(x,z)
			if not inside(p,f) or cells.has(p):continue
			var horizontal: bool=cells.has(p+Vector2i.LEFT) and cells.has(p+Vector2i.RIGHT)
			var vertical: bool=cells.has(p+Vector2i.UP) and cells.has(p+Vector2i.DOWN)
			if horizontal!=vertical:links.append(p)
	shuffle(links)
	for i in range(mini(links.size(),[72,78,75][f])):cells[links[i]]=true
	# Asymmetrically placed treatment rooms break up the corridor texture.
	var candidates: Array=visited.keys();shuffle(candidates)
	var ward_rooms: Array=[]
	for center in candidates:
		if center.x<4 or center.y<4 or center.x>W-5 or center.y>W-5:continue
		var near=false
		for r in ward_rooms:
			if center.distance_to(r.cell)<7:near=true;break
		if near:continue
		var half := Vector2i(2 if rng.randf()<0.5 else 1,1 if rng.randf()<0.5 else 2)
		for x in range(center.x-half.x,center.x+half.x+1):
			for z in range(center.y-half.y,center.y+half.y+1):cells[Vector2i(x,z)]=true
		ward_rooms.append({"cell":center,"half":half})
		if ward_rooms.size()==7:break
	rooms.append(ward_rooms)
	return cells

func id(c: Vector3i) -> int:
	if c.y==0 and c.z<0:return 7000+(c.z+4)*W+c.x
	return c.y*W*W+c.z*W+c.x

func key(n: int) -> Vector3i:
	if n>=7000:return Vector3i((n-7000)%W,0,(n-7000)/W-4)
	return Vector3i(n%W,n/(W*W),(n/W)%W)

func world(c: Vector3i) -> Vector3:
	return Vector3(c.x*TILE,0,c.z*TILE)

func cell_at(p: Vector3, f: int) -> Vector3i:
	return Vector3i(roundi(p.x/TILE),f,roundi(p.z/TILE))

func nearest(p: Vector3, f: int) -> Vector3i:
	var c := cell_at(p,f)
	if graph.has_point(id(c)) and not graph.is_point_disabled(id(c)): return c
	var best := c
	var dist := INF
	for tile in grids[f]:
		var v := Vector3i(tile.x,f,tile.y)
		if graph.is_point_disabled(id(v)):continue
		var d := world(v).distance_squared_to(p)
		if d < dist: best=v;dist=d
	return best

func path(a: Vector3i,b: Vector3i) -> PackedInt64Array:
	if not graph.has_point(id(a)) or not graph.has_point(id(b)): return PackedInt64Array()
	return graph.get_id_path(id(a),id(b))

func stair_at(c: Vector3i):
	for s in stairs:
		if s.a == c: return s.b
		if s.b == c: return s.a
	return null

func can_see(a: Vector3i,b: Vector3i) -> bool:
	if a.y != b.y: return false
	var d := Vector2(b.x-a.x,b.z-a.z)
	var steps: int = maxi(absi(b.x-a.x),absi(b.z-a.z))*3
	for i in range(steps+1):
		var t: float = float(i)/maxi(steps,1)
		var p := Vector2i(roundi(a.x+d.x*t),roundi(a.z+d.y*t))
		if not grids[a.y].has(p): return false
	return true

func distances_from(c: Vector3i) -> Dictionary:
	var start: int=id(c)
	var distances: Dictionary={start:0}
	var queue: Array=[start];var index=0
	while index<queue.size():
		var n: int=queue[index];index+=1
		for next in graph.get_point_connections(n):
			if not graph.is_point_disabled(next) and not distances.has(next):distances[next]=distances[n]+1;queue.append(next)
	return distances
