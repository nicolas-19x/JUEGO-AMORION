// Brasas y chispas: billboard aditivo con color de la rampa de partículas (COLOR).
// stretch > 0: alarga el sprite a lo largo de su eje Y (partículas alineadas con
// la velocidad, flag align_y): estela falsa sin coste de estelas reales.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://powers/shared/shaders/vfx_common.gdshaderinc"

uniform sampler2D sprite : source_color, filter_linear_mipmap;
uniform float intensity = 4.0;
uniform float stretch = 0.0;

void vertex() {
	if (stretch > 0.0) {
		// eje Y = velocidad; el ancho mira a la cámara
		vec3 y = normalize(MODEL_MATRIX[1].xyz);
		vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
		vec3 x = normalize(cross(y, to_cam));
		float s = length(MODEL_MATRIX[0].xyz);
		vec3 world = MODEL_MATRIX[3].xyz + x * VERTEX.x * s + y * VERTEX.y * s * (1.0 + stretch);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	} else {
		MODELVIEW_MATRIX = vfx_billboard(VIEW_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX);
	}
}

void fragment() {
	vec4 s = texture(sprite, UV);
	ALBEDO = COLOR.rgb * s.a * COLOR.a * intensity;
}
