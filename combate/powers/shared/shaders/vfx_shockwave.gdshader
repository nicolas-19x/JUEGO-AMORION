// Onda de choque sobre un PlaneMesh: anillo radial (centro del UV = centro de la
// onda). Borde caliente y quebrado que se adelgaza y se enfría al expandirse;
// la escala del nodo hace la expansión.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://powers/shared/shaders/vfx_common.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float life : hint_range(0.0, 1.0) = 0.0;
uniform float intensity = 3.0;
uniform float thickness = 0.35;
uniform vec2 tiling = vec2(6.0, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x) / 6.2831853 + 0.5;
	float n = vfx_noise(noise_tex, vec2(ang, r) * tiling, TIME, vec2(0.4, -0.8));
	float th = thickness * (1.0 - life * 0.7);
	float band = smoothstep(1.0 - th, 1.0 - th * 0.35, r) * (1.0 - smoothstep(0.93, 1.0, r));
	float m = band * smoothstep(life * 0.8, life * 0.8 + 0.3, n);
	vec3 col = texture(ramp, vec2(clamp(m * (1.2 - life), 0.0, 1.0), 0.5)).rgb;
	ALBEDO = col * intensity * m * (1.0 - life);
}
