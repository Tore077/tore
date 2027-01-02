class_name WQuality
## Графика сапасы. 0 төмен, 1 орташа, 2 жоғары, 3 ең жоғары.
const NAMES := ["Төмен", "Орташа", "Жоғары", "Ең жоғары"]
static func apply(w, l: int) -> void:
	var v: Viewport = w.get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if l < 3 else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = [0.62, 0.78, 1.0, 1.25][l]
	v.fsr_sharpness = 0.35
	# MSAA қосылса, диалогта фонмен бірге адамның өзі де бұлдырап кетеді (тереңдік суреті дұрыс оқылмайды). FXAA жеткілікті
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	v.mesh_lod_threshold = 1.0
	v.positional_shadow_atlas_size = 0
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 4096][l], true)
	w.day.sun.shadow_normal_bias = [3.4, 2.4, 1.6, 1.6][l]          # кіші көлеңке картасында беті ала-құла болмасын
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][l])
	w.day.sun.directional_shadow_max_distance = [180.0, 300.0, 420.0, 600.0][l]
	w.day.sky.set_shader_parameter("steps", [14, 20, 30, 40][l])
	w.day.env.ssao_enabled = l > 0
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][l], true, 0.5, 2, 50, 300)
	w.flora.range_set([1300.0, 2000.0, 2700.0, 3600.0][l], [70.0, 92.0, 115.0, 155.0][l], [22.0, 32.0, 44.0, 62.0][l])
	w.scan.range_set([.55, .75, 1.0, 1.3][l])
	w.cover.share([0.35, 0.65, 1.0, 1.0][l])
	w.fx.quality(l)

static func reset(w) -> void:
	var v: Viewport = w.get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 1.0
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	v.positional_shadow_atlas_size = 2048
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
