shader_type canvas_item;
// The enemy sprite, plus a thin red outline ("glint") while a teleport would
// slash him. `glint` 0..1 fades it in and out; the node's modulate (his
// death fade) still applies.

#include "res://shaders/accent.gdshaderinc"

uniform vec4 outline_color : source_color = vec4(1.0, 0.15, 0.2, 1.0);
uniform float glint = 0.0;
// Struck: his body flashes white (1), for the art without a white take-hit frame.
uniform float flash = 0.0;
// Knights draw their slash arc (the pure white pixels) behind their body:
// 0 = everything, 1 = all but the arc (the body, in front), 2 = only the arc.
uniform int white_part = 0;
// The teleporters' slashes: a thicker outline (pixels of the art) and the white
// arc tinted toward the outline colour (0..1, faded with `glint`).
uniform int outline_px = 1;
uniform float arc_tint = 0.0;
// (The Shadow) a soft pale aura round her body, so she reads against the dark:
// its colour (alpha 0 = none) and reach (pixels of the art).
uniform vec4 aura_color = vec4(0.0);
uniform float aura_px = 2.5;

varying vec4 tint;

// (The Shadow) her arc isn't pure white: a pinkish white edged in dark red
// (tools/build_shadow_sprites.py). With this on, those count as arc too.
uniform bool shadow_arc = false;

bool near(vec3 a, vec3 b) {
	return all(lessThan(abs(a - b), vec3(0.006)));
}

bool is_arc(vec4 c) {
	if (c.a <= 0.0) {
		return false;
	}
	if (c.r > 0.999 && c.g > 0.999 && c.b > 0.999) {
		return true;
	}
	return shadow_arc && (near(c.rgb, vec3(1.0, 248.0, 248.0) / vec3(1.0, 255.0, 255.0)) || near(c.rgb, vec3(120.0, 0.0, 14.0) / 255.0));
}

// A neighbour's alpha for the outline, counting only the part this sprite
// draws: his body hugs his body, the arc copy outlines the arc.
float part_alpha(vec4 c) {
	if (white_part == 1 && is_arc(c)) {
		return 0.0;
	}
	if (white_part == 2 && !is_arc(c)) {
		return 0.0;
	}
	return c.a;
}


void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	bool arc = is_arc(c);
	if (white_part == 2 && arc) {
		COLOR = mix(c, vec4(accent(outline_color.rgb, SCREEN_UV.x), c.a), arc_tint * glint) * tint;
	} else if (white_part != 2 && c.a > 0.0 && !(white_part == 1 && arc)) {
		COLOR = vec4(mix(c.rgb, vec3(1.0), flash), c.a) * tint;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float n = part_alpha(texture(TEXTURE, UV + vec2(px.x, 0.0))) + part_alpha(texture(TEXTURE, UV - vec2(px.x, 0.0)))
			+ part_alpha(texture(TEXTURE, UV + vec2(0.0, px.y))) + part_alpha(texture(TEXTURE, UV - vec2(0.0, px.y)));
		if (outline_px > 1 && glint > 0.0) {
			for (int dy = -3; dy <= 3; dy++) {
				for (int dx = -3; dx <= 3; dx++) {
					if (dx * dx + dy * dy <= outline_px * outline_px) {
						n += part_alpha(texture(TEXTURE, UV + vec2(float(dx) * px.x, float(dy) * px.y)));
					}
				}
			}
		}
		float shimmer = 0.8 + 0.2 * sin(TIME * 9.0);
		float a = n > 0.0 ? outline_color.a * glint * shimmer * tint.a : 0.0;
		vec4 outline = vec4(accent(outline_color.rgb, SCREEN_UV.x), a);   // her colour (the knight's green stays)
		if (aura_color.a > 0.0 && a < 1.0) {
			float d = 0.0;
			for (int dy = -4; dy <= 4; dy++) {
				for (int dx = -4; dx <= 4; dx++) {
					float r2 = float(dx * dx + dy * dy);
					if (r2 <= aura_px * aura_px) {
						float s = part_alpha(texture(TEXTURE, UV + vec2(float(dx) * px.x, float(dy) * px.y)));
						d = max(d, s * (1.0 - sqrt(r2) / (aura_px + 1.0)));
					}
				}
			}
			vec4 aura = vec4(aura_color.rgb, aura_color.a * d * tint.a);
			outline = mix(aura, outline, a);
		}
		COLOR = outline;
	}
}
