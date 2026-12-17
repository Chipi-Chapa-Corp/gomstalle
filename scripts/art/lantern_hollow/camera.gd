extends Camera3D

@onready var mirror: Camera3D = $"../Reflection/Mirror"
@onready var water: MeshInstance3D = $"../Puddle"
@onready var reference := transform
@onready var dusk: Environment = $"../WorldEnvironment".environment
@onready var skylight: DirectionalLight3D = $"../Skylight"
@onready var ambient := dusk.ambient_light_color
@onready var sunlight := skylight.light_color
@onready var energy := skylight.light_energy

func _ready() -> void:
	get_viewport().size_changed.connect(_resize_reflection)
	_resize_reflection()

func _resize_reflection() -> void:
	var screen := get_viewport().get_visible_rect().size
	$"../Reflection".size = Vector2i(roundi(360.0 * screen.aspect()), 360)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.screen_relative.x * 0.003
		rotation.x = clampf(rotation.x - event.screen_relative.y * 0.003, -1.54, 1.54)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				transform = reference
			KEY_2:
				position = Vector3(0.1, 0.32, -1.02)
				look_at(Vector3(-0.88, 0.6, -2.35))
			KEY_3:
				position = Vector3(1.26, 3.65, 1.82)
				look_at(Vector3(0, 0.42, -3.1))
			KEY_L:
				var daylight := skylight.light_color == sunlight
				skylight.light_color = Color(1.0, 0.94, 0.84) if daylight else sunlight
				skylight.light_energy = 1.9 if daylight else energy
				dusk.ambient_light_color = Color(0.85, 0.91, 1.0) if daylight else ambient
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var lift := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	var velocity := basis * Vector3(direction.x, 0.0, direction.y) + Vector3.UP * lift
	position += velocity.limit_length() * delta * (4.0 if Input.is_key_pressed(KEY_SHIFT) else 1.2)
	mirror.position = position
	mirror.position.y = 2.0 * water.position.y - position.y
	mirror.rotation = Vector3(-rotation.x, rotation.y, 0.0)
