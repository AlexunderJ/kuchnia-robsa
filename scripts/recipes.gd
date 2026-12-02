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

# Załoga ECHO3 — 8-bitowe portrety i zabawne teksty przy zmianie poziomu!
const CREW_MEMBERS: Array[Dictionary] = [
	{
		"id": "anker",
		"name": "ANKER",
		"role": "OFICER POKŁADOWY ECHO3",
		"portrait": "res://assets/sprites/crew_anker_8bit.png",
		"quotes": [
			"Świetnie gotujesz, zrób tego więcej! Nawet moja broda pachnie teraz jak gulasz z reaktora!",
			"Świetnie gotujesz, zrób tego więcej! Jak nie dorzucisz dokładki, to osobiście odkręcę zawór w kambuzie!",
			"Świetnie gotujesz, zrób tego więcej! Cały mostek czuje ten zapach — autopilot sam skręca w stronę kuchni!",
			"Świetnie gotujesz, zrób tego więcej! Mówię Ci, Robs, po takiej porcji przetrwamy nawet burzę jonową!",
		],
	},
	{
		"id": "luc",
		"name": "LUC",
		"role": "KADET STATKU ECHO3",
		"portrait": "res://assets/sprites/crew_luc_8bit.png",
		"quotes": [
			"Świetnie gotujesz, zrób tego więcej! To smakuje 100 razy lepiej niż tubki z racjami kosmicznymi!",
			"Świetnie gotujesz, zrób tego więcej! Zjadłem już trzy miski i mam wrażenie, że świecę w ciemności!",
			"Świetnie gotujesz, zrób tego więcej! Czy mogę wylizać garnek, zanim znowu się zapali?!",
			"Świetnie gotujesz, zrób tego więcej! Jak wrócimy na Ziemię, otwieramy razem bar kosmiczny!",
		],
	},
	{
		"id": "gibons",
		"name": "GIBONS MCWOVICH",
		"role": "NAWIGATOR / MECHANIK ECHO3",
		"portrait": "res://assets/sprites/crew_gibons_8bit.png",
		"quotes": [
			"Świetnie gotujesz, zrób tego więcej! Czułki mi aż drgają od tych przypraw — lepsze niż smar klasy A!",
			"Świetnie gotujesz, zrób tego więcej! Tylko nie spal nam kolejnego bezpiecznika na 6. palniku, kuzynie!",
			"Świetnie gotujesz, zrób tego więcej! Wykresy ciśnienia w silniku rosną wolniej niż mój apetyt!",
			"Świetnie gotujesz, zrób tego więcej! Z sześcioma mackami to Ty możesz jednocześnie gotować i dokręcać śruby!",
		],
	},
]

# Baza danych przepisów ECHO3 (gotowa do przyszłego rozszerzania!)
const DISHES: Array[Dictionary] = [
	# Poziom 1 — 2-3 składniki
	{
		"id": "zupa_smarowa",
		"name": "ZUPA SMAROWA ECHO3",
		"desc": "Klasyk z maszynowni. Smakuje podejrzanie dobrze jak na kolor oleju silnikowego.",
		"steps": ["water", "veg", "spices"],
		"points": 120,
		"tier": 1,
	},
	{
		"id": "kompot_srubki",
		"name": "KOMPOT ZE ŚRUBEK",
		"desc": "Słodki napój owocowy wzbogacony o żelazo (czasem dosłownie).",
		"steps": ["water", "fruit", "sugar"],
		"points": 120,
		"tier": 1,
	},
	{
		"id": "rosol_mechanika",
		"name": "ROSÓŁ MECHANIKA",
		"desc": "Postawi na nogi każdego po 12-godzinnej wachcie przy turbinie.",
		"steps": ["water", "meat", "veg"],
		"points": 130,
		"tier": 1,
	},
	{
		"id": "plonacy_gaznik",
		"name": "PŁONĄCY GAŹNIK",
		"desc": "Szybkie, mięsne i ostre tak, że załącza czujnik dymu na mostku.",
		"steps": ["meat", "spices"],
		"points": 100,
		"tier": 1,
	},
	{
		"id": "dzem_uszczelka",
		"name": "DŻEM Z USZCZELKI",
		"desc": "Gęsty, lepki i pyszny — awaryjnie uszczelnia też śluzę nr 2.",
		"steps": ["fruit", "sugar"],
		"points": 100,
		"tier": 1,
	},
	{
		"id": "salatka_404",
		"name": "SAŁATKA KOSMICZNA 404",
		"desc": "Kalorie nie znalezione, ale chrupie znakomicie.",
		"steps": ["veg", "fruit", "spices"],
		"points": 130,
		"tier": 1,
	},
	# Poziom 2 — 4 składniki
	{
		"id": "gulasz_reaktor",
		"name": "GULASZ Z REAKTORA",
		"desc": "Bulgotliwy hit ECHO3 — grzeje jeszcze przez 40 minut po wyłączeniu palnika.",
		"steps": ["meat", "veg", "water", "spices"],
		"points": 180,
		"tier": 2,
	},
	{
		"id": "bigos_turbo",
		"name": "OŚMIORNICZY BIGOS TURBO",
		"desc": "Mieszany sześcioma mackami z prędkością nadświetlną.",
		"steps": ["meat", "veg", "spices", "water"],
		"points": 190,
		"tier": 2,
	},
	{
		"id": "karmel_tlok",
		"name": "KARMELIZOWANY TŁOK",
		"desc": "Słodko-ostry przysmak, który Anker zjada z jednego kawałka.",
		"steps": ["meat", "sugar", "spices", "fruit"],
		"points": 185,
		"tier": 2,
	},
	{
		"id": "szejk_chlodziwo",
		"name": "SZEJK Z CHŁODZIWA",
		"desc": "Orzeźwiający koktajl owocowy. Gwarantujemy: zero glikolu!",
		"steps": ["water", "fruit", "sugar", "fruit"],
		"points": 175,
		"tier": 2,
	},
	{
		"id": "deser_kapitana",
		"name": "DESER KAPITANA NA OSTRO",
		"desc": "Słodki finisz z papryczką, od której Lucowi stają włosy dęba.",
		"steps": ["fruit", "sugar", "spices", "water"],
		"points": 190,
		"tier": 2,
	},
	# Poziom 3 — 5 składników
	{
		"id": "chili_kraken",
		"name": "SŁODKI CHILI-KRAKEN",
		"desc": "Sztandarowa receptura rodziny McWovichów przekazywana z macki na mackę.",
		"steps": ["meat", "veg", "fruit", "sugar", "spices"],
		"points": 260,
		"tier": 3,
	},
	{
		"id": "leczo_silnik3",
		"name": "LECZO Z SILNIKA NR 3",
		"desc": "Gotowane na kolektorze wydechowym — aromat wyczuwalny w całej galaktyce.",
		"steps": ["veg", "meat", "spices", "water", "sugar"],
		"points": 270,
		"tier": 3,
	},
	{
		"id": "kosmiczny_kociol",
		"name": "KOSMICZNY KOCIOŁ ROBSA",
		"desc": "Wszystko co akurat nie uciekło z lodówki, połączone w idealnej harmonii.",
		"steps": ["water", "meat", "veg", "fruit", "spices"],
		"points": 280,
		"tier": 3,
	},
	{
		"id": "bulion_hiper",
		"name": "BULION Z HIPERNAPĘDU",
		"desc": "Podwójnie przyprawiony wywar — po jednej łyżce mówisz 2x szybciej.",
		"steps": ["water", "meat", "spices", "veg", "spices"],
		"points": 275,
		"tier": 3,
	},
	# Poziom 4 — 6 składników
	{
		"id": "turbokociol",
		"name": "TURBOKOCIOŁ KAPITANA",
		"desc": "Pełna mieszanka sześciu smaków na najdłuższe międzygwiezdne przeloty.",
		"steps": ["water", "meat", "veg", "spices", "sugar", "fruit"],
		"points": 340,
		"tier": 4,
	},
	{
		"id": "bigos_mackowy",
		"name": "GALAKTYCZNY BIGOS MACKOWY",
		"desc": "Podwójne mięso, podwójne przyprawy — Gibons zaklepuje dwa garnki z góry.",
		"steps": ["meat", "veg", "water", "spices", "meat", "spices"],
		"points": 350,
		"tier": 4,
	},
	{
		"id": "supernova_zupa",
		"name": "SUPERNOVA ZUPA MECHANIKA",
		"desc": "Eksplozja smaku o mocy 1.21 gigawata w jednej misce.",
		"steps": ["water", "veg", "fruit", "sugar", "spices", "meat"],
		"points": 360,
		"tier": 4,
	},
	# Poziom 5+ — 6 składników mistrzowskich
	{
		"id": "eksperyment_echo3",
		"name": "EKSPERYMENT ECHO3 MAX",
		"desc": "Każdy składnik z obu taśm w idealnej kolejności. Nobel z gastro-fizyki!",
		"steps": ["meat", "water", "veg", "fruit", "sugar", "spices"],
		"points": 420,
		"tier": 5,
	},
	{
		"id": "pieklo_6x",
		"name": "PIEKŁO W KAMBUZIE 6X",
		"desc": "Tylko dla załogantów z azbestowym podniebieniem.",
		"steps": ["spices", "meat", "veg", "spices", "water", "sugar"],
		"points": 440,
		"tier": 5,
	},
	{
		"id": "uczta_6_macek",
		"name": "UCZTA 6 MACEK ROBSA",
		"desc": "Koronne arcydzieło Robsa McWovicha — legenda statku ECHO3.",
		"steps": ["fruit", "meat", "veg", "water", "sugar", "spices"],
		"points": 450,
		"tier": 5,
	},
]

# 4 specjalne Dania Popisowe Robsa — pojawiaja sie TYLKO w trybie bonusowym (combo > 5)!
# Kolejnosc klikania: 1. Q->A->Z, 2. Z->A->Q, 3. P->L->,, 4. ,->L->P
const BONUS_DISHES: Array[Dictionary] = [
	{
		"id": "bonus_qaz",
		"name": "KASKADA LEWOBURTOWA",
		"desc": "Danie popisowe #1 (Q → A → Z): lewa taśma z góry na dół w jednym płynnym ruchu macek!",
		"steps": ["meat", "veg", "fruit"],
		"keys_hint": "Q → A → Z",
		"points": 250,
		"tier": 0,
		"bonus": true,
	},
	{
		"id": "bonus_zaq",
		"name": "REVERS Z CHŁODNI ECHO3",
		"desc": "Danie popisowe #2 (Z → A → Q): lewa taśma z dołu do góry bez mrugnięcia okiem!",
		"steps": ["fruit", "veg", "meat"],
		"keys_hint": "Z → A → Q",
		"points": 250,
		"tier": 0,
		"bonus": true,
	},
	{
		"id": "bonus_plc",
		"name": "WODOSPAD PRZYPRAWOWY",
		"desc": "Danie popisowe #3 (P → L → ,): prawa taśma z góry na dół z kosmiczną precyzją!",
		"steps": ["water", "sugar", "spices"],
		"keys_hint": "P → L → <",
		"points": 250,
		"tier": 0,
		"bonus": true,
	},
	{
		"id": "bonus_clp",
		"name": "OGNISTY GEJZER 6 MACEK",
		"desc": "Danie popisowe #4 (, → L → P): finałowy cios z prawej taśmy od dołu do góry!",
		"steps": ["spices", "sugar", "water"],
		"keys_hint": "< → L → P",
		"points": 250,
		"tier": 0,
		"bonus": true,
	},
]


static func pick_recipe(level: int, avoid_name: String = "") -> Dictionary:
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

	var pool: Array[Dictionary] = primary
	if primary.is_empty() or (not secondary.is_empty() and randf() < 0.2):
		pool = secondary
	if pool.is_empty():
		return DISHES[0].duplicate(true)
	return pool[randi() % pool.size()].duplicate(true)


static func get_dish_by_id(dish_id: String) -> Dictionary:
	for dish in DISHES:
		if str(dish["id"]) == dish_id:
			return dish
	for bdish in BONUS_DISHES:
		if str(bdish["id"]) == dish_id:
			return bdish
	return {}


static func get_all_cookbook_dishes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in DISHES:
		out.append(d)
	for b in BONUS_DISHES:
		out.append(b)
	return out


static func pick_random_crew_message(avoid_crew_id: String = "") -> Dictionary:
	var candidates: Array[Dictionary] = []
	for c in CREW_MEMBERS:
		if str(c["id"]) != avoid_crew_id:
			candidates.append(c)
	if candidates.is_empty():
		candidates = CREW_MEMBERS
	var chosen: Dictionary = candidates[randi() % candidates.size()]
	var quotes: Array = chosen["quotes"]
	var quote: String = str(quotes[randi() % quotes.size()])
	return {
		"id": str(chosen["id"]),
		"name": str(chosen["name"]),
		"role": str(chosen["role"]),
		"portrait": str(chosen["portrait"]),
		"quote": quote,
	}


static func get_ingredient(ing_id: String) -> Dictionary:
	return INGREDIENTS.get(ing_id, INGREDIENTS["meat"])
