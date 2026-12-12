// Marco hexagonal que se construye por segmentos (hex_frame.glb: UV.x = vuelta,
// UV.y = radial). build revela los segmentos en orden con un frente brillante;
// life lo adelgaza y apaga; un barrido recorre el marco (sensación de máquina).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float build : hint_range(0.0, 1.0) = 1.0;
uniform float life : hint_range(0.0, 1.0) = 0.0;
uniform float intensity = 2.2;
uniform float segments = 24.0;
uniform float gap = 0.12;
uniform float scan_speed = 0.9;

void fragment() {
	float seg = fract(UV.x * segments);
	float aa = fwidth(UV.x * segments) * 1.5;
	float solid = smoothstep(gap * 0.5 - aa, gap * 0.5 + aa, seg) * (1.0 - smoothstep(1.0 - gap * 0.5 - aa, 1.0 - gap * 0.5 + aa, seg));
	// segmento entero revelado o no (encaja de golpe, como una pieza)
	float idx = floor(UV.x * segments) / segments;
	float shown = step(idx, build - 1.0 / segments * 0.5);
	float lead = shown * (1.0 - smoothstep(0.0, 3.0 / segments, build - idx));
	// adelgazar desde fuera al morir
	float rad = UV.y;
	float thin = step(life * 0.9, rad);
	float rim = pow(abs(rad * 2.0 - 1.0), 4.0);
	float scan = 1.0 - smoothstep(0.0, 0.07, fract(UV.x - TIME * scan_speed));
	float heat = clamp(0.45 + rim * 0.3 + lead * 0.55 + scan * 0.25 - life * 0.35, 0.0, 1.0);
	vec3 col = texture(ramp, vec2(heat, 0.5)).rgb;
	float a = solid * shown * thin * (1.0 - life) * (0.55 + rim * 0.6 + lead + scan * 0.4);
	ALBEDO = col * intensity * a;
}
