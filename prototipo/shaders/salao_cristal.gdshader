// Cristal luminoso do Salão (topo das colunas, cristais em volta do átrio, faróis das ilhas, chamas dos
// braseiros): luz em 2 tons como o toon.gdshader, emissão na cor da instância e movimento no vértice
// (gira e flutua). Feito para MultiMesh: a cor vem em COLOR (cor da instância, já linear) e o movimento em
// INSTANCE_CUSTOM, então dezenas de cristais custam uma chamada de desenho.
// Alvo: GL Compatibility. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;

#include "res://shaders/salao_cristal_movimento.gdshaderinc"

// Quanto da cor vai para a base iluminada e quanto para a emissão (juntas não estouram em branco).
uniform float base : hint_range(0.0, 1.0) = 0.55;
uniform float forca_emissao : hint_range(0.0, 3.0) = 0.75;
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;

void vertex() {
	mover_cristal(VERTEX, NORMAL, INSTANCE_CUSTOM, TIME);
}

void fragment() {
	ALBEDO = COLOR.rgb * base;
	EMISSION = COLOR.rgb * forca_emissao;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += mix(cor_sombra.rgb, vec3(1.0), iluminado) * LIGHT_COLOR * queda / PI;
}
