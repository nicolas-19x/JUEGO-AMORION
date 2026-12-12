// Superficie de fuego volumétrica para mallas con UV (v = a lo largo / altura).
// Premultiplicado: el núcleo suma luz (glow) y los bordes oscuros tapan un poco
// el fondo, para que el fuego no se lave en escenarios claros.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled;

#include "res://powers/shared/shaders/vfx_common.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float grow : hint_range(0.0, 1.2) = 1.2;        // frente que avanza a lo largo de v
uniform float erosion : hint_range(0.0, 1.0) = 0.0;     // disolución (0 entero, 1 nada)
uniform float intensity = 3.0;                          // energía HDR (glow)
uniform float opacity : hint_range(0.0, 1.0) = 0.55;    // 0 = puro aditivo, 1 = tapa el fondo
uniform vec2 noise_scale = vec2(1.0, 1.4);
uniform vec2 flow = vec2(0.05, -1.1);                   // desplazamiento del ruido (u, v)
uniform float warp = 0.25;
uniform float across_fade = 1.0;                        // 1: cinta (bordes en u); 0: tubo
uniform float base_fade = 0.08;
uniform float tip_fade = 0.35;
uniform float heat_gain = 1.25;
uniform float heat_bias = 0.25;                        // resta calor: más rojo/oscuro, menos blanco
uniform float displace = 0.08;                          // ondulación de la malla (m)
uniform float rim_soft = 0.6;                           // suaviza la silueta de canto
uniform float time_offset = 0.0;

varying float v_n;

void vertex() {
	float t = TIME + time_offset;
	float n = texture(noise_tex, UV * vec2(1.0, 0.6) + vec2(0.0, -t * 0.35)).g - 0.5;
	VERTEX += NORMAL * n * displace * (0.3 + UV.y);
	v_n = n;
}

void fragment() {
	float t = TIME + time_offset;
	vec2 uv = vfx_warp(noise_tex, UV * noise_scale, t, warp);
	float n = vfx_noise(noise_tex, uv, t, flow);
	float across = mix(1.0, 1.0 - abs(UV.x * 2.0 - 1.0), across_fade);
	float shape = smoothstep(0.0, 0.35, across)
		* smoothstep(0.0, base_fade, UV.y)
		* (1.0 - smoothstep(1.0 - tip_fade, 1.0, UV.y));
	// frente de avance irregular
	float front = smoothstep(UV.y - 0.12, UV.y + 0.02, grow + (n - 0.5) * 0.25);
	float d = shape * (0.25 + n * 1.1) * front;
	float mask = smoothstep(erosion, erosion + 0.3, d);
	// silueta de canto más blanda: volumen sin líneas duras
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	mask *= mix(1.0, smoothstep(0.0, 0.55, facing), rim_soft);
	float heat = clamp(d * heat_gain - heat_bias - erosion * 0.5, 0.0, 1.0);
	vec3 col = texture(ramp, vec2(heat, 0.5)).rgb;
	float e = intensity * (0.25 + heat * heat * 1.1);
	ALBEDO = col * e * mask;
	ALPHA = clamp(mask * opacity * (0.5 + 0.5 * (1.0 - heat)), 0.0, 1.0);
}
