shader_type canvas_item;
uniform vec2 lamp = vec2(0.5, 0.65);
uniform float warmth = 0.0;
uniform float clock = 0.0;
void fragment() {
	vec2 p = UV;
	float d = length((p-lamp)*vec2(1.7778, 1.0));
	float glow = 1.0-smoothstep(0.04,0.39,d);
	float vignette = smoothstep(0.30,0.85,length((p-0.5)*vec2(1.15,1.0)));
	float flicker = sin(clock*8.0)*0.008+sin(clock*13.7)*0.005;
	float alpha = clamp(0.60-glow*0.52+vignette*0.23-warmth*0.4+flicker,0.0,0.88);
	COLOR=vec4(mix(vec3(0.012,0.025,0.039),vec3(0.12,0.055,0.015),warmth),alpha);
}
