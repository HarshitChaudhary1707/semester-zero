extends RefCounted

# Compatibility-renderer budget: keep tree geometry combined to two surfaces per tree.
const TEXTURE_SIZE := 128
const TREE_BRANCH_DEPTH := 3
const TREE_BRANCH_ANGLE := 0.57
const TREE_BRANCHES_PER_TIP := 2
const TREE_LEAVES_PER_TIP := 3
const LEAF_ALPHA_CUTOFF := 0.48
const ROCK_GRID_X := 36
const ROCK_GRID_Z := 24
const ROCK_DISPLACEMENT := 0.86
const CRACK_DEPTH := 0.27
const MOSS_BLEND := 0.43
const SHADOW_BLUR := 1.15
const SHADOW_BIAS := 0.075
const SHADOW_NORMAL_BIAS := 1.15

var bark_material: StandardMaterial3D
var leaf_material: StandardMaterial3D
var rock_albedo: Texture2D
var rock_roughness: Texture2D
var rock_normal: Texture2D
var moss_albedo: Texture2D
var moss_roughness: Texture2D
var moss_normal: Texture2D
var rock_shader: Shader
var leaf_texture: Texture2D


func _init() -> void:
	var bark_maps := _make_surface_maps("bark", 119)
	var rock_maps := _make_surface_maps("rock", 317)
	var moss_maps := _make_surface_maps("moss", 911)
	bark_material = _material_from_maps(bark_maps, 0.92)
	bark_material.uv1_triplanar = true
	bark_material.uv1_world_triplanar = true
	bark_material.uv1_scale = Vector3.ONE * 0.42
	rock_albedo = rock_maps.albedo
	rock_roughness = rock_maps.roughness
	rock_normal = rock_maps.normal
	moss_albedo = moss_maps.albedo
	moss_roughness = moss_maps.roughness
	moss_normal = moss_maps.normal
	leaf_texture = _make_leaf_texture()
	leaf_material = StandardMaterial3D.new()
	leaf_material.albedo_texture = leaf_texture
	leaf_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf_material.alpha_scissor_threshold = LEAF_ALPHA_CUTOFF
	leaf_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_material.roughness = 0.96
	leaf_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rock_shader = _make_rock_shader()


func create_tree(parent: Node3D, position: Vector3, seed: int, height: float) -> Node3D:
	var tree := Node3D.new()
	tree.name = "ProceduralNeem_%d" % seed
	parent.add_child(tree)
	tree.position = position
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips: Array[Dictionary] = []
	_grow_branch(trunk, Vector3(0, 0.10, 0), Vector3.UP, height * 0.48, height * 0.034, TREE_BRANCH_DEPTH, rng, tips)
	var trunk_instance := MeshInstance3D.new()
	trunk_instance.name = "TaperedBranches"
	trunk_instance.mesh = trunk.commit()
	trunk_instance.material_override = bark_material
	tree.add_child(trunk_instance)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tip in tips:
		for leaf_index in TREE_LEAVES_PER_TIP:
			_add_leaf_card(leaves, tip.position, tip.direction, rng, tip.radius)
	var foliage := MeshInstance3D.new()
	foliage.name = "AlphaMaskedLeaves"
	foliage.mesh = leaves.commit()
	foliage.material_override = leaf_material
	foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tree.add_child(foliage)
	return tree


func _grow_branch(
	tool: SurfaceTool,
	start: Vector3,
	direction: Vector3,
	length: float,
	radius: float,
	depth: int,
	rng: RandomNumberGenerator,
	tips: Array[Dictionary]
) -> void:
	var axis := direction.normalized()
	var end := start + axis * length
	var taper := rng.randf_range(0.56, 0.70)
	_append_tapered_segment(tool, start, end, radius, radius * taper)
	if depth <= 0:
		tips.append({"position": end, "direction": axis, "radius": radius * taper})
		return
	var pivot := start.lerp(end, rng.randf_range(0.62, 0.88))
	var count := TREE_BRANCHES_PER_TIP + rng.randi_range(0, 1)
	for branch_index in count:
		var yaw := TAU * float(branch_index) / float(count) + rng.randf_range(-0.48, 0.48)
		var tilt := TREE_BRANCH_ANGLE * rng.randf_range(0.72, 1.31)
		var side_axis := axis.cross(Vector3.UP)
		if side_axis.length_squared() < 0.001:
			side_axis = axis.cross(Vector3.RIGHT)
		side_axis = side_axis.normalized().rotated(axis, yaw)
		var next_direction := axis.rotated(side_axis, tilt).normalized()
		next_direction = next_direction.rotated(Vector3.UP, yaw * 0.31).normalized()
		next_direction.y = maxf(next_direction.y, 0.24)
		next_direction = next_direction.normalized()
		_grow_branch(
			tool,
			pivot,
			next_direction,
			length * rng.randf_range(0.62, 0.78),
			radius * rng.randf_range(0.57, 0.73),
			depth - 1,
			rng,
			tips
		)


func _append_tapered_segment(tool: SurfaceTool, start: Vector3, end: Vector3, radius_a: float, radius_b: float) -> void:
	var axis := (end - start).normalized()
	var tangent := axis.cross(Vector3.RIGHT)
	if tangent.length_squared() < 0.001:
		tangent = axis.cross(Vector3.FORWARD)
	tangent = tangent.normalized()
	var bitangent := axis.cross(tangent).normalized()
	const SIDES := 6
	for side in SIDES:
		var a0 := TAU * float(side) / float(SIDES)
		var a1 := TAU * float(side + 1) / float(SIDES)
		var n0 := (tangent * cos(a0) + bitangent * sin(a0)).normalized()
		var n1 := (tangent * cos(a1) + bitangent * sin(a1)).normalized()
		var p0 := start + n0 * radius_a
		var p1 := start + n1 * radius_a
		var p2 := end + n1 * radius_b
		var p3 := end + n0 * radius_b
		for vertex in [p0, p1, p2, p0, p2, p3]:
			tool.set_normal((vertex - start.lerp(end, 0.5)).normalized())
			tool.add_vertex(vertex)


func _add_leaf_card(tool: SurfaceTool, center: Vector3, direction: Vector3, rng: RandomNumberGenerator, branch_radius: float) -> void:
	var lean := direction.rotated(Vector3.UP, rng.randf_range(-PI, PI)).normalized()
	lean = (lean * 0.68 + Vector3.UP * 0.32).normalized()
	var side := lean.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = Vector3.RIGHT
	side = side.normalized()
	var size := rng.randf_range(1.65, 2.65) + branch_radius * 5.0
	var half_length := lean * size * 0.5
	var half_width := side * size * rng.randf_range(0.39, 0.58)
	var p0 := center - half_length
	var p1 := center - half_width
	var p2 := center + half_length
	var p3 := center + half_width
	tool.set_normal(Vector3(0, 0, 1))
	tool.set_uv(Vector2(0.5, 0))
	tool.add_vertex(p0)
	tool.set_uv(Vector2(0, 0.5))
	tool.add_vertex(p1)
	tool.set_uv(Vector2(0.5, 1))
	tool.add_vertex(p2)
	tool.set_uv(Vector2(0.5, 0))
	tool.add_vertex(p0)
	tool.set_uv(Vector2(0.5, 1))
	tool.add_vertex(p2)
	tool.set_uv(Vector2(1, 0.5))
	tool.add_vertex(p3)


func create_rock_outcrop(parent: Node3D, position: Vector3, size: Vector2, seed: int) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = ROCK_GRID_X
	plane.subdivide_depth = ROCK_GRID_Z
	var rock := MeshInstance3D.new()
	rock.name = "DisplacedRock_%d" % seed
	rock.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = rock_shader
	material.set_shader_parameter("height_map", _make_height_map(seed))
	material.set_shader_parameter("rock_albedo", rock_albedo)
	material.set_shader_parameter("rock_roughness", rock_roughness)
	material.set_shader_parameter("rock_normal", rock_normal)
	material.set_shader_parameter("moss_albedo", moss_albedo)
	material.set_shader_parameter("moss_roughness", moss_roughness)
	material.set_shader_parameter("moss_normal", moss_normal)
	material.set_shader_parameter("displacement_depth", ROCK_DISPLACEMENT)
	material.set_shader_parameter("crack_depth", CRACK_DEPTH)
	material.set_shader_parameter("moss_blend", MOSS_BLEND)
	material.set_shader_parameter("world_step", Vector2(size.x / ROCK_GRID_X, size.y / ROCK_GRID_Z))
	material.set_shader_parameter("grid_steps", Vector2(ROCK_GRID_X, ROCK_GRID_Z))
	rock.material_override = material
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(rock)
	rock.position = position
	return rock


func _make_surface_maps(kind: String, seed: int) -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.075 if kind == "bark" else 0.10
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.53
	noise.fractal_lacunarity = 2.1
	var albedo := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var roughness := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_L8)
	var normal := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var n := noise.get_noise_2d(float(x), float(y))
			var nx := noise.get_noise_2d(float(x + 1), float(y)) - noise.get_noise_2d(float(x - 1), float(y))
			var ny := noise.get_noise_2d(float(x), float(y + 1)) - noise.get_noise_2d(float(x), float(y - 1))
			var grain := 0.0
			if kind == "bark":
				grain = absf(sin(float(x) * 0.19 + noise.get_noise_2d(float(x) * 0.045, float(y) * 0.05) * 4.4))
			elif kind == "moss":
				grain = noise.get_noise_2d(float(x) * 0.22, float(y) * 0.22) * 0.24
			else:
				grain = absf(noise.get_noise_2d(float(x) * 0.31, float(y) * 0.31)) * 0.22
			var value := clampf(0.54 + n * 0.24 - grain * 0.22, 0.08, 0.93)
			var color: Color
			match kind:
				"bark": color = Color(0.20 + value * 0.38, 0.105 + value * 0.23, 0.055 + value * 0.14, 1.0)
				"moss": color = Color(0.12 + value * 0.20, 0.20 + value * 0.33, 0.055 + value * 0.10, 1.0)
				_: color = Color(0.20 + value * 0.39, 0.19 + value * 0.35, 0.16 + value * 0.30, 1.0)
			albedo.set_pixel(x, y, color)
			var rough := 0.77 if kind == "rock" else (0.96 if kind == "bark" else 0.89)
			var rough_value := rough - value * 0.13
			roughness.set_pixel(x, y, Color(rough_value, rough_value, rough_value, 1.0))
			var normal_vector := Vector3(-nx * 2.8, -ny * 2.8, 1.0).normalized()
			normal.set_pixel(x, y, Color(normal_vector.x * 0.5 + 0.5, normal_vector.y * 0.5 + 0.5, normal_vector.z * 0.5 + 0.5, 1.0))
	albedo.generate_mipmaps()
	roughness.generate_mipmaps()
	normal.generate_mipmaps(true)
	return {
		"albedo": ImageTexture.create_from_image(albedo),
		"roughness": ImageTexture.create_from_image(roughness),
		"normal": ImageTexture.create_from_image(normal),
	}


func _material_from_maps(maps: Dictionary, surface_roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = maps.albedo
	material.roughness_texture = maps.roughness
	material.normal_enabled = true
	material.normal_texture = maps.normal
	material.normal_scale = 0.42
	material.roughness = surface_roughness
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


func _make_leaf_texture() -> Texture2D:
	# A cluster per card keeps the canopy legible at driving distance.
	var image:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	image.fill(Color(.26,.42,.18,0))
	var rng:=RandomNumberGenerator.new()
	rng.seed=562
	for i in 176:
		var a:=rng.randf_range(0,TAU)
		var center:=Vector2(64,64)+Vector2.from_angle(a)*sqrt(rng.randf())*44
		var tint:=Color("254632").lerp(Color("94ae50"),rng.randf()*.7+(1-center.y/128)*.3)
		var turn:=rng.randf_range(-PI,PI)
		for x in range(-10,11):
			for y in range(-5,6):
				if absf(y)>5*cos(x*.15): continue
				var point:=Vector2i(center+Vector2(x,y).rotated(turn))
				image.set_pixelv(point,tint)
	image.generate_mipmaps(true, true, LEAF_ALPHA_CUTOFF)
	return ImageTexture.create_from_image(image)


func _make_height_map(seed: int) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.12
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.52
	noise.fractal_lacunarity = 2.0
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_L8)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var n := noise.get_noise_2d(float(x), float(y))
			var edge := minf(minf(float(x), float(TEXTURE_SIZE - 1 - x)), minf(float(y), float(TEXTURE_SIZE - 1 - y))) / 10.0
			var height := clampf(0.48 + n * 0.36 + minf(edge, 1.0) * 0.14, 0.05, 0.98)
			image.set_pixel(x, y, Color(height, height, height, 1.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _make_rock_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back;
uniform sampler2D height_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float displacement_depth = 0.86;
uniform float crack_depth = 0.27;
uniform float moss_blend = 0.43;
uniform vec2 world_step = vec2(0.15, 0.25);
uniform vec2 grid_steps = vec2(36.0, 24.0);
varying float displaced_height;
varying vec3 local_surface_normal;
float surface_y(vec2 uv) {
    float h = texture(height_map, uv).r;
    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    float edge_lift = smoothstep(0.0, 0.20, edge);
    return (h - 0.36) * displacement_depth * edge_lift - (1.0 - edge_lift) * 0.16;
}
void vertex() {
    float h = texture(height_map, UV).r;
    VERTEX.y += surface_y(UV);
    float slope_x = (surface_y(UV + vec2(1.0 / grid_steps.x, 0.0)) - surface_y(UV - vec2(1.0 / grid_steps.x, 0.0))) / (2.0 * world_step.x);
    float slope_z = (surface_y(UV + vec2(0.0, 1.0 / grid_steps.y)) - surface_y(UV - vec2(0.0, 1.0 / grid_steps.y))) / (2.0 * world_step.y);
    NORMAL = normalize(vec3(-slope_x, 1.0, -slope_z));
    displaced_height = h;
    local_surface_normal = NORMAL;
}
float crack_field(vec2 uv) {
    vec2 p = uv * vec2(15.0, 11.0);
    float warp = sin(p.y * 1.8 + sin(p.x * 0.55) * 1.3);
    return abs(sin(p.x * 0.77 + warp * 0.44 + p.y * 0.08));
}
void fragment() {
    vec2 tiled_uv = UV * vec2(3.2, 2.1);
    vec3 rock = texture(rock_albedo, tiled_uv).rgb;
    vec3 moss = texture(moss_albedo, tiled_uv * 1.65).rgb;
    float crack = 1.0 - smoothstep(0.025, 0.115, crack_field(UV));
    float upward = smoothstep(0.20, 0.82, normalize(local_surface_normal).y);
    float moss_patch = smoothstep(0.46, 0.79, texture(moss_albedo, tiled_uv * 1.65).g);
    float moss_mask = moss_patch * upward * smoothstep(0.36, 0.77, displaced_height) * moss_blend;
    ALBEDO = mix(rock * (1.0 - crack * crack_depth), moss, moss_mask);
    ROUGHNESS = mix(texture(rock_roughness, tiled_uv).r, texture(moss_roughness, tiled_uv * 1.65).r, moss_mask);
    NORMAL_MAP = mix(texture(rock_normal, tiled_uv).rgb, texture(moss_normal, tiled_uv * 1.65).rgb, moss_mask);
    AO = 1.0 - crack * 0.30;
}
"""
	return shader
