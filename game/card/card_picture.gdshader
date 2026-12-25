shader_type canvas_item;
// The picture of a card. What the blood does not reach yet is dark. The picture of a rite is round.

instance uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0); // part of the sheet: left, top, width, height
instance uniform float fill = 1.0;
instance uniform bool is_round = false;

void fragment() {
	vec2 at = (UV - region.xy) / region.zw;
	if (1.0 - at.y > fill) {
		COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)) * 0.42);
	}
	if (is_round) {
		COLOR.a *= smoothstep(0.48, 0.47, distance(at, vec2(0.5)));
	}
}
