extends Node

@export var pipe_scene: PackedScene

var game_running: bool = false
var game_over: bool = false
var scroll: int = 0
var score: int = 0
const SCROLL_SPEED: int = 4
var screen_size: Vector2i
var ground_height: int
var pipes: Array = []
const PIPE_DELAY: int = 100
const PIPE_RANGE: int = 200

func _ready() -> void:
	screen_size = get_window().size
	if has_node("Ground") and $Ground.has_node("Sprite2D") and $Ground/Sprite2D.texture:
		ground_height = $Ground/Sprite2D.texture.get_height()
	new_game()

func new_game() -> void:
	game_running = false
	game_over = false
	scroll = 0
	score = 0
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
		if scroll >= screen_size.x:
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
	add_child(pipe)
	pipes.append(pipe)

func bird_hit() -> void:
	game_running = false
	game_over = true
	$Bird.flying = false
	$Bird.falling = true
	if has_node("PipeTimer"):
		$PipeTimer.stop()
