extends Node
class_name HunterSight

const RANGE := 12.5
const HALF_ANGLE := deg_to_rad(42.0)
const CROUCH_RAY := 0.79
const STANDING_RAY := 1.53
const RAY_COUNT := 129
const CONE_SHADER := preload("res://scenes/player/sight_cone.gdshader")

var character: CharacterBody3D
var spotted := false
var _cone: MeshInstance3D
var _material: ShaderMaterial
var _limits := PackedFloat32Array()
var _ray := PhysicsRayQueryParameters3D.new()

func _init(player: CharacterBody3D) -> void:
	character = player
	_ray.collision_mask = 1
	_ray.hit_from_inside = true

func exposed(target: CharacterBody3D) -> bool:
	var offset := target.global_position - character.global_position
	offset.y = 0.0
	if offset.length_squared() > RANGE * RANGE or character.model.global_basis.z.dot(offset) < cos(HALF_ANGLE) * offset.length():
		return false
	var height := CROUCH_RAY if target.is_crouching or not target.dash_collider.disabled else STANDING_RAY
	_ray.from = character.global_position + Vector3.UP * height
	_ray.to = target.global_position + Vector3.UP * height
	return character.space.intersect_ray(_ray).is_empty()

func _physics_process(_delta: float) -> void:
	if not character.is_hunter:
		return
	var hunting: bool = GameState.game_state == GameState.State.STARTED and not character.is_stunned
	var hiding := GameState.game_state == GameState.State.HIDING
	var local_hunter: bool = character.is_local_player()
	for target: CharacterBody3D in get_tree().get_nodes_in_group("players"):
		if target == character:
			continue
		if target.is_local_player():
			target.sight.spotted = character.can_see_hider(target)
		var escaped := GameState.escaped_peer_ids.has(target.peer_id)
		target.is_concealed = false
		if (hunting or hiding) and target.is_crouching and not target.is_dead and not escaped:
			_ray.from = target.global_position + Vector3.UP * CROUCH_RAY
			_ray.to = _ray.from + (character.global_position - target.global_position).limit_length(1.35)
			var cover: Dictionary = character.space.intersect_ray(_ray)
			if not cover.is_empty():
				target.is_concealed = true
				target.pose.cover_normal = cover.normal
		if local_hunter:
			target.visible = not escaped and not hiding and (GameState.game_state != GameState.State.STARTED or hunting and exposed(target))
	if local_hunter and hunting and not GameState.portal_cinematic_active and DisplayServer.get_name() != "headless":
		if _cone == null:
			_create_cone()
		_project_cone()
	elif _cone != null:
		_cone.hide()

func _create_cone() -> void:
	_limits.resize(RAY_COUNT)
	_material = ShaderMaterial.new()
	_material.shader = CONE_SHADER
	_material.set_shader_parameter("radius", RANGE)
	_material.set_shader_parameter("half_angle", HALF_ANGLE)
	var volume := BoxMesh.new()
	volume.size = Vector3(2.0 * RANGE * sin(HALF_ANGLE), 0.60, RANGE)
	_cone = MeshInstance3D.new()
	_cone.name = "Sight"
	_cone.mesh = volume
	_cone.material_override = _material
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.top_level = true
	add_child(_cone)

func _project_cone() -> void:
	var origin := character.global_position
	_ray.from = origin + Vector3.UP * 0.1
	_ray.to = origin + Vector3.DOWN * 3.0
	var floor_hit: Dictionary = character.space.intersect_ray(_ray)
	if floor_hit.is_empty():
		_cone.hide()
		return
	_cone.show()
	origin.y = floor_hit.position.y
	var facing: Basis = character.model.global_basis.orthonormalized()
	_cone.global_transform = Transform3D(facing, origin + facing.z * RANGE * 0.5)
	_ray.from = origin + Vector3.UP * CROUCH_RAY
	for index in RAY_COUNT:
		var angle := lerpf(-HALF_ANGLE, HALF_ANGLE, float(index) / (RAY_COUNT - 1))
		_ray.to = _ray.from + facing.z.rotated(Vector3.UP, angle) * RANGE
		var hit: Dictionary = character.space.intersect_ray(_ray)
		_limits[index] = RANGE if hit.is_empty() else _ray.from.distance_to(hit.position)
	_material.set_shader_parameter("limits", _limits)
