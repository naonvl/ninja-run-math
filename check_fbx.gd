extends SceneTree

func _init():
	var scene = load("res://assets/Player/Sasuke/Idle.fbx")
	if scene:
		var node = scene.instantiate()
		print_tree(node, "")
	else:
		print("Failed to load Sasuke")
	quit()

func print_tree(node, indent):
	print(indent + node.name + " (" + node.get_class() + ")")
	for child in node.get_children():
		print_tree(child, indent + "  ")
