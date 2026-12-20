// Contorno da rocha da Grota Velha (frente H4): o mesmo casco invertido do contorno.gdshader (espessura em pixels de
// tela), com o mesmo pontilhado do mundo_rocha_grota que apaga o traço bem perto da lente (senão o casco sobra como
// uma mancha escura quando a câmera entra no beiral).
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

uniform vec4 cor_contorno : source_color = vec4(0.07, 0.04, 0.1, 1.0);
uniform float espessura_px = 2.2;
// Distância (m) da lente: abaixo de apagar_ini some tudo, acima de apagar_fim aparece tudo.
uniform float apagar_ini = 0.6;
uniform float apagar_fim = 1.7;

float pontilhado(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 normal_vista = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec2 normal_clip = (PROJECTION_MATRIX * vec4(normal_vista, 0.0)).xy;
	float comprimento = length(normal_clip);
	if (comprimento > 0.0001) {
		vec2 deslocamento = normal_clip / comprimento * espessura_px * 2.0 / VIEWPORT_SIZE;
		clip.xy += deslocamento * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	float mostra = clamp((length(VERTEX) - apagar_ini) / (apagar_fim - apagar_ini), 0.0, 1.0);
	if (mostra < pontilhado(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = cor_contorno.rgb;
}
