extends "res://scenes/dawn/village/old_oak.gd"


func _init(glass: Transform3D) -> void:
	rng.seed = 2850
	for side: int in [-1, 1]:
		var post := 2.939 + 1.007 * side
		limb(
			[
				Vector4(post + side * 0.22, -0.12, 0.34, 0.214),
				Vector4(post + side * 0.071, 0.23, 0.831, 0.137),
				Vector4(post, 0.539, 0.987, 0.104),
				Vector4(post + side * 0.027, 0.884, 0.929, 0.076),
				Vector4(post, 1.146, 0.825, 0.089),
				Vector4(post + side * 0.017, 1.398, 1.08, 0.091),
				Vector4(post - side * 0.016, 1.72, 1.252, 0.062)
			],
			WOOD,
			18
		)
		limb(
			[
				Vector4(post + side * 0.017, 0.114, 0.711, 0.136),
				Vector4(post - side * 0.065, 0.26, 1.029, 0.095),
				Vector4(post - side * 0.198, 0.393, 1.057, 0.058),
				Vector4(post - side * 0.467, 0.509, 1.041, 0.024)
			],
			WOOD,
			12
		)
		limb(
			[
				Vector4(post, 1.159, 0.827, 0.073),
				Vector4(post - side * 0.042, 1.443, 0.781, 0.044),
				Vector4(post - side * 0.015, 1.782, 0.433, 0.064),
				Vector4(post, 2.088, 0.315, 0.043)
			],
			WOOD,
			12
		)
		thicket(Vector3(post + side * 0.067, 0.068, 1.067), 0.164, 16)
	frame = glass
	oval(Vector3(0, 0, -0.067), Vector3(0.263, 0.453, 0.065), WOOD, Basis.IDENTITY, 28, BARK)
	var ring: Array[Vector4] = []
	var lip: Array[Vector4] = []
	for index in 25:
		var angle := TAU * index / 24
		var width := sin(angle)
		var height := cos(angle)
		ring.append(
			Vector4(
				width * 0.255,
				height * 0.425,
				0.006 * cos(angle * 4),
				0.049 + sin(3 * angle) * 0.009
			)
		)
		lip.append(Vector4(width * 0.223, height * 0.391, 0.03, 0.012))
	limb(ring, WOOD, 16)
	limb(lip, Color("c28552"), 10)
	limb(
		[
			Vector4(0.39, -0.692, -0.094, 0.128),
			Vector4(0.198, -0.59, -0.016, 0.119),
			Vector4(0.108, -0.414, -0.005, 0.08),
			Vector4(-0.109, -0.397, 0.021, 0.051),
			Vector4(-0.246, -0.188, 0.038, 0.031),
			Vector4(-0.256, -0.036, 0.017, 0.013)
		],
		WOOD,
		16
	)
	limb(
		[
			Vector4(-0.375, -0.764, -0.089, 0.029),
			Vector4(-0.096, -0.647, 0.026, 0.074),
			Vector4(0.159, -0.437, 0.046, 0.062),
			Vector4(0.245, -0.19, 0.044, 0.052),
			Vector4(0.434, -0.019, 0.123, 0.059)
		],
		WOOD,
		14
	)
	limb(
		[
			Vector4(0.389, 0.52, 0.113, 0.057),
			Vector4(0.229, 0.39, -0.028, 0.049),
			Vector4(0.021, 0.446, -0.012, 0.059),
			Vector4(-0.163, 0.35, 0.028, 0.029),
			Vector4(-0.264, 0.134, 0.036, 0.017),
			Vector4(-0.238, 0.041, 0.026, 0.006)
		],
		WOOD,
		12
	)
	thicket(Vector3(0.118, 0.432, 0.012), 0.092, 16)
	thicket(Vector3(-0.125, -0.696, 0.067), 0.141, 20)
