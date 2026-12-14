extends RefCounted
## Shared runner sheet coordinates used by both scenes.

const TEXTURE := preload("res://art/runner/cyber_runner.png")
const CELL := Vector2(220.0, 280.0)
const GRID := Vector2i(12, 10)
const SOLE := Vector2(110.0, 276.0)
const ANIMATIONS := {
	"run": {"start": 0, "frames": 8, "fps": 12},
	"accel": {"start": 8, "frames": 8, "fps": 14},
	"idle": {"start": 16, "frames": 10, "fps": 10},
	"lane_left": {"start": 26, "frames": 14, "fps": 28, "return_frame": 4},
	"lane_right": {"start": 40, "frames": 15, "fps": 28, "return_frame": 9},
	"hit_correct": {"start": 55, "frames": 15, "fps": 28, "return_frame": 0},
	"hit_wrong": {"start": 70, "frames": 9, "fps": 24, "return_frame": 10},
	"brake": {"start": 79, "frames": 13, "fps": 20, "return_frame": 9},
	"hit_shield": {"start": 92, "frames": 17, "fps": 24, "return_frame": 11},
}
