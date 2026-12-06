extends CharacterBody3D
var capsule: CapsuleShape3D
var shape_node: CollisionShape3D
var crawling=false
var standing_height=2.0
var standing_radius=.78
func _init(kind: String="orb") -> void:
	collision_layer=0;collision_mask=0;safe_margin=.01
	if kind=="clown":standing_height=2.3;standing_radius=.55
	elif kind=="shadow":standing_height=2.2;standing_radius=.62
	capsule=CapsuleShape3D.new();capsule.radius=standing_radius;capsule.height=standing_height
	shape_node=CollisionShape3D.new();shape_node.shape=capsule;shape_node.position.y=standing_height*.5;add_child(shape_node)
func set_crawling(value: bool) -> void:
	crawling=value;capsule.radius=.36 if value else standing_radius;capsule.height=.82 if value else standing_height;shape_node.position.y=capsule.height*.5
func can_raise_head(exclude: Array) -> bool:
	var standing := CapsuleShape3D.new();standing.radius=standing_radius;standing.height=standing_height
	var query := PhysicsShapeQueryParameters3D.new();query.shape=standing;query.transform=Transform3D(Basis.IDENTITY,global_position+Vector3.UP*standing_height*.5);query.collision_mask=1;query.exclude=exclude;query.margin=.01
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
func sweep(motion: Vector3) -> void:
	if motion.length_squared()<.0000001:return
	var hit=move_and_collide(motion,false,.01)
	if hit:
		var slide=hit.get_remainder().slide(hit.get_normal());slide.y=0
		if slide.length_squared()>.000001:move_and_collide(slide,false,.01)
