extends SceneTree
## Renders the main scene for a few frames under xvfb-run and saves a PNG screenshot
## for automated visual QA inspection on headless Linux.
## Run with: xvfb-run -a godot --rendering-driver opengl3 --path game --script res://tests/capture_screenshot.gd

var _frames: int = 0
var _started: bool = false
var _main_instance: Node = null


func _init() -> void:
	call_deferred("_start_capture")


func _start_capture() -> void:
	var scene_path: String = OS.get_environment("SCENE_PATH")
	if scene_path.is_empty():
		scene_path = "res://scenes/apartment.tscn"
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Failed to load " + scene_path)
		quit(1)
		return
	_main_instance = packed.instantiate()
	root.add_child(_main_instance)
	_started = true


func _process(_delta: float) -> bool:
	if not _started:
		return false
	_frames += 1
	if _frames == 12:
		var out_path: String = OS.get_environment("SCREENSHOT_OUT")
		if out_path.is_empty():
			out_path = "/tmp/neon_bosphorus_frame.png"
		var img: Image = root.get_viewport().get_texture().get_image()
		if img == null or img.is_empty():
			push_error("Viewport image was empty — ensure xvfb-run is active without --headless")
			quit(1)
			return true
		var err: Error = img.save_png(out_path)
		if err != OK:
			push_error("Failed to save screenshot to " + out_path)
			quit(1)
			return true
		print("Saved QA screenshot to: ", out_path, " (", img.get_width(), "x", img.get_height(), ")")
		quit(0)
		return true
	return false
