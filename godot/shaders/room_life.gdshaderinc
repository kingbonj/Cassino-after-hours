uniform vec4 bounce : source_color = vec4(.96, .91, .83, 1.0);
uniform bool motion = true;
uniform bool foyer = false;
uniform int effect = 0;
uniform vec2 source = vec2(.12,.22);
uniform vec2 second = vec2(.85,.25);
uniform float phase = 0.0;

varying vec4 scene_tint;
void vertex() { scene_tint = COLOR; }

float hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx)*.1031);
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

float pool(vec2 p, vec2 centre, vec2 extent) {
	vec2 q = (p-centre)/extent;
	return exp(-dot(q,q)*2.0);
}

#ifndef STILL_ROOM
float drifting_grain(vec2 p, float t, vec2 flow, vec2 scale) {
	vec2 grid = (p - flow*t)*scale;
	vec2 cell = floor(grid);
	vec2 centre = vec2(.24+.52*hash(cell),.24+.52*hash(cell+7.0));
	float grain = 1.0-smoothstep(.019,.067,length(fract(grid)-centre));
	return grain*step(.79,hash(cell+4.0))*(.3+.7*pow(.5+.5*sin(t*1.23+hash(cell)*16.0),2.0));
}
#endif
void fragment() {
	float t = phase;
#ifndef STILL_ROOM
	t += motion ? TIME : 0.0;
#endif
	vec2 p = UV;
	vec2 q = p-source;
	float mask = pool(p, source, vec2(.18,.25));
	float beam = pool(p, second, vec2(.18,.24));
	vec3 c = texture(TEXTURE,p).rgb;
	float warm = smoothstep(.09,.39,c.r-c.b) * smoothstep(.24,.73,c.r);
	float flame = .68*sin(t*.49)+.32*sin(t*.78+1.5);
	c += vec3(1.0,.66,.34)*warm*(mask*flame + beam*sin(t*.53+.4))*.025;
	if (effect == 0) {
		float drift = .023*sin(t*.51);
		float shade = pool(p,second+vec2(drift,0),vec2(.14,.07))
			- pool(p,second,vec2(.14,.07));
		c += vec3(.14,.11,.075)*shade;
	} else if (effect == 1) {
		float height = -q.y;
		float drift = q.x - .012*sin(height*23.0-t*1.3)-height*.13;
		float wisp = drift/(.007+max(height,0.0)*.105);
		float plume = exp(-wisp*wisp);
		float envelope = smoothstep(.0,.045,height)*(1.0-smoothstep(.11,.27,height));
		c += vec3(.55,.58,.63)*plume*envelope*(.085+.045*sin(height*59.0-t*1.6));
	} else if (effect == 2) {
		float passing = pow(max(0.0,sin(t*.76+p.x*19.0)),8.0);
		c += vec3(.49,.67,.81)*(mask+.28*beam)*passing*.078;
	} else if (effect == 3) {
		float axis = source.x + sin(t*.54)*.09 + q.y*.22;
		float spread = (p.x-axis)/(.014+max(q.y,0.0)*.16);
		float ray = exp(-spread*spread);
		c += vec3(.67,.55,.89)*ray*smoothstep(0.0,.04,q.y)*(1.0-smoothstep(.22,.47,q.y))*.075;
	} else if (effect == 4) {
		float shimmer = sin(p.y*97.0+t*1.14 + sin(p.x*49.0+t));
		vec2 grid = (p+vec2(.065*p.y,0))*vec2(110,9);
		grid.y -= t*(.85+.65*hash(vec2(floor(grid.x),2)));
		float trail = (1.0-smoothstep(.02,.16,abs(fract(grid.x)-.5)))
			*(1.0-smoothstep(.02,.24,abs(fract(grid.y)-.5)))*step(.62,hash(floor(grid)));
		c += vec3(.41,.58,.76)*(mask*trail*.24+beam*shimmer*.023);
	} else if (effect == 5) {
		float glint = pow(max(0.0,cos((p.x+p.y*.28)*15.0-t*.65)),12.0);
		float metal = smoothstep(.32,.78,max(c.r,c.b));
		c += vec3(.80,.74,.59)*metal*glint*(mask+beam)*.082;
	} else if (effect == 6) {
		float draft = sin(q.y*43.0+t*1.8+sin(q.x*34.0-t*.85));
		c += vec3(.13,.065,.018)*warm*(mask*draft+beam*.42*flame);
	} else if (effect == 7) {
		vec2 grid = p*vec2(67,48)+vec2(t*.19,-t*.12);
		vec2 cell = floor(grid);
		vec2 grain = fract(grid)-vec2(.25+.50*hash(cell),.25+.5*hash(cell+2.1));
		float motes = (1.0-smoothstep(.022,.083,length(grain)))
			*step(.67,hash(cell+5.1))* (.55+.45*sin(t*.82+cell.y));
		vec2 axis = second-source;
		float along = clamp(dot(q,axis)/dot(axis,axis),0.0,1.0);
		float shaft = pool(p,source+axis*along,vec2(.09+.13*along,.20));
		c += vec3(.64,.55,.38)*motes*shaft*.47;
	} else if (effect == 8) {
		c += vec3(.14,.065,.052)*mask*.13*sin(q.x*75.0+sin(t*.72+q.y*9.0));
	} else if (effect == 9) {
		float ripple = sin(p.y*96.0+t*1.3+1.8*sin(p.x*42.0+t*.53));
		c += vec3(.10,.22,.27)*(mask+.40*beam)*ripple*.23;
	}
#ifndef STILL_ROOM
	if (foyer && motion) {
		if (effect == 6) {
			float flue = pool(p, source + vec2(.015,-.13), vec2(.105,.24));
			float sparks = drifting_grain(p,t,vec2(.006,-.034),vec2(109,62));
			c += vec3(.87,.41,.13)*flue*sparks*(.24+.18*flame);
		} else if (effect == 1) {
			float curl = q.x - .023*sin(q.y*27.0+t*.95)+q.y*.10;
			float rise = exp(-pow(curl/(.012+max(-q.y,0.0)*.17),2.0));
			float breath = smoothstep(.035,.09,-q.y)*(1.0-smoothstep(.13,.26,-q.y));
			c += vec3(.31,.39,.43)*rise*breath*(.09+.08*sin(t*.94+q.y*39.0));
		} else if (effect == 2 || effect == 4) {
			float streaks = drifting_grain(p,t,vec2(.021,.036),vec2(85,27));
			c += vec3(.28,.44,.61)*streaks*(mask+.38*beam)*.25;
		} else {
			float motes = drifting_grain(p,t,vec2(.009,-.012),vec2(83,61));
			c += vec3(.63,.49,.32)*motes*(mask+.37*beam)*.27;
		}
	}
#endif
	// Copper and skin-coloured highlights stay warm; recesses pick up the room.
	float luma = dot(c, vec3(.299, .587, .114));
	float shade = 1.0 - smoothstep(.06, .58, luma);
	c *= mix(vec3(1.), vec3(.79,.91,.94), shade * .63);
	c *= mix(vec3(1.), bounce.rgb, .25);
	vec2 off = (UV - vec2(.50,.47)) * vec2(1.,.78);
	c *= 1.0 - .14 * smoothstep(.12,.37,dot(off,off));
	COLOR = scene_tint * vec4(c,1.0);
}
