extends Node3D

const Traversal := preload("res://scenes/player/traversal_pose.gd")
const Hunter := preload("res://scenes/player/hunter_motion.gd")

var model := preload("res://assets/models/Skeleton_Minion.glb").instantiate()
var animation: AnimationPlayer = model.get_node("AnimationPlayer")
var skeleton: Skeleton3D = model.get_node("Rig/Skeleton3D")
var rig := CharacterRig.new(skeleton)
var outfit: MeshInstance3D
var cover := preload("res://scenes/player/cover_pose.gd").new()
var arc: MeshInstance3D
var hunter: bool

func _init(is_hunter: bool) -> void:
	hunter = is_hunter
	add_child(model)
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	outfit = CharacterLooks.dress_preview(model, hunter, 3 if hunter else 2)
	outfit.layers = 2 if hunter else 4
	if hunter:
		arc = MeshInstance3D.new()
		var strip := PlaneMesh.new()
		strip.subdivide_width = 64
		strip.subdivide_depth = 8
		var material := ShaderMaterial.new()
		material.shader = preload("res://scenes/player/slash.gdshader")
		strip.material = material
		arc.mesh = strip
		arc.custom_aabb = AABB(Vector3(-2.1, 0, -0.5), Vector3(4.2, 2.8, 2.9))
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arc.set_instance_shader_parameter(&"outfit", 3)
		add_child(arc)
	else:
		var finish := CharacterLooks.FINISH.duplicate() as ShaderMaterial
		var source := finish.shader.code.replace("res://scenes/player/hero_expression.gdshaderinc", "res://scripts/trailer/nocturne/clutch_expression.gdshaderinc")
		finish.shader = Shader.new()
		finish.shader.code = source
		outfit.set_surface_override_material(0, finish)

func eyes() -> Vector3:
	var head := skeleton.get_bone_global_pose(rig.head)
	return to_global((head * Vector3(0, 0.27, 0.33)) * (1.19 if hunter else 1.0))

func perform(clip: StringName, instant: float, stride: float, clock: float, alert: float, crouch := 0.0) -> void:
	skeleton.reset_bone_poses()
	if animation.current_animation != clip:
		animation.play(clip)
	animation.seek(fposmod(instant, animation.get_animation(clip).length), true)
	outfit.set_instance_shader_parameter(&"blink_phase", clock - (Engine.get_process_frames() + 1) / 60.0)
	outfit.set_instance_shader_parameter(&"stride", stride)
	outfit.set_instance_shader_parameter(&"crouch_weight", crouch)
	outfit.set_instance_shader_parameter(&"flare" if hunter else &"alert", alert)
	rig.place_hand(rig.right)
	rig.place_hand(rig.left, Vector3(0.12, 1, -0.18), crouch, not hunter, -0.38 if not hunter else 0.0)

func _blink(time: float, shut: float) -> float:
	return smoothstep(shut - 0.072, shut, time) - smoothstep(shut + 0.023, shut + 0.141, time)

func _react(horizontal: float, vertical: float, visor: float, slit: float, blink := 0.0) -> void:
	outfit.set_instance_shader_parameter(&"reaction", Vector4(horizontal, vertical, visor, lerpf(slit, 1.0, blink)))

func listen(time: float) -> void:
	var breath := sin(time * 3.9 - 0.7)
	var hear := smoothstep(0.57, 0.98, time)
	var alone := smoothstep(2.42, 3.04, time)
	var gulp := smoothstep(3.55, 3.91, time) - smoothstep(4.0, 4.62, time)
	var breakaway := smoothstep(4.58, 5.0, time)
	var left := smoothstep(0.61, 0.7, time) - smoothstep(1.71, 1.8, time)
	var right := smoothstep(1.76, 1.86, time) - smoothstep(2.47, 2.57, time)
	var blink := _blink(time, 1.47) + _blink(time, 3.25) + _blink(time, 3.54)
	perform(&"Idle", time * 0.51, 0.0, time, 0.07 + 0.75 * alone - 0.45 * gulp)
	_react(-0.88 * left + 0.79 * right - 0.93 * breakaway, -0.27 + 0.45 * hear - 0.44 * gulp, -0.36 + 0.53 * hear + 0.71 * alone - 0.52 * gulp, 0.47 - 0.29 * hear - 0.83 * alone + 0.3 * gulp + 0.87 * breakaway, blink)
	rig.tilt(rig.spine, Vector3(0.12 - 0.075 * hear + 0.025 * breath + 0.17 * breakaway, 0, 0.012 * breath))
	rig.tilt(rig.chest, Vector3(-0.02 * breath, 0.1 * hear - 0.19 * alone, 0))
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.14 - 0.16 * hear - 0.03 * alone + 0.11 * gulp + 0.022 * breath, 0.2 - 0.46 * hear + 0.32 * alone - 0.53 * breakaway, -0.09 * hear + 0.12 * alone + 0.03 * breath)))

func hide_at_rim(time: float, rim: Vector3) -> void:
	var grip := smoothstep(8.42, 8.99, time) * (1.0 - smoothstep(13.9, 14.33, time))
	var breath := sin(4.9 * time)
	var hush := smoothstep(9.78, 10.37, time)
	var notice := smoothstep(10.93, 11.42, time)
	var watch := smoothstep(14.55, 15.18, time) - smoothstep(16.0, 16.65, time)
	var creep := smoothstep(14.24, 14.66, time) - smoothstep(17.16, 17.45, time)
	var stand := smoothstep(17.97, 18.34, time)
	var decide := smoothstep(17.56, 17.97, time)
	var crouch := smoothstep(8.33, 8.74, time) * (1.0 - stand)
	perform(&"Idle", time * 0.64, 0.44 * creep, time, 0.67 - 0.55 * hush + 0.55 * notice - 0.45 * decide, crouch)
	_react(-0.49 + 0.76 * hush - 1.08 * notice + 0.79 * decide, 0.19 - 0.42 * hush + 0.32 * notice, 0.65 - hush + 0.86 * notice - 0.71 * decide, -0.31 + 0.85 * hush - 0.93 * notice + 0.72 * decide, _blink(time, 9.77) + _blink(time, 17.68))
	var step := (time - 14.21) * 1.47
	var seat := Vector3(-0.13 * grip, 0.135 + 0.051 * grip + 0.015 * breath + 0.043 * creep, -0.19)
	rig.shift(seat, Vector3(0.16, -0.22 * grip, 0.0), crouch)
	for limb: CharacterRig.Limbs in [rig.left, rig.right]:
		var phase := fposmod(step + 0.5 if limb == rig.right else step, 1.0)
		var stride := (-0.25 * cos(TAU * phase) if phase < 0.5 else 0.75 - phase) * 0.82 * creep
		var lift := maxf(0.0, sin(phase * TAU)) * creep
		rig.plant(limb, Vector3(0.24 * limb.sign, 0.145 + lift * 0.085, -0.20 + stride + 0.083 * limb.sign), lift * 0.24, crouch)
		rig.aim(limb.arm, Vector3(0.82 * limb.sign, -0.86, -0.54 - 0.34 * creep * sin(step * TAU) * limb.sign), crouch)
		rig.aim(limb.forearm, Vector3(0.21 * limb.sign, -0.04, 0.84), crouch)
	rig.orient(rig.spine, Quaternion.from_euler(Vector3(0.5 - 0.28 * grip + 0.028 * breath, -0.12, -0.11 * grip)))
	rig.orient(rig.chest, Quaternion.from_euler(Vector3(0.74 - 0.5 * grip + 0.08 * hush, -0.08 + 0.39 * grip, -0.21 * grip)))
	var nod := smoothstep(10.27, 10.54, time) - smoothstep(10.56, 10.94, time)
	var glance := 0.95 * grip - 0.54 * notice * grip + 1.34 * watch - 0.34 * smoothstep(17.7, 18.1, time)
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.075 + 0.14 * nod + 0.02 * breath - 0.21 * notice + 0.23 * creep, glance, 0.11 * grip - 0.14 * watch)))
	rig.place_hand(rig.left, Vector3(0.12, 1, -0.18), 1.0, true, -0.38)
	if grip > 0.0:
		cover.normal = Vector3.BACK
		if cover.weight == 0.0:
			cover.set_grip(rim, Vector3.BACK, outfit, get_node("../Gilding/Freight"))
		cover.weight = grip
		cover._phase = grip * cover.GRASP
		cover.plant(rig)
		if grip == 1.0:
			var palm := skeleton.to_global(skeleton.get_bone_global_pose(rig.right.grip).origin)
			assert(palm.distance_to(cover._grip.origin) < 0.001)
	else:
		cover.release()

func pursuit(time: float, running: bool, attack: float, lean: float, look: float) -> void:
	var swing := Hunter.swing(attack)
	var strike := smoothstep(-0.68, 0.0, attack) * (1.0 - smoothstep(0.87, 1.58, attack))
	var grin := smoothstep(12.33, 13.63, time) - smoothstep(14.28, 15.73, time)
	var clock := time * 0.92 if time < 11.4 else 3.1 + (time - 11.4) * 0.51
	perform(&"Running_B" if running else &"Idle", time * (1.46 if running else 0.56), 1.0 if running else 0.0, clock, maxf(grin, strike))
	if not running:
		var walking := smoothstep(10.49, 10.98, time) - smoothstep(12.43, 12.94, time) + smoothstep(14.2, 14.65, time) - smoothstep(16.46, 16.86, time)
		if walking > 0.0:
			transition(perform.bind(&"Walking_A", time * 0.56, 0.25 * walking, clock, grin), walking)
		var sway := sin(time * 3.6)
		rig.orient(rig.spine, Quaternion.from_euler(Vector3(0.07 + 0.43 * lean, -0.06, -0.54 * lean)))
		rig.orient(rig.chest, Quaternion.from_euler(Vector3(0.12 + 0.58 * lean, -0.37 * lean, -0.7 * lean)))
		rig.orient(rig.head, Quaternion.from_euler(Vector3(0.05 + 0.23 * lean - 0.19 * grin + 0.04 * sway, look, 0.12 - 0.48 * lean + 0.29 * grin + 0.053 * sway)))
		rig.aim(rig.left.arm, Vector3(0.67, -0.83, 0.53))
		rig.aim(rig.left.forearm, Vector3(-0.28, 0.28 * sway, 0.96))
		rig.aim(rig.right.arm, Vector3(-0.67, -0.8, -0.73))
		rig.aim(rig.right.forearm, Vector3(-0.46, -0.32, 0.79))
		rig.place_hand(rig.right, Vector3(-0.84, 0.73, -0.32), 0.93)
	if strike > 0.0:
		Hunter._strike(rig, 3, swing, strike)
	arc.visible = attack >= 0.0 and attack < 1.0
	arc.set_instance_shader_parameter(&"progress", attack)
	arc.set_instance_shader_parameter(&"sweep", swing)

func sprint(time: float, roll: float, vault: float, contact: Vector3) -> void:
	perform(&"Running_B", time * 1.68, 1.0, time, 0.81)
	_react(0, 0.15, 0.64, -0.26)
	rig.tilt(rig.spine, Vector3(0.09, 0, 0))
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.02, 0.0, 0.04 * sin(time * 13.0))))
	if roll > 0.0 and roll < 1.0:
		Traversal._roll(rig, roll, smoothstep(0.0, 0.18, roll) * (1.0 - smoothstep(0.78, 1.0, roll)))
	if vault > 0.0 and vault < 1.0:
		Traversal._vault(rig, vault, smoothstep(0.0, 0.18, vault) * (1.0 - smoothstep(0.78, 1.0, vault)), to_local(contact))

func transition(action: Callable, weight: float) -> void:
	var bones: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		bones.append(skeleton.get_bone_pose(bone))
	action.call()
	for bone in bones.size():
		skeleton.set_bone_pose(bone, bones[bone].interpolate_with(skeleton.get_bone_pose(bone), weight))
