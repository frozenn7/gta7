extends CharacterBody3D

const WALK_SPEED := 4.2
const RUN_SPEED := 8.0
const JUMP_VELOCITY := 5.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@export var visual_yaw: float = 0.0
@export var current_anim_state: String = "idle" # "idle", "walk", "run"

var visual_node: Node3D
var anim_player: AnimationPlayer
var resolved_anims: Dictionary = {"idle": "", "walk": "", "run": ""}
var has_dedicated_idle: bool = false
var last_state: String = ""

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	visual_node = get_node_or_null("Visual")
	
	var cam := get_node_or_null("Camera3D") as Camera3D
	if cam:
		cam.current = is_multiplayer_authority()
		
	_setup_animations()

func _setup_animations() -> void:
	var egor_model := get_node_or_null("Visual/EgorModel")
	if not egor_model:
		return
		
	anim_player = egor_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not anim_player:
		return
		
	var anim_list := anim_player.get_animation_list()
	for anim_name in anim_list:
		var lower := anim_name.to_lower()
		if lower == "reset":
			continue
		var anim_res := anim_player.get_animation(anim_name)
		if anim_res:
			anim_res.loop_mode = Animation.LOOP_LINEAR
			
		if "idle" in lower or "stand" in lower or "breath" in lower:
			resolved_anims["idle"] = anim_name
			has_dedicated_idle = true
		elif "walk" in lower or "mixamo" in lower:
			resolved_anims["walk"] = anim_name
		elif "run" in lower or "sprint" in lower or "jog" in lower:
			resolved_anims["run"] = anim_name
			
	# Если в Walking.fbx только одна анимация (mixamo.com) — назначаем её на шаг и бег
	for anim_name in anim_list:
		if anim_name.to_lower() != "reset":
			if resolved_anims["walk"] == "":
				resolved_anims["walk"] = anim_name
			if resolved_anims["run"] == "":
				resolved_anims["run"] = anim_name
			break

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_process_local_movement(delta)
	
	if visual_node:
		visual_node.rotation.y = lerp_angle(visual_node.rotation.y, visual_yaw, delta * 12.0)
	_update_animation_playback()

func _process_local_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
		
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1
		
	var is_running := Input.is_key_pressed(KEY_SHIFT)
	var target_speed := RUN_SPEED if is_running else WALK_SPEED
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.length() > 0.01:
		velocity.x = direction.x * target_speed
		velocity.z = direction.z * target_speed
		visual_yaw = atan2(-direction.x, -direction.z)
		current_anim_state = "run" if is_running else "walk"
	else:
		velocity.x = move_toward(velocity.x, 0, target_speed)
		velocity.z = move_toward(velocity.z, 0, target_speed)
		current_anim_state = "idle"
		
	move_and_slide()

func _update_animation_playback() -> void:
	if not anim_player:
		return
	if current_anim_state == last_state:
		return
	last_state = current_anim_state
	
	if current_anim_state == "idle":
		if has_dedicated_idle and resolved_anims["idle"] != "":
			anim_player.speed_scale = 1.0
			anim_player.play(resolved_anims["idle"], 0.2)
		elif resolved_anims["walk"] != "":
			# Если пока только Walking.fbx без Idle — плавно останавливаемся в стойку
			anim_player.play(resolved_anims["walk"])
			anim_player.seek(0.0, true)
			anim_player.pause()
	elif current_anim_state == "walk":
		if resolved_anims["walk"] != "":
			anim_player.speed_scale = 1.0
			anim_player.play(resolved_anims["walk"], 0.2)
	elif current_anim_state == "run":
		if resolved_anims["run"] != "":
			# Если отдельного Run нет, ускоряем анимацию шага в 1.65 раза
			anim_player.speed_scale = 1.65 if resolved_anims["run"] == resolved_anims["walk"] else 1.0
			anim_player.play(resolved_anims["run"], 0.2)
