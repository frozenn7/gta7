extends Node

signal player_connected(peer_id: int, player_info: Dictionary)
signal player_disconnected(peer_id: int)
signal server_disconnected
signal connection_failed

const DEFAULT_PORT: int = 7777
const MAX_CLIENTS: int = 3 # Хост + 3 клиента = 4 игрока максимум

var players: Dictionary = {}
var local_player_info: Dictionary = {"name": "Игрок"}
var is_singleplayer: bool = false

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func start_singleplayer() -> void:
	close_network()
	is_singleplayer = true
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(DEFAULT_PORT, 1)
	if err != OK:
		push_error("Ошибка создания локального сервера: %s" % err)
		return
	multiplayer.multiplayer_peer = peer
	players.clear()
	players[1] = local_player_info.duplicate()
	_load_world()

func host_multiplayer(port: int = DEFAULT_PORT) -> Error:
	close_network()
	is_singleplayer = false
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	players.clear()
	players[1] = local_player_info.duplicate()
	player_connected.emit(1, players[1])
	return OK

func join_multiplayer(ip: String, port: int = DEFAULT_PORT) -> Error:
	close_network()
	is_singleplayer = false
	if ip.strip_edges().is_empty():
		ip = "127.0.0.1"
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	return OK

func close_network() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	players.clear()

func start_game_for_all() -> void:
	if multiplayer.is_server():
		_rpc_load_world.rpc()

@rpc("authority", "call_local", "reliable")
func _rpc_load_world() -> void:
	_load_world()

func _load_world() -> void:
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _on_player_connected(id: int) -> void:
	_register_player.rpc_id(id, local_player_info)

@rpc("any_peer", "reliable")
func _register_player(new_player_info: Dictionary) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	players[sender_id] = new_player_info
	player_connected.emit(sender_id, new_player_info)

func _on_player_disconnected(id: int) -> void:
	players.erase(id)
	player_disconnected.emit(id)

func _on_connected_ok() -> void:
	var my_id := multiplayer.get_unique_id()
	players[my_id] = local_player_info.duplicate()
	player_connected.emit(my_id, local_player_info)

func _on_connected_fail() -> void:
	close_network()
	connection_failed.emit()

func _on_server_disconnected() -> void:
	close_network()
	server_disconnected.emit()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
