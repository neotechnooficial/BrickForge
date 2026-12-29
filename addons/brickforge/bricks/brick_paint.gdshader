shader_type spatial;
// Paint on a model. The mesh is the surface of the model itself, so nothing floats in front of it.
render_mode blend_mix, depth_draw_never, cull_back;

uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Part of the side that the picture covers: left, top, width, height.
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
// The picture goes once around the model.
uniform bool wraps = false;

void fragment() {
	vec2 at = (UV - area.xy) / area.zw;
	vec2 step_x = dFdx(at);
	vec2 step_y = dFdy(at);
	if (wraps) {
		at.x = fract(at.x);
	}
	vec4 paint = textureGrad(art, at, step_x, step_y);
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	ALBEDO = paint.rgb;
	ALPHA = paint.a * inside.x * inside.y;
	ROUGHNESS = 0.35;
}
