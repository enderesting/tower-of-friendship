class_name PlayerManager
extends Control

static var instance: PlayerManager

static var saved_keys: Array = []
static var saved_colors: Array = []
static var restart_pending := false
static var auto_start := false

signal game_started

const PLAYER_CAP := 10
const START_DURATION := 0.1

const COLOR_CODES := [
	Color("#FF6B6B"),
	Color("#FFA94D"),
	Color("#FFD43B"),
	Color("#A9E34B"),
	Color("#38D9A9"),
	Color("#22B8CF"),
	Color("#4DABF7"),
	Color("#748FFC"),
	Color("#B197FC"),
	Color("#FF8FAB"),
]

@export var badge_scene := preload("res://scenes/player_badge/player_badge.tscn")
@export var scoop_scenes: Array[PackedScene] = []

var player_keys = []
var key_to_player_id = {}
var player_badges = {}
var player_colors: Array

var start_timer := 0.0
var starting = false
var started = false
var start_reset_tween: Tween
var players_exist = false

@onready var badge_container := %Badges
@onready var badge_positions_container := %BadgePositions
@onready var count_label := %CountLabel
@onready var start_bar := %StartBar
@onready var player_join_stream := %PlayerJoinStream
@onready var hold_label := %HoldLabel

var badge_positions := []

func _enter_tree() -> void:
	instance = self


func _ready() -> void:
	hold_label.visible = false
	
	for child in badge_positions_container.get_children():
		badge_positions.append(child.position)
	
	player_colors = COLOR_CODES.duplicate()
	player_colors.shuffle()

	show()
	
	if restart_pending:
		restart_pending = false
		player_colors = saved_colors.duplicate()
		for key in saved_keys:
			add_player(key)
		if auto_start:
			auto_start = false
			instance.hide()
			start_game.call_deferred()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.is_echo():
		var keycode = event.keycode

		if not valid_keycode(keycode):
			return

		if keycode in player_badges:
			set_player_armed(keycode, event.pressed)
		elif not started:
			add_player(keycode)
			if not players_exist:
				start_flashing_label(hold_label)
				players_exist = true


func set_player_armed(keycode, armed):
	var badge = player_badges[keycode]
	badge.set_armed(armed)
	
	var all_armed = player_badges.values().all(func(x): return x.armed)
	if all_armed:
		start_reset_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		start_reset_tween.tween_property(self, "start_timer", 0.0, 0.25)
		starting = true
	elif starting and start_timer:
		starting = false


func _process(delta: float) -> void:
	if started:
		return
	
	if start_timer <= 0 and not starting:
		return

	if starting:
		start_timer += delta
	else:
		start_timer *= 0.95

	if start_timer >= START_DURATION:
		start_game()

	start_bar.value = (start_timer / START_DURATION) ** 2 # quad


func start_game():
	starting = false
	started = true

	var tween = create_tween()
	tween.parallel().tween_property(count_label, "modulate:a", 0.0, 1.0)
	tween.parallel().tween_property(start_bar, "modulate:a", 0.0, 1.0)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 1.0)

	for keycode in player_badges:
		set_player_armed(keycode, false)
		player_badges[keycode].set_decorated(false)
	
	game_started.emit()


func add_player(keycode):
	if len(player_badges) >= PLAYER_CAP:
		return
	
	var player_id = len(player_badges)

	var new_instance = badge_scene.instantiate()
	new_instance.keycode = keycode
	new_instance.player_id = player_id
	new_instance.position = badge_positions[player_id]
	new_instance.color = player_colors[player_id]

	badge_container.add_child(new_instance)
	player_badges[keycode] = new_instance
	player_keys.append(keycode)
	key_to_player_id[keycode] = player_id
	set_player_armed(keycode, true)

	player_join_stream.pitch_scale = 1.0 + player_id * 0.05
	player_join_stream.play()
	refresh_count_label()


func get_player_badge(player_id):
	var player_key = player_keys[player_id]
	return player_badges[player_key]

func start_flashing_label(label: Label):
	var flash = create_tween().set_loops()
	flash.tween_property(label, "modulate:a", 0.35, 0.5)
	flash.tween_property(label, "modulate:a", 1.0, 0.5)
	label.visible = true


func refresh_count_label():
	count_label.text = "%d/%d" % [len(player_badges), PLAYER_CAP]


func valid_keycode(keycode) -> bool:
	return (ord('A') <= keycode and keycode <= ord('Z')) or (ord('0') <= keycode and keycode <= ord('9'))


func player_count() -> int:
	return len(player_keys)
