// Funciones comunes de los efectos de poderes (renderizador Compatibility).
// noise_tex: R,G,B = tres fBm periódicos (powers/shared/textures/noise_fbm.png)

float vfx_noise(sampler2D tex, vec2 uv, float t, vec2 speed) {
	float a = texture(tex, uv + speed * t).r;
	float b = texture(tex, uv * 1.73 + vec2(0.37, 0.11) + speed * t * 1.6).g;
	return a * 0.62 + b * 0.38;
}

// Deformación de UV con el tercer canal: movimiento orgánico, nunca lineal.
vec2 vfx_warp(sampler2D tex, vec2 uv, float t, float amount) {
	vec2 w = texture(tex, uv * 0.6 + vec2(t * 0.05, -t * 0.09)).bb - 0.5;
	return uv + w * amount;
}

// Billboard que conserva la escala de la partícula.
mat4 vfx_billboard(mat4 view, mat4 inv_view, mat4 model) {
	float sx = length(model[0].xyz);
	float sy = length(model[1].xyz);
	mat4 b = mat4(inv_view[0] * sx, inv_view[1] * sy, inv_view[2], model[3]);
	return view * b;
}
