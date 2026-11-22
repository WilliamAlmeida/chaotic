// Feixe de luz do Salão (cone do projetor de holograma, luz que sobe do fichário): tronco de cone sem
// tampas, aditivo, mais forte na base e sumindo para o topo e nas faces viradas para a câmera.
// Alvo: GL Compatibility, passe transparente aditivo. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.5, 0.35, 1.0);
// Altura (m) da malha do feixe, para normalizar a posição do vértice.
uniform float altura = 1.8;
uniform float intensidade : hint_range(0.0, 2.0) = 0.45;
// Maior = o feixe some mais rápido ao subir.
uniform float queda = 1.6;

varying float subida;

void vertex() {
	subida = clamp(VERTEX.y / altura + 0.5, 0.0, 1.0);
}

void fragment() {
	// Mais transparente onde a superfície está de frente para a câmera: o cone parece um volume de luz.
	float silhueta = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float faixa = 0.85 + 0.15 * sin(subida * 40.0 - TIME * 3.0);
	ALBEDO = cor.rgb;
	ALPHA = clamp(pow(1.0 - subida, queda) * intensidade * (0.35 + 0.65 * silhueta) * faixa, 0.0, 1.0);
}
