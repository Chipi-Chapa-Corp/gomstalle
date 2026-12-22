extends GutTest

func test_ten_chase_routes_defined_and_inside_bounds() -> void:
	assert_eq(BazaarLayout.CHASE_ROUTES.size(), 10, "Bazaar map must define all 10 chase routes")
	var seen_ids: Dictionary = {}
	for route in BazaarLayout.CHASE_ROUTES:
		var route_id: StringName = route["id"]
		assert_false(seen_ids.has(route_id), "Chase route id must be unique")
		seen_ids[route_id] = true
		var center: Vector3 = route["center"]
		assert_true(BazaarLayout.is_inside_bounds(center), "Route center %s must lie inside map bounds" % str(route_id))

func test_crawl_clearance_separates_crouched_gnome_from_knight() -> void:
	assert_almost_eq(BazaarLayout.CRAWL_CLEARANCE, 0.88, 0.001, "Crawl clearance must be 0.88m")
	assert_almost_eq(BazaarLayout.GNOME_CROUCH_HEIGHT, 0.52, 0.001, "Gnome crouch height must be 0.52m")
	assert_almost_eq(BazaarLayout.KNIGHT_HEIGHT, 2.2, 0.001, "Knight height must be 2.2m")
	assert_true(BazaarLayout.GNOME_CROUCH_HEIGHT < BazaarLayout.CRAWL_CLEARANCE, "Crouched gnome must fit under crawlways")
	assert_true(BazaarLayout.GNOME_HEIGHT < BazaarLayout.CRAWL_CLEARANCE, "Standing gnome fits crawl clearance")
	assert_true(BazaarLayout.KNIGHT_HEIGHT > BazaarLayout.CRAWL_CLEARANCE, "Knight must be blocked by crawl clearance")

func test_all_objectives_spawns_npcs_and_props_inside_bounds() -> void:
	assert_eq(BazaarLayout.SUNSTONES.size(), 4, "Exactly 4 Sunstones must be placed")
	for sunstone in BazaarLayout.SUNSTONES:
		assert_true(BazaarLayout.is_inside_bounds(sunstone["pos"]), "Sunstone must be inside bounds")

	assert_true(BazaarLayout.is_inside_bounds(BazaarLayout.PEN_POS), "Pen position must be inside bounds")
	assert_true(BazaarLayout.is_inside_bounds(BazaarLayout.PEN_WELL_TOP), "Pen well top must be inside bounds")
	assert_true(BazaarLayout.is_inside_bounds(BazaarLayout.BURROW_POS), "Burrow position must be inside bounds")
	assert_true(BazaarLayout.is_inside_bounds(BazaarLayout.BURROW_DRAIN_EXIT), "Burrow drain exit must be inside bounds")
	assert_true(BazaarLayout.is_inside_bounds(BazaarLayout.DUMBWAITER_POS), "Dumbwaiter must be inside bounds")

	for spawn_pos in BazaarLayout.RELIC_SPAWNS:
		assert_true(BazaarLayout.is_inside_bounds(spawn_pos), "Relic spawn must be inside bounds")
	for spawn_pos in BazaarLayout.MUSHROOM_SPAWNS:
		assert_true(BazaarLayout.is_inside_bounds(spawn_pos), "Mushroom spawn must be inside bounds")
	for spawn_pos in BazaarLayout.KNIGHT_SPAWNS:
		assert_true(BazaarLayout.is_inside_bounds(spawn_pos), "Knight spawn must be inside bounds")
	for spawn_pos in BazaarLayout.GNOME_SPAWNS:
		assert_true(BazaarLayout.is_inside_bounds(spawn_pos), "Gnome spawn must be inside bounds")

	assert_eq(BazaarLayout.SIDE_NPCS.size(), 5, "Exactly 5 side NPCs must be configured")
	for npc_key in BazaarLayout.SIDE_NPCS.keys():
		var npc_data: Dictionary = BazaarLayout.SIDE_NPCS[npc_key]
		assert_true(BazaarLayout.is_inside_bounds(npc_data["pos"]), "Side NPC %s must be inside bounds" % str(npc_key))

	for awning in BazaarLayout.AWNINGS:
		assert_true(BazaarLayout.is_inside_bounds(awning["pos"]), "Awning must be inside bounds")
		assert_true(BazaarLayout.is_inside_bounds(awning["rope_pos"]), "Awning rope must be inside bounds")
	for breakable in BazaarLayout.BREAKABLES:
		assert_true(BazaarLayout.is_inside_bounds(breakable["pos"]), "Breakable must be inside bounds")
	for curtain in BazaarLayout.CURTAIN_STALLS:
		assert_true(BazaarLayout.is_inside_bounds(curtain["pos"]), "Curtain stall must be inside bounds")
	for cask in BazaarLayout.CASK_BARRICADES:
		assert_true(BazaarLayout.is_inside_bounds(cask["pos"]), "Cask barricade must be inside bounds")
	for cart in BazaarLayout.HAY_CARTS:
		assert_true(BazaarLayout.is_inside_bounds(cart["pos"]), "Hay cart must be inside bounds")
		assert_true(BazaarLayout.is_in_hay_cushion(cart["pos"]), "Hay cart center must register as hay cushion")

	assert_false(BazaarLayout.is_inside_bounds(Vector3(100.0, 0.0, 0.0)), "Far outside point must fail bounds check")
	assert_false(BazaarLayout.is_in_hay_cushion(BazaarLayout.BURROW_POS), "Burrow must not be inside hay cushion")
