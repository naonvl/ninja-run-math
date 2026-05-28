extends Node3D

@onready var player = $Player
@onready var spawner = $ObstacleSpawner
@onready var problem_label = $HUD/TopUI/ProblemLabel
@onready var score_label = $HUD/BottomUI/HBoxContainer/ScoreContainer/ScoreLabel
@onready var profile_rect = $HUD/BottomUI/HBoxContainer/ProfileRect
@onready var floor_node = $Floor

var obstacle_scene = preload("res://Obstacle.tscn")

var score: int = 0
var last_spawn_z: float = 0.0
var spawn_distance: float = 60.0 # Spawn every 60 meters (1.5x further)

var active_rows = []

func _ready():
	# Load Ninja Scroll Background robustly
	var scroll_img = Image.load_from_file("res://assets/UI/ninja_scroll.png")
	if scroll_img:
		$HUD/TopUI/ScrollBg.texture = ImageTexture.create_from_image(scroll_img)
		
	var char_name = Global.selected_character
	if char_name == "": char_name = "Naruto"
	
	# Load score from Global so session continues
	score = Global.score
	
	# Load Profile Picture robustly
	var profile_img = Image.load_from_file("res://assets/UI/profile_" + char_name.to_lower() + ".png")
	if profile_img:
		profile_rect.texture = ImageTexture.create_from_image(profile_img)
		
	update_score_ui()
	
	# Add a Change Character button
	var menu_btn = Button.new()
	menu_btn.text = "Change Character"
	menu_btn.position = Vector2(20, 20)
	menu_btn.add_theme_font_size_override("font_size", 32)
	menu_btn.connect("pressed", Callable(self, "_on_menu_pressed"))
	$HUD.add_child(menu_btn)
	
	# Connect fall signal
	player.connect("player_fell", Callable(self, "_on_player_fell"))
	
	# Spawn initial obstacle
	spawn_obstacles(player.global_position.z - 60.0)

func _on_menu_pressed():
	# Save score and return to Menu
	Global.score = score
	get_tree().change_scene_to_file("res://MainMenu.tscn")

func _process(delta):
	# Make the floor truly endless by shifting it to stay under the player
	# Shift by an even number (e.g., 50) to keep the shader checkerboard perfectly aligned
	if player.global_position.z < floor_node.global_position.z - 50.0:
		floor_node.global_position.z -= 50.0
		
	# Keep spawning obstacles ahead of the player (up to 120 meters ahead)
	while last_spawn_z > player.global_position.z - 120.0:
		spawn_obstacles(last_spawn_z - spawn_distance)
		
	# Find the closest active row in front of the player to update the UI
	var closest_dist = 99999.0
	var closest_text = ""
	
	var i = active_rows.size() - 1
	while i >= 0:
		if not is_instance_valid(active_rows[i].node):
			active_rows.remove_at(i)
		else:
			# The row is ahead of the player if player.z > row.z
			var dist = player.global_position.z - active_rows[i].z
			
			# Clean up missed rows behind the player
			if dist < -20.0:
				active_rows[i].node.queue_free()
				active_rows.remove_at(i)
			elif dist > -5.0 and dist < closest_dist:
				closest_dist = dist
				closest_text = active_rows[i].text
		i -= 1
		

		
	if closest_text != "":
		problem_label.text = closest_text

func update_score_ui():
	score_label.text = "Score: " + str(score)

func spawn_obstacles(z_pos: float):
	last_spawn_z = z_pos
	
	# Generate math problem
	var a = randi() % 10 + 1
	var b = randi() % 10 + 1
	var correct_answer = a + b
	
	var problem_text = str(a) + " + " + str(b) + " = ?"
	
	# Generate answers
	var answers = [correct_answer, correct_answer + (randi() % 5 + 1), correct_answer - (randi() % 5 + 1)]
	
	# Make sure no negative answers and no duplicates
	if answers[2] < 0: answers[2] += 10
	if answers[1] == answers[0]: answers[1] += 1
	if answers[2] == answers[0]: answers[2] -= 1
	if answers[1] == answers[2]: answers[1] += 2
	
	answers.shuffle()
	
	# Create a parent node for the row
	var row = Node3D.new()
	row.position.z = z_pos
	spawner.add_child(row)
	
	active_rows.append({
		"z": z_pos,
		"text": problem_text,
		"node": row
	})
	
	# Positions for left, middle, right (x offsets)
	var x_positions = [-6.5, 0.0, 6.5]
	
	for i in range(3):
		var obs = obstacle_scene.instantiate()
		var is_correct = (answers[i] == correct_answer)
		
		row.add_child(obs)
		obs.position.x = x_positions[i]
		obs.set_data(answers[i], is_correct)
		obs.connect("player_hit", Callable(self, "_on_obstacle_hit"))

func _on_obstacle_hit(value: int, is_correct: bool, row_node: Node3D, hit_obstacle: Node3D = null):
	if is_correct:
		score += 10
		show_floating_text("BENAR! +10", Color.GREEN)
		flash_screen(Color(0.2, 1.0, 0.2, 0.4))
	else:
		score -= 5
		show_floating_text("SALAH! -5", Color.RED)
		flash_screen(Color(1.0, 0.2, 0.2, 0.4))
		
	Global.score = score
	update_score_ui()
	
	if hit_obstacle:
		var particles = CPUParticles3D.new()
		var mesh = BoxMesh.new()
		mesh.size = Vector3(0.5, 0.5, 0.5)
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.6, 0.4, 0.2)
		mesh.material = mat
		particles.mesh = mesh
		particles.emitting = false
		particles.one_shot = true
		particles.explosiveness = 0.9
		particles.lifetime = 0.6
		particles.amount = 20
		particles.direction = Vector3(0, 1, 1)
		particles.spread = 45.0
		particles.initial_velocity_min = 10.0
		particles.initial_velocity_max = 15.0
		particles.scale_amount_min = 0.5
		particles.scale_amount_max = 1.0
		particles.global_position = hit_obstacle.global_position + Vector3(0, 2, 0)
		add_child(particles)
		particles.emitting = true
		get_tree().create_timer(1.0).timeout.connect(particles.queue_free)
	
	# Destroy the row so player only hits one
	if is_instance_valid(row_node):
		row_node.queue_free()

func _on_player_fell():
	score -= 10
	show_floating_text("JATUH! -10", Color.RED)
	flash_screen(Color(1.0, 0.0, 0.0, 0.5))
	update_score_ui()

func show_floating_text(text: String, color: Color):
	var label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 16)
	label.add_theme_font_size_override("font_size", 80)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.anchor_top = 0.5
	label.anchor_bottom = 0.5
	
	label.offset_left = -300
	label.offset_right = 300
	label.offset_top = -50
	label.offset_bottom = 50
	
	$HUD.add_child(label)
	
	var tween = create_tween()
	tween.tween_property(label, "position:y", label.position.y - 150.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(label.queue_free)

func flash_screen(color: Color):
	var rect = ColorRect.new()
	rect.color = color
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Put it behind everything but HUD is a CanvasLayer, so it just draws on top of 3D
	$HUD.add_child(rect)
	# Push it to back of HUD so it doesn't cover UI
	$HUD.move_child(rect, 0)
	
	var tween = create_tween()
	tween.tween_property(rect, "modulate:a", 0.0, 0.3)
	tween.tween_callback(rect.queue_free)
