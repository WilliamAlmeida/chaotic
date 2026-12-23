// Clarão atrás das ilhas vistas pelo telescópio: um disco macio de cor virado para a câmera, que recorta a silhueta da
// ilha contra o céu. Alvo: GL Compatibility, passe transparente, sem textura.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.6, 0.3, 0.9, 1.0);
uniform float intensidade = 0.7;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 1.7);
	float pulso = 0.94 + 0.06 * sin(TIME * 0.9 + cor.r * 9.0);
	ALBEDO = cor.rgb * intensidade * pulso;
	ALPHA = a;
}
