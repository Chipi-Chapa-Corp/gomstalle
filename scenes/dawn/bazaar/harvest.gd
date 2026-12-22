extends RefCounted

const Map := preload("../clearing.gd")
const NEED := 12
const CARRY := 3
const SOWN := 6
const SPARE := 3
const REGROW := 3.5
const PICK := 0.62
const PATCH := 9.0
const CROWDED := 6.0

var delivered := 0
var gathered := 0
var loose := PackedVector2Array()
var statues := PackedByteArray()
var _regrow := 0.0
var _random := RandomNumberGenerator.new()

func _init(seed_value: int) -> void:
	_random.seed = seed_value
	statues.resize(Map.STATUES.size())
	statues.fill(1)
	for sprout in SOWN:
		_sow([])

func full() -> bool:
	return delivered >= NEED

func fill() -> float:
	return delivered / float(NEED)

func grow(delta: float, carried: int, folk: Array[Vector2]) -> void:
	if full() or loose.size() >= SOWN or delivered + carried + loose.size() >= NEED + SPARE:
		_regrow = REGROW
		return
	_regrow -= delta
	if _regrow <= 0.0:
		_regrow = REGROW
		_sow(folk)

func pick(at: Vector2) -> bool:
	for index in loose.size():
		if loose[index].distance_to(at) < PICK:
			loose.remove_at(index)
			gathered += 1
			return true
	return false

func spill(at: Vector2, count: int) -> void:
	for index in count:
		loose.append(at + Vector2.from_angle(index * TAU / 3.0 + 0.5) * 0.26)

func statue_near(hand: Vector2, reach: float) -> int:
	var nearest := reach
	var found := -1
	for index in statues.size():
		var gap := hand.distance_to(Map.STATUES[index])
		if statues[index] and gap < nearest:
			nearest = gap
			found = index
	return found

func _sow(folk: Array[Vector2]) -> void:
	var best := Vector2.ZERO
	var room := -INF
	for attempt in 6:
		var spot: Vector2 = Map.SPROUTS[_random.randi_range(0, Map.SPROUTS.size() - 1)]
		var space := PATCH
		for other in loose:
			space = minf(space, spot.distance_to(other))
		for person in folk:
			space = minf(space, spot.distance_to(person) + PATCH - CROWDED)
		if space > room:
			room = space
			best = spot
	loose.append(best)

func snapshot() -> PackedFloat32Array:
	var packet := PackedFloat32Array([delivered, gathered, loose.size()])
	for spot in loose:
		packet.append(spot.x)
		packet.append(spot.y)
	packet.append_array(PackedFloat32Array(Array(statues)))
	return packet

func restore(packet: PackedFloat32Array, offset: int) -> int:
	delivered = int(packet[offset])
	gathered = int(packet[offset + 1])
	loose.resize(int(packet[offset + 2]))
	offset += 3
	for index in loose.size():
		loose[index] = Vector2(packet[offset], packet[offset + 1])
		offset += 2
	for index in statues.size():
		statues[index] = int(packet[offset + index])
	return offset + statues.size()
