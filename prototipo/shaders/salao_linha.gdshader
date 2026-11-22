// Linha de energia do piso do Salão (do núcleo até cada estação) e véus de luz: faixa de bordas suaves
// com pulsos que correm ao longo do V do UV. `aceso` reforça a linha da estação em que o Explorador está.
// Alvo: GL Compatibility, passe transparente (mistura normal, para a cor não lavar sobre o piso). Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.4, 0.9, 1.0, 1.0);
// 0 = normal, 1 = estação no alcance.
uniform float aceso : hint_range(0.0, 1.0) = 0.0;
// Brilho do fio contínuo e dos pulsos.
uniform float brilho_base : hint_range(0.0, 2.0) = 0.6;
uniform float brilho_pulso : hint_range(0.0, 2.0) = 0.9;
// Quantos pulsos cabem na faixa e quantas faixas por segundo eles andam.
uniform float pulsos = 3.0;
uniform float velocidade = 0.35;
// Fração da largura ocupada pelo fio central (o resto é o halo).
uniform float miolo : hint_range(0.05, 1.0) = 0.45;
// Some nas duas pontas (fração do comprimento).
uniform float sumir_pontas : hint_range(0.0, 0.5) = 0.04;
uniform float energia = 1.3;

void fragment() {
	float lado = abs(UV.x - 0.5) * 2.0;
	float fio = 1.0 - smoothstep(miolo * 0.6, miolo, lado);
	float halo = (1.0 - smoothstep(miolo, 1.0, lado)) * 0.3;
	float fase = fract(UV.y * pulsos - TIME * velocidade * mix(1.0, 2.2, aceso));
	float pulso = smoothstep(0.55, 0.95, fase) * (1.0 - smoothstep(0.95, 1.0, fase));
	float pontas = smoothstep(0.0, sumir_pontas, UV.y) * (1.0 - smoothstep(1.0 - sumir_pontas, 1.0, UV.y));
	float brilho = (fio + halo) * (brilho_base * mix(1.0, 2.0, aceso) + pulso * brilho_pulso * mix(1.0, 1.6, aceso));
	ALBEDO = cor.rgb * energia;
	ALPHA = clamp(brilho * pontas, 0.0, 1.0);
}
