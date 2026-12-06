shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 fibre = floor(UV * vec2(696.0, 486.0));
	float grain = fract(sin(dot(fibre, vec2(127.1, 311.7))) * 43758.5453) - 0.5;
	float edge = pow(abs(UV.x * 2.0 - 1.0), 8.0) + pow(abs(UV.y * 2.0 - 1.0), 8.0);
	float fold = exp(-abs(UV.y - 0.52) * 280.0);
	float light = 1.0 + grain * 0.05 - edge * 0.025 - fold * 0.022;
	COLOR.rgb *= light;
}
