// Ondulação de fumaça e chama por vértice, comum ao toon.gdshader e ao contorno.gdshader (o contorno acompanha o
// mesmo deslocamento, senão ficaria parado enquanto a fumaça mexe).
// Quem liga: ModeloGlb (scripts/modelos/modelo_glb.gd), quando o GLB traz o segundo canal de UV ("Onda", TEXCOORD_1):
//   UV2.x = quanto o vértice ondula (0 na raiz, 1 na ponta; 0 no corpo), UV2.y = fase (0 a 1).
// Com forca_onda = 0 (padrão) o deslocamento é zero: as outras criaturas e o cenário não mudam.
// Alvo: GL Compatibility; custo: alguns senos por vértice, nada no fragment.

uniform float forca_onda = 0.0;      // amplitude em metros do modelo (0 = desligado)
uniform float velocidade_onda = 1.0; // 1 = ritmo normal

vec3 deslocamento_onda(vec3 v, vec2 uv2, float t) {
	float fase = uv2.y * 6.2831853;
	float tt = t * velocidade_onda;
	// Balanço lateral e para frente/trás em frequências diferentes (não repete como um pêndulo) e um leve subir,
	// como fumaça e chama sendo levadas para cima. As pontas (uv2.x = 1) mexem mais.
	vec3 d = vec3(
		sin(tt * 1.9 + fase + v.y * 5.0) * 0.6,
		0.35 + 0.40 * sin(tt * 2.7 + fase * 1.3),
		cos(tt * 1.6 + fase + v.x * 4.0) * 0.6);
	return d * uv2.x * forca_onda;
}
