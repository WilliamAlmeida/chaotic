// Anel do auge no chão (aura_auge.gd): disco plano com um anel macio na borda, um brilho fraco por dentro e um pulso
// que corre para fora. Aditivo, sem profundidade nem sombra.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

uniform vec4 cor : source_color = vec4(1.0, 0.82, 0.32, 1.0);
// Raio do anel como fração do raio do disco (o resto é a franja macia).
uniform float raio_anel = 0.78;
uniform float espessura = 0.07;
uniform float alfa : hint_range(0.0, 1.0) = 0.9;
uniform float velocidade_pulso = 0.6;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float anel = 1.0 - smoothstep(0.0, espessura, abs(r - raio_anel));
	float dentro = (1.0 - smoothstep(0.0, raio_anel, r)) * 0.18;
	float fase = fract(TIME * velocidade_pulso);
	float pulso = (1.0 - smoothstep(0.0, 0.05, abs(r - fase * raio_anel))) * (1.0 - fase) * 0.5;
	float a = alfa * (anel + dentro + pulso) * (1.0 - smoothstep(0.95, 1.0, r));
	ALBEDO = mix(cor.rgb, vec3(1.0), anel * 0.35);
	ALPHA = clamp(a, 0.0, 1.0);
}
