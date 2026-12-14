extends Control

var _coins_label: Label
var _list: VBoxContainer
var _scroll: ScrollContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.make_background(self)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var card := UI.make_panel(Vector2(0, 0))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(card)

	var main_box := VBoxContainer.new()
	main_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_box.add_theme_constant_override("separation", 10)
	card.add_child(main_box)

	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_box.add_child(header)

	var title_lbl := UI.make_label("АРСЕНАЛ И МАГАЗИН", 36, UI.ACCENT)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)

	_coins_label = UI.make_label("", 26, UI.GOLD)
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_coins_label)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	_scroll.gui_input.connect(_on_scroll_gui_input)
	main_box.add_child(_scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	_scroll.add_child(_list)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	main_box.add_child(footer)

	var back := UI.make_button("НАЗАД В МЕНЮ", Vector2(360, 58), 23, true)
	back.pressed.connect(_go_back)
	footer.add_child(back)

	_refresh()

func _on_scroll_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical - int(sd.relative.y * 1.15))
	elif event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + int(pg.delta.y * 48.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()

func _go_back() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _refresh() -> void:
	_coins_label.text = "Баланс: %d монет" % GameState.coins
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for id in GameState.WEAPON_ORDER:
		_list.add_child(_make_row(id))

func _make_row(id: String) -> PanelContainer:
	var w: Dictionary = GameState.WEAPONS[id]
	var row_panel := UI.make_panel(Vector2(0, 0))
	row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	row_panel.add_child(row)

	var info := Label.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 20)
	info.add_theme_color_override("font_color", UI.TEXT_MAIN)
	var mode_str := "Авто" if bool(w.auto) else "Получ."
	var body_dmg := int(w.damage)
	var head_dmg := roundi(float(w.damage) * float(w.head_mult))
	info.text = "%s  [%s] — %d монет\nТело %d / Голова %d (×%d)  •  %.1f выстр/с  •  Маг. %d" % [
		w.name, mode_str, int(w.price), body_dmg, head_dmg, int(w.pellets), 1.0 / float(w.rate), int(w.mag)]
	row.add_child(info)

	var price: int = int(w.price)
	var btn: Button
	if GameState.equipped == id:
		btn = UI.make_button("ВЫБРАНО", Vector2(210, 56), 20, false)
		btn.disabled = true
	elif GameState.owned.has(id):
		btn = UI.make_button("ВЫБРАТЬ", Vector2(210, 56), 20, false)
		btn.pressed.connect(func():
			GameState.equip(id)
			_refresh())
	else:
		btn = UI.make_button("КУПИТЬ  %d" % price, Vector2(210, 56), 20, GameState.coins >= price)
		btn.disabled = GameState.coins < price
		btn.pressed.connect(func():
			if GameState.buy(id):
				GameState.equip(id)
			_refresh())
	row.add_child(btn)
	return row_panel
