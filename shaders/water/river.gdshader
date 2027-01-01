shader_type spatial;
render_mode unshaded, cull_disabled;
// Đồng hồ do Game Core cấp để nước cũng dừng lúc nhấn Esc.
uniform float seconds = 0.0;
uniform bool show_grid = true;
varying vec2 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	vec2 p = mod(pos,256.0);
	float wave = 0.5 + 0.25*sin(p.x*1.7+p.y*0.4+seconds) + 0.25*sin(p.y*2.2-seconds*1.3);
	vec3 base = mix(vec3(0.026,0.31,0.50),vec3(0.08,0.68,0.73),wave);
	float glint = smoothstep(0.96,1.0,cos(6.7*p.y+sin(p.x*1.4+seconds)));
	base += glint * smoothstep(0.52,0.89,wave)*0.25;
	if(show_grid) {
		vec2 d = abs(fract(pos/16.0+0.5)-0.5)*16.0;
		base = mix(vec3(1.0,0.94,0.8),base,smoothstep(0.04,0.14,min(d.x,d.y)));
	}
	ALBEDO = base;
	ALPHA = 0.88;
}
