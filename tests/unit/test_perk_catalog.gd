extends GutTest

func test_catalog_contains_all_twenty_unique_perks() -> void:
	assert_eq(PerkCatalog.GNOME_PERKS.size(), 10, "Gnomes must have exactly 10 perks")
	assert_eq(PerkCatalog.KNIGHT_PERKS.size(), 10, "Knights must have exactly 10 perks")
	var seen_ids: Dictionary = {}
	for entry in PerkCatalog.GNOME_PERKS:
		var perk_id: StringName = entry["id"]
		assert_false(seen_ids.has(perk_id), "Perk ids must be unique")
		seen_ids[perk_id] = true
		assert_eq(entry["role"], PerkCatalog.ROLE_GNOME, "Gnome perk must match gnome role")
		assert_eq(PerkCatalog.find_perk(perk_id)["id"], perk_id, "find_perk must locate gnome perk")
	for entry in PerkCatalog.KNIGHT_PERKS:
		var perk_id: StringName = entry["id"]
		assert_false(seen_ids.has(perk_id), "Perk ids must be unique across roles")
		seen_ids[perk_id] = true
		assert_eq(entry["role"], PerkCatalog.ROLE_KNIGHT, "Knight perk must match knight role")
		assert_eq(PerkCatalog.find_perk(perk_id)["id"], perk_id, "find_perk must locate knight perk")
	assert_eq(seen_ids.size(), 20, "Total unique perks must equal 20")
	assert_true(PerkCatalog.find_perk(&"nonexistent_perk").is_empty(), "Unknown perk id must return empty dict")

func test_list_for_role_and_defaults() -> void:
	assert_eq(PerkCatalog.list_for_role(false), PerkCatalog.GNOME_PERKS, "Gnome list should return GNOME_PERKS")
	assert_eq(PerkCatalog.list_for_role(true), PerkCatalog.KNIGHT_PERKS, "Knight list should return KNIGHT_PERKS")
	assert_eq(PerkCatalog.default_loadout(false).size(), PerkCatalog.MAX_PERKS_PER_LOADOUT, "Default gnome loadout must have 2 perks")
	assert_eq(PerkCatalog.default_loadout(true).size(), PerkCatalog.MAX_PERKS_PER_LOADOUT, "Default knight loadout must have 2 perks")

func test_sanitize_loadout_enforces_two_slots_deduplicates_and_filters_role() -> void:
	var dirty_gnome := [
		PerkCatalog.GNOME_DRY_BOOTS,
		PerkCatalog.GNOME_DRY_BOOTS,
		PerkCatalog.KNIGHT_RUIN_KICK,
		&"bogus_perk",
		PerkCatalog.GNOME_STEADY_HANDS,
		PerkCatalog.GNOME_CUTPURSE,
	]
	var cleaned_gnome := PerkCatalog.sanitize_loadout(false, dirty_gnome)
	assert_eq(cleaned_gnome.size(), 2, "Sanitized gnome loadout must cap at 2 slots")
	assert_eq(cleaned_gnome[0], PerkCatalog.GNOME_DRY_BOOTS, "First valid gnome perk preserved")
	assert_eq(cleaned_gnome[1], PerkCatalog.GNOME_STEADY_HANDS, "Second valid unique gnome perk preserved")

	var empty_knight := PerkCatalog.sanitize_loadout(true, [PerkCatalog.GNOME_CUTPURSE, &"invalid"])
	assert_eq(empty_knight, PerkCatalog.default_loadout(true), "Invalid knight loadout falls back to default 2 perks")

	var single_knight := PerkCatalog.sanitize_loadout(true, [PerkCatalog.KNIGHT_NO_ESCAPE])
	assert_eq(single_knight.size(), 2, "Single-perk loadout must pad to 2 slots")
	assert_eq(single_knight[0], PerkCatalog.KNIGHT_NO_ESCAPE, "Explicit perk stays in slot 0")
	assert_ne(single_knight[1], PerkCatalog.KNIGHT_NO_ESCAPE, "Fallback slot must not duplicate slot 0")

func test_build_gnome_modifiers_reflects_active_perks() -> void:
	var baseline := PerkCatalog.build_gnome_modifiers([])
	assert_false(baseline["soft_landing"], "Baseline should not enable soft_landing")
	assert_eq(baseline["track_lifetime"], 7.0, "Baseline track lifetime must be 7.0s")
	assert_eq(baseline["npc_cost"], 2, "Baseline NPC cost must be 2")
	assert_eq(baseline["rescue_speed_mult"], 1.0, "Baseline rescue multiplier must be 1.0")
	assert_eq(baseline["skill_check_zone_mult"], 1.0, "Baseline skill check zone mult must be 1.0")

	var stealth_vip := PerkCatalog.build_gnome_modifiers([PerkCatalog.GNOME_DRY_BOOTS, PerkCatalog.GNOME_BLACK_MARKET_VIP])
	assert_eq(stealth_vip["track_lifetime"], 3.0, "Dry Boots cuts track lifetime to 3.0s")
	assert_eq(stealth_vip["post_vault_silent"], 2.5, "Dry Boots grants 2.5s post-vault silent tracks")
	assert_eq(stealth_vip["npc_cost"], 1, "Black Market VIP reduces NPC cost to 1")
	assert_eq(stealth_vip["mouse_free_mult"], 2.0, "Black Market VIP doubles Mouse King free speed")
	assert_true(stealth_vip["npc_aura"], "Black Market VIP enables NPC aura")

	var steady_cutpurse := PerkCatalog.build_gnome_modifiers([PerkCatalog.GNOME_STEADY_HANDS, PerkCatalog.GNOME_CUTPURSE])
	assert_eq(steady_cutpurse["skill_check_zone_mult"], 1.45, "Steady Hands widens skill check zone")
	assert_eq(steady_cutpurse["skill_check_great_bonus"], 0.07, "Steady Hands boosts great bonus to +7%")
	assert_eq(steady_cutpurse["skill_check_ping_delay"], 2.0, "Steady Hands delays miss ping by 2.0s")
	assert_eq(steady_cutpurse["rescue_speed_mult"], 1.35, "Cutpurse speeds rescue by +35%")

func test_build_knight_modifiers_reflects_active_perks() -> void:
	var baseline := PerkCatalog.build_knight_modifiers([])
	assert_eq(baseline["break_speed_mult"], 1.0, "Baseline break speed must be 1.0")
	assert_eq(baseline["kick_regress"], 0.10, "Baseline kick regress must be 10%")
	assert_eq(baseline["kick_spark_sec"], 0.0, "Baseline kick spark must be 0s")
	assert_eq(baseline["pen_lock_mult"], 1.0, "Baseline pen lock mult must be 1.0")
	assert_eq(baseline["endgame_speed_mult"], 1.0, "Baseline endgame speed mult must be 1.0")

	var control := PerkCatalog.build_knight_modifiers([PerkCatalog.KNIGHT_RUIN_KICK, PerkCatalog.KNIGHT_IRON_LOCK])
	assert_eq(control["kick_regress"], 0.18, "Ruin Kick raises kick regress to 18%")
	assert_eq(control["kick_spark_sec"], 15.0, "Ruin Kick adds 15s sparks")
	assert_eq(control["pen_lock_mult"], 1.25, "Iron Lock extends pen unlock by 25%")
	assert_true(control["pen_remote_ping"], "Iron Lock enables remote pen ping")

	var chase := PerkCatalog.build_knight_modifiers([PerkCatalog.KNIGHT_SNARE_SNAPPER, PerkCatalog.KNIGHT_NO_ESCAPE])
	assert_eq(chase["snare_duration_mult"], 0.65, "Snare Snapper cuts snare duration by 35%")
	assert_eq(chase["snare_reveal_sec"], 3.0, "Snare Snapper reveals snare owner for 3s")
	assert_eq(chase["carry_wriggle_resist"], 0.85, "No Escape resists wriggle")
	assert_eq(chase["endgame_speed_mult"], 1.06, "No Escape grants +6% endgame speed")
