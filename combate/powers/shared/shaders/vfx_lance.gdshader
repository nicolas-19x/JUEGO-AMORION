// Lanza de energía (lance.glb: UV.x alrededor, UV.y de la base 0 a la punta 1).
// extend: hasta dónde ha llegado; fade: se borra desde la base hacia la punta
// con un borde brillante. Núcleo blanco (de frente), canto cian, galones que corren.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float extend : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float intensity = 2.6;
uniform float chevrons = 9.0;
uniform float speed = 6.0;
uniform float length_m = 3.0;              // longitud real: galones de tamaño constante

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float core = pow(facing, 2.0);
	float y = UV.y;
	float vis = 1.0 - smoothstep(extend - 0.02, extend, y);
	float tip = smoothstep(extend - 0.12, extend, y) * vis;
	float gone = smoothstep(fade - 0.03, fade, y);
	float edge = (1.0 - smoothstep(0.0, 0.06, y - fade)) * gone * step(0.001, fade);
	float ch = fract(y * chevrons * length_m * 0.33 - TIME * speed + abs(fract(UV.x * 3.0) - 0.5) * 0.8);
	float chev = smoothstep(0.75, 0.8, ch) * (1.0 - smoothstep(0.9, 0.95, ch));
	float heat = clamp(0.5 + core * 0.45 + chev * 0.2 + tip * 0.5 + edge * 0.5, 0.0, 1.0);
	vec3 col = texture(ramp, vec2(heat, 0.5)).rgb;
	float a = vis * gone * (0.35 + core * 0.8 + chev * 0.5 + tip * 1.2 + edge * 1.5);
	ALBEDO = col * intensity * a;
}
