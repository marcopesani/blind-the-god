shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Moves, turns and fades each picture of a Cloud from the moment and the speed that it started with.

// Seconds of the storm. It starts again at 0 after WRAP seconds, because old numbers get coarse.
uniform float now;
uniform float wrap;
uniform vec2 grid = vec2(1.0);
uniform float first_frame;
// More than one: they play from birth to death.
uniform float frames = 1.0;
uniform bool frame_from_red;
uniform float gravity;
uniform float drag;
uniform float spin;
// Longer when it is faster, and turned that way.
uniform float stretch;
// 1 adds light, 0 covers what is behind.
uniform float light;
// Size at the end, as a part of the size at the start.
uniform float growth = 1.0;
// How early it fades: with 1 from the start, with a large number only at the very end.
uniform float hold = 1.6;

varying float strength;
varying vec4 tint;

vec2 turned(vec2 point, float angle) {
	return mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * point;
}

void vertex() {
	float age = mod(now - INSTANCE_CUSTOM.z, wrap);
	float part = age / max(INSTANCE_CUSTOM.w, 0.001);
	float slowed = exp(-drag * age);
	vec2 start = INSTANCE_CUSTOM.xy;
	vec2 speed = start * slowed + vec2(0.0, gravity * age);
	vec2 way = start * (drag > 0.0 ? (1.0 - slowed) / drag : age) + vec2(0.0, gravity * age * age / 2.0);
	float chance = fract(float(INSTANCE_ID) * 0.618);
	float eased = 1.0 - pow(1.0 - min(part, 1.0), 3.0);
	vec2 shape = VERTEX * COLOR.a * 100.0 * mix(1.0, growth, eased);
	if (stretch > 0.0) {
		shape.x *= 1.0 + min(5.0, length(speed) * stretch / 1000.0);
		shape = turned(shape, atan(speed.y, speed.x));
	} else if (spin > 0.0) {
		shape = turned(shape, chance * TAU + (chance - 0.5) * 2.0 * spin * age);
	}
	VERTEX = part < 1.0 ? shape + way : vec2(0.0);
	float frame = first_frame + min(floor(part * frames), frames - 1.0);
	if (frame_from_red) {
		frame += floor(COLOR.r * 32.0 + 0.5);
	}
	UV = (UV + vec2(mod(frame, grid.x), floor(frame / grid.x))) / grid;
	tint = frame_from_red ? vec4(1.0) : vec4(COLOR.rgb, 1.0);
	strength = clamp((1.0 - part) * hold, 0.0, 1.0);
}

void fragment() {
	vec4 look = texture(TEXTURE, UV);
	COLOR = vec4(look.rgb * look.a * tint.rgb, look.a * (1.0 - light)) * strength;
}
