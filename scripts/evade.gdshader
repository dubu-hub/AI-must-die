shader_type canvas_item;
uniform float strength = 0.;
uniform vec4 glow : source_color = vec4(.7,.85,1.,1.);
varying vec4 vertex_tint;
void vertex(){vertex_tint=COLOR;}
void fragment(){
    vec4 p = texture(TEXTURE, UV);
    if(strength>0.) {
    vec2 step_uv = TEXTURE_PIXEL_SIZE * 3.;
    float edge = max(max(texture(TEXTURE,UV+vec2(step_uv.x,0.)).a,texture(TEXTURE,UV-vec2(step_uv.x,0.)).a),max(texture(TEXTURE,UV+vec2(0.,step_uv.y)).a,texture(TEXTURE,UV-vec2(0.,step_uv.y)).a));
    vec4 tint = vertex_tint;
    COLOR = vec4(mix(glow.rgb,p.rgb,p.a),max(p.a,edge*strength))*tint;
    } else { COLOR = p * vertex_tint; }
}

