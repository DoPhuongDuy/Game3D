shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Lớp màu chỉ hiện ở phần người bị địa hình che. Bản đồ độ sâu của Forward+
// chứa cả nhân vật nên đo theo tâm người, chừa bán kính đủ cho cả mũ và giày.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 actor_center;
uniform vec4 ink : source_color = vec4(1.0, 0.76, 0.30, 1.0);
varying float front_z;

void vertex() {
	front_z = (VIEW_MATRIX * vec4(actor_center, 1.0)).z + 1.25;
}

void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec4 near_point = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	if (near_point.z / near_point.w <= front_z) discard;
	ALBEDO = ink.rgb;
	ALPHA = 0.68;
}
