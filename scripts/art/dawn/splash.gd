extends SceneTree

const LOGO := "res://scenes/dawn/front/gomstalle.svg"
const SPLASH := "res://scenes/dawn/front/splash.png"
const SCALE := 0.62


func _initialize() -> void:
	var logo := Image.new()
	logo.load_svg_from_string(FileAccess.get_file_as_string(LOGO), SCALE)
	logo.convert(Image.FORMAT_RGBA8)
	var board := Image.create_empty(1920, 1080, false, Image.FORMAT_RGBA8)
	board.blit_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), (board.get_size() - logo.get_size()) / 2)
	board.save_png(SPLASH)
	quit()
