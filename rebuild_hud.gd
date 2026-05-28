@tool
extends SceneTree

func _init():
	var scene_path = "res://Main.tscn"
	var packed_scene = load(scene_path)
	if packed_scene == null:
		print("Failed to load scene")
		quit()
		return
		
	var root = packed_scene.instantiate()
	var hud = root.get_node("HUD")
	if hud == null:
		print("HUD not found")
		quit()
		return
		
	# Remove old HUD children
	for child in hud.get_children():
		hud.remove_child(child)
		child.queue_free()
		
	# Create TopUI
	var top_ui = Control.new()
	top_ui.name = "TopUI"
	top_ui.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_ui.offset_bottom = 250
	hud.add_child(top_ui)
	top_ui.owner = root
	
	var scroll_bg = TextureRect.new()
	scroll_bg.name = "ScrollBg"
	scroll_bg.texture = load("res://assets/UI/ninja_scroll.png")
	scroll_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scroll_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	scroll_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	top_ui.add_child(scroll_bg)
	scroll_bg.owner = root
	
	var prob_label = Label.new()
	prob_label.name = "ProblemLabel"
	prob_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	prob_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prob_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prob_label.add_theme_font_size_override("font_size", 80)
	prob_label.add_theme_color_override("font_color", Color(0.1, 0.1, 0.1))
	prob_label.text = "1 + 1 = ?"
	top_ui.add_child(prob_label)
	prob_label.owner = root
	
	# Create BottomUI
	var bottom_ui = Control.new()
	bottom_ui.name = "BottomUI"
	bottom_ui.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_ui.offset_top = -200
	hud.add_child(bottom_ui)
	bottom_ui.owner = root
	
	var hbox = HBoxContainer.new()
	hbox.name = "HBoxContainer"
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 40
	hbox.offset_right = -40
	hbox.offset_bottom = -40
	hbox.add_theme_constant_override("separation", 30)
	bottom_ui.add_child(hbox)
	hbox.owner = root
	
	var profile = TextureRect.new()
	profile.name = "ProfileRect"
	profile.texture = load("res://assets/UI/profile_naruto.png")
	profile.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	profile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(profile)
	profile.owner = root
	
	var score_cont = VBoxContainer.new()
	score_cont.name = "ScoreContainer"
	score_cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_cont.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(score_cont)
	score_cont.owner = root
	
	var score_label = Label.new()
	score_label.name = "ScoreLabel"
	score_label.add_theme_font_size_override("font_size", 70)
	score_label.add_theme_color_override("font_color", Color(1, 1, 1))
	score_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	score_label.add_theme_constant_override("outline_size", 15)
	score_label.text = "Score: 0"
	score_cont.add_child(score_label)
	score_label.owner = root
	
	var pack = PackedScene.new()
	pack.pack(root)
	ResourceSaver.save(pack, scene_path)
	print("Successfully updated HUD")
	quit()
