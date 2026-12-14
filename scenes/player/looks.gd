extends Node
class_name CharacterLooks

const ADVENTURERS := ["Star Mage", "Moss Rogue", "Dawn Knight", "Bear Barbarian", "Sun Alchemist", "Storm Bard"]
const HUNTERS := ["Horned Warden", "Bone Lord", "Frost Regent", "Harvest Fiend", "Plague Crow", "Veil Witch"]
const FINISH := preload("res://scenes/player/outfit.tres")

static var _highlighted := FINISH.duplicate() as ShaderMaterial

var character: CharacterBody3D
var outfit_index := -1
var _adventurer: MeshInstance3D
var _hunter: MeshInstance3D
var _active: MeshInstance3D
var _alert := 0.0

static func outfit_names(hunter: bool) -> PackedStringArray:
	return PackedStringArray(HUNTERS if hunter else ADVENTURERS)

static func outfit_path(hunter: bool, index: int) -> String:
	var names := HUNTERS if hunter else ADVENTURERS
	return "res://assets/outfits/%s.res" % names[index].to_snake_case()

static func dress_preview(model: Node3D, hunter: bool, index: int) -> MeshInstance3D:
	var skeleton := model.get_node("Rig/Skeleton3D") as Skeleton3D
	return _dress(skeleton, hunter, index)

static func _dress(parent: Node3D, hunter: bool, index: int) -> MeshInstance3D:
	var costume := parent.get_node_or_null("Outfit") as MeshInstance3D
	var mesh := load(outfit_path(hunter, index)) as ArrayMesh
	if costume == null:
		for part in parent.find_children("*", "MeshInstance3D", true, false):
			part.free()
		costume = MeshInstance3D.new()
		costume.name = "Outfit"
		costume.mesh = mesh
		costume.skin = load("res://assets/outfits/wardrobe.res")
		costume.skeleton = ^".." if parent is Skeleton3D else ^"../.."
		costume.set_surface_override_material(0, FINISH)
		costume.extra_cull_margin = 0.45
		parent.add_child(costume)
	else:
		costume.mesh = mesh
	costume.set_instance_shader_parameter(&"hunter", index if hunter else -1)
	costume.set_instance_shader_parameter(&"adventurer", -1 if hunter else index)
	costume.set_instance_shader_parameter(&"stature", 1.19 if hunter else 1.0)
	costume.set_instance_shader_parameter(&"blink_phase", fposmod(parent.get_instance_id() * 0.618, 13.74))
	return costume

func _init(node: CharacterBody3D) -> void:
	character = node

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		character.pose.modification_processed.connect(_update_shader)
	if not character.is_bot:
		NetworkManager.peer_list_changed.connect(_refresh_outfit.unbind(1))
	_refresh_outfit()
	sync_skin()

func _refresh_outfit() -> void:
	var index: int = (-character.peer_id - 1) % ADVENTURERS.size() if character.is_bot else NetworkManager.get_player_outfit(character.peer_id)
	if index == outfit_index:
		return
	outfit_index = index
	_adventurer = _dress(character.hider_parts, false, index)
	_hunter = _dress(character.hunter_parts, true, index)

func sync_skin() -> void:
	_alert = 0.0
	character.hunter_parts.visible = character.is_hunter
	character.hider_parts.visible = not character.is_hunter
	_active = _hunter if character.is_hunter else _adventurer
	character.label.modulate = character.hunter_color if character.is_hunter else character.hider_color

func enable_wall_highlights(parts: Node3D) -> void:
	var costume := parts.get_node("Outfit") as MeshInstance3D
	_highlighted.next_pass = character.wall_through_material_override
	costume.set_surface_override_material(0, _highlighted)

func _update_shader() -> void:
	if not _active.is_visible_in_tree() or character.is_dead:
		return
	var walk: Vector2 = character.anim_tree.get("parameters/IW/Walk/blend_position")
	var sprint: float = character.anim_tree.get("parameters/IW/MovementState/blend_amount")
	var flare := 0.0
	if character.is_hunter and not character.is_stunned:
		var elapsed: float = (GameState.simulation_msec - character._attack_started_msec) * 0.001
		var recovery: float = CharacterActions.ATTACK_STARTUP + character.attack_time
		flare = smoothstep(0.0, CharacterActions.ATTACK_STARTUP, elapsed) * (1.0 - smoothstep(recovery, recovery + 0.38, elapsed))
		var cast: float = character.hunter_power.cast_age
		flare = maxf(flare, smoothstep(0.0, 0.24, cast) * (1.0 - smoothstep(0.54, 1.04, cast)))
	elif not character.is_hunter and character.anim_tree.get("parameters/IW/Interact_OS/active"):
		flare = 1.0
	if not character.is_hunter:
		var threatened: bool = character.sight.spotted or character.is_stunned or character.hunter_power.status >= 0
		var focus := 1.0 if threatened else maxf(sprint * 0.62, character.pose.crouch_weight * 0.4)
		_alert = move_toward(_alert, focus, get_process_delta_time() * (6.0 if threatened else 1.8))
		_active.set_instance_shader_parameter(&"alert", _alert)
	_active.set_instance_shader_parameter(&"stride", walk.length() * lerpf(0.44, 1.0, sprint))
	_active.set_instance_shader_parameter(&"flare", flare)
	_active.set_instance_shader_parameter(&"crouch_weight", character.pose.crouch_weight)
