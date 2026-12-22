// Tufo de névoa/fumaça macio: esfera sem luz cuja opacidade cai para as bordas (visto de lado
// some), então não fica com cara de bola. Usado pelo perigo "névoa" e pela névoa baixa/fumaça
// da paisagem. Alvo: GL Compatibility (desktop e mobile). Custo: mínimo, sem textura.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.9, 0.93, 0.95, 1.0);
uniform float opacidade : hint_range(0.0, 1.0) = 0.5;
// Quanto maior, mais a borda some (tufo menor e mais macio).
uniform float maciez : hint_range(0.5, 6.0) = 2.0;

#ifdef DISSOLVER
// Variante montada por FormasCenario.material_dissolvido(): 0 = inteira, 1 = sumiu.
uniform float dissolver : hint_range(0.0, 1.0) = 0.0;
#endif

void fragment() {
	float frente = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = cor.rgb;
	ALPHA = pow(frente, maciez) * opacidade;
#ifdef DISSOLVER
	ALPHA *= 1.0 - dissolver;
#endif
}
