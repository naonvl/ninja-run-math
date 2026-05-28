extends Control

func _on_naruto_pressed():
	Global.selected_character = "Naruto"
	start_game()

func _on_obito_pressed():
	Global.selected_character = "Obito"
	start_game()

func _on_sasuke_pressed():
	Global.selected_character = "Sasuke"
	start_game()

func start_game():
	get_tree().change_scene_to_file("res://Main.tscn")
