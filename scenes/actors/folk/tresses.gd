extends RefCounted

const Figure := preload("figure.gd")
const TICK := 1.0 / 55.0
const PATIENCE := 0.1
const LEAP := 0.5
const JOLT := 11.0
const CARRY := 0.5


class Holder:
	var bone: int
	var last: Transform3D
	var next: Transform3D
	var felt: Vector3
	var slip: Vector3
	var spin: Quaternion
	var place: Transform3D
	var turn: Quaternion


class Shape:
	var bone: int
	var form: Transform3D
	var outward: Transform3D
	var inward: Transform3D


class Link:
	var bone: int
	var holder: Holder
	var above: Link
	var joint: Vector3
	var way: Vector3
	var lean: Vector3
	var weight: float
	var length: float
	var pull: float
	var calm: float
	var air: float
	var swing: float
	var skirt: bool
	var outward: Vector3
	var shapes: Array[Shape] = []
	var depths := PackedFloat32Array()
	var spots := PackedFloat32Array()
	var root: Vector3
	var tail: Vector3
	var speed: Vector3
	var turn: Quaternion
	var pose: Transform3D


var links: Array[Link] = []
var _holders: Array[Holder] = []
var _shapes: Array[Shape] = []


func _init(figure: Figure) -> void:
	var mesh := figure.body.mesh
	for entry: Dictionary in mesh.get_meta(&"shapes"):
		var shape := Shape.new()
		shape.bone = entry.bone
		shape.form = figure.get_bone_rest(shape.bone).affine_inverse() * Transform3D(Basis.from_scale(entry.size), entry.center)
		_shapes.append(shape)
	for entry: Dictionary in mesh.get_meta(&"links"):
		var link := Link.new()
		var arm: Vector3 = entry.arm
		link.bone = entry.bone
		link.joint = figure.span(entry.holder, link.bone)
		link.length = arm.length()
		link.way = arm / link.length
		link.weight = entry.weight
		link.lean = link.way + Vector3(0, link.weight, 0)
		link.pull = pow(TAU * entry.hertz, 2.0)
		link.calm = 2.0 * TAU * entry.hertz * entry.calm
		link.air = entry.air
		link.swing = cos(deg_to_rad(entry.swing))
		link.skirt = entry.legs
		link.outward = Vector3(link.joint.x, 0, link.joint.z).normalized()
		for pair: Array in entry.near:
			link.shapes.append(_shapes[pair[0]])
			link.depths.append(pair[1])
			link.spots.append(pair[2])
		if int(entry.holder) < Figure.Bone.size():
			link.holder = _hold(entry.holder)
		else:
			link.above = links.back()
			link.holder = link.above.holder
		links.append(link)


func _hold(bone: int) -> Holder:
	for holder in _holders:
		if holder.bone == bone:
			return holder
	var holder := Holder.new()
	holder.bone = bone
	_holders.append(holder)
	return holder


func sway(figure: Figure, delta: float, wind: Vector3) -> void:
	var world := figure.global_transform
	var scale := world.basis.y.length()
	for holder in _holders:
		holder.last = holder.next
		holder.next = world * figure.get_bone_pose(holder.bone)
	for shape in _shapes:
		shape.outward = world * figure.get_bone_pose(shape.bone) * shape.form
		shape.inward = shape.outward.affine_inverse()
	if delta == 0.0 or delta > LEAP or _holders[0].last.origin.distance_to(_holders[0].next.origin) > LEAP:
		_place(1.0)
		for holder in _holders:
			holder.felt = Vector3.ZERO
		for link in links:
			_settle(link, scale)
	else:
		for holder in _holders:
			var travel := holder.next.origin - holder.last.origin
			holder.felt = holder.felt.move_toward(travel / delta, JOLT * delta)
			holder.slip = travel - holder.felt * delta
			holder.spin = Quaternion.IDENTITY.slerp(holder.next.basis.get_rotation_quaternion() * holder.last.basis.get_rotation_quaternion().inverse(), CARRY)
		for link in links:
			var holder := link.holder
			var center := holder.last.origin + holder.slip
			link.root = center + holder.spin * (link.root - holder.last.origin)
			link.tail = center + holder.spin * (link.tail - holder.last.origin)
		for holder in _holders:
			holder.last.origin += holder.slip
		var span := minf(delta, PATIENCE)
		var steps := ceili(span / TICK)
		for step in steps:
			_place((step + 1.0) / steps)
			for link in links:
				_swing(link, scale, span / steps, wind)
	var upright := world.basis.get_rotation_quaternion().inverse()
	for link in links:
		var parent := link.above.pose if link.above else figure.get_bone_pose(link.holder.bone)
		link.pose = Transform3D(Basis(upright * link.turn), parent * link.joint)
		figure.set_bone_pose(link.bone, link.pose)


func _place(blend: float) -> void:
	for holder in _holders:
		holder.place = holder.last.interpolate_with(holder.next, blend)
		holder.turn = holder.place.basis.get_rotation_quaternion()


func _root(link: Link) -> Vector3:
	return link.above.tail if link.above else link.holder.place * link.joint


func _goal(link: Link, turn: Quaternion) -> Vector3:
	return (turn * link.lean - Vector3(0, link.weight, 0)).normalized()


func _settle(link: Link, scale: float) -> void:
	var turn := link.above.turn if link.above else link.holder.turn
	var goal := _goal(link, turn)
	link.root = _root(link)
	link.tail = link.root + goal * link.length * scale
	link.speed = Vector3.ZERO
	link.turn = Quaternion(turn * link.way, goal) * turn


func _swing(link: Link, scale: float, tick: float, wind: Vector3) -> void:
	var turn := link.above.turn if link.above else link.holder.turn
	var goal := _goal(link, turn)
	var root := _root(link)
	var reach := link.length * scale
	var flow := (root - link.root) / tick
	link.speed += ((root + goal * reach - link.tail) * link.pull + (wind - link.speed) * link.air) * tick
	link.speed = flow + (link.speed - flow) * exp(-link.calm * tick)
	var way := (link.tail + link.speed * tick - root).normalized()
	var off := way.dot(goal)
	if off < link.swing:
		way = goal.slerp(way, acos(link.swing) / acos(off))
	if link.skirt:
		var outward := turn * link.outward
		for index in link.shapes.size():
			way = _clear(link.shapes[index], link.depths[index], outward, root, way * reach * link.spots[index])
	else:
		way = _leave(link, root, reach, _leave(link, root, reach, way))
	var tip := root + way * reach
	link.speed = (tip - link.tail) / tick
	link.root = root
	link.tail = tip
	link.turn = Quaternion(turn * link.way, way) * turn


func _leave(link: Link, root: Vector3, reach: float, way: Vector3) -> Vector3:
	for index in link.shapes.size():
		var near := link.shapes[index].inward * (root + way * reach)
		if near.length() < link.depths[index]:
			way = (link.shapes[index].outward * (near.normalized() * link.depths[index]) - root).normalized()
	return way


func _clear(shape: Shape, limit: float, outward: Vector3, root: Vector3, hang: Vector3) -> Vector3:
	var near := shape.inward * (root + hang)
	var ray := shape.inward.basis * outward
	var along := near.dot(ray)
	var steep := ray.length_squared()
	var spread := along * along - steep * (near.length_squared() - limit * limit)
	if spread < 0.0 or spread < along * absf(along):
		return hang.normalized()
	return (hang + outward * (sqrt(spread) - along) / steep).normalized()
