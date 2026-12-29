shader_type spatial;
// Draws the gaps between bricks on large blocks. Works in model space, so it needs no texture.

uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 half_size = vec3(1.0);
varying vec3 place;
varying vec3 side;

void vertex() {
	place = VERTEX + half_size;
	side = NORMAL;
}

float gap(float value, float width) {
	float edge = min(fract(value), 1.0 - fract(value));
	return 1.0 - smoothstep(width * 0.5, width, edge / max(fwidth(value), 0.0005) * 0.02);
}

void fragment() {
	vec3 color = tint.rgb;
	float line = 0.0;
	float shade = 0.0;
	if (abs(side.y) < 0.5) {
		float along = abs(side.x) > 0.5 ? place.z : place.x;
		float row = floor(place.y / 0.48 + 0.001);
		float column = along / 1.6 + mod(row, 2.0) * 0.5;
		line = max(gap(place.y / 0.48, 0.03), gap(column, 0.03));
		shade = fract(sin(dot(vec2(row, floor(column)), vec2(12.98, 78.23))) * 43758.5);
	} else {
		vec2 cell = place.xz / vec2(3.2, 1.6);
		line = max(gap(cell.x, 0.03), gap(cell.y, 0.03)) * 0.7;
		shade = fract(sin(dot(floor(cell), vec2(12.98, 78.23))) * 43758.5);
	}
	float near = 1.0 - smoothstep(25.0, 60.0, length(VERTEX));
	ALBEDO = color * (1.0 - line * 0.35 * near) * (0.95 + shade * 0.08);
	ROUGHNESS = 0.35;
}
