extends Node2D

const DESIGN_SIZE := Vector2(1600.0, 900.0)
const FIELD_RECT := Rect2(42.0, 120.0, 1516.0, 580.0)
var path_points: PackedVector2Array = PackedVector2Array()
var map_obstacles: Array[Dictionary] = []
const MAX_WAVE := 16
const TOWER_DATA := {
	"pulse": {"name": "YAY KULESİ", "subtitle": "HASSAS / DENGELİ", "cost": 90, "damage": 19.0, "range": 188.0, "rate": 0.70, "color": Color("#56e4ff")},
	"cryo": {"name": "AYAZ KULESİ", "subtitle": "BUZ / YAVAŞLATMA", "cost": 115, "damage": 8.0, "range": 168.0, "rate": 0.48, "color": Color("#75aaff")},
	"arc": {"name": "YILDIRIM KULESİ", "subtitle": "ZİNCİRLEME", "cost": 145, "damage": 23.0, "range": 162.0, "rate": 0.96, "color": Color("#c77bff")},
	"mortar": {"name": "GÜRBÜZ KULESİ", "subtitle": "ALAN HASARI", "cost": 170, "damage": 35.0, "range": 285.0, "rate": 1.48, "color": Color("#ffb456")}
}
const MISSIONS := [
	{"name": "ÖTÜKEN / ORMAN YOLU", "region": "BOZKIRIN YEŞİL EŞİĞİ", "desc": "Kadim yurtların çevresindeki geçitleri koru; ilk akınlar bu orman yolundan geliyor.", "accent": Color("#71d7a0"), "sky": Color("#0d241d")},
	{"name": "ORHUN / TAŞ YAZITLAR", "region": "GÖK MAVİSİ VADİ", "desc": "Irmak kolları ve taş sırtlar dar geçitler oluşturuyor; hızlı akınlara hazır ol.", "accent": Color("#78c8e8"), "sky": Color("#102536")},
	{"name": "DEMİRDAĞ / ERGENEKON", "region": "KIZIL DEMİR GEÇİDİ", "desc": "Sarp dağ geçidinde zırhlı birlikler ilerliyor; alan savunmasını iyi kur.", "accent": Color("#e7a164"), "sky": Color("#2a1c17")},
	{"name": "KIZIL ELMA / UFKUN ÖTESİ", "region": "ANADOLU KALE YOLU", "desc": "Son savunma hattı. Dört dalgada bir gelen baş düşmana karşı bütün kuleleri kullan.", "accent": Color("#e78379"), "sky": Color("#29171d")}
]
const CRYSTAL_PACKS := {"crystals_5": 5, "crystals_20": 20, "crystals_60": 60}

var screen := "menu"
var paused := false
var tick := 0.0
var rng := RandomNumberGenerator.new()
var stars: Array[Vector3] = []
var viewport_scale := 1.0
var viewport_offset := Vector2.ZERO
var pointer := Vector2(-1000, -1000)
var selected_mission := 0
var random_run := false
var endless_mode := false
var run_difficulty := 1.0
var run_difficulty_name := ""
var highest_unlocked := 0
var completed_missions: Array[bool] = [false, false, false, false]
var sound_enabled := true
var music_enabled := true
var vibration_enabled := true
var profile_credits := 0
var profile_crystals := 0
var permanent_damage_level := 0
var permanent_income_level := 0
var permanent_core_level := 0
var total_completions := 0
var tutorial_seen := false
var endless_high_score := 0
var endless_records: Array[Dictionary] = []

var run_credits := 250
var run_score := 0
var run_kills := 0
var core_integrity := 12
var max_core_integrity := 12
var current_wave := 1
var wave_running := false
var intermission_timer := 0.0
var wave_queue := 0
var wave_spawned := 0
var spawn_clock := 0.0
var enemies: Array[Dictionary] = []
var towers: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var next_enemy_id := 1
var next_tower_id := 1
var build_type := ""
var selected_tower_id := -1
var message := ""
var message_time := 0.0
var result_is_victory := false
var rewarded_claimed := false
var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var sfx_cache: Dictionary = {}


func _ready() -> void:
	rng.seed = 782143
	for i in range(140):
		stars.append(Vector3(rng.randf_range(0.0, DESIGN_SIZE.x), rng.randf_range(0.0, DESIGN_SIZE.y), rng.randf_range(0.35, 1.0)))
	_load_profile()
	AdsService.completed_missions = total_completions
	AdsService.rewarded_earned.connect(_on_rewarded_earned)
	StoreService.purchase_completed.connect(_on_store_purchase_completed)
	_setup_audio()
	set_process(true)
	set_process_input(true)
	queue_redraw()


func _process(delta: float) -> void:
	tick += delta
	if message_time > 0.0:
		message_time = maxf(0.0, message_time - delta)
	if screen == "battle" and not paused:
		_simulate_battle(delta)
	queue_redraw()


func _draw() -> void:
	var vsize := get_viewport_rect().size
	viewport_scale = minf(vsize.x / DESIGN_SIZE.x, vsize.y / DESIGN_SIZE.y)
	viewport_offset = (vsize - DESIGN_SIZE * viewport_scale) * 0.5
	draw_rect(Rect2(Vector2.ZERO, vsize), Color("#030711"), true)
	draw_set_transform(viewport_offset, 0.0, Vector2(viewport_scale, viewport_scale))
	if screen == "battle":
		_draw_battle()
	elif screen == "sectors":
		_draw_sector_select()
	elif screen == "briefing":
		_draw_briefing()
	elif screen == "settings":
		_draw_settings()
	elif screen == "manual":
		_draw_manual()
	elif screen == "shop":
		_draw_shop()
	elif screen == "leaderboard":
		_draw_leaderboard()
	elif screen == "result":
		_draw_result()
	else:
		_draw_menu()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointer = _to_design(event.position)
	elif event is InputEventScreenDrag:
		pointer = _to_design(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_click(_to_design(event.position))
	elif event is InputEventScreenTouch and event.pressed:
		_handle_click(_to_design(event.position))
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_BACK:
			if screen == "battle":
				paused = not paused
			elif screen in ["sectors", "briefing", "settings", "manual", "shop", "leaderboard"]:
				screen = "menu" if screen != "briefing" else "sectors"
			queue_redraw()


func _to_design(point: Vector2) -> Vector2:
	return (point - viewport_offset) / maxf(viewport_scale, 0.001)


func _load_profile() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://profile.cfg") != OK:
		return
	highest_unlocked = clampi(int(cfg.get_value("profile", "unlocked", 0)), 0, 3)
	profile_credits = maxi(0, int(cfg.get_value("profile", "credits", cfg.get_value("profile", "salvage", 0))))
	profile_crystals = maxi(0, int(cfg.get_value("profile", "crystals", 0)))
	permanent_damage_level = clampi(int(cfg.get_value("upgrades", "damage", 0)), 0, 5)
	permanent_income_level = clampi(int(cfg.get_value("upgrades", "income", 0)), 0, 5)
	permanent_core_level = clampi(int(cfg.get_value("upgrades", "core", 0)), 0, 5)
	total_completions = maxi(0, int(cfg.get_value("profile", "completions", 0)))
	tutorial_seen = bool(cfg.get_value("profile", "tutorial_seen", false))
	endless_high_score = maxi(0, int(cfg.get_value("leaderboard", "high_score", 0)))
	var saved_records: Variant = cfg.get_value("leaderboard", "records", [])
	if saved_records is Array:
		for entry in saved_records:
			if entry is Dictionary:
				endless_records.append(entry)
	sound_enabled = bool(cfg.get_value("settings", "sound", true))
	music_enabled = bool(cfg.get_value("settings", "music", true))
	vibration_enabled = bool(cfg.get_value("settings", "vibration", true))
	for i in range(4):
		completed_missions[i] = bool(cfg.get_value("missions", str(i), false))


func _save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "unlocked", highest_unlocked)
	cfg.set_value("profile", "credits", profile_credits)
	cfg.set_value("profile", "crystals", profile_crystals)
	cfg.set_value("profile", "completions", total_completions)
	cfg.set_value("profile", "tutorial_seen", tutorial_seen)
	cfg.set_value("leaderboard", "high_score", endless_high_score)
	cfg.set_value("leaderboard", "records", endless_records)
	cfg.set_value("settings", "sound", sound_enabled)
	cfg.set_value("settings", "music", music_enabled)
	cfg.set_value("settings", "vibration", vibration_enabled)
	cfg.set_value("upgrades", "damage", permanent_damage_level)
	cfg.set_value("upgrades", "income", permanent_income_level)
	cfg.set_value("upgrades", "core", permanent_core_level)
	for i in range(4):
		cfg.set_value("missions", str(i), completed_missions[i])
	cfg.save("user://profile.cfg")


func _setup_audio() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "AmbientMusic"
	var ambient := load("res://assets/ambient.wav") as AudioStreamWAV
	if ambient != null:
		ambient.loop_mode = AudioStreamWAV.LOOP_FORWARD
		music_player.stream = ambient
		music_player.volume_db = -18.0
		add_child(music_player)
		if music_enabled:
			music_player.play()
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SoundEffects"
	sfx_player.volume_db = -5.0
	add_child(sfx_player)
	for key in ["ui", "shot", "build", "impact", "wave"]:
		sfx_cache[key] = load("res://assets/%s.wav" % key)


func _play_sfx(key: String) -> void:
	if not sound_enabled or not sfx_cache.has(key) or sfx_cache[key] == null:
		return
	sfx_player.stop()
	sfx_player.stream = sfx_cache[key]
	sfx_player.play()


func _draw_space_background(base: Color = Color("#071129")) -> void:
	draw_rect(Rect2(0, 0, 1600, 900), base, true)
	for i in range(stars.size()):
		var star := stars[i]
		var drift := fmod(star.x + tick * (4.0 + star.z * 8.0), 1630.0)
		var y := star.y + sin(tick * 0.35 + i) * 2.0
		var alpha := 0.28 + (0.55 * (0.5 + 0.5 * sin(tick * 1.2 + i * 3.0))) * star.z
		draw_circle(Vector2(drift - 15.0, y), 0.7 + star.z * 1.2, Color(0.55, 0.83, 1.0, alpha))
	for i in range(7):
		var radius := 230.0 + float(i) * 46.0
		draw_circle(Vector2(1230, 282), radius, Color(0.14, 0.20, 0.48, 0.035))


func _draw_menu() -> void:
	_draw_space_background(Color("#071126"))
	_draw_hero_bastion()
	_draw_text("TÜRK KALE SAVUNMASI  /  KUT BURCU", Vector2(92, 82), 16, Color("#85a4c9"))
	_draw_text("KUTBURC", Vector2(106, 250), 75, Color("#eef8ff"))
	_draw_text("SAVUNMA", Vector2(106, 335), 70, Color("#e7b46e"))
	_draw_text("SON KALE, SON NÖBET.", Vector2(108, 377), 22, Color("#a6c6e7"))
	_draw_line(Vector2(106, 399), Vector2(495, 399), Color("#315277"), 2.0)
	_draw_text("Kadim yolların ve kalelerin savunması senin elinde.", Vector2(108, 432), 18, Color("#d5e7f7"))
	_draw_text("4 TARİHÎ CEPHE  •  16 DALGA  •  SONSUZ MOD", Vector2(108, 466), 14, Color("#6f8eaf"))
	_draw_button(Rect2(104, 525, 376, 62), "SEFERLERE GİT", true)
	_draw_button(Rect2(104, 604, 180, 54), "AYARLAR")
	_draw_button(Rect2(300, 604, 180, 54), "SAHA REHBERI")
	_draw_button(Rect2(496, 604, 180, 54), "ELMAS MARKETI")
	_draw_button(Rect2(692, 604, 180, 54), "SKOR TABLOSU")
	_draw_panel(Rect2(103, 693, 377, 67), Color("#0b1730"), Color("#263d5b"))
	_draw_text("KOMUTA KAYDI", Vector2(122, 721), 13, Color("#819bbb"))
	_draw_text("%d SALVAGE   /   %d ELMAS   /   %d CEPHE" % [profile_credits, profile_crystals, _completed_count()], Vector2(122, 745), 16, Color("#bfefff"))
	_draw_text("SÜRÜM 0.12.0  •  MOBİL İÇİN YATAY SAVUNMA", Vector2(104, 844), 13, Color("#506985"))


func _draw_hero_bastion() -> void:
	var center := Vector2(1198, 490)
	draw_circle(center + Vector2(0, 92), 310, Color(0.68, 0.45, 0.22, 0.07))
	_draw_poly([Vector2(945, 622), Vector2(1022, 528), Vector2(1065, 532), Vector2(1122, 410), Vector2(1178, 455), Vector2(1211, 329), Vector2(1250, 448), Vector2(1308, 403), Vector2(1358, 542), Vector2(1440, 626)], Color("#243b3c"), Color("#62745a"))
	_draw_poly([Vector2(1054, 618), Vector2(1054, 452), Vector2(1112, 452), Vector2(1112, 398), Vector2(1182, 398), Vector2(1182, 345), Vector2(1253, 398), Vector2(1320, 398), Vector2(1320, 452), Vector2(1376, 452), Vector2(1376, 618)], Color("#293542"), Color("#d2a467"))
	_draw_poly([Vector2(1028, 466), Vector2(1083, 427), Vector2(1138, 466)], Color("#503e34"), Color("#e3bd7e"))
	_draw_poly([Vector2(1180, 413), Vector2(1218, 374), Vector2(1255, 413)], Color("#503e34"), Color("#e3bd7e"))
	_draw_poly([Vector2(1293, 466), Vector2(1348, 427), Vector2(1402, 466)], Color("#503e34"), Color("#e3bd7e"))
	for x in [1082.0, 1185.0, 1296.0, 1344.0]:
		draw_rect(Rect2(x, 490, 20, 29), Color("#e9c47b"), true)
		draw_rect(Rect2(x + 5, 495, 10, 23), Color("#6fd5c1"), true)
	draw_circle(center, 46, Color(0.94, 0.68, 0.32, 0.18))
	_draw_poly([center + Vector2(0, -36), center + Vector2(9, -9), center + Vector2(36, 0), center + Vector2(9, 9), center + Vector2(0, 36), center + Vector2(-9, 9), center + Vector2(-36, 0), center + Vector2(-9, -9)], Color("#edc77c"), Color("#fff2cb"))
	for x in [1040.0, 1394.0]:
		_draw_tower_art(Vector2(x, 572), "pulse", 1, false, 0.9)
	_draw_text("KUT BURCU  •  SON SAVUNMA HATTI", Vector2(1031, 681), 16, Color("#dfba7a"))


func _draw_sector_select() -> void:
	_draw_space_background(Color("#071126"))
	_draw_header("SEFER HARİTASI", "SAVUNACAĞIN CEPHEYİ SEÇ")
	for i in range(MISSIONS.size()):
		var col := i % 2
		var row := int(i / 2)
		var rect := Rect2(76 + col * 750, 170 + row * 245, 702, 208)
		var unlocked := i <= highest_unlocked
		var accent: Color = MISSIONS[i].accent if unlocked else Color("#536177")
		_draw_panel(rect, Color("#101c34") if unlocked else Color("#0b1223"), Color(accent.r, accent.g, accent.b, 0.72))
		_draw_sector_art(Rect2(rect.position + Vector2(18, 18), Vector2(203, 172)), i, unlocked)
		_draw_text("0%d" % (i + 1), Vector2(rect.position.x + 248, rect.position.y + 45), 14, accent)
		_draw_text(str(MISSIONS[i].name), Vector2(rect.position.x + 248, rect.position.y + 82), 24, Color("#ecf6ff") if unlocked else Color("#667389"))
		_draw_text(str(MISSIONS[i].region), Vector2(rect.position.x + 248, rect.position.y + 111), 14, Color("#8ca4c3"))
		_draw_text("TAMAMLANDI" if completed_missions[i] else ("ACIK" if unlocked else "KILITLI"), Vector2(rect.position.x + 248, rect.position.y + 146), 14, Color("#74e9c2") if completed_missions[i] else accent)
		if not unlocked:
			_draw_text("Önceki cepheyi tamamla", Vector2(rect.position.x + 248, rect.position.y + 174), 13, Color("#65748a"))
	_draw_button(Rect2(76, 685, 182, 54), "GERİ")
	_draw_button(Rect2(820, 685, 210, 54), "RASTGELE SEFER", true)
	_draw_button(Rect2(1040, 685, 215, 54), "SONSUZ MOD", true)
	_draw_button(Rect2(1280, 685, 244, 54), "ELMAS MARKETI")
	_draw_text("Rastgele harita ve zorluk  •  Rekor tablosu kayıtlı", Vector2(820, 769), 14, Color("#8299b4"), 435, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_sector_art(rect: Rect2, index: int, unlocked: bool) -> void:
	var accent: Color = MISSIONS[index].accent
	draw_rect(rect, MISSIONS[index].sky, true)
	_draw_map_landscape(rect, index, accent)
	if not unlocked:
		draw_rect(rect, Color(0.01, 0.02, 0.04, 0.46), true)


func _draw_map_landscape(rect: Rect2, index: int, accent: Color) -> void:
	var ground: Color = [Color("#162b25"), Color("#172b38"), Color("#34251d"), Color("#2b2225")][index]
	draw_rect(rect, ground, true)
	var w := rect.size.x
	var h := rect.size.y
	match index:
		0:
			_draw_poly([rect.position + Vector2(0, h * 0.58), rect.position + Vector2(w * 0.22, h * 0.42), rect.position + Vector2(w * 0.43, h * 0.60), rect.position + Vector2(w * 0.72, h * 0.38), rect.position + Vector2(w, h * 0.55), rect.position + Vector2(w, h), rect.position + Vector2(0, h)], Color("#243f31"), Color("#58734a"))
			for x in [0.16, 0.39, 0.79]:
				var base: Vector2 = rect.position + Vector2(w * float(x), h * 0.58)
				draw_line(base, base + Vector2(-7, -30), Color("#6f8750"), 3.0)
				draw_circle(base + Vector2(-8, -34), 13, Color("#3f704c"))
				draw_circle(base + Vector2(4, -26), 10, Color("#53845a"))
		1:
			_draw_poly([rect.position + Vector2(0, h * 0.6), rect.position + Vector2(w * 0.22, h * 0.26), rect.position + Vector2(w * 0.37, h * 0.52), rect.position + Vector2(w * 0.58, h * 0.18), rect.position + Vector2(w * 0.80, h * 0.55), rect.position + Vector2(w, h * 0.31), rect.position + Vector2(w, h), rect.position + Vector2(0, h)], Color("#304555"), Color("#71818a"))
			for x in [0.2, 0.49, 0.78]:
				var tx: float = rect.position.x + w * float(x)
				draw_line(Vector2(tx, rect.position.y + h * 0.56), Vector2(tx, rect.position.y + h * 0.79), Color("#d9c08a"), 2.0)
				draw_arc(Vector2(tx, rect.position.y + h * 0.59), 8, PI, TAU, 16, Color("#d9c08a"), 2.0)
		2:
			_draw_poly([rect.position + Vector2(0, h * 0.52), rect.position + Vector2(w * 0.20, h * 0.30), rect.position + Vector2(w * 0.32, h * 0.56), rect.position + Vector2(w * 0.55, h * 0.14), rect.position + Vector2(w * 0.70, h * 0.52), rect.position + Vector2(w * 0.86, h * 0.25), rect.position + Vector2(w, h * 0.5), rect.position + Vector2(w, h), rect.position + Vector2(0, h)], Color("#553b2a"), Color("#b97d4b"))
			for x in [0.2, 0.52, 0.83]:
				var cx: float = rect.position.x + w * float(x)
				draw_line(Vector2(cx - 9, rect.position.y + h * 0.64), Vector2(cx + 12, rect.position.y + h * 0.50), Color("#e7a164"), 3.0)
		3:
			_draw_poly([rect.position + Vector2(0, h * 0.63), rect.position + Vector2(w * 0.23, h * 0.38), rect.position + Vector2(w * 0.40, h * 0.58), rect.position + Vector2(w * 0.63, h * 0.32), rect.position + Vector2(w, h * 0.57), rect.position + Vector2(w, h), rect.position + Vector2(0, h)], Color("#513539"), Color("#a16e56"))
			for x in [0.14, 0.40, 0.72]:
				var cx: float = rect.position.x + w * float(x)
				_draw_poly([Vector2(cx - 12, rect.position.y + h * 0.78), Vector2(cx - 12, rect.position.y + h * 0.58), Vector2(cx, rect.position.y + h * 0.48), Vector2(cx + 12, rect.position.y + h * 0.58), Vector2(cx + 12, rect.position.y + h * 0.78)], Color("#342b31"), Color("#d29d71"))
	draw_line(rect.position + Vector2(w * 0.08, h * 0.86), rect.position + Vector2(w * 0.92, h * 0.86), Color(accent.r, accent.g, accent.b, 0.48), 2.0)


func _draw_briefing() -> void:
	var accent: Color = MISSIONS[selected_mission].accent
	_draw_space_background(MISSIONS[selected_mission].sky)
	_draw_header("SEFER ÖNCESİ", "SAVUNMA CEPHESİ 0%d / 04" % (selected_mission + 1))
	_draw_sector_art(Rect2(94, 181, 640, 396), selected_mission, true)
	_draw_text(str(MISSIONS[selected_mission].name), Vector2(790, 248), 32, Color("#f1f8ff"))
	_draw_text(str(MISSIONS[selected_mission].region), Vector2(792, 284), 17, accent)
	_draw_text(str(MISSIONS[selected_mission].desc), Vector2(792, 338), 19, Color("#bbcee4"), 650)
	_draw_line(Vector2(792, 371), Vector2(1472, 371), Color("#31435d"), 2.0)
	_draw_text("SEFER BİLGİLERİ", Vector2(792, 412), 15, Color("#7f9bbc"))
	_draw_text("%d SALDIRI DALGASI" % MAX_WAVE, Vector2(792, 455), 22, Color("#edf7ff"))
	_draw_text("Başlangıç Salvage: %d" % (280 + selected_mission * 30 + permanent_income_level * 35), Vector2(792, 493), 18, Color("#9fb4ce"))
	_draw_text("Kut Burcu dayanıklılığı: 12", Vector2(792, 524), 18, Color("#9fb4ce"))
	_draw_button(Rect2(792, 620, 278, 62), "SAVUNMAYI BAŞLAT", true)
	_draw_button(Rect2(1088, 620, 190, 62), "CEPHE SECIMI")
	_draw_text("DOKUN: KULE SEC  /  SAHAYA DOKUN: YERLESTIR", Vector2(792, 729), 14, Color("#7188a4"))


func _draw_settings() -> void:
	_draw_space_background(Color("#071126"))
	_draw_header("AYARLAR", "KOMUTA PANELI")
	var labels := ["SES EFEKTLERI", "ORTAM MUZIGI", "TITRESIM"]
	var values := [sound_enabled, music_enabled, vibration_enabled]
	for i in range(3):
		var y := 210.0 + i * 105.0
		_draw_panel(Rect2(180, y, 1240, 78), Color("#101c34"), Color("#304968"))
		_draw_text(labels[i], Vector2(220, y + 48), 21, Color("#e4f2ff"))
		_draw_button(Rect2(1192, y + 12, 188, 54), "ACIK" if values[i] else "KAPALI", values[i])
	_draw_button(Rect2(180, 600, 200, 56), "GERI")
	_draw_text("Ses ve titresim tercihleri cihazinda saklanir.", Vector2(420, 636), 16, Color("#8198b4"))
	_draw_text("REKLAM POLITIKASI: Dalga icinde reklam yok; operasyon tamamlamalarinda 5 gorevde bir gecis reklami.", Vector2(180, 729), 15, Color("#8198b4"), 1240)


func _draw_shop() -> void:
	_draw_space_background(Color("#091329"))
	_draw_header("ELMAS MARKETI", "KALICI GELISTIRMELER VE ELMAS PAKETLERI")
	_draw_text("BAKIYE: %d ELMAS" % profile_crystals, Vector2(1220, 79), 18, Color("#7ce8ff"))
	var titles := ["TARET KALIBRASYONU", "IKMAL PROTOKOLU", "CEKIRDEK ZIRHI"]
	var descriptions := ["Tüm kulelerin hasarını kalıcı artırır.", "Her sefere daha fazla Salvage ile başla.", "Kut Burcu'na kalıcı +1 dayanıklılık verir."]
	var levels := [permanent_damage_level, permanent_income_level, permanent_core_level]
	for i in range(3):
		var x := 72.0 + i * 500.0
		_draw_panel(Rect2(x, 158, 456, 303), Color("#101c34"), Color("#38617d"))
		_draw_text("KALICI YUKSELTME %02d" % (i + 1), Vector2(x + 24, 197), 13, Color("#67dcf6"))
		_draw_text(titles[i], Vector2(x + 24, 237), 21, Color("#eff8ff"))
		_draw_text("SEVIYE %d / 5" % levels[i], Vector2(x + 24, 281), 17, Color("#b8d4e6"))
		_draw_text(descriptions[i], Vector2(x + 24, 322), 15, Color("#879fb9"), 408)
		var cost := _permanent_upgrade_cost(i)
		_draw_button(Rect2(x + 18, 378, 420, 58), "ELMAS %d ILE YUKSELT" % cost, true, levels[i] < 5 and profile_crystals >= cost)
	_draw_text("ELMAS PAKETLERI", Vector2(76, 501), 17, Color("#8aa9c9"))
	var pack_amounts := [5, 20, 60]
	var pack_names := ["CEP PAKETI", "KOMUTA PAKETI", "FILO PAKETI"]
	var pack_ids := ["crystals_5", "crystals_20", "crystals_60"]
	for i in range(3):
		var x := 72.0 + i * 500.0
		_draw_panel(Rect2(x, 518, 456, 218), Color("#0d192f"), Color("#394e6e"))
		_draw_text(pack_names[i], Vector2(x + 24, 558), 16, Color("#dcecff"))
		_draw_text("%d ELMAS" % pack_amounts[i], Vector2(x + 24, 600), 26, Color("#7ce8ff"))
		var price_label := StoreService.localized_price(pack_ids[i]) if StoreService.is_available() else "Play Billing eklentisi baglanmadi"
		_draw_text(price_label, Vector2(x + 24, 630), 13, Color("#8094ad"))
		_draw_button(Rect2(x + 18, 660, 420, 54), "SATIN AL" if StoreService.is_available() else "MAGAZA BAGLANTISI GEREKLI", true, StoreService.is_available())
	_draw_button(Rect2(72, 790, 190, 54), "GERI")
	_draw_text("Elmaslar dusmanlardan nadiren cikar. Yukseltmeler kayitli kalir.", Vector2(296, 824), 14, Color("#8098b4"))
	if message_time > 0.0:
		_draw_panel(Rect2(590, 110, 420, 40), Color("#0c2139"), Color("#63dfff"))
		_draw_text(message, Vector2(800, 136), 14, Color("#e8faff"), 390, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_leaderboard() -> void:
	_draw_space_background(Color("#081328"))
	_draw_header("SONSUZ MOD  /  SKOR TABLOSU", "EN YÜKSEK TOPLAM SEFER SKORLARI")
	_draw_text("KİŞİSEL REKOR  %d" % endless_high_score, Vector2(1080, 82), 20, Color("#e6c17f"))
	_draw_text("SIRA", Vector2(112, 162), 13, Color("#7894b5"))
	_draw_text("HARİTA", Vector2(215, 162), 13, Color("#7894b5"))
	_draw_text("DALGA", Vector2(900, 162), 13, Color("#7894b5"))
	_draw_text("DÜŞMAN", Vector2(1080, 162), 13, Color("#7894b5"))
	_draw_text("SKOR", Vector2(1340, 162), 13, Color("#7894b5"))
	if endless_records.is_empty():
		_draw_panel(Rect2(86, 198, 1428, 116), Color("#101c34"), Color("#304968"))
		_draw_text("Henüz bir Sonsuz Mod seferin yok. Rekorunu oluşturmak için bir sefere başla.", Vector2(800, 264), 18, Color("#c1d2e7"), 1360, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		for i in range(mini(10, endless_records.size())):
			var entry: Dictionary = endless_records[i]
			var row_y := 180.0 + float(i) * 52.0
			var highlight := i == 0
			_draw_panel(Rect2(86, row_y, 1428, 44), Color("#16233a") if highlight else Color("#0d192d"), Color("#d6b474") if highlight else Color("#2b405d"))
			_draw_text("%02d" % (i + 1), Vector2(112, row_y + 28), 16, Color("#e7c884") if highlight else Color("#dce8f4"))
			_draw_text(str(entry.get("map", "Bilinmeyen harita")), Vector2(215, row_y + 28), 15, Color("#dce8f4"))
			_draw_text("%d" % int(entry.get("wave", 0)), Vector2(900, row_y + 28), 15, Color("#dce8f4"))
			_draw_text("%d" % int(entry.get("kills", 0)), Vector2(1080, row_y + 28), 15, Color("#dce8f4"))
			_draw_text("%d" % int(entry.get("score", 0)), Vector2(1340, row_y + 28), 16, Color("#7fe9f2"))
	_draw_button(Rect2(86, 790, 190, 54), "GERİ")


func _draw_manual() -> void:
	_draw_space_background(Color("#071126"))
	_draw_header("SAHA REHBERI", "KISA EGITIM")
	var cards := [
		["01 / DALGA", "İlk dalgayı hazır olduğunda başlat. Sonraki dalgalar beş saniye sonra başlar; Hemen Başlat ile beklemeyi geç."],
		["02 / YERLEŞTİR", "Alt panelden kule seç, sonra haritada yolun dışındaki boş bir noktaya dokun. Kuleler yolu kapatamaz."],
		["03 / GELİŞTİR", "Bir kuleyi seçip geliştir veya sat. Düşmanları yenerek Salvage kazan."],
		["04 / KULE ROLLERİ", "Yay dengeli vurur, Ayaz yavaşlatır, Yıldırım zincir kurar, Gürbüz alana hasar verir."]
	]
	for i in range(cards.size()):
		var rect := Rect2(86 + (i % 2) * 718, 180 + int(i / 2) * 230, 674, 194)
		_draw_panel(rect, Color("#101c34"), Color("#304968"))
		_draw_text(cards[i][0], Vector2(rect.position.x + 28, rect.position.y + 42), 18, Color("#5fe4ff"))
		_draw_text(cards[i][1], Vector2(rect.position.x + 28, rect.position.y + 86), 18, Color("#c1d2e7"), 610)
	_draw_button(Rect2(86, 690, 190, 54), "GERI")


func _draw_header(title: String, subtitle: String) -> void:
	_draw_text(title, Vector2(76, 75), 29, Color("#f0f8ff"))
	_draw_text(subtitle, Vector2(76, 105), 14, Color("#7894b5"))
	_draw_line(Vector2(76, 125), Vector2(1524, 125), Color("#2b405d"), 2.0)


func _draw_result() -> void:
	_draw_space_background(Color("#081328"))
	var accent := Color("#68edc4") if result_is_victory else Color("#ff748b")
	_draw_circle_glow(Vector2(800, 264), 168, accent, 0.08)
	_draw_ring(Vector2(800, 264), 130, accent, 3.0)
	_draw_ring(Vector2(800, 264), 98, Color(accent.r, accent.g, accent.b, 0.34), 2.0)
	draw_circle(Vector2(800, 264), 52, Color(accent.r, accent.g, accent.b, 0.16))
	_draw_text("SAVUNMA BAŞARILI" if result_is_victory else "KALE DÜŞTÜ", Vector2(470, 420), 44, Color("#eff8ff"))
	_draw_text(str(MISSIONS[selected_mission].name), Vector2(600, 458), 17, accent)
	if endless_mode:
		_draw_text("DALGA %d  •  İMHA %d  •  SKOR %d" % [current_wave, run_kills, run_score], Vector2(480, 514), 20, Color("#adbed4"))
		_draw_text("KİŞİSEL REKOR  %d" % endless_high_score, Vector2(640, 554), 17, Color("#e6c17f"))
	else:
		_draw_text("Dalga %d / %d   •   Kalan kale gücü %d   •   Salvage %d" % [current_wave, MAX_WAVE, core_integrity, run_credits], Vector2(480, 514), 20, Color("#adbed4"))
	if result_is_victory:
		_draw_text("Cephe kayda geçti. Yeni sefer için hazır ol.", Vector2(545, 554), 16, Color("#8199b5"))
		if AdsService.is_rewarded_available() and not rewarded_claimed:
			_draw_button(Rect2(505, 627, 270, 58), "ODULLU REKLAM / 2X", true)
		_draw_button(Rect2(800, 627, 280, 58), "SEFER HARİTASINA DÖN", true)
	else:
		_draw_text("Savunma hattını yeniden kur ve tekrar dene.", Vector2(480, 554), 16, Color("#8199b5"))
		_draw_button(Rect2(505, 627, 270, 58), "TEKRAR DENE", true)
		_draw_button(Rect2(800, 627, 280, 58), "SKOR TABLOSU" if endless_mode else "SEFER HARİTASINA DÖN")
	_draw_text("GECIS REKLAMI DALGALAR ARASINDA GOSTERILMEZ.", Vector2(610, 750), 13, Color("#566d88"))


func _draw_battle() -> void:
	_draw_space_background(MISSIONS[selected_mission].sky)
	_draw_field()
	_draw_entities()
	_draw_battle_header()
	_draw_battle_hud()
	if message_time > 0.0:
		_draw_panel(Rect2(610, 128, 380, 42), Color(0.03, 0.08, 0.15, 0.94), Color("#4edfff"))
		_draw_text(message, Vector2(800, 156), 16, Color("#e8fbff"), 350, HORIZONTAL_ALIGNMENT_CENTER)
	if not tutorial_seen and current_wave == 1 and not wave_running and not paused:
		_draw_panel(Rect2(560, 310, 480, 94), Color(0.02, 0.05, 0.12, 0.9), Color("#6ae8ff"))
		_draw_text("KULE SEÇ  →  BOŞ BİR ALANA DOKUN", Vector2(800, 348), 18, Color("#f0fbff"), 440, HORIZONTAL_ALIGNMENT_CENTER)
		_draw_text("YOLU AÇIK TUT; DALGAYI HAZIR OLUNCA BAŞLAT.", Vector2(800, 378), 13, Color("#a7c6db"), 440, HORIZONTAL_ALIGNMENT_CENTER)
	if paused:
		_draw_pause_overlay()


func _draw_battle_header() -> void:
	_draw_panel(Rect2(42, 24, 1516, 76), Color("#0b1830"), Color("#2b496b"))
	_draw_text("KUTBURC SAVUNMA", Vector2(72, 56), 18, Color("#e8f7ff"))
	_draw_text(str(MISSIONS[selected_mission].name), Vector2(72, 79), 13, MISSIONS[selected_mission].accent)
	var wave_label: String = ""
	if endless_mode:
		wave_label = "SONSUZ DALGA %02d" % current_wave
	else:
		wave_label = "DALGA %02d / %02d" % [current_wave, MAX_WAVE]
	_draw_text(wave_label, Vector2(682, 70), 18, Color("#d7e7f8"))
	if endless_mode:
		_draw_text("SKOR %d  •  REKOR %d" % [run_score, endless_high_score], Vector2(682, 91), 11, Color("#e4bf82"))
	elif random_run:
		_draw_text("RASTGELE  •  %s" % run_difficulty_name, Vector2(682, 91), 11, Color("#e4bf82"))
	_draw_text("SALVAGE  %d  /  ELMAS  %d" % [run_credits, profile_crystals], Vector2(925, 70), 16, Color("#83e7ff"))
	_draw_text("CEKIRDEK  %02d / %02d" % [core_integrity, max_core_integrity], Vector2(1200, 70), 17, Color("#e6f2ff"))
	_draw_rect_outline(Rect2(1367, 46, 150, 12), Color("#203650"), Color("#203650"), 0.0)
	_draw_rect_outline(Rect2(1367, 46, 150.0 * float(core_integrity) / max_core_integrity, 12), Color("#52e2c2"), Color("#52e2c2"), 0.0)


func _draw_battle_hud() -> void:
	_draw_panel(Rect2(42, 716, 1516, 158), Color("#0a1429"), Color("#2b496b"))
	var ids := ["pulse", "cryo", "arc", "mortar"]
	for i in range(ids.size()):
		var id: String = ids[i]
		var r := Rect2(58 + i * 178, 735, 166, 116)
		var d: Dictionary = TOWER_DATA[id]
		var active := build_type == id
		_draw_panel(r, Color("#172844") if active else Color("#0e1b32"), d.color if active else Color("#2a3f5c"))
		_draw_tower_art(Vector2(r.position.x + 37, r.position.y + 43), id, 1, active, 0.72)
		_draw_text(str(d.name), Vector2(r.position.x + 69, r.position.y + 37), 14, Color("#eaf5ff"))
		_draw_text(str(d.subtitle), Vector2(r.position.x + 69, r.position.y + 60), 10, Color("#8199b5"))
		_draw_text("%d SALVAGE" % int(d.cost), Vector2(r.position.x + 69, r.position.y + 91), 15, d.color)
		if run_credits < int(d.cost):
			draw_rect(r, Color(0.01, 0.02, 0.05, 0.28), true)
	_draw_text("KULE / YUKSELTME PANELI", Vector2(790, 749), 13, Color("#728aa6"))
	if selected_tower_id >= 0:
		var tower := _tower_by_id(selected_tower_id)
		if not tower.is_empty():
			var data: Dictionary = TOWER_DATA[tower.type]
			_draw_text("%s   •   SEVIYE %d" % [data.name, tower.level], Vector2(790, 786), 16, data.color)
			_draw_text("MENZIL %.0f   /   SATIS +%d" % [_tower_range(tower), int(tower.invested * 0.65)], Vector2(790, 826), 13, Color("#92a9c3"))
			var up_cost := _upgrade_cost(tower)
			_draw_button(Rect2(1115, 792, 184, 56), "YUKSELT  %d" % up_cost, tower.level < 3 and run_credits >= up_cost)
			_draw_button(Rect2(1310, 792, 106, 56), "SAT", false)
		else:
			selected_tower_id = -1
	if selected_tower_id < 0:
		_draw_text("Bir kuleyi gelistirmek icin sahada sec.", Vector2(790, 795), 15, Color("#9bb0c8"))
		_draw_text("Kuleler yolun yakinina yerlestirilemez.", Vector2(790, 826), 13, Color("#7088a4"))
	var launch_label := "DALGAYI BAŞLAT"
	if current_wave > 1 and intermission_timer > 0.0:
		launch_label = "HEMEN BAŞLAT  %.1f" % intermission_timer
	elif wave_running:
		launch_label = "DALGA SÜRÜYOR"
	_draw_button(Rect2(1310, 732, 218, 48), launch_label, not wave_running)
	_draw_button(Rect2(1430, 792, 98, 56), "DURAKLAT")


func _draw_pause_overlay() -> void:
	draw_rect(Rect2(0, 0, 1600, 900), Color(0.005, 0.015, 0.04, 0.72), true)
	_draw_panel(Rect2(490, 286, 620, 320), Color("#0b1730"), Color("#54dff9"))
	_draw_text("SAVUNMA DURAKLATILDI", Vector2(800, 355), 28, Color("#effaff"), 570, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_text("Dalga zamanlayicisi ve tum dusmanlar beklemede.", Vector2(800, 392), 15, Color("#91a9c4"), 570, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_button(Rect2(560, 455, 220, 58), "DEVAM ET", true)
	_draw_button(Rect2(820, 455, 220, 58), "SEFERDEN ÇIK")


func _draw_field() -> void:
	var accent: Color = MISSIONS[selected_mission].accent
	var terrain: Color = [Color("#182b22"), Color("#1c2e37"), Color("#33271f"), Color("#302326")][selected_mission]
	draw_rect(FIELD_RECT, terrain, true)
	_draw_terrain_details(accent)
	_draw_obstacles()
	draw_polyline(path_points, Color(0.02, 0.04, 0.10, 0.95), 86.0, true)
	draw_polyline(path_points, Color(accent.r * 0.26, accent.g * 0.38, accent.b * 0.50, 0.85), 58.0, true)
	draw_polyline(path_points, Color(0.42, 0.68, 0.85, 0.12), 45.0, true)
	for i in range(path_points.size() - 1):
		var a: Vector2 = path_points[i]
		var b: Vector2 = path_points[i + 1]
		var length := a.distance_to(b)
		var direction := (b - a).normalized()
		var dash_count := int(length / 46.0)
		for d in range(dash_count):
			var pos := a + direction * (float(d) * 46.0 + fmod(tick * 42.0, 46.0))
			draw_circle(pos, 2.4, Color(accent.r, accent.g, accent.b, 0.48))
	for i in range(8):
		var x := 92.0 + i * 191.0
		_draw_poly([Vector2(x, 128), Vector2(x + 33, 128), Vector2(x + 19, 148), Vector2(x - 9, 148)], Color("#142a43"), Color("#274a69"))
	_draw_core_structure()
	draw_rect(FIELD_RECT, Color(0, 0, 0, 0), false, 2.0)
	if build_type != "" and FIELD_RECT.has_point(pointer):
		var valid := _can_build(pointer, build_type)
		var data: Dictionary = TOWER_DATA[build_type]
		draw_circle(pointer, float(data.range), Color(data.color.r, data.color.g, data.color.b, 0.055))
		draw_arc(pointer, float(data.range), 0, TAU, 80, Color(data.color.r, data.color.g, data.color.b, 0.38), 1.5, true)
		_draw_tower_art(pointer, build_type, 1, true, 0.65 if valid else 0.30)


func _draw_terrain_details(accent: Color) -> void:
	match selected_mission:
		0:
			for tree in [Vector2(130, 170), Vector2(440, 620), Vector2(690, 160), Vector2(1005, 625), Vector2(1370, 170)]:
				draw_line(tree + Vector2(0, 18), tree + Vector2(0, -30), Color("#69503b"), 6.0)
				for layer in range(3):
					var y: float = float(tree.y) - 26.0 + float(layer) * 18.0
					_draw_poly([Vector2(tree.x - 24 + layer * 4, y + 16), Vector2(tree.x, y - 18), Vector2(tree.x + 24 - layer * 4, y + 16)], Color("#274b36"), Color("#50714a"))
			_draw_poly([Vector2(340, 180), Vector2(340, 205), Vector2(386, 205), Vector2(386, 180)], Color("#443e32"), Color("#b69a68"))
			draw_arc(Vector2(363, 181), 12, PI, TAU, 18, Color("#d6b779"), 3.0)
		1:
			_draw_poly([Vector2(42, 192), Vector2(245, 328), Vector2(520, 214), Vector2(782, 350), Vector2(1095, 202), Vector2(1558, 316), Vector2(1558, 120), Vector2(42, 120)], Color("#30495a"), Color("#718a8f"))
			for y in [180.0, 590.0]:
				_draw_poly([Vector2(104, y), Vector2(170, y - 8), Vector2(231, y + 5), Vector2(296, y - 3)], Color("#b6d8d0"), Color("#d8e8db"))
			draw_line(Vector2(619, 184), Vector2(619, 218), Color(0.85, 0.76, 0.54, 0.55), 3.0)
			draw_line(Vector2(619, 195), Vector2(635, 185), Color(0.85, 0.76, 0.54, 0.55), 3.0)
			draw_line(Vector2(619, 206), Vector2(635, 217), Color(0.85, 0.76, 0.54, 0.55), 3.0)
			draw_line(Vector2(635, 185), Vector2(635, 217), Color(0.85, 0.76, 0.54, 0.55), 3.0)
		2:
			for i in range(6):
				var x := 110.0 + i * 255.0
				var y := 176.0 + float((i * 71) % 370)
				_draw_poly([Vector2(x - 34, y + 42), Vector2(x, y - 32), Vector2(x + 28, y + 42)], Color("#514034"), Color("#a9845a"))
				_draw_poly([Vector2(x - 11, y + 8), Vector2(x, y - 18), Vector2(x + 9, y + 8)], Color("#bd9570"), Color("#e2ba8c"))
			_draw_text("DEMİRDAĞ", Vector2(1144, 183), 15, Color(0.91, 0.67, 0.40, 0.48))
		3:
			for x in [110.0, 360.0, 635.0, 915.0, 1190.0, 1430.0]:
				var wall_y: float = 155.0 + fmod(float(x) * 0.37, 350.0)
				_draw_poly([Vector2(x, wall_y + 72), Vector2(x + 3, wall_y + 17), Vector2(x + 27, wall_y - 2), Vector2(x + 51, wall_y + 17), Vector2(x + 54, wall_y + 72)], Color("#47343a"), Color("#bd8e72"))
				for slit in range(2):
					draw_rect(Rect2(x + 15 + slit * 15, wall_y + 32, 7, 23), Color("#d5ad7b"), true)
			for i in range(4):
				var cx := 200.0 + i * 380.0
				draw_arc(Vector2(cx, 644), 46, PI, TAU, 40, Color(0.92, 0.71, 0.46, 0.18), 3.0)


func _draw_obstacles() -> void:
	for obstacle in map_obstacles:
		var pos: Vector2 = obstacle.pos
		var radius: float = obstacle.radius
		var tint: Color = [Color("#8ca46d"), Color("#9ac9d3"), Color("#d39a65"), Color("#c69b75")][selected_mission]
		draw_circle(pos + Vector2(0, 9), radius * 1.1, Color(0.0, 0.0, 0.0, 0.34))
		_draw_poly([
			pos + Vector2(-radius * 0.95, radius * 0.08),
			pos + Vector2(-radius * 0.58, -radius * 0.72),
			pos + Vector2(-radius * 0.08, -radius),
			pos + Vector2(radius * 0.62, -radius * 0.67),
			pos + Vector2(radius, radius * 0.02),
			pos + Vector2(radius * 0.55, radius * 0.78),
			pos + Vector2(-radius * 0.42, radius * 0.82)
		], Color(0.12, 0.19, 0.30), tint)
		_draw_line(pos + Vector2(-radius * 0.48, -radius * 0.42), pos + Vector2(radius * 0.37, -radius * 0.50), Color(tint.r, tint.g, tint.b, 0.54), 2.0)
		draw_circle(pos + Vector2(-radius * 0.22, radius * 0.1), 3.0, Color(tint.r, tint.g, tint.b, 0.66))


func _draw_core_structure() -> void:
	var p := Vector2(1480, 398)
	draw_circle(p, 93, Color(0.88, 0.61, 0.29, 0.10))
	draw_arc(p, 82, tick * 0.18, tick * 0.18 + 5.2, 72, Color("#d7b274"), 3.0, true)
	_draw_poly([p + Vector2(-72, -28), p + Vector2(-58, -43), p + Vector2(57, -43), p + Vector2(72, -28), p + Vector2(67, 44), p + Vector2(44, 62), p + Vector2(-44, 62), p + Vector2(-67, 44)], Color("#473b34"), Color("#b99969"))
	for side in [-1.0, 1.0]:
		var x: float = float(side) * 56.0
		_draw_poly([p + Vector2(x - 19, -57), p + Vector2(x - 22, -23), p + Vector2(x + 22, -23), p + Vector2(x + 19, -57)], Color("#59483a"), Color("#d0aa70"))
		for crenel in range(3):
			draw_rect(Rect2(p.x + x - 20 + crenel * 14, p.y - 64, 9, 10), Color("#d0aa70"), true)
	_draw_poly([p + Vector2(-29, -41), p + Vector2(-24, -54), p + Vector2(25, -54), p + Vector2(30, -41), p + Vector2(27, 32), p + Vector2(-27, 32)], Color("#71563d"), Color("#e0bd81"))
	_draw_poly([p + Vector2(-18, 33), p + Vector2(-17, 5), p + Vector2(-10, -7), p + Vector2(10, -7), p + Vector2(17, 5), p + Vector2(18, 33)], Color("#26353b"), Color("#9e7952"))
	_draw_poly([p + Vector2(-8, -34), p + Vector2(0, -48), p + Vector2(8, -34), p + Vector2(8, -18), p + Vector2(-8, -18)], Color("#435d55"), Color("#7ed5b3"))
	draw_circle(p + Vector2(0, -29), 8, Color(0.55, 0.95, 0.74, 0.26))
	draw_circle(p + Vector2(0, -29), 4, Color("#c0ffe0"))
	_draw_poly([p + Vector2(0, -14), p + Vector2(5, -4), p + Vector2(16, 0), p + Vector2(5, 4), p + Vector2(0, 14), p + Vector2(-5, 4), p + Vector2(-16, 0), p + Vector2(-5, -4)], Color("#e6c37d"), Color("#fff0c4"))
	_draw_text("KUT BURCU", Vector2(1430, 482), 12, Color("#7eead8"))


func _draw_entities() -> void:
	for tower in towers:
		var selected := int(tower.id) == selected_tower_id
		if selected:
			var data: Dictionary = TOWER_DATA[tower.type]
			draw_circle(Vector2(tower.x, tower.y), _tower_range(tower), Color(data.color.r, data.color.g, data.color.b, 0.045))
			draw_arc(Vector2(tower.x, tower.y), _tower_range(tower), 0, TAU, 90, Color(data.color.r, data.color.g, data.color.b, 0.25), 1.5, true)
		_draw_tower_art(Vector2(tower.x, tower.y), tower.type, tower.level, selected, 1.0)
	for e in enemies:
		_draw_enemy(e)
	for p in projectiles:
		var ratio := clampf(float(p.elapsed) / float(p.duration), 0.0, 1.0)
		var target := _enemy_by_id(int(p.target))
		if target.is_empty():
			continue
		var destination := _enemy_position(float(target.progress))
		var source := Vector2(p.x, p.y)
		var point := source.lerp(destination, ratio)
		if p.type == "mortar":
			point.y -= sin(ratio * PI) * 50.0
		var color: Color = TOWER_DATA[p.type].color
		if p.type == "cryo":
			draw_line(source, point, Color(0.68, 0.88, 1.0, 0.52), 5.0)
			_draw_ice_shard(point, color, 0.78)
		elif p.type == "arc":
			var mid := source.lerp(point, 0.5) + Vector2(0, sin(tick * 42.0 + float(p.target)) * 12.0)
			draw_polyline(PackedVector2Array([source, mid, point]), Color(color.r, color.g, color.b, 0.82), 4.0, true)
			var spark_side := Vector2(-mid.direction_to(point).y, mid.direction_to(point).x)
			draw_line(mid, mid + spark_side * 7.0, Color(0.88, 0.77, 1.0, 0.60), 1.2)
			draw_circle(mid, 4.0, Color("#f9eaff"))
		elif p.type == "pulse":
			_draw_arrow_projectile(point, source.direction_to(point), 0.96)
		else:
			draw_line(point - Vector2(-12, 13), point, Color(1.0, 0.61, 0.26, 0.42), 2.0)
			draw_circle(point, 7.0, Color("#5b493c"))
			draw_circle(point + Vector2(-1, -2), 3.4, Color("#f3c27b"))
	for fx in effects:
		var ratio := clampf(float(fx.life) / float(fx.max_life), 0.0, 1.0)
		var burst_radius := (1.0 - ratio) * float(fx.radius)
		var effect_pos: Vector2 = fx.pos
		var effect_color: Color = fx.color
		draw_circle(effect_pos, burst_radius, Color(effect_color.r, effect_color.g, effect_color.b, ratio * 0.12))
		draw_arc(effect_pos, burst_radius, 0, TAU, 28, Color(effect_color.r, effect_color.g, effect_color.b, ratio * 0.8), 2.0 + (1.0 - ratio) * 2.0, true)
		if fx.get("style", "") == "frost":
			for shard in range(6):
				var angle := float(shard) * TAU / 6.0 + tick * 0.7
				_draw_frost_crystal(effect_pos + Vector2(cos(angle), sin(angle)) * burst_radius * 0.62, angle, 10.0 + (1.0 - ratio) * 14.0)
		elif fx.get("style", "") == "arc":
			for branch in range(3):
				var angle := float(branch) * TAU / 4.0 + tick * 1.4
				var end_point: Vector2 = effect_pos + Vector2(cos(angle), sin(angle)) * burst_radius * 0.48
				var knee: Vector2 = effect_pos.lerp(end_point, 0.56) + Vector2(-sin(angle), cos(angle)) * sin(tick * 24.0 + float(branch)) * 8.0
				draw_polyline(PackedVector2Array([effect_pos, knee, end_point]), Color(effect_color.r, effect_color.g, effect_color.b, ratio * 0.48), 1.5, true)
		elif fx.get("style", "") == "mortar":
			draw_circle(effect_pos, burst_radius * 0.34, Color(1.0, 0.76, 0.43, ratio * 0.42))
		elif fx.get("style", "") == "arrow":
			for fragment in range(3):
				var fragment_angle: float = float(fragment) * TAU / 3.0 + 0.42
				var fragment_dir := Vector2(cos(fragment_angle), sin(fragment_angle))
				var fragment_start: Vector2 = effect_pos + fragment_dir * burst_radius * 0.18
				var fragment_end: Vector2 = effect_pos + fragment_dir * burst_radius * 0.52 + Vector2(0, 3)
				draw_line(fragment_start, fragment_end, Color(0.77, 0.60, 0.37, ratio * 0.72), 2.0)
		if bool(fx.get("crystal", false)):
			_draw_crystal(effect_pos + Vector2(0, sin(tick * 6.0) * 4.0), 0.9 + (1.0 - ratio) * 0.2, ratio)


func _draw_ice_shard(pos: Vector2, tint: Color, alpha: float) -> void:
	var shell := Color(tint.r, tint.g, tint.b, alpha)
	_draw_poly([
		pos + Vector2(0, -12), pos + Vector2(5, -2), pos + Vector2(10, 1),
		pos + Vector2(3, 4), pos + Vector2(0, 12), pos + Vector2(-3, 4),
		pos + Vector2(-10, 1), pos + Vector2(-5, -2)
	], Color(0.72, 0.93, 1.0, alpha * 0.45), shell)
	draw_line(pos + Vector2(0, -8), pos + Vector2(0, 7), Color(1.0, 1.0, 1.0, alpha), 1.5)


func _draw_enemy(enemy: Dictionary) -> void:
	var p := _enemy_position(float(enemy.progress))
	var kind: String = enemy.kind
	var body := Color("#ff708d")
	if kind == "runner":
		body = Color("#ffb05f")
	elif kind == "brute":
		body = Color("#d77bff")
	elif kind == "warden":
		body = Color("#e8eaff")
	elif kind == "titan":
		body = Color("#ff5d95")
	var radius := float(enemy.radius)
	var bob := sin(tick * 6.0 + float(enemy.id)) * 2.0
	draw_circle(p + Vector2(0, 9), radius * 1.25, Color(0.0, 0.0, 0.0, 0.38))
	if kind == "titan":
		for r in [radius + 11.0, radius + 18.0]:
			draw_arc(p, r, tick * 0.8, tick * 0.8 + 4.8, 48, Color(body.r, body.g, body.b, 0.36), 2.0, true)
		for side in [-1.0, 1.0]:
			draw_line(p + Vector2(side * radius * 0.55, radius * 0.25), p + Vector2(side * radius * 1.3, radius * 0.85), Color("#6b345e"), 9.0)
		_draw_poly([p + Vector2(-radius, -radius * 0.5), p + Vector2(-radius * 0.65, -radius), p + Vector2(radius * 0.55, -radius), p + Vector2(radius, -radius * 0.42), p + Vector2(radius * 0.78, radius * 0.72), p + Vector2(-radius * 0.55, radius)], Color("#402141"), body)
		_draw_poly([p + Vector2(-radius * 0.48, -radius * 0.40), p + Vector2(0, -radius * 0.65), p + Vector2(radius * 0.48, -radius * 0.35), p + Vector2(radius * 0.45, radius * 0.36), p + Vector2(-radius * 0.42, radius * 0.42)], Color("#77304f"), Color("#ff9bbc"))
		_draw_poly([p + Vector2(-radius * 0.52, -radius * 0.78), p + Vector2(-radius * 0.38, -radius * 1.34), p + Vector2(-radius * 0.15, -radius * 0.72)], Color("#6c294e"), Color("#ff91bd"))
		_draw_poly([p + Vector2(radius * 0.20, -radius * 0.74), p + Vector2(radius * 0.58, -radius * 1.22), p + Vector2(radius * 0.60, -radius * 0.60)], Color("#6c294e"), Color("#ff91bd"))
		draw_circle(p + Vector2(-radius * 0.21, 0), radius * 0.12, Color("#fff0f7"))
		draw_circle(p + Vector2(radius * 0.21, 0), radius * 0.12, Color("#fff0f7"))
	elif kind == "brute":
		for side in [-1.0, 1.0]:
			draw_line(p + Vector2(side * radius * 0.38, radius * 0.35), p + Vector2(side * radius * 0.90, radius * 0.95), Color("#473655"), 7.0)
		_draw_poly([p + Vector2(-radius, -radius * 0.3), p + Vector2(-radius * 0.72, -radius * 0.85), p + Vector2(-radius * 0.14, -radius), p + Vector2(radius * 0.68, -radius * 0.82), p + Vector2(radius, -radius * 0.08), p + Vector2(radius * 0.72, radius * 0.78), p + Vector2(-radius * 0.74, radius * 0.78)], Color("#352c4c"), body)
		_draw_poly([p + Vector2(-radius * 0.55, -radius * 0.48), p + Vector2(-radius * 0.12, -radius * 0.78), p + Vector2(radius * 0.47, -radius * 0.46), p + Vector2(radius * 0.55, radius * 0.25), p + Vector2(-radius * 0.34, radius * 0.40)], Color("#625078"), Color("#efc0ff"))
		for eye_x in [-0.30, 0.0, 0.30]:
			draw_circle(p + Vector2(radius * eye_x, -radius * 0.12), 3.2, Color("#fff0ff"))
	elif kind == "warden":
		for ring in [radius + 5.0, radius + 12.0]:
			draw_arc(p, ring, tick * 1.1, tick * 1.1 + 4.8, 42, Color("#d7e4ff"), 2.0, true)
		_draw_poly([p + Vector2(0, -radius), p + Vector2(radius * 0.78, 0), p + Vector2(0, radius), p + Vector2(-radius * 0.78, 0)], Color("#66647e"), body)
		draw_circle(p, radius * 0.35, Color("#fffaff"))
		for i in range(3):
			var angle := tick * 1.3 + i * TAU / 3.0
			draw_circle(p + Vector2(cos(angle), sin(angle)) * (radius + 13.0), 4.0, Color("#bbceff"))
	elif kind == "runner":
		for trail in range(3):
			draw_line(p + Vector2(-radius * (1.0 + trail * 0.35), trail * 4.0), p + Vector2(-radius * (1.8 + trail * 0.4), trail * 4.0), Color(1.0, 0.55, 0.25, 0.40 - trail * 0.08), 2.0)
		_draw_poly([p + Vector2(-radius * 1.2, 0), p + Vector2(-radius * 0.35, -radius * 0.75), p + Vector2(radius * 0.75, -radius * 0.45), p + Vector2(radius, 0), p + Vector2(radius * 0.5, radius * 0.62), p + Vector2(-radius * 0.55, radius * 0.5)], Color("#5a3d3d"), body)
		_draw_poly([p + Vector2(-radius * 0.35, -radius * 0.18), p + Vector2(radius * 0.46, -radius * 0.30), p + Vector2(radius * 0.73, 0), p + Vector2(radius * 0.36, radius * 0.16)], Color("#8e563a"), Color("#ffd8a1"))
		draw_circle(p + Vector2(radius * 0.42, -radius * 0.05), 3.2, Color("#fff5de"))
	else:
		for limb in [-1.0, 1.0]:
			draw_line(p + Vector2(limb * radius * 0.38, radius * 0.20), p + Vector2(limb * radius * 0.88, radius * 0.80 + bob), Color("#543a62"), 4.0)
		_draw_poly([p + Vector2(-radius * 0.9, -radius * 0.25), p + Vector2(-radius * 0.32, -radius), p + Vector2(radius * 0.55, -radius * 0.72), p + Vector2(radius, -radius * 0.05), p + Vector2(radius * 0.62, radius * 0.75), p + Vector2(-radius * 0.45, radius * 0.78)], Color("#28334c"), body)
		_draw_poly([p + Vector2(-radius * 0.4, -radius * 0.4), p + Vector2(radius * 0.2, -radius * 0.56), p + Vector2(radius * 0.62, -radius * 0.06), p + Vector2(radius * 0.24, radius * 0.42), p + Vector2(-radius * 0.34, radius * 0.3)], Color("#51354f"), Color(body.r, body.g, body.b, 0.55))
		draw_circle(p + Vector2(radius * 0.20, -radius * 0.08), maxf(3.0, radius * 0.20), Color("#fff5f7"))
		draw_circle(p + Vector2(-radius * 0.46, radius * 0.02), 2.5, Color("#ffc0d0"))
	if float(enemy.slow_time) > 0.0:
		draw_circle(p, radius * 1.12, Color(0.40, 0.79, 1.0, 0.20))
		draw_arc(p, radius + 10.0, tick * 2.0, tick * 2.0 + 4.8, 48, Color("#b7efff"), 2.5, true)
		for i in range(6):
			var angle := i * TAU / 6.0 + tick * 0.12
			var shard_pos := p + Vector2(cos(angle), sin(angle)) * (radius + 5.0)
			_draw_frost_crystal(shard_pos, angle, radius * 0.48)
	var bar_width := radius * (2.5 if kind == "titan" else 2.0)
	_draw_rect_outline(Rect2(p.x - bar_width * 0.5, p.y - radius - 16, bar_width, 5), Color("#142137"), Color("#142137"), 0.0)
	_draw_rect_outline(Rect2(p.x - bar_width * 0.5, p.y - radius - 16, bar_width * clampf(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0), 5), body, body, 0.0)


func _draw_frost_crystal(center: Vector2, angle: float, length: float) -> void:
	var forward := Vector2(cos(angle), sin(angle))
	var side := Vector2(-forward.y, forward.x) * length * 0.34
	var tip := center + forward * length
	var base := center - forward * length * 0.55
	_draw_poly([tip, center + side, base, center - side], Color(0.73, 0.94, 1.0, 0.58), Color(0.86, 0.98, 1.0, 0.95))


func _draw_tower_art(pos: Vector2, kind: String, level: int, selected: bool, alpha: float = 1.0) -> void:
	var data: Dictionary = TOWER_DATA[kind]
	var c: Color = data.color
	c.a *= alpha
	var radius := 27.0
	draw_circle(pos + Vector2(0, 8), radius * 1.14, Color(0.0, 0.0, 0.0, 0.38 * alpha))
	if selected:
		draw_arc(pos, 37, tick * 0.24, tick * 0.24 + 5.2, 40, Color(c.r, c.g, c.b, 0.75), 2.0, true)
	draw_circle(pos, radius + 4, Color("#152840"))
	draw_arc(pos, radius + 3, 0, TAU, 40, Color(c.r, c.g, c.b, 0.68), 2.2, true)
	var plate := PackedVector2Array([
		pos + Vector2(-23, -14), pos + Vector2(-13, -25), pos + Vector2(14, -25), pos + Vector2(24, -13),
		pos + Vector2(24, 14), pos + Vector2(12, 25), pos + Vector2(-14, 25), pos + Vector2(-24, 13)
	])
	draw_colored_polygon(plate, Color("#263e59"))
	draw_polyline(PackedVector2Array([plate[0], plate[1], plate[2], plate[3], plate[4], plate[5], plate[6], plate[7], plate[0]]), Color("#527594"), 1.5, true)
	if kind == "pulse":
		_draw_poly([pos + Vector2(-17, 18), pos + Vector2(-13, -3), pos + Vector2(-8, -3), pos + Vector2(-9, 18)], Color("#513d2d"), Color("#ba9463"))
		_draw_poly([pos + Vector2(7, 18), pos + Vector2(8, -3), pos + Vector2(13, -3), pos + Vector2(17, 18)], Color("#513d2d"), Color("#ba9463"))
		draw_line(pos + Vector2(-21, 18), pos + Vector2(20, 18), Color("#d1a86d"), 4.0)
		_draw_poly([pos + Vector2(-18, -16), pos + Vector2(-25, -8), pos + Vector2(-25, 7), pos + Vector2(-18, 16), pos + Vector2(-14, 11), pos + Vector2(-14, -11)], Color("#61472f"), Color("#e3bd7e"))
		draw_line(pos + Vector2(-18, -16), pos + Vector2(-18, 16), Color("#f1d59c"), 1.5)
		draw_line(pos + Vector2(-18, 0), pos + Vector2(20, 0), Color("#e5c581"), 2.6)
		_draw_poly([pos + Vector2(20, 0), pos + Vector2(11, -4), pos + Vector2(13, 0), pos + Vector2(11, 4)], Color("#d9e8ec"), Color("#f4ffff"))
		draw_line(pos + Vector2(-4, -3), pos + Vector2(-9, -7), Color("#d6bd8d"), 1.8)
		draw_line(pos + Vector2(-4, 3), pos + Vector2(-9, 7), Color("#d6bd8d"), 1.8)
	elif kind == "cryo":
		for spike in range(4):
			var a := spike * PI * 0.5 + PI * 0.25
			_draw_frost_crystal(pos + Vector2(cos(a), sin(a)) * 13.0, a, 12.0)
		_draw_poly([pos + Vector2(0, -17), pos + Vector2(12, -8), pos + Vector2(12, 8), pos + Vector2(0, 17), pos + Vector2(-12, 8), pos + Vector2(-12, -8)], Color("#345477"), c)
		_draw_poly([pos + Vector2(0, -12), pos + Vector2(7, 0), pos + Vector2(0, 12), pos + Vector2(-7, 0)], Color("#a6dfff"), Color("#f4ffff"))
		draw_line(pos + Vector2(4, -3), pos + Vector2(23, -17), Color("#f2faff"), 4.0)
		draw_line(pos + Vector2(23, -17), pos + Vector2(30, -22), c, 2.0)
	elif kind == "arc":
		_draw_poly([pos + Vector2(-20, 15), pos + Vector2(-14, 4), pos + Vector2(14, 4), pos + Vector2(20, 15), pos + Vector2(17, 20), pos + Vector2(-17, 20)], Color("#302e45"), Color("#9485ad"))
		draw_circle(pos + Vector2(-12, 13), 5, Color("#5c5268"))
		draw_circle(pos + Vector2(12, 13), 5, Color("#5c5268"))
		draw_line(pos + Vector2(0, 8), pos + Vector2(0, -16), Color("#a49bac"), 3.0)
		for coil in range(3):
			var coil_y := 1.0 - float(coil) * 7.0
			draw_arc(pos + Vector2(0, coil_y), 10.0 - float(coil) * 1.2, 0.0, TAU, 24, Color(c.r, c.g, c.b, 0.80), 2.2, true)
			draw_line(pos + Vector2(-9, coil_y), pos + Vector2(9, coil_y - 2), Color("#6d5b82"), 1.3)
		draw_line(pos + Vector2(0, -15), pos + Vector2(0, -21), Color("#d6d1dc"), 2.2)
		draw_circle(pos + Vector2(0, -23), 4.6, Color("#f1e8ff"))
		var zap_tip := pos + Vector2(17.0 + sin(tick * 17.0) * 3.0, -25.0 + cos(tick * 13.0) * 3.0)
		draw_line(pos + Vector2(2, -22), zap_tip, Color(c.r, c.g, c.b, 0.55), 1.4)
	else:
		_draw_poly([pos + Vector2(-20, 17), pos + Vector2(-14, -2), pos + Vector2(-7, 17)], Color("#47382c"), Color("#c09562"))
		_draw_poly([pos + Vector2(19, 17), pos + Vector2(10, -2), pos + Vector2(5, 17)], Color("#47382c"), Color("#c09562"))
		draw_line(pos + Vector2(-21, 18), pos + Vector2(21, 18), Color("#986e48"), 4.0)
		draw_circle(pos + Vector2(-1, 2), 4.0, Color("#d2a875"))
		draw_line(pos + Vector2(-1, 2), pos + Vector2(20, -18), Color("#805a3d"), 5.0)
		draw_line(pos + Vector2(18, -17), pos + Vector2(25, -23), Color("#c49a63"), 2.0)
		draw_circle(pos + Vector2(25, -25), 4.2, Color("#bd9b72"))
		draw_arc(pos + Vector2(-13, 16), 6.0, 0.0, TAU, 20, Color("#d8b578"), 2.0)
		draw_arc(pos + Vector2(13, 16), 6.0, 0.0, TAU, 20, Color("#d8b578"), 2.0)
	for i in range(level):
		draw_circle(pos + Vector2(-9 + i * 9, 31), 2.6, Color("#d9f8ff"))


func _draw_arrow_projectile(pos: Vector2, direction: Vector2, alpha: float) -> void:
	var forward := direction.normalized()
	if forward.length_squared() < 0.01:
		forward = Vector2.RIGHT
	var side := Vector2(-forward.y, forward.x)
	var tail := pos - forward * 13.0
	var tip := pos + forward * 5.0
	draw_line(tail, tip, Color(0.75, 0.60, 0.39, alpha), 2.3)
	_draw_poly([tip + forward * 5.0, tip - forward * 1.0 + side * 3.0, tip - forward * 1.0 - side * 3.0], Color(0.82, 0.83, 0.79, alpha), Color(0.96, 0.97, 0.92, alpha))
	draw_line(tail + forward * 3.0, tail - forward * 2.0 + side * 4.0, Color(0.90, 0.75, 0.51, alpha), 1.5)
	draw_line(tail + forward * 3.0, tail - forward * 2.0 - side * 4.0, Color(0.90, 0.75, 0.51, alpha), 1.5)


func _draw_hero_bastion_placeholder() -> void:
	pass


func _handle_click(p: Vector2) -> void:
	_play_sfx("ui")
	if screen == "menu":
		if Rect2(104, 525, 376, 62).has_point(p):
			screen = "sectors"
		elif Rect2(104, 604, 180, 54).has_point(p):
			screen = "settings"
		elif Rect2(300, 604, 180, 54).has_point(p):
			screen = "manual"
		elif Rect2(496, 604, 180, 54).has_point(p):
			screen = "shop"
		elif Rect2(692, 604, 180, 54).has_point(p):
			screen = "leaderboard"
	elif screen == "sectors":
		if Rect2(76, 685, 182, 54).has_point(p):
			screen = "menu"
		elif Rect2(820, 685, 210, 54).has_point(p):
			_start_mission(rng.randi_range(0, MISSIONS.size() - 1), true)
		elif Rect2(1040, 685, 215, 54).has_point(p):
			_start_mission(rng.randi_range(0, MISSIONS.size() - 1), true, true)
		elif Rect2(1280, 685, 244, 54).has_point(p):
			screen = "shop"
		else:
			for i in range(MISSIONS.size()):
				var col := i % 2
				var row := int(i / 2)
				var rect := Rect2(76 + col * 750, 170 + row * 245, 702, 208)
				if rect.has_point(p) and i <= highest_unlocked:
					selected_mission = i
					screen = "briefing"
					break
	elif screen == "briefing":
		if Rect2(792, 620, 278, 62).has_point(p):
			_start_mission(selected_mission)
		elif Rect2(1088, 620, 190, 62).has_point(p):
			screen = "sectors"
	elif screen == "settings":
		if Rect2(180, 600, 200, 56).has_point(p):
			screen = "menu"
		elif p.y >= 210.0 and p.y <= 496.0:
			var row := clampi(int((p.y - 210.0) / 105.0), 0, 2)
			if row == 0:
				sound_enabled = not sound_enabled
			elif row == 1:
				music_enabled = not music_enabled
				if music_player != null:
					if music_enabled and music_player.stream != null:
						music_player.play()
					else:
						music_player.stop()
			else:
				vibration_enabled = not vibration_enabled
			_save_profile()
	elif screen == "manual":
		if Rect2(86, 690, 190, 54).has_point(p):
			screen = "menu"
	elif screen == "shop":
		if Rect2(72, 790, 190, 54).has_point(p):
			screen = "menu"
		else:
			for i in range(3):
				var x := 72.0 + i * 500.0
				if Rect2(x + 18, 378, 420, 58).has_point(p):
					_buy_permanent_upgrade(i)
					break
				if Rect2(x + 18, 660, 420, 54).has_point(p):
					var pack_ids := ["crystals_5", "crystals_20", "crystals_60"]
					StoreService.purchase_product(pack_ids[i])
					break
	elif screen == "leaderboard":
		if Rect2(86, 790, 190, 54).has_point(p):
			screen = "menu"
	elif screen == "battle":
		if paused:
			if Rect2(560, 455, 220, 58).has_point(p):
				paused = false
			elif Rect2(820, 455, 220, 58).has_point(p):
				paused = false
				screen = "sectors"
			else:
				return
		elif Rect2(1430, 792, 98, 56).has_point(p):
			paused = true
		elif Rect2(1310, 732, 218, 48).has_point(p):
			if not wave_running:
				_start_wave()
		elif selected_tower_id >= 0 and Rect2(1115, 792, 184, 56).has_point(p):
			_upgrade_selected()
		elif selected_tower_id >= 0 and Rect2(1310, 792, 106, 56).has_point(p):
			_sell_selected()
		elif p.y >= 735.0 and p.y <= 851.0 and p.x >= 58.0 and p.x < 770.0:
			var index := clampi(int((p.x - 58.0) / 178.0), 0, 3)
			var ids := ["pulse", "cryo", "arc", "mortar"]
			var type: String = ids[index]
			if int(TOWER_DATA[type].cost) <= run_credits:
				build_type = "" if build_type == type else type
				selected_tower_id = -1
			else:
				_show_message("SALVAGE YETERSİZ")
		elif FIELD_RECT.has_point(p):
			_handle_field_tap(p)
		else:
			selected_tower_id = -1
			build_type = ""
	elif screen == "result":
		if result_is_victory:
			if AdsService.is_rewarded_available() and not rewarded_claimed and Rect2(505, 627, 270, 58).has_point(p):
				AdsService.request_rewarded()
			elif Rect2(800, 627, 280, 58).has_point(p):
				screen = "sectors"
		else:
			if Rect2(505, 627, 270, 58).has_point(p):
				_start_mission(selected_mission, random_run, endless_mode)
			elif Rect2(800, 627, 280, 58).has_point(p):
				screen = "leaderboard" if endless_mode else "sectors"
	queue_redraw()


func _handle_field_tap(p: Vector2) -> void:
	if build_type != "":
		if _can_build(p, build_type):
			var cost := int(TOWER_DATA[build_type].cost)
			run_credits -= cost
			var tower := {"id": next_tower_id, "type": build_type, "x": p.x, "y": p.y, "level": 1, "cooldown": 0.12, "invested": cost}
			towers.append(tower)
			selected_tower_id = -1
			next_tower_id += 1
			_play_sfx("build")
			_vibrate(28)
		else:
			_show_message("BURAYA KULE KURULAMAZ")
		return
	var nearest_id := -1
	var nearest_distance := 44.0
	for tower in towers:
		var d := Vector2(tower.x, tower.y).distance_to(p)
		if d < nearest_distance:
			nearest_distance = d
			nearest_id = int(tower.id)
	selected_tower_id = nearest_id


func _start_mission(index: int, use_random_rules: bool = false, use_endless_mode: bool = false) -> void:
	random_run = use_random_rules
	endless_mode = use_endless_mode
	if use_endless_mode:
		selected_mission = rng.randi_range(0, MISSIONS.size() - 1)
		run_difficulty = 1.0
		run_difficulty_name = "SONSUZ"
	elif use_random_rules:
		selected_mission = rng.randi_range(0, MISSIONS.size() - 1)
		var difficulty_index := rng.randi_range(0, 3)
		var difficulty_scales := [0.9, 1.0, 1.25, 1.55]
		var difficulty_names := ["YUMUŞAK", "DENGELİ", "ZOR", "DESTANSI"]
		run_difficulty = difficulty_scales[difficulty_index]
		run_difficulty_name = str(difficulty_names[difficulty_index])
	else:
		selected_mission = clampi(index, 0, MISSIONS.size() - 1)
		run_difficulty = 1.0 + selected_mission * 0.08
		run_difficulty_name = ""
	path_points = _path_for_mission(selected_mission)
	map_obstacles = _obstacles_for(selected_mission)
	screen = "battle"
	paused = false
	run_credits = 280 + selected_mission * 30 + permanent_income_level * 35
	run_score = 0
	run_kills = 0
	max_core_integrity = 12 + permanent_core_level
	core_integrity = max_core_integrity
	current_wave = 1
	wave_running = false
	intermission_timer = 0.0
	wave_queue = 0
	wave_spawned = 0
	spawn_clock = 0.0
	enemies.clear()
	towers.clear()
	projectiles.clear()
	effects.clear()
	build_type = ""
	selected_tower_id = -1
	next_enemy_id = 1
	next_tower_id = 1
	message = "SAVUNMA HATTINI KUR VE İLK DALGAYI BAŞLAT"
	message_time = 3.0
	if endless_mode:
		message = "SONSUZ MOD  •  %s  •  HAYATTA KAL VE REKORUNU YÜKSELT" % str(MISSIONS[selected_mission].name)
	elif random_run:
		message = "RASTGELE SEFER  •  %s  •  %s" % [str(MISSIONS[selected_mission].name), run_difficulty_name]
	rewarded_claimed = false


func _path_for_mission(index: int) -> PackedVector2Array:
	match index:
		1:
			return PackedVector2Array([Vector2(74, 180), Vector2(280, 180), Vector2(280, 360), Vector2(530, 360), Vector2(530, 536), Vector2(790, 536), Vector2(790, 230), Vector2(1070, 230), Vector2(1070, 408), Vector2(1450, 408)])
		2:
			return PackedVector2Array([Vector2(74, 548), Vector2(275, 548), Vector2(275, 358), Vector2(540, 358), Vector2(540, 190), Vector2(832, 190), Vector2(832, 432), Vector2(1090, 432), Vector2(1090, 566), Vector2(1285, 566), Vector2(1285, 398), Vector2(1450, 398)])
		3:
			return PackedVector2Array([Vector2(74, 310), Vector2(320, 310), Vector2(320, 500), Vector2(585, 500), Vector2(585, 190), Vector2(850, 190), Vector2(850, 390), Vector2(1115, 390), Vector2(1115, 565), Vector2(1280, 565), Vector2(1280, 398), Vector2(1450, 398)])
		_:
			return PackedVector2Array([Vector2(74, 248), Vector2(328, 248), Vector2(328, 448), Vector2(588, 448), Vector2(588, 294), Vector2(866, 294), Vector2(866, 536), Vector2(1152, 536), Vector2(1152, 398), Vector2(1450, 398)])


func _obstacles_for(index: int) -> Array[Dictionary]:
	var obstacles: Array[Dictionary] = []
	var positions: Array[Vector2] = []
	match index:
		1:
			positions = [Vector2(150, 470), Vector2(432, 198), Vector2(674, 615), Vector2(951, 584), Vector2(1280, 165)]
		2:
			positions = [Vector2(150, 205), Vector2(408, 520), Vector2(700, 540), Vector2(1000, 210), Vector2(1390, 180)]
		3:
			positions = [Vector2(128, 560), Vector2(425, 160), Vector2(720, 570), Vector2(1030, 570), Vector2(1390, 610)]
		_:
			positions = [Vector2(178, 560), Vector2(468, 164), Vector2(744, 592), Vector2(1008, 163), Vector2(1354, 207)]
	for i in range(positions.size()):
		obstacles.append({"pos": positions[i], "radius": 30.0 + float((i * 7) % 13)})
	return obstacles


func _start_wave() -> void:
	if current_wave > MAX_WAVE and not endless_mode:
		return
	wave_running = true
	intermission_timer = 0.0
	wave_spawned = 0
	wave_queue = _enemies_in_wave()
	spawn_clock = 0.35
	tutorial_seen = true
	_save_profile()
	_play_sfx("wave")
	if current_wave % 4 == 0:
		_show_message("BAŞ DÜŞMAN YAKLAŞIYOR  •  DALGA %02d" % current_wave)
	else:
		_show_message("DALGA %02d YAKLAŞIYOR" % current_wave)


func _complete_wave() -> void:
	wave_running = false
	if current_wave >= MAX_WAVE and not endless_mode:
		_finish_run(true)
		return
	var wave_bonus := 30 + current_wave * 4
	run_credits += wave_bonus
	if endless_mode:
		run_score += current_wave * 150
	current_wave += 1
	intermission_timer = 5.0
	_show_message("DALGA TEMİZLENDİ  /  +%d SALVAGE" % wave_bonus)
	_play_sfx("wave")


func _finish_run(victory: bool) -> void:
	result_is_victory = victory
	paused = false
	if endless_mode:
		_record_endless_run()
	if victory:
		if not random_run:
			completed_missions[selected_mission] = true
			highest_unlocked = maxi(highest_unlocked, mini(3, selected_mission + 1))
		profile_credits += run_credits
		total_completions += 1
		AdsService.mission_completed()
		_save_profile()
	screen = "result"


func _record_endless_run() -> void:
	var record: Dictionary = {"score": run_score, "wave": current_wave, "kills": run_kills, "map": str(MISSIONS[selected_mission].name)}
	var insert_at := 0
	while insert_at < endless_records.size() and int(endless_records[insert_at].get("score", 0)) >= run_score:
		insert_at += 1
	endless_records.insert(insert_at, record)
	while endless_records.size() > 10:
		endless_records.pop_back()
	if run_score > endless_high_score:
		endless_high_score = run_score
	_save_profile()


func _on_rewarded_earned() -> void:
	if screen != "result" or not result_is_victory or rewarded_claimed:
		return
	rewarded_claimed = true
	profile_credits += run_credits
	run_credits *= 2
	_save_profile()


func _simulate_battle(delta: float) -> void:
	if not wave_running and current_wave > 1 and intermission_timer > 0.0:
		intermission_timer = maxf(0.0, intermission_timer - delta)
		if intermission_timer <= 0.0:
			_start_wave()
	if wave_running and wave_queue > 0:
		spawn_clock -= delta
		if spawn_clock <= 0.0:
			var index := wave_spawned
			_spawn_enemy(_enemy_kind(index))
			wave_queue -= 1
			wave_spawned += 1
			spawn_clock = maxf(0.38, 1.0 - current_wave * 0.045)
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if float(enemy.slow_time) > 0.0:
			enemy.slow_time = maxf(0.0, float(enemy.slow_time) - delta)
		else:
			enemy.speed_factor = 1.0
		enemy.progress = float(enemy.progress) + float(enemy.speed) * float(enemy.speed_factor) * delta
		if float(enemy.progress) >= _path_length():
			enemies.remove_at(i)
			core_integrity -= 2 if enemy.kind == "titan" else 1
			_add_effect(Vector2(1480, 398), Color("#ff667f"), 65.0, 0.52)
			if core_integrity <= 0:
				core_integrity = 0
				_finish_run(false)
				return
	for i in range(towers.size()):
		var tower := towers[i]
		tower.cooldown = maxf(0.0, float(tower.cooldown) - delta)
		if float(tower.cooldown) <= 0.0:
			var target_id := _find_target(tower)
			if target_id >= 0:
				_fire_tower(tower, target_id)
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile := projectiles[i]
		projectile.elapsed = float(projectile.elapsed) + delta
		if float(projectile.elapsed) >= float(projectile.duration):
			_impact_projectile(projectile)
			projectiles.remove_at(i)
	for i in range(effects.size() - 1, -1, -1):
		effects[i].life = float(effects[i].life) - delta
		if float(effects[i].life) <= 0.0:
			effects.remove_at(i)
	if wave_running and wave_queue == 0 and enemies.is_empty() and projectiles.is_empty():
		_complete_wave()


func _enemy_kind(index: int) -> String:
	if current_wave % 4 == 0 and index == _enemies_in_wave() - 1:
		return "titan"
	var roll := (index + current_wave + selected_mission) % 7
	if current_wave >= 3 and roll == 5:
		return "warden"
	if roll in [2, 6]:
		return "brute" if current_wave >= 2 else "scout"
	if roll in [1, 4]:
		return "runner"
	return "scout"


func _spawn_enemy(kind: String) -> void:
	var difficulty := current_wave + selected_mission * 2 + maxi(0, current_wave - 6) * 2
	var stats: Dictionary
	match kind:
		"runner":
			stats = {"hp": 38.0 + difficulty * 6.0, "speed": 126.0 + current_wave * 2.8, "value": 12, "radius": 14.0}
		"brute":
			stats = {"hp": 128.0 + difficulty * 16.0, "speed": 48.0 + current_wave * 0.8, "value": 22, "radius": 23.0}
		"warden":
			stats = {"hp": 94.0 + difficulty * 13.0, "speed": 76.0 + current_wave * 1.1, "value": 21, "radius": 20.0}
		"titan":
			stats = {"hp": 720.0 + difficulty * 52.0, "speed": 38.0 + current_wave * 0.55, "value": 110, "radius": 36.0}
		_:
			stats = {"hp": 58.0 + difficulty * 8.0, "speed": 82.0 + current_wave * 1.7, "value": 15, "radius": 17.0}
	var endless_hp_scale: float = pow(1.055, float(maxi(0, current_wave - 1))) if endless_mode else 1.0
	var endless_speed_scale: float = pow(1.008, float(maxi(0, current_wave - 1))) if endless_mode else 1.0
	var hp: float = float(stats.hp) * run_difficulty * endless_hp_scale
	var enemy_speed: float = float(stats.speed) * endless_speed_scale
	if kind == "titan":
		_show_message("BAŞ DÜŞMAN SAHADA  •  KUT BURCU'NU KORU")
		_add_effect(_enemy_position(0.0), Color("#ff876b"), 76.0, 0.58)
	enemies.append({"id": next_enemy_id, "kind": kind, "hp": hp, "max_hp": hp, "speed": enemy_speed, "speed_factor": 1.0, "slow_time": 0.0, "value": int(stats.value), "radius": float(stats.radius), "progress": 0.0})
	next_enemy_id += 1


func _enemies_in_wave() -> int:
	return maxi(8, roundi(float(8 + current_wave * 2 + selected_mission * 3) * run_difficulty))


func _find_target(tower: Dictionary) -> int:
	var data: Dictionary = TOWER_DATA[tower.type]
	var reach := _tower_range(tower)
	var best_progress := -1.0
	var best_id := -1
	for enemy in enemies:
		var pos := _enemy_position(float(enemy.progress))
		if Vector2(tower.x, tower.y).distance_to(pos) <= reach and float(enemy.progress) > best_progress:
			best_progress = float(enemy.progress)
			best_id = int(enemy.id)
	return best_id


func _fire_tower(tower: Dictionary, target_id: int) -> void:
	var target := _enemy_by_id(target_id)
	if target.is_empty():
		return
	var data: Dictionary = TOWER_DATA[tower.type]
	var level_factor := (1.0 + (int(tower.level) - 1) * 0.48) * (1.0 + permanent_damage_level * 0.08)
	var rate_factor := 1.0 - (int(tower.level) - 1) * 0.12
	tower.cooldown = float(data.rate) * rate_factor
	var flight_time: float = 0.48 if tower.type == "mortar" else (0.20 if tower.type == "arc" else 0.27)
	projectiles.append({"x": tower.x, "y": tower.y, "target": target_id, "type": tower.type, "damage": float(data.damage) * level_factor, "elapsed": 0.0, "duration": flight_time})
	_play_sfx("shot")


func _impact_projectile(projectile: Dictionary) -> void:
	var target := _enemy_by_id(int(projectile.target))
	if target.is_empty():
		return
	var impact_pos := _enemy_position(float(target.progress))
	var type: String = projectile.type
	if type == "mortar":
		_add_effect(impact_pos, TOWER_DATA[type].color, 112.0, 0.42, "mortar")
		for enemy in enemies.duplicate():
			if _enemy_position(float(enemy.progress)).distance_to(impact_pos) <= 92.0:
				_damage_enemy(int(enemy.id), float(projectile.damage) * (1.0 if int(enemy.id) == int(projectile.target) else 0.62))
	elif type == "arc":
		_damage_enemy(int(projectile.target), float(projectile.damage))
		var chained := 0
		for enemy in enemies.duplicate():
			if int(enemy.id) != int(projectile.target) and _enemy_position(float(enemy.progress)).distance_to(impact_pos) <= 86.0:
				_damage_enemy(int(enemy.id), float(projectile.damage) * 0.52)
				chained += 1
				if chained >= 2:
					break
		_add_effect(impact_pos, TOWER_DATA[type].color, 66.0, 0.27, "arc")
	else:
		_damage_enemy(int(projectile.target), float(projectile.damage))
		if type == "cryo":
			target = _enemy_by_id(int(projectile.target))
			if not target.is_empty():
				target.speed_factor = 0.52
				target.slow_time = 1.35
		_add_effect(impact_pos, TOWER_DATA[type].color, 54.0, 0.24, "frost" if type == "cryo" else "arrow")


func _damage_enemy(enemy_id: int, amount: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		if int(enemies[i].id) != enemy_id:
			continue
		enemies[i].hp = float(enemies[i].hp) - amount
		if float(enemies[i].hp) <= 0.0:
			var dead := enemies[i]
			var pos := _enemy_position(float(dead.progress))
			run_credits += int(dead.value)
			if endless_mode:
				run_kills += 1
				run_score += 100 + current_wave * 12 + int(dead.value) * 2
			var crystal_chance := 0.30 if dead.kind == "titan" else 0.007
			if rng.randf() < crystal_chance:
				profile_crystals += 1
				_save_profile()
				_show_message("NADIR ELMAS BULUNDU  /  MARKETTE KULLAN")
				_add_crystal_effect(pos)
			_add_effect(pos, TOWER_DATA["pulse"].color if dead.kind != "titan" else Color("#ff69a4"), float(dead.radius) * 2.2, 0.34)
			enemies.remove_at(i)
			_play_sfx("impact")
		return


func _add_effect(pos: Vector2, color: Color, radius: float, life: float, style: String = "ring") -> void:
	effects.append({"pos": pos, "color": color, "radius": radius, "life": life, "max_life": life, "style": style})


func _add_crystal_effect(pos: Vector2) -> void:
	effects.append({"pos": pos, "color": Color("#6ff6ff"), "radius": 62.0, "life": 0.82, "max_life": 0.82, "crystal": true})


func _draw_crystal(pos: Vector2, scale: float, alpha: float) -> void:
	var s := 13.0 * scale
	draw_circle(pos, s * 1.65, Color(0.27, 0.91, 1.0, alpha * 0.14))
	_draw_poly([
		pos + Vector2(0, -s), pos + Vector2(s * 0.72, -s * 0.18),
		pos + Vector2(s * 0.48, s * 0.72), pos + Vector2(0, s),
		pos + Vector2(-s * 0.48, s * 0.72), pos + Vector2(-s * 0.72, -s * 0.18)
	], Color(0.37, 0.87, 1.0, alpha * 0.75), Color(0.87, 0.99, 1.0, alpha))
	draw_line(pos + Vector2(0, -s * 0.78), pos + Vector2(0, s * 0.72), Color(1.0, 1.0, 1.0, alpha * 0.9), 1.5)


func _can_build(pos: Vector2, kind: String) -> bool:
	if not FIELD_RECT.has_point(pos) or run_credits < int(TOWER_DATA[kind].cost):
		return false
	for i in range(path_points.size() - 1):
		if _distance_to_segment(pos, path_points[i], path_points[i + 1]) < 64.0:
			return false
	if pos.distance_to(Vector2(1480, 398)) < 90.0:
		return false
	for obstacle in map_obstacles:
		if pos.distance_to(obstacle.pos) < float(obstacle.radius) + 26.0:
			return false
	for tower in towers:
		if pos.distance_to(Vector2(tower.x, tower.y)) < 55.0:
			return false
	return true


func _distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _path_length() -> float:
	var length := 0.0
	for i in range(path_points.size() - 1):
		length += path_points[i].distance_to(path_points[i + 1])
	return length


func _enemy_position(progress: float) -> Vector2:
	var left := maxf(progress, 0.0)
	for i in range(path_points.size() - 1):
		var a: Vector2 = path_points[i]
		var b: Vector2 = path_points[i + 1]
		var segment_length := a.distance_to(b)
		if left <= segment_length:
			return a.lerp(b, left / maxf(segment_length, 0.001))
		left -= segment_length
	return path_points[path_points.size() - 1]


func _enemy_by_id(enemy_id: int) -> Dictionary:
	for enemy in enemies:
		if int(enemy.id) == enemy_id:
			return enemy
	return {}


func _tower_by_id(tower_id: int) -> Dictionary:
	for tower in towers:
		if int(tower.id) == tower_id:
			return tower
	return {}


func _tower_range(tower: Dictionary) -> float:
	var data: Dictionary = TOWER_DATA[tower.type]
	return float(data.range) * (1.0 + (int(tower.level) - 1) * 0.12)


func _upgrade_cost(tower: Dictionary) -> int:
	return 65 + int(tower.level) * 55


func _permanent_upgrade_cost(index: int) -> int:
	match index:
		0:
			return 2 + permanent_damage_level * 2
		1:
			return 1 + permanent_income_level * 2
		_:
			return 2 + permanent_core_level * 2


func _buy_permanent_upgrade(index: int) -> void:
	var levels := [permanent_damage_level, permanent_income_level, permanent_core_level]
	if levels[index] >= 5:
		_show_message("BU YUKSELTME EN UST SEVIYEDE")
		return
	var cost := _permanent_upgrade_cost(index)
	if profile_crystals < cost:
		_show_message("YETERSIZ ELMAS")
		return
	profile_crystals -= cost
	match index:
		0:
			permanent_damage_level += 1
		1:
			permanent_income_level += 1
		_:
			permanent_core_level += 1
	_save_profile()
	_play_sfx("build")
	_show_message("KALICI YUKSELTME SATIN ALINDI")


func _on_store_purchase_completed(product_id: String) -> void:
	if not CRYSTAL_PACKS.has(product_id):
		return
	profile_crystals += int(CRYSTAL_PACKS[product_id])
	_save_profile()
	_show_message("%d ELMAS HESABINA EKLENDI" % int(CRYSTAL_PACKS[product_id]))


func _upgrade_selected() -> void:
	var tower := _tower_by_id(selected_tower_id)
	if tower.is_empty() or int(tower.level) >= 3:
		return
	var price := _upgrade_cost(tower)
	if run_credits < price:
		_show_message("GELİŞTİRME İÇİN SALVAGE YETERSİZ")
		return
	run_credits -= price
	tower.level = int(tower.level) + 1
	tower.invested = int(tower.invested) + price
	_play_sfx("build")
	_vibrate(35)
	_show_message("KULE SEVIYE %d" % int(tower.level))


func _sell_selected() -> void:
	for i in range(towers.size()):
		if int(towers[i].id) == selected_tower_id:
			run_credits += int(float(towers[i].invested) * 0.65)
			towers.remove_at(i)
			selected_tower_id = -1
			_play_sfx("build")
			return


func _show_message(text: String) -> void:
	message = text
	message_time = 2.1


func _vibrate(duration_ms: int) -> void:
	if vibration_enabled and OS.get_name() == "Android":
		Input.vibrate_handheld(duration_ms)


func _completed_count() -> int:
	var count := 0
	for done in completed_missions:
		if done:
			count += 1
	return count


func _draw_text(text: String, pos: Vector2, size: int, color: Color, width: float = -1.0, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, pos, text, alignment, width, size, color)


func _draw_button(rect: Rect2, text: String, accent: bool = false, enabled: bool = true) -> void:
	var fill := Color("#153b54") if accent and enabled else (Color("#0e223b") if enabled else Color("#101827"))
	var edge := Color("#68e8ff") if accent and enabled else (Color("#355575") if enabled else Color("#283447"))
	_draw_panel(rect, fill, edge)
	_draw_text(text, Vector2(rect.position.x + 8, rect.position.y + rect.size.y * 0.62), 16, Color("#e6faff") if enabled else Color("#65748b"), rect.size.x - 16, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_panel(rect: Rect2, fill: Color, edge: Color) -> void:
	var cut := 9.0
	var points := PackedVector2Array([
		Vector2(rect.position.x + cut, rect.position.y), Vector2(rect.end.x - cut, rect.position.y),
		Vector2(rect.end.x, rect.position.y + cut), Vector2(rect.end.x, rect.end.y - cut),
		Vector2(rect.end.x - cut, rect.end.y), Vector2(rect.position.x + cut, rect.end.y),
		Vector2(rect.position.x, rect.end.y - cut), Vector2(rect.position.x, rect.position.y + cut)
	])
	draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, edge, 1.5, true)
	draw_line(Vector2(rect.position.x + cut + 2, rect.position.y + 2), Vector2(rect.end.x - cut - 2, rect.position.y + 2), Color(edge.r, edge.g, edge.b, 0.18), 1.0)


func _draw_poly(points, fill: Color, edge: Color) -> void:
	var packed: PackedVector2Array = points if points is PackedVector2Array else PackedVector2Array(points)
	draw_colored_polygon(packed, fill)
	var outline := packed.duplicate()
	outline.append(packed[0])
	draw_polyline(outline, edge, 2.0, true)


func _draw_rect_outline(rect: Rect2, fill: Color, outline: Color, width: float) -> void:
	if fill.a > 0.0:
		draw_rect(rect, fill, true)
	if width > 0.0:
		draw_rect(rect, outline, false, width)


func _draw_line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(a, b, color, width, true)


func _draw_ring(center: Vector2, radius: float, color: Color, width: float) -> void:
	draw_arc(center, radius, 0.0, TAU, 96, color, width, true)


func _draw_circle_glow(center: Vector2, radius: float, color: Color, strength: float) -> void:
	for i in range(8, 0, -1):
		var ratio := float(i) / 8.0
		draw_circle(center, radius * ratio, Color(color.r, color.g, color.b, strength * (1.0 - ratio) * 0.8))


