extends Node

@export var scoop_scene := preload("res://scenes/scoop/scoop.tscn")
@export var next_scoop_scene := preload("res://scenes/scoop/next_scoop.tscn")

var lives = 3

const NEXT_SCOOPS = 3

var scoop_position
var scoop_scale
var next_player_ids
var next_scoop_spr

@onready var player_manager = PlayerManager.instance
@onready var camera := $Camera2D
@onready var camera_default_y = camera.position.y
@onready var speech_bubble := %SpeechBubble
@onready var next_scoop_spr_spawn := speech_bubble.get_node("NextSpawn")
@onready var speech_bubble_default_y = speech_bubble.position.y
@onready var next_scoop_container = %SpeechBubble/Nexts
@onready var game_start_stream = %GameStartStream
@onready var game_over_stream = %GameOverStream
@onready var wrong_scoop_stream = %WrongScoopStream
@onready var scoop_throw_stream = %ScoopThrowStream
@onready var scoop_land_stream = %ScoopLandStream

var next_scoop_spr_scales := []
var next_scoop_spr_positions := []

func _ready() -> void:
	scoop_position = %Scoop1.position
	scoop_scale = %Scoop1.scale
	%Scoop1.hide()

	next_scoop_spr = next_scoop_container.get_children()
	for spr in next_scoop_spr:
		next_scoop_spr_scales.append(spr.size)
		next_scoop_spr_positions.append(spr.position)
	
	player_manager.game_started.connect(_on_started)

func sample_next_player():
	return randi_range(0, player_manager.player_count() - 1)

func _on_started():
	game_start_stream.play()
	## next scoop logic
	next_player_ids = [sample_next_player(), sample_next_player(), sample_next_player()]

	for i in range(NEXT_SCOOPS):
		var scoop_player_id = next_player_ids[i]
		next_scoop_spr[i].modulate = player_manager.player_colors[scoop_player_id]

func _unhandled_input(event: InputEvent) -> void:
	if not player_manager.started:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if not event.keycode in player_manager.player_keys:
			return

		var player_id = player_manager.player_keys.find(event.keycode)
		spawn_scoop(Scoop.Type.NORMAL, player_id)
		scoop_throw_stream.play()
		
		if event.keycode == player_manager.player_keys[next_player_ids[0]]:
			next_player_ids.pop_front()
			next_player_ids.append(sample_next_player())
			#TODO implement SPECIAL scoop (holding down key)
			bring_next_scoop_colors()
		else:
			wrong_scoop_stream.play()
			lives -=1
			%Lives.text="Lives: "+ str(lives)
			if lives == 0:
				game_over()

			next_scoop_spr[0].shake()
			next_scoop_spr[0].spin()

func bring_next_scoop_colors():
	var instance = next_scoop_scene.instantiate()
	instance.position = next_scoop_spr_spawn.position
	instance.modulate = player_manager.player_colors[next_player_ids[-1]]
	next_scoop_container.add_child(instance)
	next_scoop_spr.append(instance)

	var tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(next_scoop_spr[0], "position", Vector2(-200, -200), 0.2).as_relative()
	tween.tween_callback(next_scoop_spr[0].queue_free).set_delay(0.2)

	for i in range(1, NEXT_SCOOPS + 1):
		# var scoop_player_id = next_player_ids[i]
		tween.tween_property(next_scoop_spr[i], "position", next_scoop_spr_positions[i - 1], 0.2)
		tween.tween_property(next_scoop_spr[i], "size", next_scoop_spr_scales[i - 1], 0.2)

		# next_scoop_spr[i].modulate = player_manager.player_colors[scoop_player_id]

	next_scoop_spr.pop_front()

func spawn_scoop(scoop_type, player_id) -> void:
	var player_badge = player_manager.player_badges[player_manager.player_keys[player_id]]

	var scoop = scoop_scene.instantiate()
	scoop.type = scoop_type
	scoop.player_id = player_id
	var badge_position = player_badge.position * get_viewport().canvas_transform
	scoop.global_position = badge_position
	add_child(scoop)

	var x_tween = create_tween()
	x_tween.tween_property(scoop, "position:x", scoop_position.x, 0.5)
	
	var y_tween = create_tween()
	y_tween.tween_property(scoop, "position:y", min(scoop.position.y, scoop_position.y) - 100, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	y_tween.tween_property(scoop, "position:y", scoop_position.y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	y_tween.tween_callback(scoop_land_stream.play)
	
	scoop_position.y -= 50

	var camera_y = min(scoop_position.y, camera_default_y)
	var camera_tween = create_tween()
	camera_tween.tween_property(camera, "position:y", camera_y, 1.0).set_trans(Tween.TRANS_QUAD)
	camera_tween.parallel().tween_property(speech_bubble, "position:y", min(speech_bubble_default_y, camera_y + 400), 1.0).set_trans(Tween.TRANS_QUAD)

	
func game_over() -> void:
	game_over_stream.play()
	%Gameover.visible = true

func _on_game_over_stream_finished() -> void:
	get_tree().paused = true
