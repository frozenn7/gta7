extends Node3D

var players_container: Node3D
var spawner: MultiplayerSpawner

func _ready() -> void:
	_setup_environment()
	_setup_multiplayer_spawner()
	
	if multiplayer.is_server():
		for peer_id in NetworkManager.players:
			_spawn_player(peer_id)
		multiplayer.peer_connected.connect(_spawn_player)
		multiplayer.peer_disconnected.connect(_despawn_player)
	
	_setup_hud()

func _setup_environment() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	environment.sky = sky
	env.environment = environment
	add_child(env)
	
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	
	var ground := StaticBody3D.new()
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(60, 1, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.24, 0.28)
	box.material = mat
	mesh_inst.mesh = box
	ground.add_child(mesh_inst)
	
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(60, 1, 60)
	col.shape = shape
	ground.add_child(col)
	add_child(ground)

func _setup_multiplayer_spawner() -> void:
	players_container = Node3D.new()
	players_container.name = "Players"
	add_child(players_container)
	
	spawner = MultiplayerSpawner.new()
	spawner.spawn_path = players_container.get_path()
	spawner.spawn_function = _custom_spawn_player
	add_child(spawner)

func _spawn_player(peer_id: int) -> void:
	spawner.spawn(peer_id)

func _despawn_player(peer_id: int) -> void:
	var node := players_container.get_node_or_null(str(peer_id))
	if node:
		node.queue_free()

func _custom_spawn_player(peer_id: int) -> Node:
	var player := CharacterBody3D.new()
	player.name = str(peer_id)
	player.set_script(load("res://scripts/player.gd"))
	
	var visual := Node3D.new()
	visual.name = "Visual"
	player.add_child(visual)
	
	var model_instance: Node3D = _load_character_model()
	if model_instance != null:
		model_instance.name = "EgorModel"
		# Mixamo/glTF персонажи обычно смотрят в +Z, разворачиваем в -Z (вперед по камере)
		model_instance.rotation_degrees.y = 180.0
		visual.add_child(model_instance)
		_normalize_model_height(model_instance, 1.8)
	else:
		# Временная капсула, если ни один файл модели еще не добавлен в assets/
		var mesh_inst := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		var mat := StandardMaterial3D.new()
		var colors := [Color(0.0, 0.48, 1.0), Color(0.12, 0.75, 0.35), Color(1.0, 0.55, 0.0), Color(0.68, 0.30, 0.88)]
		mat.albedo_color = colors[peer_id % colors.size()]
		cap.material = mat
		mesh_inst.mesh = cap
		mesh_inst.position.y = 1.0
		visual.add_child(mesh_inst)
	
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.height = 1.8
	shape.radius = 0.38
	col.shape = shape
	col.position.y = 0.9
	player.add_child(col)
	
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position = Vector3(0, 3.6, 5.2)
	cam.rotation_degrees = Vector3(-22, 0, 0)
	player.add_child(cam)
	
	var sync := MultiplayerSynchronizer.new()
	var config := SceneReplicationConfig.new()
	config.add_property(NodePath(":position"))
	config.add_property(NodePath(":visual_yaw"))
	config.add_property(NodePath(":current_anim_state"))
	sync.replication_config = config
	player.add_child(sync)
	
	player.position = Vector3(randf_range(-4, 4), 1.0, randf_range(-4, 4))
	return player

func _load_character_model() -> Node3D:
	# Приоритет 1: Walking.fbx (из Mixamo — уже содержит и 3D-модель с костями, и анимацию ходьбы!)
	var candidates := [
		"res://assets/Walking.fbx",
		"res://assets/walking.fbx",
		"res://assets/egor.fbx",
		"res://assets/egor.glb"
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			var res = load(path)
			if res is PackedScene:
				return res.instantiate()
				
	# Приоритет 2: статичный egor.obj (если FBX еще не закинули)
	if ResourceLoader.exists("res://assets/egor.obj"):
		var obj_res = load("res://assets/egor.obj")
		if obj_res is Mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = obj_res
			return mi
		elif obj_res is PackedScene:
			return obj_res.instantiate()
	return null

func _normalize_model_height(model: Node3D, target_height: float) -> void:
	# Автоматически подгоняет масштаб FBX/OBJ под рост 1.8м, чтобы персонаж не был гигантом или микробом
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	if meshes.is_empty():
		return
	var min_y := INF
	var max_y := -INF
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi and mi.mesh:
			var aabb := mi.mesh.get_aabb()
			min_y = min(min_y, aabb.position.y)
			max_y = max(max_y, aabb.position.y + aabb.size.y)
	var raw_height := max_y - min_y
	if raw_height > 0.001:
		var s := target_height / raw_height
		model.scale = Vector3(s, s, s)
		model.position.y = -min_y * s

func _setup_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 24)
	canvas.add_child(margin)
	
	var panel := PanelContainer.new()
	panel.theme = iOSThemeBuilder.create_ios_theme()
	margin.add_child(panel)
	
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	panel.add_child(hbox)
	
	var info := Label.new()
	var mode_str := "Синглплеер" if NetworkManager.is_singleplayer else "Мультиплеер (%d/4)" % NetworkManager.players.size()
	info.text = "Режим: %s  |  WASD — шаг, Shift — бег" % mode_str
	hbox.add_child(info)
	
	var exit_btn := Button.new()
	exit_btn.text = "В меню"
	exit_btn.pressed.connect(func():
		NetworkManager.close_network()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	hbox.add_child(exit_btn)
