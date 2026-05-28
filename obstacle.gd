extends Area3D

signal player_hit(value, is_correct, row_node, hit_obstacle)

var value: int = 0
var is_correct: bool = false

func _ready():
	connect("body_entered", Callable(self, "_on_body_entered"))
	
	var fence_img = Image.load_from_file("res://assets/UI/fence.png")
	if fence_img:
		var tex = ImageTexture.create_from_image(fence_img)
		var mat = StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		$MeshInstance3D.set_surface_override_material(0, mat)

func set_data(val: int, correct: bool):
	value = val
	is_correct = correct
	if has_node("Label3D"):
		$Label3D.text = str(value)

func _on_body_entered(body):
	if body.name == "Player":
		emit_signal("player_hit", value, is_correct, get_parent(), self)
