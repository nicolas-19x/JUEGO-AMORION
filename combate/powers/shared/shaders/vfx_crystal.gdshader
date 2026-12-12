// Cristal facetado de energía (mallas con sombreado plano: cada cara su normal).
// Caras de frente oscuras/transparentes, cantos brillantes (fresnel por cara),
// destello duro en las caras que miran a una «luz» fija: lectura geométrica nítida.
// En partículas, COLOR (rampa de la partícula) tiñe y su alfa apaga.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ramp : source_color, repeat_disable, filter_linear;
uniform float intensity = 2.0;
uniform float glint = 0.6;                 // fuerza del destello de cara
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;   // 1 = desaparecido (barrido de líneas)

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = abs(dot(n, normalize(VIEW)));
	float fres = pow(1.0 - facing, 1.6);
	// destello: cara orientada hacia una luz fija en espacio de vista
	float g = step(0.86, dot(n, normalize(vec3(0.35, 0.75, 0.55)))) * glint;
	// barrido de líneas horizontales al disolverse
	float lines = fract(wpos.y * 18.0 + wpos.x * 4.0);
	float keep = step(dissolve, lines * 0.85 + 0.1);
	float heat = clamp(0.35 + fres * 0.55 + g * 0.5, 0.0, 1.0);
	vec3 col = texture(ramp, vec2(heat, 0.5)).rgb;
	float a = (0.18 + fres * 0.9 + g) * keep;
	ALBEDO = col * intensity * a * COLOR.rgb * COLOR.a;
}
