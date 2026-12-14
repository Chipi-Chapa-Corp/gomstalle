extends SkeletonModifier3D
class_name CharacterPose

const STRIDE := 0.82
const HunterMotion := preload("res://scenes/player/hunter_motion.gd")
const TraversalPose := preload("res://scenes/player/traversal_pose.gd")

var character: CharacterBody3D
var cover_normal := Vector3.ZERO
var crouch_weight: float:
	get:
		return smoothstep(0.0, 1.0, _crouch)

var _crouch := 0.0
var _brace := 0.0
var _reach := 0.0
var _float := 0.0
var _stride := 0.0
var _turn := 0.0
var _previous_yaw := 0.0
var _previous_position := Vector3.ZERO
var _cover := preload("res://scenes/player/cover_pose.gd").new()
var _ritual := preload("res://scenes/player/ritual_pose.gd").new()
var _siphon := preload("res://scenes/pile/siphon_pose.gd").new()

@onready var _rig := CharacterRig.new(get_skeleton())

func _init(player: CharacterBody3D) -> void:
	character = player
	name = "Posture"

func supporting_foot() -> int:
	var left := _rig.skeleton.get_bone_global_pose(_rig.left.foot).origin.y
	var right := _rig.skeleton.get_bone_global_pose(_rig.right.foot).origin.y
	return int(signf(right - left)) if absf(left - right) > 0.035 else 0

func face_focus(delta: float) -> void:
	if not is_inside_tree():
		return
	var direction := Vector3.ZERO
	if is_instance_valid(character.task_focus) and character.task_focus.is_inside_tree():
		direction = character.task_focus.global_position - character.global_position
	elif character.anim_tree.get("parameters/IW/Interact_OS/active") and is_instance_valid(character.closest_item) and character.closest_item.is_inside_tree():
		direction = character.closest_item.global_position - character.global_position
	elif character.velocity.length_squared() < 0.2 and (character.is_bot or not Input.is_action_pressed("aim")):
		if _cover.weight == 1.0:
			direction = _cover.normal.cross(Vector3.UP)
		elif character.is_concealed and _cover.weight == 0.0:
			direction = cover_normal.rotated(Vector3.UP, -0.22)
	if direction.x != 0.0 or direction.z != 0.0:
		var yaw := atan2(direction.x, direction.z)
		character.model.rotation.y = lerp_angle(character.model.rotation.y, yaw, 1.0 - exp(-10.0 * delta))

func _process_modification_with_delta(delta: float) -> void:
	if not is_inside_tree():
		return
	var crouching: bool = character.is_crouching and not character.is_dead and not character.is_stunned
	var working: bool = character.anim_tree.get("parameters/IW/Interact_OS/active")
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * (4.0 if crouching else 4.9))
	_brace = move_toward(_brace, 1.0 if character.is_concealed else 0.0, delta * 3.2)
	_reach = move_toward(_reach, 1.0 if working and not character.is_dead else 0.0, delta * 5.0)
	_float = move_toward(_float, 1.0 if character.is_dead else 0.0, delta * 1.7)
	var crouch := crouch_weight
	var reach := smoothstep(0.0, 1.0, _reach)
	var drift := smoothstep(0.0, 1.0, _float)
	var time := GameState.simulation_msec * 0.001 + float(character.peer_id % 23)
	var breath := sin(time * (1.84 if character.is_hunter else 2.38))
	var walk: Vector2 = character.anim_tree.get("parameters/IW/Walk/blend_position")
	var motion := smoothstep(0.01, CharacterMovement.CREEP_SPEED / character.base_move_speed, walk.length())
	var hands_free: bool = character.anim_tree.get("parameters/IW/Hold_B/blend_amount") < 0.5
	_cover.advance(character, crouching and hands_free and not working and not is_instance_valid(character.task_focus), motion, delta)
	var idle := (1.0 - motion) * (1.0 - reach) * (1.0 - drift)
	var brace := smoothstep(0.0, 1.0, _brace) * crouch * idle
	var glance := smoothstep(0.69, 0.99, sin(time * 1.09)) - 0.66 * smoothstep(0.75, 0.98, sin(time * 1.09 + 2.1))
	var peek := brace * maxf(0.0, glance)
	var yaw: float = character.model.rotation.y
	var yaw_step := angle_difference(_previous_yaw, yaw)
	_previous_yaw = yaw
	_turn = lerpf(_turn, clampf(yaw_step / maxf(delta, 0.001), -5.0, 5.0), 1.0 - exp(-9.0 * delta))
	var travel := _previous_position.distance_to(character.position)
	_previous_position = character.position
	if crouching:
		_stride = fposmod(_stride + minf(travel / STRIDE, 0.2), 1.0)
	var step := -cos(_stride * TAU) * motion
	if crouch > 0.0:
		var height := 0.17 + 0.04 * motion + step * step * 0.022 - 0.064 * brace + 0.027 * peek
		var seat := Vector3(0.042 * step - 0.034 * brace, height, -0.24 + brace * 0.05)
		var hips := Vector3(0.16, -step * 0.14 + 0.17 * brace, 0.0)
		if _cover.weight > 0.0:
			seat = seat.lerp(_cover.seat(), _cover.weight)
			hips = hips.lerp(Vector3(0.13, -0.22, 0.0), _cover.weight)
		_rig.shift(seat, hips, crouch)
		_step(_rig.left, crouch, motion, walk)
		_step(_rig.right, crouch, motion, walk)
	if drift > 0.0:
		var hips := _rig.skeleton.get_bone_pose_position(_rig.hips)
		hips.y += drift * (0.32 + sin(time * 2.2) * 0.065)
		_rig.skeleton.set_bone_pose_position(_rig.hips, hips)
	var lean := -_turn * 0.027 * walk.length() + 0.023 * sin(time * 1.3) * idle
	var bend := 0.18 * reach + drift * 0.09 + 0.075 * walk.length() + 0.018 * breath * idle
	var tuck := 0.72 + motion * 0.12 + 0.13 * brace + breath * 0.022 - peek * 0.05
	var twist := step * crouch * 0.21 + reach * sin(time * 5.5) * 0.09 + idle * glance * 0.08
	_rig.tilt(_rig.spine, Vector3(lerpf(bend, tuck, crouch), 0.0, lean + 0.09 * brace + 0.095 * peek))
	_rig.tilt(_rig.chest, Vector3(crouch * 0.14 - breath * idle * 0.02, twist - 0.17 * brace, 0.0))
	var pitch := 0.12 * reach + 0.18 * drift - (tuck + 0.19) * crouch + 0.034 * breath * idle
	var look := idle * glance * (0.27 + 0.16 * crouch) + _turn * 0.045 + 0.18 * brace
	_rig.tilt(_rig.head, Vector3(pitch, look, -lean * 0.7 - 0.12 * peek))
	if _cover.weight > 0.0:
		_cover.posture(_rig, breath)
	if hands_free and (crouch + reach + drift) > 0.0:
		_arm(_rig.left, crouch, brace, reach, drift, step, time)
		_arm(_rig.right, crouch, brace, reach, drift, step, time)
	var carrying := _rig.right if character.is_hunter else _rig.left
	var shield: bool = not character.is_hunter and CharacterLooks.ADVENTURERS[character.looks.outfit_index] == CharacterRig.DAWN_KNIGHT
	var thumb := Vector3(0.12, 1.0, -0.18) if shield else Vector3(carrying.sign * (1.05 + step * 0.12), 1.0, -0.38 - brace * 0.16)
	_rig.place_hand(carrying, thumb, maxf(crouch, reach), shield, -0.38 if shield else 0.0)
	_rig.place_hand(_rig.left if character.is_hunter else _rig.right)
	if character.is_hunter:
		HunterMotion.apply(character, _rig, time, motion, crouch, reach, drift)
	if _cover.weight > 0.0:
		_cover.plant(_rig)
	TraversalPose.apply(character, _rig)
	_ritual.apply(character, _rig.skeleton, delta)
	_siphon.apply(character, _rig, delta)

func _step(side: CharacterRig.Limbs, weight: float, motion: float, walk: Vector2) -> void:
	var phase := _stride if side.sign > 0 else fposmod(_stride + 0.5, 1.0)
	var swing := phase < 0.5
	var stride := (-0.25 * cos(TAU * phase) if swing else 0.75 - phase) * STRIDE * motion
	var lift := sin(TAU * phase) * motion if swing else 0.0
	var ankle := Vector3(0.24 * side.sign, 0.145 + lift * 0.085, -0.20 + (0.132 - 0.1 * motion) * side.sign)
	ankle += Vector3(walk.x, 0.0, -walk.y).normalized() * stride
	_rig.plant(side, ankle, lift * 0.24, weight)

func _arm(limb: CharacterRig.Limbs, crouch: float, brace: float, reach: float, drift: float, step: float, time: float) -> void:
	var side := limb.sign
	var beat := sin(time * 5.5) * side
	var elbow := Vector3(side * (0.75 + 0.28 * brace), -0.82, -0.91 - step * side * 0.42)
	var hand := Vector3(0.56, 0.17, 0.98 - step * 0.18) if side > 0 else Vector3(-0.2, -0.34, 0.95 + step * 0.28)
	hand += Vector3(-0.14, 0.16, -0.08) * brace if side > 0 else Vector3(0.25, 0.31, -0.13) * brace
	elbow = elbow.lerp(Vector3(0.52 * side, -0.58, 0.71 + beat * 0.28), reach)
	var carrying := limb == (_rig.right if character.is_hunter else _rig.left)
	var target := Vector3(0.24 * side, -0.17 + 0.11 * beat, 1.0) if carrying else Vector3(-0.4 * side, 0.24 + 0.25 * beat, 1.0)
	hand = hand.lerp(target, reach)
	elbow = elbow.lerp(Vector3(side * 0.64, -0.91, -0.45), drift)
	hand = hand.lerp(Vector3(side * 0.24, -0.87, 0.25 + 0.23 * beat), drift)
	var weight := maxf(crouch, maxf(reach, drift))
	_rig.aim(limb.arm, elbow, weight)
	_rig.aim(limb.forearm, hand, weight)
