extends Node

@export var next_scoop_scene := preload("res://scenes/scoop/next_scoop.tscn")
@export var bugs: AnimatedSprite2D

#var lives = 3

const NEXT_SCOOPS = 3
const CHARGE_TIME = 0.5
const SCOOP_GAP = 128

#TODO difficulty levels?
const INITIAL_TIME = 30
const MESSAGE_TIME = 1
const DEDUCTION = -5
const TIME_DIFF = 500
const COMBO_TIME = 0.5
const SPECIAL_COMBO_BONUS = 5

const INCORRECT = 0
const CORRECT = 1

var scoop_position
var next_player_ids
var next_scoop_spr
var is_game_over := false

var deduction_stack = 0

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
@onready var timer = %Timer
@onready var scoops_container = $Scoops

var next_scoop_spr_sizes := []
var next_scoop_spr_positions := []

var last_scoop = INCORRECT
var last_scoop_timestamp = -1

var combo = 1
var player_count = 0.0
var points = 0
static var high_score = 0
var charge_timers := {}

var plus_combo_tween: Tween
var minus_time_tween: Tween

func _ready() -> void:
	scoop_position = %Scoop1.position
	%Scoop1.hide()
	%MinusTime.hide()
	%PlusCombo.hide()
	%ComboTimerBar.hide()
	%ComboTimerBar.max_value = COMBO_TIME

	next_scoop_spr = next_scoop_container.get_children()
	for spr in next_scoop_spr:
		next_scoop_spr_sizes.append(spr.size)
		next_scoop_spr_positions.append(spr.position)
	
	player_manager.game_started.connect(_on_started)
	

func sample_next_player():
	return randi_range(0, player_manager.player_count() - 1)


func _on_started():
	game_start_stream.play()
	player_count = player_manager.player_keys.size()
	timer.timeout.connect(_on_countdown_finished)
	timer.start(INITIAL_TIME)
	%ComboTimer.timeout.connect(_on_combo_timer_finished)
	
	%PointsLabel.text = "Points: " + str(int(points))
	%HighScoreLabel.text = "High Score: " + str(int(high_score))
	%ComboLabel.text = "Combo:\n" + str(combo-1)
	update_time_label()
	
	## next scoop logic
	next_player_ids = [sample_next_player(), sample_next_player(), sample_next_player()]

	for i in range(NEXT_SCOOPS):
		var scoop_player_id = next_player_ids[i]
		next_scoop_spr[i].player_id = scoop_player_id
		next_scoop_spr[i].spawn_scoop()


func _process(delta: float) -> void:
	update_time_label()
	update_combo_time_bar()
	for player_id in charge_timers:
		if charge_timers[player_id] < CHARGE_TIME:
			charge_timers[player_id] += delta
			if charge_timers[player_id] >= CHARGE_TIME:
				player_manager.get_player_badge(player_id).set_decorated(true)
				player_manager.get_player_badge(player_id).flash()
				%ScoopChargeStream.play()


func _unhandled_input(event: InputEvent) -> void:
	if not player_manager.started or is_game_over:
		return

	if event is InputEventKey and not event.echo:
		var player_id = player_manager.key_to_player_id.get(event.keycode, null)
		if player_id == null:
			return

		if event.pressed:
			charge_timers[player_id] = 0.0
		else:
			# first time, where no press happened
			if player_id not in charge_timers:
				return
			
			var is_special = false
			if charge_timers[player_id] >= CHARGE_TIME:
				is_special = true
			
			var type = Scoop.Type.SPECIAL if is_special else Scoop.Type.NORMAL
			spawn_scoop(type, player_id)
			scoop_throw_stream.play()

			if player_id == next_player_ids[0]:
				next_player_ids.pop_front()
				next_player_ids.append(sample_next_player())
				bring_next_scoop_colors()
				
				var time_diff = Time.get_ticks_msec() - last_scoop_timestamp
				if is_special:
					combo += SPECIAL_COMBO_BONUS
					%ComboLabel.text = "Combo:\n" + str(combo-1)
					show_plus_combo_indicator(SPECIAL_COMBO_BONUS)
					start_show_combo_timer()
				else:
					if last_scoop == CORRECT:
						if %ComboTimer.time_left > 0:
							combo += 1
							show_plus_combo_indicator(1)
							start_show_combo_timer()
						else:
							combo = 1
							start_show_combo_timer()
						%ComboLabel.text = "Combo:\n" + str(combo-1)
						
				#FIXME better formula???????
				var multiplier = combo * player_count 
				var new_points = (points + multiplier) - int((points + multiplier))%5
				points = max(new_points, points+5)
				%PointsLabel.text = "Points: " + str(int(points))
				
				last_scoop_timestamp = Time.get_ticks_msec()
				last_scoop = CORRECT
				bugs.frame = (bugs.frame+1) % 3 
			else:
				wrong_scoop_stream.play()
				
				last_scoop = INCORRECT
				combo = 1
				%ComboLabel.text = "Combo:\n" + str(combo-1)
				%ComboTimer.stop()
				%ComboTimerBar.hide()
				deduction_stack += DEDUCTION
				change_timer(DEDUCTION)
				show_minus_time_indicator(deduction_stack)

				next_scoop_spr[0].shake()
				next_scoop_spr[0].spin()
			
			player_manager.get_player_badge(player_id).set_decorated(false)
			charge_timers.erase(player_id)

func bring_next_scoop_colors():
	var instance = next_scoop_scene.instantiate()
	instance.position = next_scoop_spr_spawn.position
	instance.player_id = next_player_ids[-1]
	instance.size = next_scoop_spr_sizes[-1]
	next_scoop_container.add_child(instance)
	next_scoop_spr.append(instance)

	var tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(next_scoop_spr[0], "position", Vector2(-200, -200), 0.2).as_relative()
	tween.tween_callback(next_scoop_spr[0].queue_free).set_delay(0.2)

	for i in range(1, NEXT_SCOOPS + 1):
		# var scoop_player_id = next_player_ids[i]
		tween.tween_property(next_scoop_spr[i], "position", next_scoop_spr_positions[i - 1], 0.2)
		tween.tween_property(next_scoop_spr[i], "size", next_scoop_spr_sizes[i - 1], 0.2)

		# next_scoop_spr[i].modulate = player_manager.player_colors[scoop_player_id]

	next_scoop_spr.pop_front()

func spawn_scoop(scoop_type, player_id) -> void:
	var player_key = player_manager.player_keys[player_id]
	var player_badge = player_manager.player_badges[player_key]

	var badge_position = player_badge.position * get_viewport().canvas_transform
	var scoop = player_manager.scoop_scenes[player_id].instantiate()
	scoop.type = scoop_type
	scoop.player_id = player_id
	scoop.global_position = badge_position
	scoops_container.add_child(scoop)

	var x_tween = create_tween()
	x_tween.tween_property(scoop, "position:x", scoop_position.x, 0.5)
	x_tween.parallel().tween_property(scoop, "size", %Scoop1.size, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	
	var y_tween = create_tween()
	y_tween.tween_property(scoop, "position:y", min(scoop.position.y, scoop_position.y) - 200, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	y_tween.tween_property(scoop, "position:y", scoop_position.y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	y_tween.tween_callback(scoop_land_stream.play)
	
	var camera_y = min(scoop_position.y + 300, camera_default_y)
	var camera_tween = create_tween()
	camera_tween.tween_property(camera, "position:y", camera_y, 1.0).set_trans(Tween.TRANS_QUAD)
	camera_tween.parallel().tween_property(speech_bubble, "position:y", min(speech_bubble_default_y, camera_y + 400), 1.0).set_trans(Tween.TRANS_QUAD)
	
	scoop_position.y -= SCOOP_GAP

func show_minus_time_indicator(number: int) -> void:
	minus_time_tween = animate_popup(%MinusTime, str(number), minus_time_tween)
	minus_time_tween.tween_callback(func(): deduction_stack = 0)

func show_plus_combo_indicator(number: int) -> void:
	plus_combo_tween = animate_popup(%PlusCombo, "+" + str(number), plus_combo_tween)

func animate_popup(label: Label, message: String, old_tween: Tween) -> Tween:
	if old_tween != null and old_tween.is_valid():
		old_tween.kill()

	label.text = message
	label.modulate.a = 0.0
	label.show()

	var tween := create_tween()
	tween.tween_interval(0.06)
	tween.tween_property(label, "modulate:a", 1.0, 0.15)
	tween.tween_interval(0.54)
	tween.tween_property(label, "modulate:a", 0.0, 0.25)
	tween.tween_callback(label.hide)
	return tween

func update_time_label() -> void:
	%TimeLabel.text = "Time: " + str(ceili(timer.time_left))

func update_combo_time_bar() -> void:
	%ComboTimerBar.value = %ComboTimer.time_left

func start_show_combo_timer() -> void:
	%ComboTimer.start(COMBO_TIME)
	update_combo_time_bar()
	%ComboTimerBar.show()

func change_timer(increment: int) -> void:
	var remaining = timer.time_left + increment
	
	if remaining <= 0:
		timer.stop()
		_on_countdown_finished()
	else:
		timer.start(remaining)
		update_time_label()

func _on_combo_timer_finished() -> void:
	%ComboTimerBar.hide()

func _on_countdown_finished() -> void:
	game_over()

#func _hide_minus_time() -> void:
	#%MinusTime.visible = false
	#
#func _hide_plus_combo() -> void:
	#%PlusCombo.visible = false
	
func game_over() -> void:
	if is_game_over:
		return
	game_over_stream.play()
	if points > high_score:
		high_score = points
	%GOPoints.text = "Points: " + str(int(points))
	%GOHighScore.text = "High Score: " + str(int(high_score))
	%Gameover.visible = true
	is_game_over = true

func _on_game_over_stream_finished() -> void:
	get_tree().paused = true

func _on_try_again_pressed() -> void:
	PlayerManager.saved_keys = player_manager.player_keys.duplicate()
	PlayerManager.saved_scoop_scenes = player_manager.scoop_scenes.duplicate()
	PlayerManager.restart_pending = true
	PlayerManager.auto_start = true
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_back_to_lobby_pressed() -> void:
	PlayerManager.saved_keys.clear()
	PlayerManager.saved_scoop_scenes.clear()
	PlayerManager.restart_pending = false
	PlayerManager.auto_start = false
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_exit_pressed() -> void:
	get_tree().quit()
