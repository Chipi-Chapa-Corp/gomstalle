extends RefCounted
class_name PerkCatalog

const MAX_PERKS_PER_LOADOUT := 2

const ROLE_GNOME := "gnome"
const ROLE_KNIGHT := "knight"

const GNOME_SOFT_LANDING := &"soft_landing"
const GNOME_GHOST_HEM := &"ghost_hem"
const GNOME_QUICK_SNARE := &"quick_snare"
const GNOME_DRY_BOOTS := &"dry_boots"
const GNOME_OWL_BLINDSPOT := &"owl_blindspot"
const GNOME_FAKE_CRANK := &"fake_crank"
const GNOME_CUTPURSE := &"cutpurse"
const GNOME_IRON_WRIGGLE := &"iron_wriggle"
const GNOME_BLACK_MARKET_VIP := &"black_market_vip"
const GNOME_STEADY_HANDS := &"steady_hands"

const KNIGHT_SIEGE_BREAKER := &"siege_breaker"
const KNIGHT_PLUNGE_CRUSH := &"plunge_crush"
const KNIGHT_SNARE_SNAPPER := &"snare_snapper"
const KNIGHT_PIERCING_BEAM := &"piercing_beam"
const KNIGHT_BELFRY_WATCH := &"belfry_watch"
const KNIGHT_BLOODHOUND := &"bloodhound"
const KNIGHT_IRON_LOCK := &"iron_lock"
const KNIGHT_RUIN_KICK := &"ruin_kick"
const KNIGHT_ROYAL_BRIBE := &"royal_bribe"
const KNIGHT_NO_ESCAPE := &"no_escape"

const GNOME_PERKS: Array[Dictionary] = [
	{
		"id": GNOME_SOFT_LANDING,
		"role": ROLE_GNOME,
		"category": "Паркур",
		"name": "Мягкие Лапки",
		"short": "Дроп без стана +20% рывок 1.5с (КД 25с)",
		"accent": Color("4de094"),
	},
	{
		"id": GNOME_GHOST_HEM,
		"role": ROLE_GNOME,
		"category": "Паркур",
		"name": "Шёпот Ткани",
		"short": "Скатерти и шторы не колышутся на Ctrl",
		"accent": Color("4de094"),
	},
	{
		"id": GNOME_QUICK_SNARE,
		"role": ROLE_GNOME,
		"category": "Паркур",
		"name": "Хитрый Крючок",
		"short": "Q-лиана на 40% быстрее и скрыта >4м",
		"accent": Color("4de094"),
	},
	{
		"id": GNOME_DRY_BOOTS,
		"role": ROLE_GNOME,
		"category": "Стелс",
		"name": "Сухие Сапоги",
		"short": "Следы 3с вместо 7с; 2.5с чисто после вольта",
		"accent": Color("57dcf2"),
	},
	{
		"id": GNOME_OWL_BLINDSPOT,
		"role": ROLE_GNOME,
		"category": "Стелс",
		"name": "Слепая Зона Совы",
		"short": "Сова не палит бег; мотыльки с задержкой 2с",
		"accent": Color("57dcf2"),
	},
	{
		"id": GNOME_FAKE_CRANK,
		"role": ROLE_GNOME,
		"category": "Стелс",
		"name": "Кукловод",
		"short": "Лифт/штора/бочка дают ложные шаги 3с",
		"accent": Color("57dcf2"),
	},
	{
		"id": GNOME_CUTPURSE,
		"role": ROLE_GNOME,
		"category": "Сэйв",
		"name": "Ловкие Пальцы",
		"short": "Мешок и Загон +35%; оба +15% скорости 3с",
		"accent": Color("f3c465"),
	},
	{
		"id": GNOME_IRON_WRIGGLE,
		"role": ROLE_GNOME,
		"category": "Сэйв",
		"name": "Вёрткий в Мешке",
		"short": "Брыкание сильнее +30% + аура Рыцаря команде",
		"accent": Color("f3c465"),
	},
	{
		"id": GNOME_BLACK_MARKET_VIP,
		"role": ROLE_GNOME,
		"category": "NPC",
		"name": "Свой в Подполье",
		"short": "Ведьма/Гоблин за 1 предмет; Мышь ×2 + ауры NPC",
		"accent": Color("be86ff"),
	},
	{
		"id": GNOME_STEADY_HANDS,
		"role": ROLE_GNOME,
		"category": "Задачи",
		"name": "Ровные Руки",
		"short": "Шире skill-check (+7% идеал), пинг позже 2с",
		"accent": Color("be86ff"),
	},
]

const KNIGHT_PERKS: Array[Dictionary] = [
	{
		"id": KNIGHT_SIEGE_BREAKER,
		"role": ROLE_KNIGHT,
		"category": "Слом",
		"name": "Крушитель",
		"short": "Ломает баррикады, стулья и канаты на 45% быстрее",
		"accent": Color("f4665c"),
	},
	{
		"id": KNIGHT_PLUNGE_CRUSH,
		"role": ROLE_KNIGHT,
		"category": "Слом",
		"name": "Тяжёлый Спрыг",
		"short": "Спрыг без стана + ударная волна 2.5м (слоу)",
		"accent": Color("f4665c"),
	},
	{
		"id": KNIGHT_SNARE_SNAPPER,
		"role": ROLE_KNIGHT,
		"category": "Слом",
		"name": "Стальные Поножи",
		"short": "Выход из лианы -35% + аура гнома на 3с",
		"accent": Color("f4665c"),
	},
	{
		"id": KNIGHT_PIERCING_BEAM,
		"role": ROLE_KNIGHT,
		"category": "Слежка",
		"name": "Пронзающий Фонарь",
		"short": "Пробивает туман Ведьмы и держит следы +3с",
		"accent": Color("f3c465"),
	},
	{
		"id": KNIGHT_BELFRY_WATCH,
		"role": ROLE_KNIGHT,
		"category": "Слежка",
		"name": "Зоркий Ястреб",
		"short": "С этажа +1 шум внизу даёт 3с прямую ауру",
		"accent": Color("f3c465"),
	},
	{
		"id": KNIGHT_BLOODHOUND,
		"role": ROLE_KNIGHT,
		"category": "Слежка",
		"name": "Гончая",
		"short": "Реликвия и раненый гном звенят каждые 1.5с",
		"accent": Color("f3c465"),
	},
	{
		"id": KNIGHT_IRON_LOCK,
		"role": ROLE_KNIGHT,
		"category": "Контроль",
		"name": "Тяжёлый Засов",
		"short": "Загон +25% дольше; пинг при >14м на взлом/дроп",
		"accent": Color("57dcf2"),
	},
	{
		"id": KNIGHT_RUIN_KICK,
		"role": ROLE_KNIGHT,
		"category": "Контроль",
		"name": "Проклятый Пинок",
		"short": "Удар по Камню -12% + искры 15с с пингом",
		"accent": Color("57dcf2"),
	},
	{
		"id": KNIGHT_ROYAL_BRIBE,
		"role": ROLE_KNIGHT,
		"category": "NPC",
		"name": "Королевский Подкуп",
		"short": "Гоблин сдаёт бесплатно (25с); Сова +30% радиус",
		"accent": Color("be86ff"),
	},
	{
		"id": KNIGHT_NO_ESCAPE,
		"role": ROLE_KNIGHT,
		"category": "Финал",
		"name": "Железная Хватка",
		"short": "Меньше замедления в мешке; в финале +10% скорости",
		"accent": Color("be86ff"),
	},
]

static func list_for_role(is_knight: bool) -> Array[Dictionary]:
	return KNIGHT_PERKS if is_knight else GNOME_PERKS

static func find_perk(perk_id: StringName) -> Dictionary:
	for entry in GNOME_PERKS:
		if entry["id"] == perk_id:
			return entry
	for entry in KNIGHT_PERKS:
		if entry["id"] == perk_id:
			return entry
	return {}

static func default_loadout(is_knight: bool) -> Array[StringName]:
	if is_knight:
		return [KNIGHT_SIEGE_BREAKER, KNIGHT_PIERCING_BEAM]
	return [GNOME_SOFT_LANDING, GNOME_CUTPURSE]

static func sanitize_loadout(is_knight: bool, raw_perks: Array) -> Array[StringName]:
	var valid_ids: Array[StringName] = []
	for entry in list_for_role(is_knight):
		valid_ids.append(entry["id"])
	var cleaned: Array[StringName] = []
	for raw_item in raw_perks:
		var perk_id := StringName(raw_item)
		if valid_ids.has(perk_id) and not cleaned.has(perk_id):
			cleaned.append(perk_id)
			if cleaned.size() >= MAX_PERKS_PER_LOADOUT:
				break
	for fallback_id in default_loadout(is_knight):
		if cleaned.size() >= MAX_PERKS_PER_LOADOUT:
			break
		if not cleaned.has(fallback_id):
			cleaned.append(fallback_id)
	return cleaned

static func has_perk(loadout: Array, perk_id: StringName) -> bool:
	for item in loadout:
		if StringName(item) == perk_id:
			return true
	return false

static func build_gnome_modifiers(loadout: Array) -> Dictionary:
	return {
		"soft_landing": has_perk(loadout, GNOME_SOFT_LANDING),
		"ghost_hem": has_perk(loadout, GNOME_GHOST_HEM),
		"snare_plant_mult": 0.6 if has_perk(loadout, GNOME_QUICK_SNARE) else 1.0,
		"snare_stealth_range": 4.0 if has_perk(loadout, GNOME_QUICK_SNARE) else 99.0,
		"track_lifetime": 3.0 if has_perk(loadout, GNOME_DRY_BOOTS) else 7.0,
		"post_vault_silent": 2.5 if has_perk(loadout, GNOME_DRY_BOOTS) else 0.0,
		"owl_immune": has_perk(loadout, GNOME_OWL_BLINDSPOT),
		"moth_delay": 2.0 if has_perk(loadout, GNOME_OWL_BLINDSPOT) else 0.0,
		"fake_crank": has_perk(loadout, GNOME_FAKE_CRANK),
		"rescue_speed_mult": 1.35 if has_perk(loadout, GNOME_CUTPURSE) else 1.0,
		"rescue_haste_sec": 3.0 if has_perk(loadout, GNOME_CUTPURSE) else 0.0,
		"wriggle_mult": 1.3 if has_perk(loadout, GNOME_IRON_WRIGGLE) else 1.0,
		"wriggle_aura": has_perk(loadout, GNOME_IRON_WRIGGLE),
		"npc_cost": 1 if has_perk(loadout, GNOME_BLACK_MARKET_VIP) else 2,
		"mouse_free_mult": 2.0 if has_perk(loadout, GNOME_BLACK_MARKET_VIP) else 1.0,
		"npc_aura": has_perk(loadout, GNOME_BLACK_MARKET_VIP),
		"skill_check_zone_mult": 1.45 if has_perk(loadout, GNOME_STEADY_HANDS) else 1.0,
		"skill_check_great_bonus": 0.07 if has_perk(loadout, GNOME_STEADY_HANDS) else 0.03,
		"skill_check_ping_delay": 2.0 if has_perk(loadout, GNOME_STEADY_HANDS) else 0.0,
	}

static func build_knight_modifiers(loadout: Array) -> Dictionary:
	return {
		"break_speed_mult": 1.45 if has_perk(loadout, KNIGHT_SIEGE_BREAKER) else 1.0,
		"plunge_crush": has_perk(loadout, KNIGHT_PLUNGE_CRUSH),
		"snare_duration_mult": 0.65 if has_perk(loadout, KNIGHT_SNARE_SNAPPER) else 1.0,
		"snare_reveal_sec": 3.0 if has_perk(loadout, KNIGHT_SNARE_SNAPPER) else 0.0,
		"pierce_mist": has_perk(loadout, KNIGHT_PIERCING_BEAM),
		"extra_track_sec": 3.0 if has_perk(loadout, KNIGHT_PIERCING_BEAM) else 0.0,
		"belfry_watch": has_perk(loadout, KNIGHT_BELFRY_WATCH),
		"bloodhound": has_perk(loadout, KNIGHT_BLOODHOUND),
		"pen_lock_mult": 1.25 if has_perk(loadout, KNIGHT_IRON_LOCK) else 1.0,
		"pen_remote_ping": has_perk(loadout, KNIGHT_IRON_LOCK),
		"kick_regress": 0.12 if has_perk(loadout, KNIGHT_RUIN_KICK) else 0.05,
		"kick_spark_sec": 15.0 if has_perk(loadout, KNIGHT_RUIN_KICK) else 0.0,
		"free_goblin_bribe": has_perk(loadout, KNIGHT_ROYAL_BRIBE),
		"owl_radius_mult": 1.3 if has_perk(loadout, KNIGHT_ROYAL_BRIBE) else 1.0,
		"carry_wriggle_resist": 0.55 if has_perk(loadout, KNIGHT_NO_ESCAPE) else 1.0,
		"endgame_speed_mult": 1.1 if has_perk(loadout, KNIGHT_NO_ESCAPE) else 1.0,
	}
