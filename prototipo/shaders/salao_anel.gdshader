// Anel de luz no chão de uma estação do Salão (e do ponto de chegada): fio fino quando apagado; quando o
// Explorador entra no alcance (`aceso` sobe até 1) o anel brilha, o tracejado gira mais rápido, o miolo
// acende e ondas saem do centro. Malha: um plano deitado; o desenho vem todo do UV.
// Alvo: GL Compatibility, passe transparente (mistura normal, para a cor não lavar sobre o piso). Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.8, 0.4, 1.0);
// 0 = apagado, 1 = Explorador no alcance.
uniform float aceso : hint_range(0.0, 1.0) = 0.0;
// Quantos traços tem o anel interno.
uniform float tracos = 18.0;
uniform float energia = 1.35;

// Raios (fração do meio lado do plano) do anel principal, do anel de fora e do anel tracejado.
const float RAIO_PRINCIPAL = 0.84;
const float RAIO_EXTERNO = 0.95;
const float RAIO_TRACOS = 0.72;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float volta = atan(p.y, p.x) / TAU;

	float principal = 1.0 - smoothstep(0.012, 0.03, abs(r - RAIO_PRINCIPAL));
	float externo = 1.0 - smoothstep(0.004, 0.012, abs(r - RAIO_EXTERNO));
	float giro = TIME * mix(0.02, 0.09, aceso);
	float traco = step(0.5, fract((volta + giro) * tracos)) * (1.0 - smoothstep(0.012, 0.026, abs(r - RAIO_TRACOS)));
	float pulso = 0.8 + 0.2 * sin(TIME * 4.0);
	float miolo = (1.0 - smoothstep(0.1, RAIO_PRINCIPAL, r)) * 0.22 * aceso * pulso;
	float fase = fract(TIME * 0.55);
	float onda = (1.0 - smoothstep(0.0, 0.03, abs(r - RAIO_PRINCIPAL * fase))) * (1.0 - fase) * aceso * 0.7;

	float brilho = principal * mix(0.4, 1.5, aceso) + externo * mix(0.25, 0.9, aceso)
			+ traco * mix(0.2, 1.0, aceso) + miolo + onda;
	ALBEDO = cor.rgb * energia;
	ALPHA = clamp(brilho, 0.0, 1.0);
}
