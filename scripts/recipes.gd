class_name Recipes
extends RefCounted

const MODE_ALL := "all"
const MODE_SERIES := "series"

const INGREDIENTS := {
	"meat": {
		"id": "meat",
		"name": "MIĘSO",
		"short": "MIĘSO",
		"side": "left",
		"color": Color("#e09f4c"),
		"bg": Color("#f9e3be"),
		"icon": "res://assets/sprites/ing_meat.png",
		"series_icon": "res://assets/sprites/ing_series_meat.png",
	},
	"veg": {
		"id": "veg",
		"name": "WARZYWA",
		"short": "WARZYWA",
		"side": "left",
		"color": Color("#5cb85c"),
		"bg": Color("#d8f3d8"),
		"icon": "res://assets/sprites/ing_veg.png",
		"series_icon": "res://assets/sprites/ing_series_veg.png",
	},
	"fruit": {
		"id": "fruit",
		"name": "OWOCE",
		"short": "OWOCE",
		"side": "left",
		"color": Color("#e05a47"),
		"bg": Color("#fbd6d0"),
		"icon": "res://assets/sprites/ing_fruit.png",
		"series_icon": "res://assets/sprites/ing_series_fruit.png",
	},
	"water": {
		"id": "water",
		"name": "WODA",
		"short": "WODA",
		"side": "right",
		"color": Color("#4da6e8"),
		"bg": Color("#d5ecfc"),
		"icon": "res://assets/sprites/ing_water.png",
		"series_icon": "res://assets/sprites/ing_series_water.png",
	},
	"sugar": {
		"id": "sugar",
		"name": "CUKIER",
		"short": "CUKIER",
		"side": "right",
		"color": Color("#7aa8c7"),
		"bg": Color("#e8f4fb"),
		"icon": "res://assets/sprites/ing_sugar.png",
		"series_icon": "res://assets/sprites/ing_series_sugar.png",
	},
	"spices": {
		"id": "spices",
		"name": "PRZYPRAWY",
		"short": "PRZYPRAWY",
		"side": "right",
		"color": Color("#d9483b"),
		"bg": Color("#fad4d0"),
		"icon": "res://assets/sprites/ing_spices.png",
		"series_icon": "res://assets/sprites/ing_series_spices.png",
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

# ==============================================================================
# 40 KANONICZNYCH POTRAW ROBSA Z SERIALU ECHO3 (Sezony 1–3, komplet z Notion!)
# ==============================================================================
const SERIES_DISHES: Array[Dictionary] = [
	# --- Poziom 1 (8 potraw — 2-3 składniki) ---
	{
		"id": "s_zupa_a_la_luc",
		"name": "ZUPA À LA LUC",
		"episode": "S1O1",
		"source": "series",
		"desc": "S1O1 „Echo w Kosmosie”: fioletowy korzeń i fermentujące słoiki — Daniel notuje: „niebezpieczne, smaczne”.",
		"steps": ["veg", "water", "spices"],
		"points": 130,
		"tier": 1,
	},
	{
		"id": "s_zupa_trash7",
		"name": "ZUPA Z TRASH-7",
		"episode": "S1O2",
		"source": "series",
		"desc": "S1O2 „Cień Robsa”: wtorkowa kasza, środowe korzonki, „coś z piątku” i sól — trzecia miska zostaje na rampie!",
		"steps": ["water", "veg", "spices"],
		"points": 125,
		"tier": 1,
	},
	{
		"id": "s_omlet_orbitalny",
		"name": "OMLET ORBITALNY",
		"episode": "S1O4",
		"source": "series",
		"desc": "S1O4 „Sekretne Miasto”: jajka, lekka piana i przyprawy — dosłownie leniwie krąży nad stołem przed Nową Harmonią.",
		"steps": ["meat", "spices"],
		"points": 105,
		"tier": 1,
	},
	{
		"id": "s_zupa_ekspresowa_30s",
		"name": "ZUPA EKSPRESOWA 30s",
		"episode": "S1O6",
		"source": "series",
		"desc": "S1O6 „Pasożyt Czasu”: pełny gaz i pośpiech — 30 sekund do zwęglenia („ekspresowo karmelizowana”!).",
		"steps": ["water", "veg"],
		"points": 100,
		"tier": 1,
	},
	{
		"id": "s_pierniki_o_polnocy",
		"name": "PIERNIKI O PÓŁNOCY",
		"episode": "S1O10",
		"source": "series",
		"desc": "S1O10 „Prometeusz – Serce Chaosu”: miód i przyprawy korzenne — postawione po cichu na talerzyku śpiącemu Lucowi.",
		"steps": ["sugar", "spices"],
		"points": 105,
		"tier": 1,
	},
	{
		"id": "s_chrupki_z_meduzy",
		"name": "CHRUPKI Z MEDUZY",
		"episode": "S2O13",
		"source": "series",
		"desc": "S2O13 „Wyznawcy”: suszona meduza i sól morska noszone luzem w kieszeni fartucha Robsa — nawet Varekh zachował jedną!",
		"steps": ["meat", "spices", "spices"],
		"points": 120,
		"tier": 1,
	},
	{
		"id": "s_herbata_z_alg",
		"name": "HERBATA Z ALG",
		"episode": "S2O15",
		"source": "series",
		"desc": "S2O15 „Pęknięcie”: suszone algi i gorąca woda z dużego czajnika — „prawda bez herbaty jest jak śledź bez soli”.",
		"steps": ["veg", "water"],
		"points": 100,
		"tier": 1,
	},
	{
		"id": "s_kawa_na_koncu",
		"name": "KAWA NA KOŃCU",
		"episode": "S3O29",
		"source": "series",
		"desc": "S3O29 „Świt” / S3O30: 12 kubków mocnej kawy na Stacji Świt — w tym klejony złotą żywicą kubek Gibonsa!",
		"steps": ["water", "fruit", "sugar"],
		"points": 130,
		"tier": 1,
	},

	# --- Poziom 2 (8 potraw — 4 składniki) ---
	{
		"id": "s_placek_z_alg",
		"name": "PLACEK Z ALG (KELP-9)",
		"episode": "S1O2",
		"source": "series",
		"desc": "S1O2 „Cień Robsa”: algi morskie, mąka, woda i dużo soli („pewnie za słony”) wg przepisu matki z Kelp-9.",
		"steps": ["veg", "water", "sugar", "spices"],
		"points": 185,
		"tier": 2,
	},
	{
		"id": "s_kluski_lustrzane",
		"name": "KLUSKI LUSTRZANE",
		"episode": "S1O3",
		"source": "series",
		"desc": "S1O3 „Król Luster”: przezroczysta galaretka z alg i farsz — „kto zje swoje odbicie, ten się go już nie boi”.",
		"steps": ["water", "veg", "meat", "spices"],
		"points": 190,
		"tier": 2,
	},
	{
		"id": "s_zupa_z_dzungli",
		"name": "ZUPA Z DŻUNGLI VERDY",
		"episode": "S1O5",
		"source": "series",
		"desc": "S1O5 „Pożeracz Próżni”: rośliny z dżungli Verdy i cały zapas soli z trzeciej szafki — zupa na zgodę z Danielem.",
		"steps": ["water", "veg", "fruit", "spices"],
		"points": 185,
		"tier": 2,
	},
	{
		"id": "s_zupa_na_wolnym_ogniu",
		"name": "ZUPA NA WOLNYM OGNIU",
		"episode": "S1O6",
		"source": "series",
		"desc": "S1O6 „Pasożyt Czasu”: 4 godziny spokoju i opowieści o babce — Daniel pierwszy raz mówi o jedzeniu Robsa „Idealna”.",
		"steps": ["water", "veg", "spices", "water"],
		"points": 195,
		"tier": 2,
	},
	{
		"id": "s_zupa_marchewki_grella",
		"name": "ZUPA Z MARCHEWEK GRELLA",
		"episode": "S1O10",
		"source": "series",
		"desc": "S1O10 „Prometeusz – Serce Chaosu”: marchewki Grella przetarte fartuchem, zostawione „na małym gazie” na całą akcję!",
		"steps": ["veg", "water", "veg", "spices"],
		"points": 180,
		"tier": 2,
	},
	{
		"id": "s_galaretka_z_matwy",
		"name": "GALARETKA Z MĄTWY",
		"episode": "S2O11",
		"source": "series",
		"desc": "S2O11 „Przebudzenie”: drżąca mątwa bagienna w mocnym wywarze — wprawiła Nirę w czysty zachwyt naukowy!",
		"steps": ["meat", "water", "spices", "spices"],
		"points": 190,
		"tier": 2,
	},
	{
		"id": "s_zupa_z_kwasoryby",
		"name": "ZUPA Z KWASORYBY",
		"episode": "S2O15",
		"source": "series",
		"desc": "S2O15/S2O16: kwaśno-słona „kara” dla Ankera — a rano na stole przed nim stoi pusta, wylizana miska!",
		"steps": ["meat", "water", "fruit", "spices"],
		"points": 195,
		"tier": 2,
	},
	{
		"id": "s_zupa_goraca_uwazaj",
		"name": "ZUPA „GORĄCA, UWAŻAJ”",
		"episode": "S3O26",
		"source": "series",
		"desc": "S3O26 „Rozłam”: bardzo gorący wywar wzmacniający przyniesiony w czystej czapce rannemu Danielowi w ambulatorium.",
		"steps": ["water", "meat", "veg", "spices"],
		"points": 185,
		"tier": 2,
	},

	# --- Poziom 3 (8 potraw — 5 składników) ---
	{
		"id": "s_zupa_bez_normy",
		"name": "ZUPA BEZ NORMY",
		"episode": "S1O4",
		"source": "series",
		"desc": "S1O4 „Sekretne Miasto”: słodka jak kompot, kwaśna jak żurek + trzecia warstwa-niespodzianka — poza skalą skanera!",
		"steps": ["water", "fruit", "sugar", "veg", "spices"],
		"points": 270,
		"tier": 3,
	},
	{
		"id": "s_prozniowy_suflet",
		"name": "PRÓŻNIOWY SUFLET",
		"episode": "S1O5",
		"source": "series",
		"desc": "S1O5 „Pożeracz Próżni”: rośnie 3 godziny pod kloszem i zapada się od skoku grawitacji oraz siódmej, feralnej rodzynki!",
		"steps": ["meat", "sugar", "fruit", "sugar", "spices"],
		"points": 275,
		"tier": 3,
	},
	{
		"id": "s_kolacja_trzecia_przyprawa",
		"name": "KOLACJA POD 3. PRZYPRAWĄ",
		"episode": "S1O7",
		"source": "series",
		"desc": "S1O7 „Miasto Bez Głosu”: gęsty sos, dwie przyprawy bazowe i tajemna „trzecia przyprawa” (wg Daniela: zawsze sól!).",
		"steps": ["meat", "water", "spices", "spices", "spices"],
		"points": 280,
		"tier": 3,
	},
	{
		"id": "s_zupa_z_sola",
		"name": "ZUPA „Z SOLĄ”",
		"episode": "S1O8",
		"source": "series",
		"desc": "S1O8 „Ogród Zapomnianych Wspomnień”: marchewka, seler, pietruszka, 3 ziela, dużo soli i „całe serce” Robsa.",
		"steps": ["water", "veg", "veg", "spices", "spices"],
		"points": 265,
		"tier": 3,
	},
	{
		"id": "s_zupa_dla_wszystkich",
		"name": "ZUPA DLA WSZYSTKICH",
		"episode": "S1O9",
		"source": "series",
		"desc": "S1O9 „Głód bez końca”: puszka fasoli, pół cebuli, smutna marchewka, woda, sól i nadzieja przeciw Mammonaxowi.",
		"steps": ["veg", "veg", "water", "spices", "sugar"],
		"points": 270,
		"tier": 3,
	},
	{
		"id": "s_nalesniki_ciszy",
		"name": "NALEŚNIKI CISZY",
		"episode": "S2O11",
		"source": "series",
		"desc": "S2O11 „Przebudzenie”: mąka z wodorostów, pasta z kryla i zielony słoik „czegoś, co się nie broniło” — Gibons bierze trzy!",
		"steps": ["veg", "sugar", "meat", "veg", "spices"],
		"points": 265,
		"tier": 3,
	},
	{
		"id": "s_zupa_zalobna_kelp9",
		"name": "ZUPA ŻAŁOBNA Z KELP-9",
		"episode": "S2O16",
		"source": "series",
		"desc": "S2O16 „Archiwum Gatunków”: glony, korzeń morski i popiół z wodorostów — „do żałobnej każdy dosala sam”.",
		"steps": ["water", "veg", "veg", "water", "spices"],
		"points": 260,
		"tier": 3,
	},
	{
		"id": "s_kanapki_z_kryla_akcja",
		"name": "KANAPKI Z KRYLA (AKCJA)",
		"episode": "S2O17",
		"source": "series",
		"desc": "S2O17 „Dziecko Prometeusza”: zrobione w biegu na ratunek Pompkowi — za słone, ale poruszyły Tessara i Lyrę!",
		"steps": ["sugar", "meat", "spices", "meat", "spices"],
		"points": 275,
		"tier": 3,
	},

	# --- Poziom 4 (8 potraw — 6 składników) ---
	{
		"id": "s_gulasz_pletwonogi",
		"name": "GULASZ Z PŁETWONOGÓW",
		"episode": "S2O12",
		"source": "series",
		"desc": "S2O12 „Ostatni Oddech”: gęsty sos z chrupiącą posypką z ośmiorniczek — Oma Tirel zjadła trzy dokładki!",
		"steps": ["meat", "water", "veg", "meat", "spices", "spices"],
		"points": 355,
		"tier": 4,
	},
	{
		"id": "s_zupa_planeta_nasina",
		"name": "ZUPA Z PLANETY NASINA",
		"episode": "S2O14",
		"source": "series",
		"desc": "S2O14 „Nasienie Życia”: „owoc, który nie istniał wczoraj” + drobne kalmarki — Nira zjadła aż trzy łyżeczki!",
		"steps": ["water", "veg", "fruit", "meat", "spices", "fruit"],
		"points": 360,
		"tier": 4,
	},
	{
		"id": "s_osmiorniczki_w_occie",
		"name": "OŚMIORNICZKI W OCCIE",
		"episode": "S2O18",
		"source": "series",
		"desc": "S2O18 „Ogród Pamięci”: weselny specjał babki z gwiezdnym koperkiem na powitanie nowego ciała Pompka.",
		"steps": ["meat", "water", "veg", "spices", "meat", "spices"],
		"points": 350,
		"tier": 4,
	},
	{
		"id": "s_babka_lekko_przypalona",
		"name": "BABKA LEKKO PRZYPALONA",
		"episode": "S2O20",
		"source": "series",
		"desc": "S2O20 „Żniwiarz” / S3O30: przypalona z trzech stron „zgodnie z tradycją” — i pachnie wolnością!",
		"steps": ["sugar", "meat", "sugar", "fruit", "spices", "sugar"],
		"points": 355,
		"tier": 4,
	},
	{
		"id": "s_nalewka_babki_kelp9",
		"name": "NALEWKA BABKI Z KELP-9",
		"episode": "S3O21",
		"source": "series",
		"desc": "S3O21 „Przebudzenie” / S3O29: granatowa, powoli wirująca nalewka — otwierana „tylko na stypy i urodziny”.",
		"steps": ["water", "fruit", "sugar", "fruit", "spices", "water"],
		"points": 365,
		"tier": 4,
	},
	{
		"id": "s_kanapki_na_proces",
		"name": "KANAPKI NA PROCES",
		"episode": "S3O25",
		"source": "series",
		"desc": "S3O25 „Próba”: zawinięte w papier z imionami na proces przed Konklawe + zapasowa dla Tal i z różową ośmiorniczką!",
		"steps": ["sugar", "meat", "spices", "veg", "meat", "spices"],
		"points": 350,
		"tier": 4,
	},
	{
		"id": "s_golabki_na_zgode",
		"name": "GOŁĄBKI NA ZGODĘ",
		"episode": "S3O26",
		"source": "series",
		"desc": "S3O26 „Rozłam”: z liści morskiej kapusty, rozstawione prosto na konsoli Gibonsa jako „gołąbki na wynos!”.",
		"steps": ["veg", "meat", "veg", "water", "spices", "spices"],
		"points": 360,
		"tier": 4,
	},
	{
		"id": "s_zupa_do_kolacji_wyrok",
		"name": "ZUPA DO KOLACJI (WYROK)",
		"episode": "S3O28",
		"source": "series",
		"desc": "S3O28 „Wyrok”: miska podsuwana rannemu Danielowi przed obradami Konklawe i wspomnienie grzybowej kapitana.",
		"steps": ["water", "veg", "meat", "veg", "water", "spices"],
		"points": 345,
		"tier": 4,
	},

	# --- Poziom 5+ (8 potraw — 6 składników mistrzowskich) ---
	{
		"id": "s_sloiki_dla_omy_tirel",
		"name": "SŁOIKI DLA OMY TIREL",
		"episode": "S2O13",
		"source": "series",
		"desc": "S2O13 „Wyznawcy”: 5 weków — zupa, gulasz, ikra bagienna, marynowane ośmiorniczki i „coś, czego nie pamiętam”!",
		"steps": ["water", "meat", "veg", "spices", "meat", "fruit"],
		"points": 440,
		"tier": 5,
	},
	{
		"id": "s_osmiornica_po_galicyjsku",
		"name": "OŚMIORNICA PO GALICYJSKU",
		"episode": "S2O20",
		"source": "series",
		"desc": "S2O20 „Żniwiarz”: z ziemniaczkami, papryką i solą z Kelp-9 — obiecana Pompkowi w S2O19. „Nieważne!”",
		"steps": ["meat", "veg", "spices", "meat", "water", "spices"],
		"points": 450,
		"tier": 5,
	},
	{
		"id": "s_tort_z_mglawicy",
		"name": "TORT Z MGŁAWICY",
		"episode": "S3O21",
		"source": "series",
		"desc": "S3O21 „Przebudzenie” / S3O30: 3 świetliste warstwy na 12. urodziny Luca, słony od łez Robsa i lekko stopiony laserem!",
		"steps": ["sugar", "fruit", "meat", "sugar", "spices", "fruit"],
		"points": 460,
		"tier": 5,
	},
	{
		"id": "s_zupa_protokolarna",
		"name": "ZUPA PROTOKOLARNA",
		"episode": "S3O22",
		"source": "series",
		"desc": "S3O22 „Inspekcja”: z ostatnich małży w ładowni — Selia przybija DOPUSZCZONO WARUNKOWO, a Tal prosi o przepis!",
		"steps": ["meat", "water", "veg", "spices", "water", "spices"],
		"points": 445,
		"tier": 5,
	},
	{
		"id": "s_pierogi_decyzyjne",
		"name": "PIEROGI DECYZYJNE",
		"episode": "S3O24",
		"source": "series",
		"desc": "S3O24 „Dziedzictwo”: losowe farsze, rybie oko i 1 pieróg z ognistym strączkiem z Kelp-9 — Anker przełyka bez słowa!",
		"steps": ["sugar", "meat", "veg", "fruit", "spices", "spices"],
		"points": 455,
		"tier": 5,
	},
	{
		"id": "s_rosol_z_gwiezdnej_kury",
		"name": "ROSÓŁ Z GWIEZDNEJ KURY",
		"episode": "S3O27",
		"source": "series",
		"desc": "S3O27 „Ostatni Ogród”: rosół „na regenerację skrzydeł” — „Powiedz Robsowi, że rosół był za słony”.",
		"steps": ["water", "meat", "veg", "veg", "spices", "spices"],
		"points": 435,
		"tier": 5,
	},
	{
		"id": "s_kanapki_sejmowe_z_kryla",
		"name": "KANAPKI SEJMOWE Z KRYLA",
		"episode": "S3O28",
		"source": "series",
		"desc": "S3O28 „Wyrok”: trójkątne kanapki ze słoną pastą z kryla dla wszystkich frakcji Konklawe — i jedna dla Razika!",
		"steps": ["sugar", "meat", "spices", "meat", "veg", "spices"],
		"points": 430,
		"tier": 5,
	},
	{
		"id": "s_zupa_na_stype",
		"name": "ZUPA NA STYPĘ (BEZ MACEK)",
		"episode": "S3O29",
		"source": "series",
		"desc": "S3O29 „Świt”: cebula, 3 grzyby z Aethar, skórka sera i kość — pierwsza zupa Robsa absolutnie bez owoców morza!",
		"steps": ["veg", "veg", "meat", "water", "spices", "veg"],
		"points": 465,
		"tier": 5,
	},
]

# ==============================================================================
# 21 KLASYCZNYCH PRZEPISÓW GRY ECHO3 (Kambuz Arcade)
# ==============================================================================
const CLASSIC_DISHES: Array[Dictionary] = [
	# Poziom 1 — 2-3 składniki
	{
		"id": "zupa_smarowa",
		"name": "ZUPA SMAROWA ECHO3",
		"source": "classic",
		"desc": "Klasyk z maszynowni. Smakuje podejrzanie dobrze jak na kolor oleju silnikowego.",
		"steps": ["water", "veg", "spices"],
		"points": 120,
		"tier": 1,
	},
	{
		"id": "kompot_srubki",
		"name": "KOMPOT ZE ŚRUBEK",
		"source": "classic",
		"desc": "Słodki napój owocowy wzbogacony o żelazo (czasem dosłownie).",
		"steps": ["water", "fruit", "sugar"],
		"points": 120,
		"tier": 1,
	},
	{
		"id": "rosol_mechanika",
		"name": "ROSÓŁ MECHANIKA",
		"source": "classic",
		"desc": "Postawi na nogi każdego po 12-godzinnej wachcie przy turbinie.",
		"steps": ["water", "meat", "veg"],
		"points": 130,
		"tier": 1,
	},
	{
		"id": "plonacy_gaznik",
		"name": "PŁONĄCY GAŹNIK",
		"source": "classic",
		"desc": "Szybkie, mięsne i ostre tak, że załącza czujnik dymu na mostku.",
		"steps": ["meat", "spices"],
		"points": 100,
		"tier": 1,
	},
	{
		"id": "dzem_uszczelka",
		"name": "DŻEM Z USZCZELKI",
		"source": "classic",
		"desc": "Gęsty, lepki i pyszny — awaryjnie uszczelnia też śluzę nr 2.",
		"steps": ["fruit", "sugar"],
		"points": 100,
		"tier": 1,
	},
	{
		"id": "salatka_404",
		"name": "SAŁATKA KOSMICZNA 404",
		"source": "classic",
		"desc": "Kalorie nie znalezione, ale chrupie znakomicie.",
		"steps": ["veg", "fruit", "spices"],
		"points": 130,
		"tier": 1,
	},
	# Poziom 2 — 4 składniki
	{
		"id": "gulasz_reaktor",
		"name": "GULASZ Z REAKTORA",
		"source": "classic",
		"desc": "Bulgotliwy hit ECHO3 — grzeje jeszcze przez 40 minut po wyłączeniu palnika.",
		"steps": ["meat", "veg", "water", "spices"],
		"points": 180,
		"tier": 2,
	},
	{
		"id": "bigos_turbo",
		"name": "OŚMIORNICZY BIGOS TURBO",
		"source": "classic",
		"desc": "Mieszany sześcioma mackami z prędkością nadświetlną.",
		"steps": ["meat", "veg", "spices", "water"],
		"points": 190,
		"tier": 2,
	},
	{
		"id": "karmel_tlok",
		"name": "KARMELIZOWANY TŁOK",
		"source": "classic",
		"desc": "Słodko-ostry przysmak, który Anker zjada z jednego kawałka.",
		"steps": ["meat", "sugar", "spices", "fruit"],
		"points": 185,
		"tier": 2,
	},
	{
		"id": "szejk_chlodziwo",
		"name": "SZEJK Z CHŁODZIWA",
		"source": "classic",
		"desc": "Orzeźwiający koktajl owocowy. Gwarantujemy: zero glikolu!",
		"steps": ["water", "fruit", "sugar", "fruit"],
		"points": 175,
		"tier": 2,
	},
	{
		"id": "deser_kapitana",
		"name": "DESER KAPITANA NA OSTRO",
		"source": "classic",
		"desc": "Słodki finisz z papryczką, od której Lucowi stają włosy dęba.",
		"steps": ["fruit", "sugar", "spices", "water"],
		"points": 190,
		"tier": 2,
	},
	# Poziom 3 — 5 składników
	{
		"id": "chili_kraken",
		"name": "SŁODKI CHILI-KRAKEN",
		"source": "classic",
		"desc": "Sztandarowa receptura rodziny McWovichów przekazywana z macki na mackę.",
		"steps": ["meat", "veg", "fruit", "sugar", "spices"],
		"points": 260,
		"tier": 3,
	},
	{
		"id": "leczo_silnik3",
		"name": "LECZO Z SILNIKA NR 3",
		"source": "classic",
		"desc": "Gotowane na kolektorze wydechowym — aromat wyczuwalny w całej galaktyce.",
		"steps": ["veg", "meat", "spices", "water", "sugar"],
		"points": 270,
		"tier": 3,
	},
	{
		"id": "kosmiczny_kociol",
		"name": "KOSMICZNY KOCIOŁ ROBSA",
		"source": "classic",
		"desc": "Wszystko co akurat nie uciekło z lodówki, połączone w idealnej harmonii.",
		"steps": ["water", "meat", "veg", "fruit", "spices"],
		"points": 280,
		"tier": 3,
	},
	{
		"id": "bulion_hiper",
		"name": "BULION Z HIPERNAPĘDU",
		"source": "classic",
		"desc": "Podwójnie przyprawiony wywar — po jednej łyżce mówisz 2x szybciej.",
		"steps": ["water", "meat", "spices", "veg", "spices"],
		"points": 275,
		"tier": 3,
	},
	# Poziom 4 — 6 składników
	{
		"id": "turbokociol",
		"name": "TURBOKOCIOŁ KAPITANA",
		"source": "classic",
		"desc": "Pełna mieszanka sześciu smaków na najdłuższe międzygwiezdne przeloty.",
		"steps": ["water", "meat", "veg", "spices", "sugar", "fruit"],
		"points": 340,
		"tier": 4,
	},
	{
		"id": "bigos_mackowy",
		"name": "GALAKTYCZNY BIGOS MACKOWY",
		"source": "classic",
		"desc": "Podwójne mięso, podwójne przyprawy — Gibons zaklepuje dwa garnki z góry.",
		"steps": ["meat", "veg", "water", "spices", "meat", "spices"],
		"points": 350,
		"tier": 4,
	},
	{
		"id": "supernova_zupa",
		"name": "SUPERNOVA ZUPA MECHANIKA",
		"source": "classic",
		"desc": "Eksplozja smaku o mocy 1.21 gigawata w jednej misce.",
		"steps": ["water", "veg", "fruit", "sugar", "spices", "meat"],
		"points": 360,
		"tier": 4,
	},
	# Poziom 5+ — 6 składników mistrzowskich
	{
		"id": "eksperyment_echo3",
		"name": "EKSPERYMENT ECHO3 MAX",
		"source": "classic",
		"desc": "Każdy składnik z obu taśm w idealnej kolejności. Nobel z gastro-fizyki!",
		"steps": ["meat", "water", "veg", "fruit", "sugar", "spices"],
		"points": 420,
		"tier": 5,
	},
	{
		"id": "pieklo_6x",
		"name": "PIEKŁO W KAMBUZIE 6X",
		"source": "classic",
		"desc": "Tylko dla załogantów z azbestowym podniebieniem.",
		"steps": ["spices", "meat", "veg", "spices", "water", "sugar"],
		"points": 440,
		"tier": 5,
	},
	{
		"id": "uczta_6_macek",
		"name": "UCZTA 6 MACEK ROBSA",
		"source": "classic",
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
		"source": "bonus",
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
		"source": "bonus",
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
		"source": "bonus",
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
		"source": "bonus",
		"desc": "Danie popisowe #4 (, → L → P): finałowy cios z prawej taśmy od dołu do góry!",
		"steps": ["spices", "sugar", "water"],
		"keys_hint": "< → L → P",
		"points": 250,
		"tier": 0,
		"bonus": true,
	},
]


static func get_series_count() -> int:
	return SERIES_DISHES.size()


static func get_total_count() -> int:
	return SERIES_DISHES.size() + CLASSIC_DISHES.size()


static func get_dishes_for_mode(recipe_mode: String = MODE_ALL) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in SERIES_DISHES:
		out.append(d)
	if recipe_mode != MODE_SERIES:
		for c in CLASSIC_DISHES:
			out.append(c)
	return out


static func pick_recipe(level: int, avoid_name: String = "", recipe_mode: String = MODE_ALL) -> Dictionary:
	var source_list := get_dishes_for_mode(recipe_mode)
	var target_tier := clampi(level, 1, 5)
	var primary: Array[Dictionary] = []
	var secondary: Array[Dictionary] = []
	for dish in source_list:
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
		return source_list[0].duplicate(true)
	return pool[randi() % pool.size()].duplicate(true)


static func get_dish_by_id(dish_id: String) -> Dictionary:
	for dish in SERIES_DISHES:
		if str(dish["id"]) == dish_id:
			return dish
	for dish in CLASSIC_DISHES:
		if str(dish["id"]) == dish_id:
			return dish
	for bdish in BONUS_DISHES:
		if str(bdish["id"]) == dish_id:
			return bdish
	return {}


static func get_all_cookbook_dishes(filter_mode: String = MODE_ALL) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in SERIES_DISHES:
		out.append(d)
	if filter_mode != MODE_SERIES:
		for c in CLASSIC_DISHES:
			out.append(c)
		for b in BONUS_DISHES:
			out.append(b)
	return out


static func get_ingredient_icon_path(ing_id: String, recipe_mode: String = MODE_ALL) -> String:
	var info := get_ingredient(ing_id)
	if recipe_mode == MODE_SERIES:
		return str(info.get("series_icon", info["icon"]))
	return str(info["icon"])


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
