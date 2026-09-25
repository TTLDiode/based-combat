shader_type canvas_item;

// Placeholder-art workhorse: hit flash, palette tint, and a pixel-chunky
// dissolve — all driven from EnemyJuice. Lets one drawn frame cover damage
// reaction, morale states, and death without any extra sprite work.

// ── Hit flash ────────────────────────────────────────
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4  flash_color : source_color = vec4(1.0, 0.85, 0.85, 1.0);

// ── Identity tint (differentiates enemies sharing one sheet) ──
uniform vec4  tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float desaturate : hint_range(0.0, 1.0) = 0.0;

// ── Dissolve (death) ─────────────────────────────────
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4  dissolve_edge_color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float dissolve_edge_width : hint_range(0.0, 0.5) = 0.12;
// Dissolve in blocks this many source pixels wide, so it reads as pixel art
// rather than smooth noise.
uniform float dissolve_block : hint_range(1.0, 16.0) = 3.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);

	// Quantize to a block grid in source-pixel space so the dissolve is chunky.
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float n = hash12(floor(px / dissolve_block));

	if (dissolve_amount > 0.0) {
		if (n < dissolve_amount) {
			discard;
		}
		// Burning edge just ahead of the dissolve front.
		if (n < dissolve_amount + dissolve_edge_width) {
			col.rgb = mix(col.rgb, dissolve_edge_color.rgb, dissolve_edge_color.a);
		}
	}

	col.rgb *= tint.rgb;

	if (desaturate > 0.0) {
		float g = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		col.rgb = mix(col.rgb, vec3(g), desaturate);
	}

	// Flash last so it reads over tint and desaturation.
	col.rgb = mix(col.rgb, flash_color.rgb, flash_amount);

	COLOR = col;
}
