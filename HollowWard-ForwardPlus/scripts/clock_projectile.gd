extends RigidBody3D
signal landed
var landing_queued=false
func _init() -> void:
	mass=.24;continuous_cd=true;contact_monitor=true;max_contacts_reported=6
	collision_layer=0;collision_mask=5
	var material := PhysicsMaterial.new();material.bounce=.18;material.friction=.9;physics_material_override=material
	var collision := CollisionShape3D.new();var sphere := SphereShape3D.new();sphere.radius=.16;collision.shape=sphere;add_child(collision)
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if landing_queued:return
	for i in range(state.get_contact_count()):
		var normal=state.transform.basis*state.get_contact_local_normal(i)
		if normal.y>.45:
			landing_queued=true;call_deferred("announce_landing");return
func announce_landing() -> void:landed.emit()
