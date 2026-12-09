shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform bool at_top = true;
void fragment() {
    float fade = smoothstep(0.0, 1.0, at_top ? 1.0 - UV.y : UV.y);
    vec2 blur = SCREEN_PIXEL_SIZE * (3.0 * fade);
    vec3 col = texture(scene, SCREEN_UV).rgb * 0.2;
    col += texture(scene, SCREEN_UV + blur).rgb * 0.2;
    col += texture(scene, SCREEN_UV - blur).rgb * 0.2;
    col += texture(scene, SCREEN_UV + vec2(blur.x, -blur.y)).rgb * 0.2;
    col += texture(scene, SCREEN_UV + vec2(-blur.x, blur.y)).rgb * 0.2;
    COLOR = vec4(mix(col, vec3(0.035, 0.09, 0.12), fade * 0.68), fade);
}
