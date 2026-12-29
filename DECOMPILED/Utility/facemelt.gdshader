shader_type canvas_item;
render_mode unshaded;
uniform sampler2D skull : source_color, filter_linear, repeat_disable;
uniform float phase = 0.0;
uniform float size = 0.5;

void fragment() {
    vec2 p = UV - 0.5;
    p *= max(SCREEN_PIXEL_SIZE.x, SCREEN_PIXEL_SIZE.y) / SCREEN_PIXEL_SIZE;
    float fade = smoothstep(0.0, 0.11, phase) * (1.0 - smoothstep(0.48, 1.0, phase));
    float r = length(p);
    float wave = r - (0.06 + 0.85 * phase);
    float ring = exp(-abs(wave) * 62.0) * 0.8;
    float ember = pow(max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0, 4.0);
    vec2 uv = p / (size * (0.68 + 0.32 * smoothstep(0.0, 0.2, phase))) + 0.5;
    float streak = fract(sin(floor(uv.x * 54.0) * 17.13) * 139.6);
    uv.y -= smoothstep(0.35, 1.0, phase) * (0.12 + streak * 0.48) * smoothstep(0.28, 0.85, uv.y);
    vec4 face = texture(skull, uv);
    if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
        face.a = 0.0;
    }
    float glow = min(0.85, ring + 0.44 * ember);
    vec3 fire = vec3(1.0, 0.11 + ring * 0.67, 0.025);
    COLOR = vec4(mix(fire, face.rgb, face.a), fade * max(glow, face.a * 0.92));
}
