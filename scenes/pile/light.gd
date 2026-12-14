extends Node3D

const CENSER := preload("res://assets/castle/embers/censer.res")
const LOTUS := preload("res://assets/castle/embers/lotus.res")
const LANTERN := preload("res://assets/castle/embers/lantern.res")
const VESSELS := [
	LANTERN, CENSER, LANTERN, LOTUS, LANTERN, CENSER, LOTUS, LANTERN, CENSER,
	LOTUS, CENSER, LANTERN, LOTUS, CENSER, LANTERN, LOTUS, LANTERN, CENSER,
]

var room := 0
var _focused := false
var _time := 0.0
var _burst := 0.0

@onready var _receiver := $Receiver
@onready var _spirit: MeshInstance3D = $Spirit
@onready var _trail: MeshInstance3D = $Trail
@onready var _light: OmniLight3D = $Light
@onready var _tint := _light.light_color

func _ready() -> void:
	$Vessel.mesh = VESSELS[room]
	_time = room * 1.38
	_spirit.set_instance_shader_parameter(&"twins", _receiver.current_amount == 2)
	_spirit.set_instance_shader_parameter(&"phase", _time)
	ignite()

func ignite() -> void:
	_burst = 0.0
	_spirit.set_instance_shader_parameter(&"burst", 0.0)
	_spirit.show()
	_light.light_color = _tint
	_light.show()
	set_process(DisplayServer.get_name() != "headless")

func highlight(enable: bool) -> void:
	_focused = enable
	_spirit.set_instance_shader_parameter(&"focused", enable)

func extinguish() -> void:
	_trail.hide()
	_spirit.global_position = _receiver.hand_position
	_light.global_position = _receiver.hand_position
	_light.light_color = Color("ffc060")
	_burst = 1.0

func _process(delta: float) -> void:
	if _burst > 0.0:
		_burst = maxf(0.0, _burst - delta * 2.8)
		_spirit.set_instance_shader_parameter(&"burst", 1.0 - _burst)
		_light.light_energy = 3.4 * _burst
		if _burst == 0.0:
			_spirit.hide()
			_light.hide()
			set_process(false)
		return
	_time += delta
	var origin := global_position + Vector3.UP * (1.48 + 0.053 * sin(_time * 3.5))
	var flow: float = _receiver.progress
	_trail.visible = flow > 0.0
	if _trail.visible:
		_trail.global_position = origin
		_trail.set_instance_shader_parameter(&"palm", _receiver.hand_position)
		_trail.set_instance_shader_parameter(&"draw", flow)
		var flight := smoothstep(0.23, 0.98, flow)
		origin = origin.lerp(_receiver.hand_position, flight) + Vector3.UP * (sin(flight * PI) * 0.52)
	_spirit.global_position = origin
	_spirit.set_instance_shader_parameter(&"draw", flow)
	_light.global_position = origin
	_light.light_energy = (2.1 if _focused else 1.4) + 0.14 * sin(_time * 8.5) + flow * 0.9
