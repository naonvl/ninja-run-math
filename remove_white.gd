@tool
extends SceneTree

func _init():
	var img_path = "res://fence_temp.jpg"
	var img = Image.load_from_file(img_path)
	if img == null:
		print("Failed to load original fence image")
		quit()
		return
		
	img.convert(Image.FORMAT_RGBA8)
	
	# Make white pixels transparent
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c = img.get_pixel(x, y)
			# If it's bright/whiteish, make it transparent
			if c.r > 0.85 and c.g > 0.85 and c.b > 0.85:
				c.a = 0.0
			img.set_pixel(x, y, c)
			
	var err = img.save_png("res://assets/UI/fence.png")
	if err == OK:
		print("Successfully saved fence.png with transparency")
	else:
		print("Failed to save png")
	quit()
