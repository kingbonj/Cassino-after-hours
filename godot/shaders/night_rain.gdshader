shader_type canvas_item;
render_mode unshaded;
uniform bool window_only = false;
uniform bool use_glass_mask = false;
uniform bool heavy = false;
float streak(vec2 p, float scale) {
	p.x += p.y * .058;
	p *= vec2(205.,9.) * scale;
	float lane = fract(sin(floor(p.x)*38.27)*1843.);
	return step(heavy ? .43 : .66,lane) * (1.-smoothstep(.04,.24,abs(fract(p.x)-.5))) *
		(1.-smoothstep(.02,.14,abs(fract(p.y+lane*9.-TIME*(2.+lane))-.5)));
}
void fragment() {
	vec2 p = UV;
	float mask = 1.;
	if (use_glass_mask) {
		mask = texture(TEXTURE, p).r;
	} else if (window_only) {
		float edge = .017 * max(0.,.32-p.y);
		mask = step(.148+edge,p.x)*step(p.x,.263-edge)*step(.128,p.y)*step(p.y,.465);
		mask *= step(.004,abs(p.x-.181))*step(.004,abs(p.x-.221));
		mask *= step(.007,abs(p.y-.21))*step(.007,abs(p.y-.29))*step(.007,abs(p.y-.405));
	}
	if (mask == 0.0) discard;
	float drops = streak(p,1.) + .45*streak(p+vec2(.1,.3),1.64);
	COLOR = vec4(.64,.78,.90,mask*drops*(use_glass_mask ? .31 : (window_only ? .48 : .34)));
}
