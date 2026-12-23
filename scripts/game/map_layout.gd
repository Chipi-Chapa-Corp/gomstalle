extends RefCounted
class_name BazaarLayout

const HALF_WIDTH := 33.0
const HALF_DEPTH := 28.0
const CELLAR_Y := -3.5
const GROUND_Y := 0.0
const AWNING_Y := 3.0
const GALLERY_Y := 4.2
const BATTLEMENT_Y := 4.2

const GNOME_HEIGHT := 0.72
const GNOME_CROUCH_HEIGHT := 0.52
const KNIGHT_HEIGHT := 2.2
const CRAWL_CLEARANCE := 0.88

const SUNSTONES: Array[Dictionary] = [
	{"id": 0, "name": "Банкетный Алтарь", "pos": Vector3(14.0, 0.0, -14.0), "zone": "Banquet"},
	{"id": 1, "name": "Рыночный Монолит", "pos": Vector3(-18.0, 0.0, 6.0), "zone": "WestPlaza"},
	{"id": 2, "name": "Кузнечный Камень", "pos": Vector3(25.0, 3.0, -17.0), "zone": "Blacksmith"},
	{"id": 3, "name": "Винный Камень", "pos": Vector3(-6.0, -3.5, 16.0), "zone": "Cellar"},
]

const PEN_POS := Vector3(0.0, -3.5, 9.0)
const PEN_WELL_TOP := Vector3(0.0, 0.0, 9.0)
const BURROW_POS := Vector3(26.0, 0.0, 19.0)
const BURROW_DRAIN_EXIT := Vector3(20.0, 0.0, 19.5)

const RELIC_SPAWNS: Array[Vector3] = [
	Vector3(-23.0, 0.0, -16.0),
	Vector3(-20.0, 0.0, 14.0),
	Vector3(23.0, 0.0, -8.0),
	Vector3(-12.0, -3.5, 12.0),
	Vector3(19.0, 4.2, 6.0),
]

const MUSHROOM_SPAWNS: Array[Vector3] = [
	Vector3(-24.0, 0.0, -4.0),
	Vector3(-14.0, 0.0, 20.0),
	Vector3(6.0, 0.0, 22.0),
	Vector3(28.0, 0.0, 4.0),
	Vector3(-14.0, -3.5, 6.0),
	Vector3(16.0, 0.0, 2.0),
]

const KNIGHT_SPAWNS: Array[Vector3] = [
	Vector3(6.0, 0.0, -4.0),
	Vector3(-5.25, 0.0, -5.25),
	Vector3(12.0, 0.0, 14.0),
	Vector3(-9.0, 0.0, 7.0),
]

const GNOME_SPAWNS: Array[Vector3] = [
	Vector3(-24.0, 0.0, 18.0),
	Vector3(-18.0, 0.0, 21.0),
	Vector3(-24.0, 0.0, -14.0),
	Vector3(16.0, 0.0, -10.5),
	Vector3(24.0, 0.0, -8.0),
	Vector3(22.0, 0.0, 12.0),
	Vector3(-25.0, 0.0, 10.0),
	Vector3(2.0, 0.0, 22.0),
	Vector3(14.0, 0.0, 21.0),
	Vector3(-10.0, 0.0, 22.0),
]

const SIDE_NPCS: Dictionary = {
	"mouse_king": {
		"name": "Мышиный Король",
		"pos": Vector3(-11.0, -3.5, 10.5),
		"tunnel_a": Vector3(-12.0, -3.5, 9.0),
		"tunnel_b": Vector3(-19.0, 0.0, -6.0),
	},
	"witch": {
		"name": "Лесная Ведьма",
		"pos": Vector3(-24.5, 0.0, -10.5),
		"mist_radius": 7.5,
		"mist_height": 1.35,
	},
	"owl": {
		"name": "Сова-Страж",
		"pos": Vector3(0.0, 7.6, 5.5),
		"watch_center": Vector3(0.0, 0.0, 5.5),
		"watch_radius": 14.5,
	},
	"goblin": {
		"name": "Гоблин-Барыга",
		"pos": Vector3(24.5, 0.0, -10.5),
	},
	"wizard_ghost": {
		"name": "Призрак Короля Магов",
		"pos": Vector3(13.0, 4.2, -19.0),
	},
}

const CHASE_ROUTES: Array[Dictionary] = [
	{"index": 1, "id": &"awning_skyway", "name": "Тенты и Контрфорс", "tier": "S", "center": Vector3(-2.0, 3.0, -1.0)},
	{"index": 2, "id": &"banquet_tables", "name": "Пиршественные Столы", "tier": "S", "center": Vector3(6.0, 0.0, -14.5)},
	{"index": 3, "id": &"dumbwaiter_shelves", "name": "Лифт и Полки Специй", "tier": "S", "center": Vector3(-12.5, 0.0, -15.5)},
	{"index": 4, "id": &"apothecary_shutter", "name": "Аптека и Прыжок в Ставню", "tier": "S", "center": Vector3(-22.0, 0.0, -16.5)},
	{"index": 5, "id": &"clocktower_pen", "name": "Колодец и 3 Выхода Загона", "tier": "S", "center": Vector3(0.0, -3.5, 9.0)},
	{"index": 6, "id": &"hearth_flue", "name": "Камин и Дымоход", "tier": "A", "center": Vector3(-7.0, 0.0, -14.5)},
	{"index": 7, "id": &"spice_curtains", "name": "Ряды Пряностей (Шторы)", "tier": "A", "center": Vector3(-22.5, 0.0, 6.0)},
	{"index": 8, "id": &"blacksmith_forge", "name": "Кузница Гоблина", "tier": "A", "center": Vector3(22.5, 0.0, -14.0)},
	{"index": 9, "id": &"wine_cellar", "name": "Погреб и Бочки-Баррикады", "tier": "A", "center": Vector3(-10.0, -3.5, 14.0)},
	{"index": 10, "id": &"battlement_escape", "name": "Бойницы и Побег в Нору", "tier": "S", "center": Vector3(21.0, 4.2, 8.0)},
]

const AWNINGS: Array[Dictionary] = [
	{"id": "awning_west", "pos": Vector3(-12.5, 3.0, -1.0), "size": Vector3(6.2, 0.25, 4.2), "rope_pos": Vector3(-9.5, 0.0, 1.4)},
	{"id": "awning_mid", "pos": Vector3(-4.0, 3.0, -0.5), "size": Vector3(6.2, 0.25, 4.2), "rope_pos": Vector3(-1.0, 0.0, 1.9)},
	{"id": "awning_east", "pos": Vector3(4.2, 3.0, 0.5), "size": Vector3(5.6, 0.25, 4.0), "rope_pos": Vector3(7.0, 0.0, 2.5)},
]

const BREAKABLES: Array[Dictionary] = [
	{"id": "brk_apothecary_rack", "kind": "herb_rack", "pos": Vector3(-18.0, 1.0, -19.0), "size": Vector3(0.7, 2.0, 2.2), "time": 1.8},
	{"id": "brk_banquet_chairs_a", "kind": "chairs", "pos": Vector3(3.0, 0.65, -14.5), "size": Vector3(1.6, 1.3, 1.4), "time": 1.2},
	{"id": "brk_banquet_chairs_b", "kind": "chairs", "pos": Vector3(10.0, 0.65, -14.5), "size": Vector3(1.6, 1.3, 1.4), "time": 1.2},
	{"id": "brk_spice_barrel_a", "kind": "barrel_pallet", "pos": Vector3(-18.5, 0.65, 2.5), "size": Vector3(1.6, 1.3, 1.2), "time": 1.6},
	{"id": "brk_spice_barrel_b", "kind": "barrel_pallet", "pos": Vector3(-18.5, 0.65, 10.0), "size": Vector3(1.6, 1.3, 1.2), "time": 1.6},
	{"id": "brk_pen_sluice", "kind": "sluice_door", "pos": Vector3(7.8, -2.5, 9.0), "size": Vector3(0.6, 2.0, 2.2), "time": 2.0},
	{"id": "brk_forge_cart", "kind": "coal_cart", "pos": Vector3(18.0, 0.85, -13.0), "size": Vector3(1.4, 1.7, 2.0), "time": 1.8},
	{"id": "brk_siege_ladder", "kind": "siege_ladder", "pos": Vector3(23.5, 2.1, 8.0), "size": Vector3(1.2, 4.2, 1.0), "time": 1.6},
]

const DUMBWAITER_POS := Vector3(-10.5, 0.0, -13.0)
const DUMBWAITER_FLOORS: Array[float] = [-3.5, 0.0, 4.2]

const CURTAIN_STALLS: Array[Dictionary] = [
	{"id": "curtain_0", "pos": Vector3(-24.0, 0.0, 2.0), "size": Vector3(4.6, 2.2, 2.2)},
	{"id": "curtain_1", "pos": Vector3(-24.0, 0.0, 6.5), "size": Vector3(4.6, 2.2, 2.2)},
	{"id": "curtain_2", "pos": Vector3(-24.0, 0.0, 11.0), "size": Vector3(4.6, 2.2, 2.2)},
	{"id": "curtain_3", "pos": Vector3(-14.5, 0.0, 11.0), "size": Vector3(4.6, 2.2, 2.2)},
]

const CASK_BARRICADES: Array[Dictionary] = [
	{"id": "cask_a", "pos": Vector3(-10.0, -2.6, 12.5), "size": Vector3(1.8, 1.7, 1.2)},
	{"id": "cask_b", "pos": Vector3(-10.0, -2.6, 16.5), "size": Vector3(1.8, 1.7, 1.2)},
]

const HAY_CARTS: Array[Dictionary] = [
	{"id": "hay_plaza", "pos": Vector3(-4.0, 0.65, 3.0), "size": Vector3(3.2, 1.3, 2.2)},
	{"id": "hay_battlement", "pos": Vector3(24.5, 0.65, 11.0), "size": Vector3(3.4, 1.3, 2.4)},
	{"id": "hay_pen_well", "pos": Vector3(0.0, -3.1, 6.2), "size": Vector3(2.8, 0.8, 2.2)},
]

static func is_inside_bounds(point: Vector3) -> bool:
	return absf(point.x) <= HALF_WIDTH and absf(point.z) <= HALF_DEPTH and point.y >= CELLAR_Y - 1.5 and point.y <= 14.0

static func is_in_hay_cushion(point: Vector3) -> bool:
	for cart in HAY_CARTS:
		var center: Vector3 = cart["pos"]
		var half: Vector3 = cart["size"] * 0.5 + Vector3(0.6, 1.1, 0.6)
		if absf(point.x - center.x) <= half.x and absf(point.z - center.z) <= half.z and absf(point.y - center.y) <= half.y:
			return true
	return false
