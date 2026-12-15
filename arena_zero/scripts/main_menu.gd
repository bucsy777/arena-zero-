extends Control

var _coins_label: Label
var _weapon_label: Label
var _quality_btn: Button
var _sens_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.make_background(self)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 24)
	root_margin.add_theme_constant_override("margin_right", 24)
	root_margin.add_theme_constant_override("margin_top", 18)
	root_margin.add_theme_constant_override("margin_bottom", 18)
	add_child(root_margin)

	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 12)
	root_margin.add_child(outer)

	# Верхняя горизонтальная панель: бренд, сложность, монеты и текущее оружие
	var top_bar := UI.make_panel(Vector2(0, 0))
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_row)

	var brand_icon := MenuIcon.new()
	brand_icon.icon_kind = "target"
	brand_icon.custom_minimum_size = Vector2(58, 58)
	brand_icon.tint = UI.ACCENT
	brand_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(brand_icon)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	top_row.add_child(title_box)

	var tag := UI.make_label("TACTICAL FPS • 7 РАУНДОВ • 7 КАРТ • LAN 1v1", 13, UI.ACCENT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_box.add_child(tag)

	var title := UI.make_label("ARENA ZERO", 36, UI.TEXT_MAIN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_box.add_child(title)

	var diff_lbl := UI.make_label("Сложность: %s" % str(GameState.get_difficulty().get("name", "Средне")), 20, UI.ACCENT)
	top_row.add_child(diff_lbl)

	_coins_label = UI.make_label("Монеты: %d" % GameState.coins, 20, UI.GOLD)
	top_row.add_child(_coins_label)

	var eq_name: String = GameState.WEAPONS[GameState.equipped].name
	_weapon_label = UI.make_label("Оружие: %s" % eq_name, 20, UI.TEXT_MUTED)
	top_row.add_child(_weapon_label)

	# Основной горизонтальный ряд на весь экран
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	outer.add_child(cols)

	# Левая колонка: карта, сложность ботов, сеть и запуск боя
	var left_card := UI.make_panel(Vector2(0, 0))
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(left_card)

	var left_box := VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 10)
	left_card.add_child(left_box)

	var map_heading := HBoxContainer.new()
	map_heading.alignment = BoxContainer.ALIGNMENT_CENTER
	map_heading.add_theme_constant_override("separation", 8)
	left_box.add_child(map_heading)
	var map_icon := MenuIcon.new()
	map_icon.icon_kind = "map"
	map_icon.custom_minimum_size = Vector2(23, 23)
	map_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_heading.add_child(map_icon)
	map_heading.add_child(UI.make_label("КАРТА • 7 ЛОКАЦИЙ", 15, UI.ACCENT))

	var map_row := HBoxContainer.new()
	map_row.alignment = BoxContainer.ALIGNMENT_CENTER
	map_row.add_theme_constant_override("separation", 10)
	left_box.add_child(map_row)

	var map_prev := UI.make_button("", Vector2(58, 50), 22, false)
	UI.add_icon_button(map_prev, "prev", "", 25.0)
	map_prev.tooltip_text = "Предыдущая карта"
	var map_lbl := UI.make_label("", 22, UI.TEXT_MAIN)
	map_lbl.custom_minimum_size = Vector2(260, 50)
	var map_next := UI.make_button("", Vector2(58, 50), 22, false)
	UI.add_icon_button(map_next, "next", "", 25.0)
	map_next.tooltip_text = "Следующая карта"

	var refresh_map := func():
		var m: Dictionary = GameState.get_selected_map()
		map_lbl.text = "%s" % str(m.get("name", "Арена"))

	var cycle_map := func(dir: int):
		var idx := 0
		for i in range(GameState.MAPS.size()):
			if str(GameState.MAPS[i].get("id", "")) == GameState.selected_map_id:
				idx = i
				break
		var next_idx := (idx + dir + GameState.MAPS.size()) % GameState.MAPS.size()
		GameState.select_map(str(GameState.MAPS[next_idx].get("id", "arena")))
		refresh_map.call()

	map_prev.pressed.connect(func(): cycle_map.call(-1))
	map_next.pressed.connect(func(): cycle_map.call(1))
	refresh_map.call()

	map_row.add_child(map_prev)
	map_row.add_child(map_lbl)
	map_row.add_child(map_next)

	left_box.add_child(UI.make_label("СЛОЖНОСТЬ БОТОВ (СОЛО)", 15, UI.ACCENT))

	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 8)
	left_box.add_child(diff_row)

	var easy_btn := UI.make_button("ЛЕГКО", Vector2(124, 46), 17, GameState.bot_difficulty == "easy")
	var med_btn := UI.make_button("СРЕДНЕ", Vector2(124, 46), 17, GameState.bot_difficulty == "medium")
	var hard_btn := UI.make_button("СЛОЖНО", Vector2(124, 46), 17, GameState.bot_difficulty == "hard")
	diff_row.add_child(easy_btn)
	diff_row.add_child(med_btn)
	diff_row.add_child(hard_btn)

	var sync_diff_btns := func():
		easy_btn.button_pressed = (GameState.bot_difficulty == "easy")
		med_btn.button_pressed = (GameState.bot_difficulty == "medium")
		hard_btn.button_pressed = (GameState.bot_difficulty == "hard")
		diff_lbl.text = "Сложность: %s" % str(GameState.get_difficulty().get("name", "Средне"))

	easy_btn.pressed.connect(func():
		GameState.select_difficulty("easy")
		sync_diff_btns.call())
	med_btn.pressed.connect(func():
		GameState.select_difficulty("medium")
		sync_diff_btns.call())
	hard_btn.pressed.connect(func():
		GameState.select_difficulty("hard")
		sync_diff_btns.call())

	var mode_heading := HBoxContainer.new()
	mode_heading.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_heading.add_theme_constant_override("separation", 8)
	left_box.add_child(mode_heading)
	var net_icon := MenuIcon.new()
	net_icon.icon_kind = "host"
	net_icon.custom_minimum_size = Vector2(22, 22)
	net_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode_heading.add_child(net_icon)
	mode_heading.add_child(UI.make_label("РЕЖИМ • СОЛО И LAN 1v1", 14, UI.ACCENT))

	var lan_status := UI.make_label("Ваш IP в сети: %s" % GameState.get_local_ipv4(), 15, UI.TEXT_MUTED)
	left_box.add_child(lan_status)

	var net_row := HBoxContainer.new()
	net_row.alignment = BoxContainer.ALIGNMENT_CENTER
	net_row.add_theme_constant_override("separation", 8)
	left_box.add_child(net_row)

	var solo_btn := UI.make_button("", Vector2(130, 54), 16, GameState.net_mode == "solo")
	var host_btn := UI.make_button("", Vector2(120, 54), 16, GameState.net_mode == "host")
	var join_btn := UI.make_button("", Vector2(130, 54), 16, GameState.net_mode == "client")
	UI.add_icon_button(solo_btn, "target", "СОЛО", 28.0)
	UI.add_icon_button(host_btn, "host", "ХОСТ", 28.0)
	UI.add_icon_button(join_btn, "friend", "ДРУГ", 28.0)
	solo_btn.tooltip_text = "Одиночная игра против ботов"
	host_btn.tooltip_text = "Создать LAN-матч 1 на 1"
	join_btn.tooltip_text = "Подключиться к другу по LAN"
	net_row.add_child(solo_btn)
	net_row.add_child(host_btn)
	net_row.add_child(join_btn)

	var ip_input := LineEdit.new()
	ip_input.custom_minimum_size = Vector2(0, 40)
	ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_input.placeholder_text = "IP хоста в 1 сети (напр. 192.168.1.45)"
	ip_input.text = GameState.lan_ip
	ip_input.visible = (GameState.net_mode == "client")
	left_box.add_child(ip_input)

	var update_net_ui := func():
		ip_input.visible = (GameState.net_mode == "client")
		lan_status.text = "Порт 24567 • Ваш IP: %s" % GameState.get_local_ipv4() if GameState.net_mode == "host" else "Ваш IP в сети: %s" % GameState.get_local_ipv4()

	solo_btn.pressed.connect(func():
		GameState.net_mode = "solo"
		update_net_ui.call())
	host_btn.pressed.connect(func():
		GameState.net_mode = "host"
		update_net_ui.call())
	join_btn.pressed.connect(func():
		GameState.net_mode = "client"
		update_net_ui.call())

	var spacer_l := Control.new()
	spacer_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_box.add_child(spacer_l)

	var play := UI.make_button("", Vector2(0, 62), 24, true)
	UI.add_icon_button(play, "target", "ИГРАТЬ • 7 РАУНДОВ", 34.0)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(func():
		GameState.lan_ip = ip_input.text.strip_edges()
		get_tree().change_scene_to_file("res://scenes/game.tscn"))
	left_box.add_child(play)

	# Правая колонка: арсенал, чувствительность, режимы кнопок, графика и выход
	var right_card := UI.make_panel(Vector2(0, 0))
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(right_card)

	var right_box := VBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_box.add_theme_constant_override("separation", 10)
	right_card.add_child(right_box)

	var right_heading := HBoxContainer.new()
	right_heading.alignment = BoxContainer.ALIGNMENT_CENTER
	right_heading.add_theme_constant_override("separation", 8)
	right_box.add_child(right_heading)
	var arsenal_icon := MenuIcon.new()
	arsenal_icon.icon_kind = "shop"
	arsenal_icon.custom_minimum_size = Vector2(24, 24)
	arsenal_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_heading.add_child(arsenal_icon)
	right_heading.add_child(UI.make_label("АРСЕНАЛ И НАСТРОЙКИ", 15, UI.ACCENT))

	var shop := UI.make_button("", Vector2(0, 54), 21, false)
	UI.add_icon_button(shop, "shop", "АРСЕНАЛ", 30.0)
	shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/shop.tscn"))
	right_box.add_child(shop)

	var sens_row := HBoxContainer.new()
	sens_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_row.add_theme_constant_override("separation", 8)
	right_box.add_child(sens_row)

	var minus_btn := UI.make_button("-", Vector2(60, 48), 24, false)
	minus_btn.pressed.connect(func():
		GameState.set_sensitivity(GameState.sensitivity - 0.5)
		_refresh_sens())
	sens_row.add_child(minus_btn)

	var sens_panel := UI.make_panel(Vector2(0, 48))
	sens_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_row.add_child(sens_panel)
	_sens_label = UI.make_label("", 19, UI.TEXT_MAIN)
	sens_panel.add_child(_sens_label)

	var plus_btn := UI.make_button("+", Vector2(60, 48), 24, false)
	plus_btn.pressed.connect(func():
		GameState.set_sensitivity(GameState.sensitivity + 0.5)
		_refresh_sens())
	sens_row.add_child(plus_btn)

	var toggles_row := HBoxContainer.new()
	toggles_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggles_row.add_theme_constant_override("separation", 8)
	right_box.add_child(toggles_row)

	var crouch_btn := UI.make_button("", Vector2(0, 48), 17, false)
	UI.add_icon_button(crouch_btn, "crouch", _crouch_text(), 22.0)
	crouch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crouch_btn.pressed.connect(func():
		GameState.crouch_toggle = not GameState.crouch_toggle
		GameState.save_game()
		UI.set_icon_button_text(crouch_btn, _crouch_text()))
	toggles_row.add_child(crouch_btn)

	var lean_btn := UI.make_button("", Vector2(0, 48), 17, false)
	UI.add_icon_button(lean_btn, "lean", _lean_text(), 22.0)
	lean_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lean_btn.pressed.connect(func():
		GameState.lean_toggle = not GameState.lean_toggle
		GameState.save_game()
		UI.set_icon_button_text(lean_btn, _lean_text()))
	toggles_row.add_child(lean_btn)

	var gyro_row := HBoxContainer.new()
	gyro_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gyro_row.add_theme_constant_override("separation", 6)
	right_box.add_child(gyro_row)
	var gyro_toggle_btn := UI.make_button("", Vector2(0, 46), 16, GameState.gyro_enabled)
	UI.add_icon_button(gyro_toggle_btn, "gyro", "ГИРО: " + ("ВКЛ" if GameState.gyro_enabled else "ВЫКЛ"), 24.0)
	gyro_toggle_btn.toggle_mode = true
	gyro_toggle_btn.button_pressed = GameState.gyro_enabled
	gyro_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gyro_toggle_btn.pressed.connect(func():
		GameState.gyro_enabled = not GameState.gyro_enabled
		GameState.save_game()
		UI.set_icon_button_text(gyro_toggle_btn, "ГИРО: " + ("ВКЛ" if GameState.gyro_enabled else "ВЫКЛ"))
		gyro_toggle_btn.button_pressed = GameState.gyro_enabled)
	gyro_row.add_child(gyro_toggle_btn)
	var gyro_value := UI.make_label("%.1fx" % GameState.gyro_sensitivity, 17, UI.TEXT_MAIN)
	gyro_value.custom_minimum_size = Vector2(62, 44)
	var gyro_minus := UI.make_button("−", Vector2(52, 46), 20, false)
	gyro_minus.pressed.connect(func():
		GameState.set_gyro_sensitivity(GameState.gyro_sensitivity - 0.2)
		gyro_value.text = "%.1fx" % GameState.gyro_sensitivity)
	gyro_row.add_child(gyro_minus)
	gyro_row.add_child(gyro_value)
	var gyro_plus := UI.make_button("+", Vector2(52, 46), 20, false)
	gyro_plus.pressed.connect(func():
		GameState.set_gyro_sensitivity(GameState.gyro_sensitivity + 0.2)
		gyro_value.text = "%.1fx" % GameState.gyro_sensitivity)
	gyro_row.add_child(gyro_plus)

	_quality_btn = UI.make_button("", Vector2(0, 48), 19, false)
	UI.add_icon_button(_quality_btn, "quality", _quality_text(), 24.0)
	_quality_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quality_btn.pressed.connect(func():
		GameState.high_quality = not GameState.high_quality
		GameState.save_game()
		UI.set_icon_button_text(_quality_btn, _quality_text()))
	right_box.add_child(_quality_btn)

	var spacer_r := Control.new()
	spacer_r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_box.add_child(spacer_r)

	var quit := UI.make_button("", Vector2(0, 48), 19, false)
	UI.add_icon_button(quit, "exit", "ВЫХОД", 26.0)
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit.pressed.connect(func(): get_tree().quit())
	right_box.add_child(quit)

	_refresh_sens()

func _refresh_sens() -> void:
	_sens_label.text = "Сенса: %.1f (1–4)" % GameState.sensitivity

func _crouch_text() -> String:
	return "Присед: " + ("фикс." if GameState.crouch_toggle else "зажим")

func _lean_text() -> String:
	return "Наклон: " + ("фикс." if GameState.lean_toggle else "зажим")

func _quality_text() -> String:
	return "Графика: " + ("высокая" if GameState.high_quality else "FPS буст")
