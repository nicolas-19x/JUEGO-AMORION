// Huella cinética en el suelo: rejilla hexagonal que se enciende con una onda
// que sale del centro y se apaga detrás. PlaneMesh apoyado en el suelo.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float wave : hint_range(0.0, 1.2) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity = 1.6;
uniform float cells = 9.0;

// distancia al borde de la celda hexagonal (0 en el borde)
float hex_edge(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec2 q = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? h.xy : h.zw;
	q = abs(q);
	return 0.5 - max(dot(q, s * 0.5), q.x);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float e = hex_edge(p * cells);
	float aa = fwidth(e) * 1.5;
	float line = 1.0 - smoothstep(0.02, 0.02 + aa, e);
	float band = 1.0 - smoothstep(0.0, 0.22, abs(r - wave));
	float trail = smoothstep(wave + 0.05, wave - 0.4, r) * 0.25;
	float disk = 1.0 - smoothstep(0.85, 1.0, r);
	float a = line * (band + trail) * disk * fade;
	vec3 col = texture(ramp, vec2(clamp(0.5 + band * 0.45, 0.0, 1.0), 0.5)).rgb;
	ALBEDO = col * intensity * a;
}
