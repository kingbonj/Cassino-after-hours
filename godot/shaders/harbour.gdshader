shader_type canvas_item;
render_mode unshaded;

// Coordinates follow the painting through the TextureRect's aspect-cover crop.
float hash(vec2 cell) {
	vec3 h = fract(vec3(cell.xyx) * .1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell), hash(cell+vec2(1,0)), f.x),
		mix(hash(cell+vec2(0,1)), hash(cell+vec2(1)), f.x), f.y);
}

float glow(vec2 uv, vec2 centre, vec2 radius) {
	vec2 d = (uv-centre)/radius;
	return exp(-dot(d,d)*2.0);
}

float flame(float t, float seed) {
	// Keep the painted lamps nearly steady, with a slow drift for each wick.
	return .015*sin(t*.58+seed) + .010*(2.0*noise_at(vec2(t*.31,seed))-1.0);
}

float streak(vec2 uv, float t, vec2 spacing, float speed, float length_y) {
	vec2 grid = vec2(uv.x + .094*uv.y, uv.y)*spacing;
	float lane = floor(grid.x);
	grid.y -= t*speed*(.82+.36*hash(vec2(lane,7)));
	vec2 tile = floor(grid);
	vec2 d = fract(grid)-vec2(.14+.72*hash(tile),.50);
	return (1.0-smoothstep(.025,.18,abs(d.x))) *
		(1.0-smoothstep(.015,length_y,abs(d.y))) * smoothstep(.40,.94,hash(tile+4.2));
}

float rings(vec2 uv, float t) {
	vec2 grid = uv*vec2(26,39);
	vec2 cell = floor(grid);
	float seed = hash(cell);
	float cycle = t*(.60+.48*seed)+seed*18.0;
	float age = fract(cycle);
	vec2 centre = .32+.36*vec2(hash(cell+floor(cycle)),hash(cell-floor(cycle)+9.0));
	float r = length((fract(grid)-centre)*vec2(1,2.4));
	float rim = 1.0-smoothstep(.014,.066,abs(r-.39*age));
	return rim*(1.0-smoothstep(.08,.82,age))*smoothstep(.0,.08,age)*step(.44,seed);
}

// Follow each painted plume away from its stack, leaving the brickwork stationary.
float plume(vec2 uv, vec2 mouth, vec2 tip) {
	vec2 direction = tip-mouth;
	float along = clamp(dot(uv-mouth,direction)/dot(direction,direction),0.0,1.0);
	vec2 offset = uv-mix(mouth,tip,along);
	float width = mix(.004,.022,along);
	return exp(-dot(offset,offset)/(width*width))*smoothstep(.02,.35,along);
}

varying vec3 lamp_flicker;

void vertex() {
	lamp_flicker = vec3(flame(TIME,2.2), flame(TIME,6.5), flame(TIME*.73,12.0));
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	// Keep the moon, hotel roof, cranes and chimney mouths registered to the painting.
	float roof = min(.62, 1.08-1.68*uv.x);
	float sky = 1.0-smoothstep(roof-.085,roof-.025,uv.y);
	sky *= 1.0-smoothstep(.37,.54,uv.y);
	sky *= 1.0-glow(uv,vec2(.552,.091),vec2(.034,.05));
	vec2 sample_uv = uv;
	if (sky > 0.0) {
		sample_uv.x += sky*(.011*sin(t*.26+uv.y*9.0)+.006*sin(t*.43+uv.y*19.0));
		sample_uv.y += sky*.003*sin(t*.39+uv.x*18.0);
	}
	float smoke = 0.0;
	if (uv.x > .18 && uv.x < .59 && uv.y > .22 && uv.y < .64) {
		smoke = plume(uv,vec2(.235,.585),vec2(.290,.516))
		+ plume(uv,vec2(.360,.491),vec2(.413,.433))
		+ plume(uv,vec2(.472,.365),vec2(.526,.284));
		sample_uv += smoke*vec2(.0045*sin(t*1.7+uv.y*83.0),.006*sin(t*1.4+uv.x*63.0));
	}
	float veil = glow(uv,vec2(.552,.091),vec2(.053,.065));
	float cloud = 0.0;
	if (sky > 0.0 || veil > .0001) cloud = noise_at(uv*vec2(8,13)-vec2(t*.18,t*.024));
	float cloud_detail = 0.0;
	if (sky > 0.0) cloud_detail = noise_at(uv*vec2(23,33)-vec2(t*.42,0));
	// The quay slopes towards the lower left. The tops of the mooring posts stay dry.
	float quay = mix(.395,.095,clamp((uv.y-.68)/.32,0.0,1.0));
	float water = smoothstep(.683,.716,uv.y)*(1.0-smoothstep(quay-.025,quay,uv.x));
	if (water > 0.0) {
		water *= 1.0-smoothstep(.0,.035,.045-length((uv-vec2(.315,.787))*vec2(1,.68)));
		sample_uv.x += water*(.0042*sin(uv.y*291.0-t*3.7)+.0026*sin(uv.y*139.0+t*2.5));
		sample_uv.y += water*.0014*sin(uv.x*54.0+uv.y*81.0+t*2.1);
	}
	vec3 c = texture(TEXTURE,clamp(sample_uv,vec2(0),vec2(1))).rgb;
	c *= 1.0+sky*(cloud-.5)*.45;
	c += sky*vec3(.079,.116,.155)*smoothstep(.36,.86,cloud*.77+cloud_detail*.23);
	// A thin passing cloud intermittently veils the crescent.
	c *= 1.0-.34*veil*smoothstep(.33,.69,cloud);

	float left = lamp_flicker.x;
	float right = lamp_flicker.y;
	float marquee = lamp_flicker.z;
	float left_lamp = glow(uv,vec2(.704,.504),vec2(.040,.093));
	float right_lamp = glow(uv,vec2(.896,.456),vec2(.050,.105));
	float canopy = glow(uv,vec2(.800,.454),vec2(.108,.057));
	float light = left_lamp*left + right_lamp*right + canopy*marquee;
	c *= 1.0+light;

	float wet = smoothstep(.77,.91,uv.y)*smoothstep(.57,.65,uv.x);
	if (wet > 0.0) {
		float warm = smoothstep(.09,.51,c.r-c.b*.78);
		float shimmer = sin(uv.y*344.0-t*4.2+.7*sin(uv.x*75.0+t));
		c += vec3(.17,.10,.038)*wet*warm*(shimmer+.55*left+.45*right);
	}
	float fog = glow(uv,vec2(.241,.65),vec2(.32,.071));
	if (fog > .0001) c += vec3(.065,.094,.112)*fog*noise_at(uv*vec2(12,23)-vec2(t*.20,0));
	float spray = 0.0;
	if (max(water,wet) > 0.0) spray = rings(uv,t)*max(water,wet);
	c += mix(vec3(.22,.37,.49),vec3(.65,.46,.25),wet)*spray;
	float far_rain = streak(uv,t,vec2(225,17),4.2,.15);
	float close_rain = streak(uv+vec2(.17,.23),t,vec2(104,8),3.0,.20);
	c += vec3(.47,.62,.77)*(far_rain*.27+close_rain*.50)
		*(.8+.55*(left_lamp+right_lamp+canopy));
	COLOR = vec4(c*mix(.76,1.0,smoothstep(.16,.65,uv.x)),1);
}
