extends CharacterBody3D

signal player_fell

const SPEED = 50.0
const SIDE_SPEED = 30.0
const JUMP_VELOCITY = 6.0

var idle_node: Node3D

var anim_player: AnimationPlayer
var idle_anim_name = ""
var run_anim_name = ""
var jump_anim_name = ""
var fall_anim_name = ""
var respawn_anim_name = ""
var current_state = "idle"
var is_dead = false
var is_respawning = false

func _ready():
	var char_name = Global.selected_character
	if char_name == "":
		char_name = "Naruto"
		
	# Character specific scales
	var char_scales = {
		"Naruto": 250.0,
		"Sasuke": 3.5,    # Sasuke is 100x bigger than Naruto (250 / 100)
		"Obito": 90.0     # Obito is ~3.3x bigger than Naruto (250 / 3.3)
	}
	var s = char_scales.get(char_name, 1.0)
	
	# 1. Load Idle (Base Mesh)
	var idle_scene = load("res://assets/Player/" + char_name + "/Idle.fbx")
	if idle_scene:
		idle_node = idle_scene.instantiate()
		idle_node.transform = Transform3D(Vector3(-s, 0, 0), Vector3(0, s, 0), Vector3(0, 0, -s), Vector3(0, 0, 0))
		add_child(idle_node)
		_apply_textures(char_name, idle_node)
		
		anim_player = idle_node.get_node_or_null("AnimationPlayer")
		if anim_player:
			for anim in anim_player.get_animation_list():
				if anim != "RESET":
					idle_anim_name = anim
					var animation = anim_player.get_animation(anim)
					animation.loop_mode = Animation.LOOP_LINEAR
					break
					
	# 2. Load Run
	var run_scene = load("res://assets/Player/" + char_name + "/Run.fbx")
	if run_scene and anim_player:
		var run_n = run_scene.instantiate()
		var r_player = run_n.get_node_or_null("AnimationPlayer")
		if r_player:
			for anim in r_player.get_animation_list():
				if anim != "RESET":
					var run_anim = r_player.get_animation(anim).duplicate()
					run_anim.loop_mode = Animation.LOOP_LINEAR
					
					# Strip root motion (X and Z translations) so the run animation plays in-place
					# This fixes Obito teleporting if his Run.fbx was not exported 'in-place'
					for track_idx in range(run_anim.get_track_count()):
						if run_anim.track_get_type(track_idx) == Animation.TYPE_POSITION_3D:
							for key_idx in range(run_anim.track_get_key_count(track_idx)):
								var pos = run_anim.track_get_key_value(track_idx, key_idx)
								pos.x = 0
								pos.z = 0
								run_anim.track_set_key_value(track_idx, key_idx, pos)
								
					var lib = AnimationLibrary.new()
					lib.add_animation("run", run_anim)
					anim_player.add_animation_library("extra", lib)
					run_anim_name = "extra/run"
					break
		run_n.queue_free()
				
	# 3. Load Jump
	var jump_scene = load("res://assets/Player/" + char_name + "/Jumping Up.fbx")
	if jump_scene and anim_player:
		var j_node = jump_scene.instantiate()
		var j_player = j_node.get_node_or_null("AnimationPlayer")
		if j_player:
			for anim in j_player.get_animation_list():
				if anim != "RESET":
					var j_anim = j_player.get_animation(anim).duplicate()
					j_anim.loop_mode = Animation.LOOP_NONE
					var lib = AnimationLibrary.new()
					lib.add_animation("jump", j_anim)
					anim_player.add_animation_library("jump_lib", lib)
					jump_anim_name = "jump_lib/jump"
					break
		j_node.queue_free()
		
	# 4. Load Fall
	var fall_scene = load("res://assets/Player/" + char_name + "/Falling.fbx")
	if fall_scene and anim_player:
		var f_node = fall_scene.instantiate()
		var f_player = f_node.get_node_or_null("AnimationPlayer")
		if f_player:
			for anim in f_player.get_animation_list():
				if anim != "RESET":
					var f_anim = f_player.get_animation(anim).duplicate()
					f_anim.loop_mode = Animation.LOOP_LINEAR
					var lib = AnimationLibrary.new()
					lib.add_animation("fall", f_anim)
					anim_player.add_animation_library("fall_lib", lib)
					fall_anim_name = "fall_lib/fall"
					break
		f_node.queue_free()
		
	# 5. Load Respawn (Swing To Land)
	var respawn_scene = load("res://assets/Player/" + char_name + "/Swing To Land.fbx")
	if respawn_scene and anim_player:
		var r_node = respawn_scene.instantiate()
		var r_player = r_node.get_node_or_null("AnimationPlayer")
		if r_player:
			for anim in r_player.get_animation_list():
				if anim != "RESET":
					var r_anim = r_player.get_animation(anim).duplicate()
					r_anim.loop_mode = Animation.LOOP_NONE
					# Strip root motion
					for track_idx in range(r_anim.get_track_count()):
						if r_anim.track_get_type(track_idx) == Animation.TYPE_POSITION_3D:
							for key_idx in range(r_anim.track_get_key_count(track_idx)):
								var pos = r_anim.track_get_key_value(track_idx, key_idx)
								pos.x = 0
								pos.z = 0
								r_anim.track_set_key_value(track_idx, key_idx, pos)
					var lib = AnimationLibrary.new()
					lib.add_animation("respawn", r_anim)
					anim_player.add_animation_library("respawn_lib", lib)
					respawn_anim_name = "respawn_lib/respawn"
					break
		r_node.queue_free()
		
	if anim_player and idle_anim_name != "":
		anim_player.play(idle_anim_name)

func _physics_process(delta):
	if is_dead:
		velocity.y -= 15.0 * delta
		move_and_slide()
		return
		
	# Horizontal movement
	var side_input = Input.get_axis("move_left", "move_right")
	
	var direction = Vector3.ZERO
	direction.z = Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
	direction.x = side_input
	
	if direction.length() > 1.0:
		direction = direction.normalized()
	
	velocity.x = direction.x * SIDE_SPEED
	velocity.z = direction.z * SPEED
	
	# Handle jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	
	# Add gravity
	if not is_on_floor():
		velocity.y -= 15.0 * delta
	
	move_and_slide()
	
	# Smooth animation state machine and rotation
	var input_strength = direction.length()
	var is_moving = input_strength > 0.05
	
	if not is_respawning:
		if is_moving:
			# Rotate character to face movement direction
			var target_angle = atan2(velocity.x, velocity.z)
			idle_node.rotation.y = lerp_angle(idle_node.rotation.y, target_angle, 10.0 * delta)
			
			if current_state != "run":
				current_state = "run"
				if anim_player and run_anim_name != "":
					anim_player.play(run_anim_name, 0.1)
			
			# Scale animation speed dynamically based on analog input (R2 trigger)
			if anim_player and current_state == "run":
				anim_player.speed_scale = max(0.8, input_strength * 3.0)
		else:
			if current_state != "idle":
				current_state = "idle"
				if anim_player and idle_anim_name != "":
					anim_player.play(idle_anim_name, 0.25)
					anim_player.speed_scale = 1.0 # Reset speed for idle
				
	# Handle falling off the platform
	if global_position.y < -5.0 and not is_dead:
		die()

func die():
	is_dead = true
	emit_signal("player_fell")
	if anim_player and fall_anim_name != "":
		anim_player.play(fall_anim_name, 0.2)
		anim_player.speed_scale = 1.0
		
	await get_tree().create_timer(2.0).timeout
	
	global_position.y = 2.0
	global_position.x = 0.0
	velocity = Vector3.ZERO
	idle_node.rotation.y = PI # Reset rotation to face forward
	is_dead = false
	current_state = "respawn"
	
	if anim_player and respawn_anim_name != "":
		is_respawning = true
		anim_player.play(respawn_anim_name, 0.1)
		anim_player.speed_scale = 1.5
		var anim_len = anim_player.current_animation_length / 1.5
		await get_tree().create_timer(anim_len).timeout
		is_respawning = false
	else:
		current_state = "idle"

func _apply_textures(char_name: String, root_node: Node):
	if char_name == "Naruto":
		return # Naruto textures already work
		
	var tex_dir = "res://assets/Player/" + char_name + "/textures/"
	
	var mesh_instances = []
	var stack = [root_node]
	while stack.size() > 0:
		var node = stack.pop_back()
		if node is MeshInstance3D:
			mesh_instances.append(node)
		stack.append_array(node.get_children())
		
	for mi in mesh_instances:
		var mat = StandardMaterial3D.new()
		var tex_path = ""
		
		if char_name == "Sasuke":
			var mn = mi.name.to_lower()
			if "eye" in mn: tex_path = tex_dir + "sasuke_eye1_col.png"
			elif "pants" in mn: tex_path = tex_dir + "sasuke_pants_col.png"
			elif "hair" in mn: tex_path = tex_dir + "sasuke_hair_col.png"
			elif "maint" in mn: tex_path = tex_dir + "sasuke_mant_col.png"
			elif "shirt" in mn: tex_path = tex_dir + "sasuke_cloth_col.png"
			elif "scabbard" in mn or "cutter" in mn: tex_path = tex_dir + "sasuke_weapon1_col.png"
			elif "body" in mn: tex_path = tex_dir + "sasuke_body_col.png"
			else: tex_path = tex_dir + "sasuke_face_col.png"
			
		elif char_name == "Obito":
			# Obito meshes are numbered poorly, fallback to main texture
			if "eye" in mi.name.to_lower() or "3" in mi.name:
				tex_path = tex_dir + "left_eye.png"
			else:
				tex_path = tex_dir + "ntxr001.png"
				
		if tex_path != "":
			var texture = load(tex_path)
			if texture:
				mat.albedo_texture = texture
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				
				var mesh = mi.mesh
				if mesh:
					for i in range(mesh.get_surface_count()):
						mi.set_surface_override_material(i, mat)
