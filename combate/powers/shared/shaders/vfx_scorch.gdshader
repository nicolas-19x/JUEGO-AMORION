// Suelo calcinado: mancha oscura con grietas al rojo que se enfrían.
// Malla plana (PlaneMesh) apoyada sobre el suelo.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D cells_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float spread : hint_range(0.0, 1.0) = 1.0;     // radio de la quemadura (0..1)
uniform float heat : hint_range(0.0, 1.0) = 1.0;       // 1 al rojo, 0 frío
uniform float char_amount : hint_range(0.0, 1.0) = 0.75;
uniform float intensity = 4.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float crack_scale = 2.2;
// luz falsa del fuego sobre el suelo (sustituye a la OmniLight en el terreno)
uniform vec3 pool_color : source_color = vec3(1.0, 0.45, 0.14);
uniform float pool = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(noise_tex, UV * 1.3).r;
	float edge = spread * (0.85 + (n - 0.5) * 0.5);
	float inside = 1.0 - smoothstep(edge - 0.25, edge, r);
	vec3 c = texture(cells_tex, UV * crack_scale + p * 0.05).rgb;
	float crack = smoothstep(0.55, 0.95, c.r) * inside;
	// las grietas del centro se enfrían las últimas
	float glow = crack * clamp(heat * 1.6 - r * 0.9, 0.0, 1.0);
	vec3 col = texture(ramp, vec2(clamp(glow * 1.2, 0.0, 1.0), 0.5)).rgb;
	float char_a = inside * char_amount * (0.55 + n * 0.45) * fade;
	float lp = pow(clamp(1.0 - r, 0.0, 1.0), 2.2) * pool;
	ALBEDO = col * intensity * glow * fade + pool_color * lp;
	ALPHA = char_a;
}
