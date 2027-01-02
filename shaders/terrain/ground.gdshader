shader_type spatial;
// Vân khối tính theo tọa độ thế giới. Mặt ghép dài nhiều block tiếp tục
// dùng đúng mật độ 16 điểm mỗi cạnh và khớp với mặt ở chunk kế bên.
uniform bool show_grid = true;
varying vec3 place;
varying vec3 face;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	face = NORMAL;
}

// Nhiễu cố định theo vị trí, không đổi khi di chuyển hoặc xoay camera.
float noise_at(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x+v.y)*v.z);
}

float line_at(vec2 uv, float pitch, float width) {
	vec2 d = abs(fract(uv/pitch + 0.5) - 0.5) * pitch;
	float aa = clamp(max(fwidth(uv.x),fwidth(uv.y)),0.001,0.16);
	return 1.0 - smoothstep(width-aa*0.4,width+aa*0.6,min(d.x,d.y));
}

// Bốn ván nhỏ ghép một block. Vân gỗ nằm theo chiều dài và đinh ở hai mép.
vec3 planks(vec3 c, vec2 pix, vec2 seed) {
	float strip = floor(pix.y / 4.0);
	float row = mod(pix.y,4.0);
	float fiber = noise_at(seed+vec2(floor(pix.x/5.0),pix.y));
	c *= 0.77 + noise_at(seed+strip)*0.29 + 0.12*fiber;
	if (row == 0.0) c *= 0.76;
	if (row == 1.0) c *= 1.13;
	if (row == 2.0 && (pix.x==1.0 || pix.x==14.0) && mod(strip,2.0)==0.0)
		c = mix(c,vec3(0.09,0.047,0.025),0.8);
	return c;
}

// Viền cỏ cắt bậc, đất có sỏi và lớp rễ nằm ngay dưới mặt cỏ.
vec3 earth(vec3 base, vec2 pix, vec2 seed, float n, bool grassy) {
	float rim = 11.0+floor(noise_at(vec2(floor(pix.x/2.0),seed.y)+seed)*3.0);
	if (grassy && pix.y>=rim) return base*(pix.y==rim?0.65:1.0+0.2*n);
	vec3 soil = grassy?vec3(0.24,0.112,0.06):base;
	if (grassy && pix.y==rim-1.0) soil *= 0.68;
	return soil * (0.84+0.28*n + step(0.88,n)*0.28);
}

void fragment() {
	bool cap = abs(face.y)>0.5;
	vec2 uv = cap ? place.xz : (abs(face.x)>0.5 ? place.zy : place.xy);
	int id = int(UV.x+0.5);
	vec3 cell = floor(place-face*0.003);
	vec2 seed = cell.xz + cell.y*vec2(37.0,19.0);
	vec3 base = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) base = pow(base,vec3(2.2));
	base *= 0.91 + 0.16*noise_at(seed);
	vec2 pix = floor(fract(uv)*16.0);
	float scale = max(fwidth(uv.x),fwidth(uv.y));
	// Hòa dần các vân nhỏ ở xa để hạn chế nhấp nháy khi xem toàn cảnh.
	float detail = 1.0-smoothstep(0.034,0.14,scale);
	if (detail>0.0) {
		float n = noise_at(pix+seed*16.0);
		float cluster = noise_at(floor(pix/2.0)+seed*8.0);
		vec3 c = base;
		if (id==16 && face.y>0.5) {
			// Cọng cỏ khô thành cụm nhỏ xen lá ô liu, không thay đổi độ cao của sàn.
			float straw = noise_at(floor((pix+vec2(floor(pix.y*0.25),0.0))/vec2(2.0,4.0))+seed*8.0);
			c *= mix(vec3(0.57,0.79,0.63),vec3(1.16,1.04,0.97),straw);
			c *= 0.86+0.18*cluster+0.12*n;
			if (n>0.92) c *= vec3(1.25,1.13,0.92);
		} else if (id==1 && face.y>0.5) {
			c *= 0.86+0.21*cluster+0.08*n;
			if (n>0.93) c *= vec3(1.24,1.14,0.9);
			if (n<0.07) c *= vec3(0.65,0.8,0.72);
		} else if (id==2 || id==1 || id==16) {
			c = earth(base,pix,seed,n,(id==1 || id==16) && !cap);
		} else if (id==3) {
			float chisel = noise_at(floor(pix/vec2(4.0,2.0))+seed);
			c *= 0.73+0.27*chisel+0.21*cluster+0.06*n;
			if (n>0.95) c *= 1.21;
		} else if (id==4 || id==11 || id==12) {
			c *= 0.90+0.12*cluster+0.05*n;
			if (n>0.94) c *= id==12?1.06:1.2;
			if (n<0.04) c *= 0.75;
		} else if (id==5) {
			if (cap) {
				float ring = max(abs(pix.x-7.5),abs(pix.y-7.5));
				c *= ring>6.0?0.64:1.35+0.48*mod(floor(ring),2.0);
			} else {
				c *= 0.65+0.55*noise_at(vec2(pix.x,floor(pix.y/8.0))+seed)+0.15*n;
			}
		} else if (id==6) {
			c = planks(base,pix,seed);
		} else if (id==14) {
			// Vôi có vân mịn, giữ màu sáng trên mảng tường ghép.
			c *= 0.94+0.07*cluster+0.04*n;
		} else if (id==15) {
			// Xếp ngói so le theo hàng, dùng cùng tọa độ thế giới với lưới chunk.
			float row = floor(pix.y/4.0);
			float edge = mod(pix.x+row*4.0,8.0);
			c *= 0.78+0.14*cluster+0.09*n+0.17*mod(pix.y,4.0);
			if (edge==0.0 || mod(pix.y,4.0)==0.0) c *= 0.60;
		} else if ((id>=7 && id<=10) || id==13) {
			c *= 0.59 + cluster*0.66 + n*0.18;
			if (n>0.89) c = mix(c,vec3(0.74,0.86,0.34),0.13);
		}
		// Một nét sáng ở mép trên và gờ tối ở đáy tạo cảm giác vát cạnh.
		if (pix.y==15.0 || pix.x==0.0) c *= 1.07;
		if (pix.y==0.0 || pix.x==15.0) c *= 0.88;
		base = mix(base,c,detail);
	}
	base *= 1.0-line_at(uv,1.0,0.014)*(show_grid?0.26:0.18);
	if (show_grid) base = mix(base,vec3(1.0,0.97,0.8),line_at(uv,16.0,0.095)*0.92);
	ALBEDO = base;
	ROUGHNESS = 0.94;
}
