// Coluna do auge (aura_auge.gd): cilindro aberto que envolve a criatura. Mais forte na borda (fresnel) para ler como
// um volume de luz, sumindo com a altura, com faixas suaves que sobem. Aditivo, sem profundidade nem sombra: a
// criatura continua visível por dentro.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform vec4 cor : source_color = vec4(1.0, 0.82, 0.32, 1.0);
// Altura da malha (m), para levar a altura local a 0..1.
uniform float altura = 6.0;
uniform float alfa : hint_range(0.0, 1.0) = 0.8;
// Expoente do sumiço com a altura (maior = some mais cedo).
uniform float queda = 1.6;
uniform float faixas = 3.0;
uniform float velocidade = 0.35;

varying float h;

void vertex() {
	h = clamp(VERTEX.y / altura + 0.5, 0.0, 1.0);
}

void fragment() {
	float frente = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = mix(0.25, 1.0, pow(1.0 - frente, 1.5));
	float sobe = pow(1.0 - h, queda);
	// Borda inferior macia (não corta seco no chão) e faixas que sobem.
	float base = smoothstep(0.0, 0.06, h);
	float f = 0.5 + 0.5 * sin((h * faixas - TIME * velocidade) * 6.2831853);
	float a = alfa * rim * sobe * base * mix(0.6, 1.0, f);
	ALBEDO = mix(cor.rgb, vec3(1.0, 0.97, 0.85), rim * sobe * 0.4);
	ALPHA = clamp(a, 0.0, 1.0);
}
