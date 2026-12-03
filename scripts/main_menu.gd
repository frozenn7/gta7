extends Control

@export var custom_background: Texture2D

var bg_rect: TextureRect
var main_card: PanelContainer
var multiplayer_card: PanelContainer
var settings_card: PanelContainer

var status_label: Label
var lobby_list_label: Label
var ip_input: LineEdit
var name_input: LineEdit
var start_lobby_btn: Button
var host_btn: Button
var join_btn: Button
var fullscreen_toggle: CheckButton

func _ready() -> void:
	theme = iOSThemeBuilder.create_ios_theme()
	_build_sky_background()
	_build_centered_civ_layout()
	
	NetworkManager.player_connected.connect(_on_lobby_updated)
	NetworkManager.player_disconnected.connect(_on_lobby_updated)
	NetworkManager.connection_failed.connect(_on_connection_failed)

func _build_sky_background() -> void:
	bg_rect = TextureRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg_rect)
	
	var loaded_tex: Texture2D = null
	if custom_background != null:
		loaded_tex = custom_background
	elif ResourceLoader.exists("res://assets/sky_bg.png"):
		loaded_tex = load("res://assets/sky_bg.png")
	elif ResourceLoader.exists("res://assets/sky_bg.jpg"):
		loaded_tex = load("res://assets/sky_bg.jpg")
	
	if loaded_tex != null:
		bg_rect.texture = loaded_tex
	else:
		bg_rect.texture = _generate_clean_sky_texture()

func _generate_clean_sky_texture() -> Texture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.16, 0.48, 0.88, 1.0),
		Color(0.42, 0.72, 0.96, 1.0),
		Color(0.76, 0.89, 0.99, 1.0),
		Color(0.94, 0.97, 1.0, 1.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 1920
	grad_tex.height = 1080
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.85)
	grad_tex.fill_to = Vector2(0.5, 0.0)
	return grad_tex

func _build_centered_civ_layout() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	
	var root_vbox := VBoxContainer.new()
	root_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_theme_constant_override("separation", 24)
	center.add_child(root_vbox)
	
	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 6)
	root_vbox.add_child(title_box)
	
	var sub_tag := Label.new()
	sub_tag.text = "OPEN WORLD  •  1–4 PLAYERS CO-OP"
	sub_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_tag.add_theme_font_size_override("font_size", 12)
	sub_tag.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.92))
	sub_tag.add_theme_color_override("font_shadow_color", Color(0.05, 0.12, 0.25, 0.35))
	sub_tag.add_theme_constant_override("shadow_offset_y", 1)
	title_box.add_child(sub_tag)
	
	var game_title := Label.new()
	game_title.text = "VICE HORIZON"
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_title.add_theme_font_size_override("font_size", 50)
	game_title.add_theme_color_override("font_color", Color.WHITE)
	game_title.add_theme_color_override("font_shadow_color", Color(0.06, 0.14, 0.28, 0.30))
	game_title.add_theme_constant_override("shadow_offset_y", 3)
	title_box.add_child(game_title)
	
	var gold_line := ColorRect.new()
	gold_line.custom_minimum_size = Vector2(140, 2)
	gold_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gold_line.color = Color(1.0, 1.0, 1.0, 0.75)
	title_box.add_child(gold_line)
	
	# 1. Главное меню
	main_card = PanelContainer.new()
	main_card.custom_minimum_size = Vector2(390, 0)
	root_vbox.add_child(main_card)
	
	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 12)
	main_card.add_child(main_vbox)
	
	var btn_single := _create_ios_button("Синглплеер", true)
	btn_single.pressed.connect(_on_singleplayer_pressed)
	main_vbox.add_child(btn_single)
	
	var btn_multi := _create_ios_button("Мультиплеер", false)
	btn_multi.pressed.connect(_on_open_multiplayer_pressed)
	main_vbox.add_child(btn_multi)
	
	var btn_settings := _create_ios_button("Настройки", false)
	btn_settings.pressed.connect(_on_open_settings_pressed)
	main_vbox.add_child(btn_settings)
	
	var btn_quit := _create_ios_button("Выход", false)
	btn_quit.add_theme_color_override("font_color", iOSThemeBuilder.IOS_RED)
	btn_quit.pressed.connect(func(): get_tree().quit())
	main_vbox.add_child(btn_quit)
	
	# 2. Экран мультиплеера
	multiplayer_card = PanelContainer.new()
	multiplayer_card.custom_minimum_size = Vector2(420, 0)
	multiplayer_card.visible = false
	root_vbox.add_child(multiplayer_card)
	
	var mp_vbox := VBoxContainer.new()
	mp_vbox.add_theme_constant_override("separation", 12)
	multiplayer_card.add_child(mp_vbox)
	
	var mp_title := Label.new()
	mp_title.text = "Мультиплеер (до 4 игроков)"
	mp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mp_title.add_theme_font_size_override("font_size", 21)
	mp_vbox.add_child(mp_title)
	
	name_input = LineEdit.new()
	name_input.placeholder_text = "Ваш никнейм"
	name_input.text = "Игрок_%d" % (randi() % 900 + 100)
	name_input.custom_minimum_size = Vector2(0, 46)
	name_input.text_changed.connect(func(new_text): NetworkManager.local_player_info["name"] = new_text)
	NetworkManager.local_player_info["name"] = name_input.text
	mp_vbox.add_child(name_input)
	
	host_btn = _create_ios_button("Создать лобби (Хост)", true)
	host_btn.pressed.connect(_on_host_pressed)
	mp_vbox.add_child(host_btn)
	
	var join_hbox := HBoxContainer.new()
	join_hbox.add_theme_constant_override("separation", 10)
	mp_vbox.add_child(join_hbox)
	
	ip_input = LineEdit.new()
	ip_input.placeholder_text = "IP хоста (127.0.0.1)"
	ip_input.text = "127.0.0.1"
	ip_input.custom_minimum_size = Vector2(0, 46)
	ip_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_hbox.add_child(ip_input)
	
	join_btn = _create_ios_button("Войти", false)
	join_btn.custom_minimum_size = Vector2(110, 46)
	join_btn.pressed.connect(_on_join_pressed)
	join_hbox.add_child(join_btn)
	
	status_label = Label.new()
	status_label.text = "Готово к подключению"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", iOSThemeBuilder.TEXT_SECONDARY)
	mp_vbox.add_child(status_label)
	
	lobby_list_label = Label.new()
	lobby_list_label.text = ""
	lobby_list_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_list_label.add_theme_font_size_override("font_size", 15)
	lobby_list_label.add_theme_color_override("font_color", iOSThemeBuilder.IOS_GREEN)
	mp_vbox.add_child(lobby_list_label)
	
	start_lobby_btn = _create_ios_button("Начать игру", true)
	start_lobby_btn.visible = false
	start_lobby_btn.pressed.connect(func(): NetworkManager.start_game_for_all())
	mp_vbox.add_child(start_lobby_btn)
	
	var mp_back := _create_ios_button("← Назад", false)
	mp_back.pressed.connect(_on_back_to_main)
	mp_vbox.add_child(mp_back)
	
	# 3. Экран настроек
	settings_card = PanelContainer.new()
	settings_card.custom_minimum_size = Vector2(390, 0)
	settings_card.visible = false
	root_vbox.add_child(settings_card)
	
	var set_vbox := VBoxContainer.new()
	set_vbox.add_theme_constant_override("separation", 14)
	settings_card.add_child(set_vbox)
	
	var set_title := Label.new()
	set_title.text = "Настройки"
	set_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_title.add_theme_font_size_override("font_size", 21)
	set_vbox.add_child(set_title)
	
	fullscreen_toggle = CheckButton.new()
	fullscreen_toggle.text = "Полноэкранный режим"
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	set_vbox.add_child(fullscreen_toggle)
	
	var vol_label := Label.new()
	vol_label.text = "Общая громкость"
	vol_label.add_theme_font_size_override("font_size", 15)
	vol_label.add_theme_color_override("font_color", iOSThemeBuilder.TEXT_SECONDARY)
	set_vbox.add_child(vol_label)
	
	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = 0.8
	vol_slider.value_changed.connect(func(v): AudioServer.set_bus_volume_db(0, linear_to_db(v)))
	set_vbox.add_child(vol_slider)
	
	var set_back := _create_ios_button("Готово", true)
	set_back.pressed.connect(_on_back_to_main)
	set_vbox.add_child(set_back)

func _create_ios_button(label_text: String, is_primary: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 54)
	btn.clip_text = false
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if is_primary:
		iOSThemeBuilder.apply_primary_blue_style(btn)
	return btn

func _switch_card(target: PanelContainer) -> void:
	for card in [main_card, multiplayer_card, settings_card]:
		card.visible = (card == target)
	target.pivot_offset = target.size / 2.0
	target.scale = Vector2(0.97, 0.97)
	target.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", Vector2.ONE, 0.22)
	tw.tween_property(target, "modulate:a", 1.0, 0.22)

func _on_singleplayer_pressed() -> void:
	NetworkManager.start_singleplayer()

func _on_open_multiplayer_pressed() -> void:
	_switch_card(multiplayer_card)

func _on_open_settings_pressed() -> void:
	_switch_card(settings_card)

func _on_back_to_main() -> void:
	NetworkManager.close_network()
	start_lobby_btn.visible = false
	lobby_list_label.text = ""
	status_label.text = "Готово к подключению"
	_switch_card(main_card)

func _on_host_pressed() -> void:
	var err := NetworkManager.host_multiplayer()
	if err == OK:
		status_label.text = "Лобби создано (порт %d). Ждем игроков..." % NetworkManager.DEFAULT_PORT
		start_lobby_btn.visible = true
		_update_lobby_list()
	else:
		status_label.text = "Ошибка создания сервера (код: %d)" % err

func _on_join_pressed() -> void:
	var err := NetworkManager.join_multiplayer(ip_input.text)
	if err == OK:
		status_label.text = "Подключение к %s..." % ip_input.text
		start_lobby_btn.visible = false
	else:
		status_label.text = "Ошибка подключения (код: %d)" % err

func _on_lobby_updated(_id: int, _info: Dictionary = {}) -> void:
	_update_lobby_list()

func _update_lobby_list() -> void:
	var names: Array[String] = []
	for id in NetworkManager.players:
		var p_name: String = NetworkManager.players[id].get("name", "Игрок")
		if id == 1:
			p_name += " (Хост)"
		names.append("• " + p_name)
	lobby_list_label.text = "В лобби (%d/4):
%s" % [names.size(), "
".join(names)]

func _on_connection_failed() -> void:
	status_label.text = "Не удалось подключиться к хосту."
	lobby_list_label.text = ""

func _on_fullscreen_toggled(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
