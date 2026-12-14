extends RefCounted
## Modular 3D Cyber Tokyo street: continuous wet-neon roadway + object-pooled
## orthographic storefront chunks, protruding neon signs, streetlamps & sakura.

const CHUNK_LEN := 12.0
const CHUNK_COUNT := 9
const BAY_COUNT := 2
const BAY_LEN := CHUNK_LEN / BAY_COUNT

const ROAD_SHADER = preload("res://shaders/cyber_road_3d.gdshader")
const BLDG_SHADER = preload("res://shaders/cyber_building_3d.gdshader")

var root: Node3D
var road_mesh: MeshInstance3D
var road_mat: ShaderMaterial
var theme_mats: Array[ShaderMaterial] = []
var chunks: Array = []
var world_travel := 0.0


func build(parent: Node3D, lane_w: float, facades_tex: Texture2D, signs_tex: Texture2D, sakura_tex: Texture2D) -> void:
	theme_mats.clear()
	root = Node3D.new()
	root.name = "CyberStreet3D"
	parent.add_child(root)

	# 1. Continuous wet-neon 3-lane road & sidewalk plane
	road_mesh = MeshInstance3D.new()
	road_mesh.name = "CyberRoadFloor"
	var pm := PlaneMesh.new()
	pm.size = Vector2(24.0, 130.0)
	road_mesh.mesh = pm
	road_mat = ShaderMaterial.new()
	road_mat.shader = ROAD_SHADER
	road_mat.set_shader_parameter("lane_w", lane_w)
	road_mat.set_shader_parameter("travel_m", 0.0)
	road_mesh.material_override = road_mat
	road_mesh.position = Vector3(0.0, -0.015, -48.0)
	root.add_child(road_mesh)

	# 2. Pooled modular 3D street chunks (total 96m deep, zero pop-in behind fog)
	var wall_quad := QuadMesh.new()
	wall_quad.size = Vector2(BAY_LEN, 11.4)
	wall_quad.center_offset.y = wall_quad.size.y * 0.5

	var cap_quad := QuadMesh.new()
	cap_quad.size = Vector2(3.6, 11.4)
	cap_quad.center_offset.y = cap_quad.size.y * 0.5

	var sign_vert_quad := QuadMesh.new()
	sign_vert_quad.size = Vector2(1.05, 2.25)

	var sign_wide_quad := QuadMesh.new()
	sign_wide_quad.size = Vector2(1.95, 1.05)

	var sakura_quad := QuadMesh.new()
	sakura_quad.size = Vector2(3.4, 3.4)
	sakura_quad.center_offset.y = sakura_quad.size.y * 0.5

	var pole_mesh := BoxMesh.new()
	pole_mesh.size = Vector3(0.11, 4.4, 0.11)
	var pole_mat := ShaderMaterial.new()
	pole_mat.shader = BLDG_SHADER
	pole_mat.set_shader_parameter("tex", facades_tex)
	pole_mat.set_shader_parameter("atlas_rect", Vector4(0.02, 0.02, 0.04, 0.04))
	pole_mat.set_shader_parameter("brightness", 0.7)

	var lamp_head_mesh := BoxMesh.new()
	lamp_head_mesh.size = Vector3(0.65, 0.14, 0.22)

	for c_idx in CHUNK_COUNT:
		var chunk := Node3D.new()
		chunk.name = "StreetChunk_%d" % c_idx
		root.add_child(chunk)

		for side in [-1.0, 1.0]:
			var wall_x: float = side * 4.95
			for bay in BAY_COUNT:
				var f_idx: int = (c_idx * 3 + bay + (1 if side > 0.0 else 0)) % 4
				var bldg := MeshInstance3D.new()
				bldg.mesh = wall_quad
				var bmat := ShaderMaterial.new()
				bmat.shader = BLDG_SHADER
				bmat.set_shader_parameter("tex", facades_tex)
				bmat.set_shader_parameter("atlas_rect", Vector4(float(f_idx) * 0.25, 0.0, 0.25, 1.0))
				bmat.set_shader_parameter("brightness", 0.82)
				theme_mats.append(bmat)
				bldg.material_override = bmat
				bldg.position = Vector3(wall_x, 0.0, -(bay + 0.5) * BAY_LEN)
				bldg.rotation.y = PI * 0.5 if side < 0.0 else -PI * 0.5
				# Subtle height variation between bays
				var h_scale := 0.94 + float((c_idx + bay) % 3) * 0.08
				bldg.scale = Vector3(1.0, h_scale, 1.0)
				chunk.add_child(bldg)

				# Outer dark corner return / backdrop wall for wider landscape view
				if bay == 0:
					var cap := MeshInstance3D.new()
					cap.mesh = cap_quad
					var cmat := ShaderMaterial.new()
					cmat.shader = BLDG_SHADER
					cmat.set_shader_parameter("tex", facades_tex)
					cmat.set_shader_parameter("atlas_rect", Vector4(float((f_idx + 2) % 4) * 0.25, 0.0, 0.25, 1.0))
					cmat.set_shader_parameter("brightness", 0.72)
					theme_mats.append(cmat)
					cap.material_override = cmat
					cap.position = Vector3(side * 6.55, 0.0, -0.05)
					cap.scale = Vector3(1.0, h_scale, 1.0)
					chunk.add_child(cap)

			# Protruding glowing neon sign sticking out over sidewalk
			var s_idx: int = (c_idx * 2 + (0 if side < 0.0 else 3)) % 8
			var is_vert: bool = s_idx < 4
			var sign_mi := MeshInstance3D.new()
			sign_mi.mesh = sign_vert_quad if is_vert else sign_wide_quad
			var smat := ShaderMaterial.new()
			smat.shader = BLDG_SHADER
			smat.set_shader_parameter("tex", signs_tex)
			var col_i: int = s_idx % 4
			@warning_ignore("integer_division")
			var row_i: int = s_idx / 4
			smat.set_shader_parameter("atlas_rect", Vector4(col_i * 0.25, row_i * 0.5, 0.25, 0.5))
			smat.set_shader_parameter("brightness", 1.02)
			theme_mats.append(smat)
			sign_mi.material_override = smat
			sign_mi.position = Vector3(side * 3.92, 5.15 if is_vert else 4.65, -CHUNK_LEN * (0.28 if side < 0.0 else 0.72))
			chunk.add_child(sign_mi)

			# Streetlamp or Night Sakura tree on sidewalk edge
			if (c_idx + (1 if side > 0.0 else 0)) % 2 == 0:
				var sak := MeshInstance3D.new()
				sak.mesh = sakura_quad
				var kmat := ShaderMaterial.new()
				kmat.shader = BLDG_SHADER
				kmat.set_shader_parameter("tex", sakura_tex)
				kmat.set_shader_parameter("brightness", 0.92)
				theme_mats.append(kmat)
				sak.material_override = kmat
				sak.position = Vector3(side * 4.22, 0.0, -CHUNK_LEN * 0.75)
				chunk.add_child(sak)
			else:
				var lamp := MeshInstance3D.new()
				lamp.mesh = pole_mesh
				lamp.material_override = pole_mat
				lamp.position = Vector3(side * 3.85, 2.2, -CHUNK_LEN * 0.48)
				chunk.add_child(lamp)

				var head := MeshInstance3D.new()
				head.mesh = lamp_head_mesh
				var hmat := ShaderMaterial.new()
				hmat.shader = BLDG_SHADER
				hmat.set_shader_parameter("tex", signs_tex)
				hmat.set_shader_parameter("atlas_rect", Vector4(0.06 if side < 0.0 else 0.56, 0.10, 0.04, 0.04))
				hmat.set_shader_parameter("brightness", 1.4)
				theme_mats.append(hmat)
				head.material_override = hmat
				head.position = Vector3(side * 3.60, 4.38, -CHUNK_LEN * 0.48)
				chunk.add_child(head)

		chunks.append({"node": chunk, "index": c_idx})

	update(0.0)


func update(scene_travel: float) -> void:
	if root == null:
		return
	world_travel = scene_travel
	# Move floor plane smoothly with camera; world_pos.z keeps road texture 1:1 locked
	road_mesh.position.z = -scene_travel - 48.0
	road_mat.set_shader_parameter("travel_m", scene_travel)

	# Keep every chunk bolted to its persistent world slot until it passes behind camera,
	# then advance ONLY that single chunk by CHUNK_COUNT slots into the distant fog.
	var span := float(CHUNK_COUNT) * CHUNK_LEN
	for i in chunks.size():
		var c: Dictionary = chunks[i]
		var k := maxi(0, int(ceil((scene_travel - float(i + 1) * CHUNK_LEN) / span)))
		var slot := (i - 1) + k * CHUNK_COUNT
		(c.node as Node3D).position.z = -float(slot) * CHUNK_LEN

func apply_theme(theme: Dictionary) -> void:
	if road_mat != null:
		road_mat.set_shader_parameter("fog_color", theme.get("fog", Color(0.055, 0.082, 0.22)))
		road_mat.set_shader_parameter("road_tint", theme.get("road", Color(0.032, 0.042, 0.095)))
		road_mat.set_shader_parameter("left_neon", theme.get("left_neon", Color(0.08, 0.92, 1.0)))
		road_mat.set_shader_parameter("right_neon", theme.get("right_neon", Color(1.0, 0.25, 0.68)))
		road_mat.set_shader_parameter("center_neon", theme.get("center_neon", Color(0.22, 0.58, 1.0)))
	for mat in theme_mats:
		if is_instance_valid(mat):
			mat.set_shader_parameter("fog_color", theme.get("fog", Color(0.055, 0.082, 0.22)))
			mat.set_shader_parameter("tint_color", theme.get("bld_tint", Color(1.0, 1.0, 1.0)))


func set_effects(player_x_world: float, fever_mix: float, dash_mix: float) -> void:
	if road_mat == null:
		return
	road_mat.set_shader_parameter("player_lane_x", player_x_world)
	road_mat.set_shader_parameter("fever_mix", fever_mix)
	road_mat.set_shader_parameter("dash_mix", dash_mix)
