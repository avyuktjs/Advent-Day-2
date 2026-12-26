extends Node2D

@export var pipe_scene: PackedScene

var game_running: bool = false
var game_over: bool = false
var scroll: int = 0
var score: int = 0
const SCROLL_SPEED: int = 4
var screen_size: Vector2 = Vector2.ZERO
var ground_height: int
var pipes: Array = []
const PIPE_DELAY: int = 100
const PIPE_RANGE: int = 200
const GROUND_SCROLL_WIDTH: int = 864
const BASE_SCREEN_HEIGHT: int = 936

func _ready() -> void:
	if has_node("Ground") and $Ground.has_node("Sprite2D") and $Ground/Sprite2D.texture:
		ground_height = $Ground/Sprite2D.texture.get_height()
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	new_game()

func _update_layout() -> void:
	screen_size = get_viewport_rect().size
	if has_node("Background") and $Background.texture:
		var texture_size: Vector2 = $Background.texture.get_size()
		var playfield_height: float = screen_size.y - ground_height
		var cover_scale: float = maxf(screen_size.x / texture_size.x, playfield_height / texture_size.y)
		$Background.scale = Vector2(cover_scale, cover_scale)
		$Background.position = Vector2(
			(screen_size.x - texture_size.x * cover_scale) / 2.0,
			(playfield_height - texture_size.y * cover_scale) / 2.0
		)
	if has_node("Ground"):
		$Ground.position.y = screen_size.y - BASE_SCREEN_HEIGHT
		_fit_ground()
		_fit_ground_collision()

func _fit_ground() -> void:
	var ground_sprite: Sprite2D = $Ground/Sprite2D
	for child in $Ground.get_children():
		if child.has_meta("ground_tile_copy"):
			$Ground.remove_child(child)
			child.queue_free()
	var sprite_width: float = ground_sprite.texture.get_width()
	var needed_width: float = screen_size.x + GROUND_SCROLL_WIDTH
	var tile_count: int = int(ceil(needed_width / sprite_width))
	for i in range(1, tile_count):
		var copy: Sprite2D = ground_sprite.duplicate()
		copy.name = "GroundTile%d" % i
		copy.position.x = i * sprite_width
		copy.set_meta("ground_tile_copy", true)
		$Ground.add_child(copy)

func _fit_ground_collision() -> void:
	if not has_node("Ground/CollisionShape2D"):
		return
	var collision: CollisionShape2D = $Ground/CollisionShape2D
	var shape: RectangleShape2D = collision.shape
	shape.size.x = screen_size.x + 2000.0
	collision.position.x = screen_size.x / 2.0

func new_game() -> void:
	game_running = false
	game_over = false
	scroll = 0
	score = 0
	_update_score_label()
	_set_game_over_ui(false)
	if has_node("PipeTimer"):
		$PipeTimer.stop()
	for pipe in pipes:
		if is_instance_valid(pipe):
			pipe.queue_free()
	pipes.clear()
	$Bird.reset()

func _input(event) -> void:
	if not game_over:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				if not game_running:
					start_game()
				elif $Bird.flying:
					$Bird.flap()
					check_top()

func start_game() -> void:
	game_running = true
	$Bird.flying = true
	$Bird.falling = false
	$Bird.flap()
	if has_node("PipeTimer"):
		$PipeTimer.start()

func _process(_delta: float) -> void:
	if game_running and not game_over:
		scroll += SCROLL_SPEED
		if scroll >= GROUND_SCROLL_WIDTH:
			scroll = 0
		$Ground.position.x = -scroll

		for i in range(pipes.size() - 1, -1, -1):
			var pipe = pipes[i]
			if not is_instance_valid(pipe):
				pipes.remove_at(i)
				continue
			pipe.position.x -= SCROLL_SPEED
			if pipe.position.x < -100:
				pipe.queue_free()
				pipes.remove_at(i)

func _on_pipe_timer_timeout() -> void:
	if game_running and not game_over:
		generate_pipes()

func generate_pipes() -> void:
	if pipe_scene == null:
		push_warning("pipe_scene is not assigned in the Inspector.")
		return
	var pipe = pipe_scene.instantiate()
	pipe.position.x = screen_size.x + PIPE_DELAY
	pipe.position.y = (screen_size.y - ground_height) / 2.0 + randi_range(-PIPE_RANGE, PIPE_RANGE)
	if pipe.has_signal("hit"):
		pipe.hit.connect(bird_hit)
	if pipe.has_signal("scored"):
		pipe.scored.connect(scored)
	add_child(pipe)
	pipes.append(pipe)

func scored() -> void:
	score += 1
	_update_score_label()

func _update_score_label() -> void:
	if has_node("UI/ScoreLabel"):
		$UI/ScoreLabel.text = "SCORE : " + str(score)

func _set_game_over_ui(show_game_over: bool) -> void:
	if has_node("UI/GameOverLabel"):
		$UI/GameOverLabel.visible = show_game_over
	if has_node("UI/RestartButton"):
		$UI/RestartButton.visible = show_game_over

func check_top():
	if $Bird.position.y < 0:
		$Bird.falling = true
		stop_game()





func stop_game():
	if has_node("PipeTimer"):
		$PipeTimer.stop()
	$Bird.flying = false
	game_running = false
	game_over = true
	_set_game_over_ui(true)

func _on_ground_hit() -> void:
	$Bird.falling = false
	stop_game()

func bird_hit() -> void:
	game_running = false
	game_over = true
	$Bird.flying = false
	$Bird.falling = true
	if has_node("PipeTimer"):
		$PipeTimer.stop()
	_set_game_over_ui(true)
