// Halos de luz dos cristais e fungos da Grota Velha (frente H4; BrilhosGrota.malha_halos): quadros no chão e na
// parede, aditivos, com queda radial pela UV (-1..1) e um pulso lento. COLOR.rgb = cor do brilho (sRGB),
// COLOR.a = força. Uma malha, uma chamada de desenho.
// Alvo: GL Compatibility (desktop e mobile). Custo: mínimo, sem textura.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Força geral do halo e amplitude do pulso.
uniform float forca : hint_range(0.0, 3.0) = 0.6;
uniform float pulso : hint_range(0.0, 0.5) = 0.12;
// Velocidade do pulso (rad/s).
uniform float ritmo = 1.3;

const float GAMA = 2.2;

varying vec4 cor_v;
varying float fase;

void vertex() {
	cor_v = vec4(pow(COLOR.rgb, vec3(GAMA)), COLOR.a);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fase = p.x * 0.7 + p.z * 0.5;
}

void fragment() {
	float r = clamp(length(UV), 0.0, 1.0);
	float queda = (1.0 - r) * (1.0 - r);
	ALBEDO = cor_v.rgb;
	ALPHA = queda * cor_v.a * forca * (1.0 + pulso * sin(TIME * ritmo + fase));
}
