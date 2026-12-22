// Contorno estilo desenho (técnica "casco invertido"): a malha é desenhada de novo,
// inflada na direção da normal e só com as faces de trás, em cor escura.
// A espessura é em pixels de tela, então o traço fica parecido perto e longe.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 cor_contorno : source_color = vec4(0.07, 0.04, 0.1, 1.0);
uniform float espessura_px = 2.2;

#ifdef DISSOLVER
// Variante montada por FormasCenario.material_dissolvido(): 0 = inteira, 1 = sumiu.
uniform float dissolver : hint_range(0.0, 1.0) = 0.0;
#endif

#include "res://shaders/onda_fumaca.gdshaderinc"

void vertex() {
	// O contorno ondula junto com a fumaça (mesmo deslocamento do toon; forca_onda = 0 por padrão).
	vec3 v = VERTEX + deslocamento_onda(VERTEX, UV2, TIME);
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(v, 1.0));
	vec3 normal_vista = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec2 normal_clip = (PROJECTION_MATRIX * vec4(normal_vista, 0.0)).xy;
	float comprimento = length(normal_clip);
	if (comprimento > 0.0001) {
		// Nas mechas de fumaça o traço afina para a ponta (até 30% em UV2.x = 1), senão cada fita fina vira um recorte
		// grosso. step(): só quando a onda está ligada (forca_onda > 0); nos outros modelos fica igual.
		float afina = 1.0 - 0.7 * UV2.x * step(0.0001, forca_onda);
		vec2 deslocamento = normal_clip / comprimento * espessura_px * afina * 2.0 / VIEWPORT_SIZE;
		clip.xy += deslocamento * clip.w;
	}
	POSITION = clip;
}

void fragment() {
#ifdef DISSOLVER
	// Pontilhado fino de tela (interleaved gradient noise): a peça se desfaz aos poucos sem virar transparente.
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < dissolver) {
		discard;
	}
#endif
	ALBEDO = cor_contorno.rgb;
}
