extends RefCounted

const FONT_KANA := preload("res://art/fonts/kana_main.ttf")
const RunnerAtlas := preload("res://scripts/runner_atlas.gd")

## Cyber Tokyo Style 1 assets (all preloaded so Web export packs every file).
const NIGHT_ROAD := preload("res://art/stage/cyber_road.png")
const NIGHT_SLATE := preload("res://art/tablet/cyber_slate.png")
const NIGHT_RUNNER := RunnerAtlas.TEXTURE
const CYBER_FACADES := preload("res://art/stage/cyber_facades.png")
const CYBER_SIGNS := preload("res://art/stage/cyber_signs.png")
const CYBER_SAKURA := preload("res://art/stage/cyber_sakura.png")

const RUNNER_CELL := RunnerAtlas.CELL
const RUNNER_GRID := RunnerAtlas.GRID
const RUNNER_SOLE := RunnerAtlas.SOLE
const RUNNER := RunnerAtlas.ANIMATIONS
