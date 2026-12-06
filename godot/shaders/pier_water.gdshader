shader_type canvas_item;

uniform bool moonlit = false;
uniform bool moving = true;
uniform float scenic_time = 0.0;

float cloud_tile(vec2 point) {
	vec2 cell = floor(point);
	vec2 within = fract(point);
	vec2 w = within * within * (3.0 - 2.0 * within);
	float a = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(cell + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(cell + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(cell + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

void fragment() {
	float t = moving ? scenic_time : 0.0;
	vec2 uv = UV;
	float x = uv.x;
	float y = uv.y;

	// The rock, dock and timber masks are fixed in source coordinates.
	float sky_limit = .14 + .153 * smoothstep(.40, .79, x);
	float sky = 1.0 - smoothstep(sky_limit-.025, sky_limit, y);
	float sun = smoothstep(.034, .066, length((uv-vec2(.846,.251))*vec2(1.78,1.0)));
	float edges = smoothstep(0.0,.032,x)*(1.0-smoothstep(.968,1.0,x));
	float clouds = sky * sun * edges;
	vec2 cloud_pos = uv * vec2(5.4, 16.0) + vec2(-t*.015,0.0);
	float veil = cloud_tile(cloud_pos);
	float underlay = cloud_tile(cloud_pos*vec2(2.1,1.4)+vec2(t*.007,1.8));
	uv.x += clouds * (veil-.5) * .034;
	uv.y += clouds * (underlay-.5) * .011;

	float shore = mix(.455,.387,smoothstep(.16,.82,x));
	float deck = .604 + .50*x;
	float water = smoothstep(shore,shore+.034,y)*(1.0-smoothstep(deck-.018,deck-.007,y));
	water *= smoothstep(.12,.143,x);
	water *= 1.0-(smoothstep(.18,.193,x)*(1.0-smoothstep(.267,.281,x))*smoothstep(.55,.572,y));
	water *= 1.0-(smoothstep(.591,.607,x)*(1.0-smoothstep(.736,.752,x))*smoothstep(.798,.828,y));
	float depth = clamp((y-shore)/.54,0.0,1.0);
	// Waves spread out toward the camera. A crosswind runs across the swell.
	float wave_distance = log(1.0 + depth*6.0)*40.0;
	float swell = sin(wave_distance-x*9.0-t*1.14);
	float chop = sin(wave_distance*2.18+x*25.0-t*1.83);
	float ripple = sin(wave_distance*4.35+x*41.0-t*2.67);
	float swell_gain = mix(.18,1.0,depth);
	uv += water * swell_gain * vec2(.0025*swell+.0012*chop,.0027*swell+.0012*chop+.00054*ripple);
	vec4 paint = texture(TEXTURE,clamp(uv,vec2(0.0),vec2(1.0)));

	float reflected = (1.0-smoothstep(.024,.17,abs(x-.846+swell*.009)))*smoothstep(.50,.86,paint.r);
	float glint = max(swell*.39+chop*.39+ripple*.22,0.0);
	paint.rgb += water*(vec3(.087,.047,.022)*reflected*glint + vec3(.019,.011,.016)*chop);
	paint.rgb -= clouds*vec3(.016,.028,.034)*max(veil+underlay-1.0,0.0);
	if (moonlit) {
		float light = dot(paint.rgb,vec3(.31,.53,.16));
		paint.rgb = mix(vec3(.015,.024,.067),vec3(.48,.62,.78),pow(light,1.65)) + paint.bgr*.035;
	}
	COLOR = paint;
}
