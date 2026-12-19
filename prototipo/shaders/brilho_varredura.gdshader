shader_type canvas_item;
// Luz passando por um botão (tela inicial, Continuar): de tempos em tempos uma faixa clara e inclinada atravessa o
// botão da esquerda para a direita, por cima do fundo e do texto. Fica só dentro do retângulo do botão (o brilho
// de borda e o foco, que saem para fora, não acendem).

// Tamanho do botão (px; o script atualiza quando ele muda).
uniform vec2 tamanho = vec2(400.0, 68.0);
uniform float periodo = 3.6;
uniform float duracao = 0.9;
uniform float forca = 0.45;

varying vec2 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	float dentro = step(0.0, p.x) * step(p.x, tamanho.x) * step(0.0, p.y) * step(p.y, tamanho.y);
	float fase = mod(TIME, periodo) / duracao;
	float centro = mix(-0.3, 1.3, fase) * (tamanho.x + tamanho.y * 0.6);
	float d = abs(p.x + p.y * 0.6 - centro);
	float faixa = smoothstep(tamanho.y * 0.45, 0.0, d) * step(fase, 1.0) * dentro;
	c.rgb += vec3(1.0, 0.96, 0.82) * forca * faixa;
	COLOR = c;
}
