// Calima: refracta lo que hay detrás (textura de pantalla). Solo calidad alta.
// Más fuerte en el centro de la malla, nula en el borde: no se ve el contorno.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, depth_test_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float strength = 0.025;
uniform float fade = 1.0;

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float m = smoothstep(0.1, 0.8, facing) * fade;
	vec2 n = texture(noise_tex, UV * vec2(3.0, 2.0) + vec2(0.0, -TIME * 1.3)).rg - 0.5;
	vec2 off = n * strength * m;
	ALBEDO = texture(screen_tex, SCREEN_UV + off).rgb;
	ALPHA = 1.0;
}
