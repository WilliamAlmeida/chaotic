// Contorno dos cristais do Salão: o mesmo casco invertido do contorno.gdshader (espessura em pixels de
// tela), mas mexendo o vértice igual ao salao_cristal.gdshader, senão o traço ficaria parado enquanto o
// cristal gira. Vai como `next_pass` do material do cristal.
// Alvo: GL Compatibility. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;

#include "res://shaders/salao_cristal_movimento.gdshaderinc"

uniform vec4 cor_contorno : source_color = vec4(0.07, 0.04, 0.1, 1.0);
uniform float espessura_px = 2.2;

// Abaixo disso a normal projetada não tem direção confiável na tela.
const float COMPRIMENTO_MINIMO = 0.0001;

void vertex() {
	vec3 vertice = VERTEX;
	vec3 normal = NORMAL;
	mover_cristal(vertice, normal, INSTANCE_CUSTOM, TIME);
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(vertice, 1.0));
	vec3 normal_vista = normalize(mat3(MODELVIEW_MATRIX) * normal);
	vec2 normal_clip = (PROJECTION_MATRIX * vec4(normal_vista, 0.0)).xy;
	float comprimento = max(length(normal_clip), COMPRIMENTO_MINIMO);
	clip.xy += normal_clip / comprimento * espessura_px * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = cor_contorno.rgb;
}
