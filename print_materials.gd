extends SceneTree

func _init():
	for char in ["Sasuke", "Obito"]:
		print("--- " + char + " ---")
		var scene = load("res://assets/Player/" + char + "/Idle.fbx")
		if scene:
			var node = scene.instantiate()
			find_meshes(node)
		else:
			print("Failed to load")
	quit()

func find_meshes(node):
	if node is MeshInstance3D:
		var mesh = node.mesh
		if mesh:
			for i in range(mesh.get_surface_count()):
				var mat = mesh.surface_get_material(i)
				var mat_name = mat.resource_name if mat else "None"
				print("Mesh: " + node.name + ", Surface " + str(i) + ": " + mat_name)
	for child in node.get_children():
		find_meshes(child)
