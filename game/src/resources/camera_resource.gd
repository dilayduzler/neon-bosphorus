class_name CameraResource
extends Resource
## Data-driven camera gear definition for Neon Bosphorus.
## Controls manual viewfinder physics: exposure/ISO, noise, hand sway, focus sweet spot, and payout multiplier.

@export var id: StringName = &"starter_potato_cam"
@export var display_name: String = "Beat-Up Starter Cam"
@export_multiline var description: String = ""
@export var price: int = 0
@export var min_iso: int = 100
@export var max_iso: int = 1600
@export var default_iso: int = 200
@export var sensor_sensitivity: float = 0.70  # Lower = darker at night, requires higher ISO
@export var noise_factor: float = 0.75        # Higher = grainier at high ISO
@export var sway_amplitude: float = 10.0      # Hand shake radius in viewport pixels
@export var sway_speed: float = 2.4
@export var focus_sweet_width: float = 0.16   # Width of sharp focus window (0..1)
@export var payout_multiplier: float = 0.85
@export var max_raw_score: int = 52
@export var min_zoom: float = 1.0
@export var max_zoom: float = 1.4
@export var lens_softness: float = 0.55
@export var color_cast: Color = Color(0.92, 0.96, 0.88, 1.0)
