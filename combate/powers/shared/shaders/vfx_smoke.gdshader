// Humo / ceniza iluminada por el fuego: billboard con mezcla normal (no suma luz),
// iluminación falsa desde abajo (el fuego), erosión con la vida de la partícula.
// COLOR.a lo da la rampa de la partícula; INSTANCE_CUSTOM.y = edad 0..1.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://powers/shared/shaders/vfx_common.gdshaderinc"

uniform sampler2D sprite : source_color, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 smoke_color : source_color = vec3(0.09, 0.075, 0.07);
uniform vec3 fire_light : source_color = vec3(1.0, 0.42, 0.12);
uniform float fire_light_amount = 2.2;  // cuánto lo ilumina el fuego al nacer
uniform float density = 0.85;

varying float age;
varying float seed;

void vertex() {
	MODELVIEW_MATRIX = vfx_billboard(VIEW_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
	age = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec4 s = texture(sprite, UV);
	float n = texture(noise_tex, UV * 0.7 + vec2(seed * 3.1, -age * 0.6)).r;
	float erode = smoothstep(age * 0.9 - 0.05, age * 0.9 + 0.25, s.a * (0.6 + n * 0.6));
	// abajo más iluminado por las llamas, y más cuanto más joven
	float lit = (1.0 - UV.y) * 0.4 + 0.6;
	float glow = pow(1.0 - age, 3.0) * (1.0 - UV.y * 0.6) * fire_light_amount;
	vec3 col = smoke_color * (0.6 + s.r * 0.8) * lit + fire_light * glow * s.a;
	ALBEDO = col;
	ALPHA = s.a * erode * density * COLOR.a;
}
