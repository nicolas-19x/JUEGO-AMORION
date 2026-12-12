// Núcleo de energía: esfera que hierve (desplazamiento por ruido), borde
// brillante (fresnel) y corrientes internas que fluyen hacia el centro.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, fog_disabled;

#include "res://powers/shared/shaders/vfx_common.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float intensity = 4.0;
uniform float boil = 0.12;            // amplitud del hervor (fracción del radio)
uniform float pulse = 0.0;            // 0..1, lo anima el script
uniform float collapse = 0.0;         // 0..1 al soltar el golpe: se aprieta y se vuelve blanco

void vertex() {
	float n = texture(noise_tex, UV * vec2(2.0, 1.0) + vec2(TIME * 0.4, -TIME * 0.7)).r - 0.5;
	VERTEX += NORMAL * n * boil * (1.0 + pulse);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	vec2 uv = vfx_warp(noise_tex, UV * vec2(3.0, 1.5), TIME, 0.4);
	float n = vfx_noise(noise_tex, uv, TIME, vec2(0.15, 0.9));
	float heat = clamp(0.15 + (1.0 - fres) * 0.4 + n * 0.4 + collapse * 0.45, 0.0, 1.0);
	vec3 col = texture(ramp, vec2(heat, 0.5)).rgb;
	float rim = smoothstep(0.25, 1.0, fres);
	float a = clamp(0.55 + n * 0.5 - rim * 0.65, 0.0, 1.0);
	ALBEDO = col * intensity * (0.6 + pulse * 0.6 + heat) * a + col * rim * intensity * 0.35;
	ALPHA = a * 0.5;
}
