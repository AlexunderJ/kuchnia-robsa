class_name Recipes
extends RefCounted

const INGREDIENTS := {
	"meat": {
		"id": "meat",
		"name": "MIĘSO",
		"short": "MIĘSO",
		"side": "left",
		"color": Color("#e09f4c"),
		"bg": Color("#f9e3be"),
		"icon": "res://assets/sprites/ing_meat.png",
	},
	"veg": {
		"id": "veg",
		"name": "WARZYWA",
		"short": "WARZYWA",
		"side": "left",
		"color": Color("#5cb85c"),
		"bg": Color("#d8f3d8"),
		"icon": "res://assets/sprites/ing_veg.png",
	},
	"fruit": {
		"id": "fruit",
		"name": "OWOCE",
		"short": "OWOCE",
		"side": "left",
		"color": Color("#e05a47"),
		"bg": Color("#fbd6d0"),
		"icon": "res://assets/sprites/ing_fruit.png",
	},
	"water": {
		"id": "water",
		"name": "WODA",
		"short": "WODA",
		"side": "right",
		"color": Color("#4da6e8"),
		"bg": Color("#d5ecfc"),
		"icon": "res://assets/sprites/ing_water.png",
	},
	"sugar": {
		"id": "sugar",
		"name": "CUKIER",
		"short": "CUKIER",
		"side": "right",
		"color": Color("#7aa8c7"),
		"bg": Color("#e8f4fb"),
		"icon": "res://assets/sprites/ing_sugar.png",
	},
	"spices": {
		"id": "spices",
		"name": "PRZYPRAWY",
		"short": "PRZYPRAWY",
		"side": "right",
		"color": Color("#d9483b"),
		"bg": Color("#fad4d0"),
		"icon": "res://assets/sprites/ing_spices.png",
	},
}

const LEFT_ORDER: Array[String] = ["meat", "veg", "fruit"]
const RIGHT_ORDER: Array[String] = ["water", "sugar", "spices"]

# Przepisy podzielone wg poziomu (im wyższy poziom, tym dłuższe i bogatsze potrawy!)
const DISHES: Array[Dictionary] = [
	# Poziom 1 — 2-3 skladniki (rozgrzewka na 2 palnikach)
	{
		"name": "ZUPA SMAROWA ECHO3",
		"steps": ["water", "veg", "spices"],
		"points": 120,
		"tier": 1,
	},
	{
		"name": "KOMPOT ZE ŚRUBEK",
		"steps": ["water", "fruit", "sugar"],
		"points": 120,
		"tier": 1,
	},
	{
		"name": "ROSÓŁ MECHANIKA",
		"steps": ["water", "meat", "veg"],
		"points": 130,
		"tier": 1,
	},
	{
		"name": "PŁONĄCY GAŹNIK",
		"steps": ["meat", "spices"],
		"points": 100,
		"tier": 1,
	},
	{
		"name": "DŻEM Z USZCZELKI",
		"steps": ["fruit", "sugar"],
		"points": 100,
		"tier": 1,
	},
	{
		"name": "SAŁATKA KOSMICZNA 404",
		"steps": ["veg", "fruit", "spices"],
		"points": 130,
		"tier": 1,
	},
	# Poziom 2 — 4 skladniki (3 palniki)
	{
		"name": "GULASZ Z REAKTORA",
		"steps": ["meat", "veg", "water", "spices"],
		"points": 180,
		"tier": 2,
	},
	{
		"name": "OŚMIORNICZY BIGOS TURBO",
		"steps": ["meat", "veg", "spices", "water"],
		"points": 190,
		"tier": 2,
	},
	{
		"name": "KARMELIZOWANY TŁOK",
		"steps": ["meat", "sugar", "spices", "fruit"],
		"points": 185,
		"tier": 2,
	},
	{
		"name": "SZEJK Z CHŁODZIWA",
		"steps": ["water", "fruit", "sugar", "fruit"],
		"points": 175,
		"tier": 2,
	},
	{
		"name": "DESER KAPITANA NA OSTRO",
		"steps": ["fruit", "sugar", "spices", "water"],
		"points": 190,
		"tier": 2,
	},
	# Poziom 3 — 5 skladnikow (4 palniki)
	{
		"name": "SŁODKI CHILI-KRAKEN",
		"steps": ["meat", "veg", "fruit", "sugar", "spices"],
		"points": 260,
		"tier": 3,
	},
	{
		"name": "LECZO Z SILNIKA NR 3",
		"steps": ["veg", "meat", "spices", "water", "sugar"],
		"points": 270,
		"tier": 3,
	},
	{
		"name": "KOSMICZNY KOCIOŁ ROBSA",
		"steps": ["water", "meat", "veg", "fruit", "spices"],
		"points": 280,
		"tier": 3,
	},
	{
		"name": "BULION Z HIPERNAPĘDU",
		"steps": ["water", "meat", "spices", "veg", "spices"],
		"points": 275,
		"tier": 3,
	},
	# Poziom 4+ — 5-6 skladnikow (5 palnikow)
	{
		"name": "TURBOKOCIOŁ KAPITANA",
		"steps": ["water", "meat", "veg", "spices", "sugar", "fruit"],
		"points": 340,
		"tier": 4,
	},
	{
		"name": "GALAKTYCZNY BIGOS MACKOWY",
		"steps": ["meat", "veg", "water", "spices", "meat", "spices"],
		"points": 350,
		"tier": 4,
	},
	{
		"name": "SUPERNOVA ZUPA MECHANIKA",
		"steps": ["water", "veg", "fruit", "sugar", "spices", "meat"],
		"points": 360,
		"tier": 4,
	},
	# Poziom 5+ — 6 skladnikow na pelnej mocy (6 palnikow!)
	{
		"name": "EKSPERYMENT ECHO3 MAX",
		"steps": ["meat", "water", "veg", "fruit", "sugar", "spices"],
		"points": 420,
		"tier": 5,
	},
	{
		"name": "PIEKŁO W KAMBUZIE 6X",
		"steps": ["spices", "meat", "veg", "spices", "water", "sugar"],
		"points": 440,
		"tier": 5,
	},
	{
		"name": "UCZTA 6 MACEK ROBSA",
		"steps": ["fruit", "meat", "veg", "water", "sugar", "spices"],
		"points": 450,
		"tier": 5,
	},
]


static func pick_recipe(level: int, avoid_name: String = "") -> Dictionary:
	# Prefer recipes from the current level tier (so recipes visibly get longer each level!)
	var target_tier := clampi(level, 1, 5)
	var primary: Array[Dictionary] = []
	var secondary: Array[Dictionary] = []
	for dish in DISHES:
		var t := int(dish["tier"])
		if str(dish["name"]) == avoid_name:
			continue
		if t == target_tier:
			primary.append(dish)
		elif t == target_tier - 1:
			secondary.append(dish)

	# 80% from current tier (longer!), 20% from previous tier for variety
	var pool: Array[Dictionary] = primary
	if (primary.is_empty() or (not secondary.is_empty() and randf() < 0.2)):
		pool = secondary
	if pool.is_empty():
		return DISHES[0].duplicate(true)
	return pool[randi() % pool.size()].duplicate(true)


static func get_ingredient(ing_id: String) -> Dictionary:
	return INGREDIENTS.get(ing_id, INGREDIENTS["meat"])
