shader_type canvas_item;

uniform vec4 outLineColor : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outLineSize : hint_range(0.0, 10.0) = 1.0;

void fragment() {
    vec2 size = vec2(outLineSize) / vec2(textureSize(TEXTURE, 0));
    vec4 tcol = texture(TEXTURE, UV);
    
    // Check neighbors for transparency to draw outline
    if (tcol.a == 0.0) {
        if (texture(TEXTURE, UV + vec2(size.x, 0.0)).a > 0.0 ||
            texture(TEXTURE, UV + vec2(-size.x, 0.0)).a > 0.0 ||
            texture(TEXTURE, UV + vec2(0.0, size.y)).a > 0.0 ||
            texture(TEXTURE, UV + vec2(0.0, -size.y)).a > 0.0) {
            tcol = outLineColor;
        }
    }
    COLOR = tcol;
}
