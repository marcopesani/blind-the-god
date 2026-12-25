shader_type canvas_item;
// Wakes the painting up: the god's eye turns, and the light of the candles trembles.

// The middle of the eye in the picture, and half of the opening between its lids.
uniform vec2 eye = vec2(0.5);
uniform vec2 opening = vec2(0.139, 0.041);
// How far the eye turns, in parts of the picture.
uniform vec2 gaze = vec2(0.0);

void fragment() {
	float inside = 1.0 - smoothstep(0.55, 1.0, length((UV - eye) / opening));
	COLOR = texture(TEXTURE, UV - gaze * inside);
	float flame = smoothstep(0.55, 0.9, COLOR.r) * smoothstep(0.7, 0.8, UV.y);
	float own = floor(UV.x * 40.0);
	COLOR.rgb *= 1.0 + flame * 0.3 * sin(TIME * 9.0 + own * 2.1) * sin(TIME * 5.3 + own);
}
