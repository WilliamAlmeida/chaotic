// Alvo: GL Compatibility, passe transparente aditivo; sem textura, sem laço.
// Peças de luz da transformação na entrada da luta (H6), uma por `forma`:
//   0 = anel de dados (cilindro aberto girando: blocos de "código" acesos entre dois fios)
//   1 = círculo no chão (anéis concêntricos, marcas girando e pixels no miolo; PlaneMesh)
//   2 = coluna de luz (cilindro aberto: claro embaixo, faixas subindo)
//   3 = clarão (quad virado para a câmera: miolo branco e raios)
// Ninguém lê profundidade daqui (depth_draw_never); o corpo na frente ainda tampa o anel de trás.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// fog_disabled: com névoa no ambiente, a peça aditiva somava a cor da névoa e virava um retângulo claro.

uniform int forma = 0;
uniform vec4 cor : source_color = vec4(0.35, 0.9, 1.0, 1.0);
// 0..1: força geral (apaga a peça).
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
// Quantos blocos de dados cabem na volta do anel.
uniform float densidade = 40.0;
// Velocidade do giro (voltas/s; sinal = sentido).
uniform float giro = 0.35;

float sorteio(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

void vertex() {
	if (forma == 3) {
		// Billboard mantendo a escala do nó.
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s,
				MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec3 c = vec3(0.0);
	vec2 uv = UV;
	if (forma == 0) {
		float x = uv.x * densidade + TIME * giro * densidade;
		float bloco = floor(x);
		float dentro = step(0.18, fract(x)) * step(fract(x), 0.92);
		float aceso = step(0.42, sorteio(bloco));
		// Altura de cada bloco (barras de tamanhos diferentes, cara de código).
		float h = 0.25 + 0.5 * sorteio(bloco * 1.7);
		float barra = step(abs(uv.y - 0.5), h * 0.5);
		float fios = step(uv.y, 0.07) + step(0.93, uv.y);
		c = cor.rgb * (dentro * aceso * barra * 1.1 + fios * 1.4);
	} else if (forma == 1) {
		vec2 p = uv * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x) / 6.28318 + 0.5;
		float aneis = (1.0 - smoothstep(0.0, 0.02, abs(r - 0.55))) + (1.0 - smoothstep(0.0, 0.015, abs(r - 0.78)))
				+ (1.0 - smoothstep(0.0, 0.025, abs(r - 0.96)));
		float marcas = step(0.55, fract(a * 48.0 + TIME * giro)) * step(0.8, r) * step(r, 0.94);
		vec2 cel = floor(p * 14.0);
		float px = step(0.72, sorteio(cel.x * 13.1 + cel.y * 7.7 + floor(TIME * 8.0))) * step(r, 0.5);
		float miolo = (1.0 - smoothstep(0.0, 0.55, r)) * 0.35;
		c = cor.rgb * (aneis * 1.2 + marcas * 0.9 + px * 0.7 + miolo) * (1.0 - smoothstep(0.96, 1.0, r));
	} else if (forma == 2) {
		float base = pow(1.0 - uv.y, 1.6);
		float faixas = smoothstep(0.6, 1.0, fract(uv.y * 10.0 + TIME * 2.5));
		// Tubo de holograma: forte nas beiradas (de perfil), quase transparente de frente.
		float perfil = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		c = cor.rgb * base * (0.35 + 0.65 * faixas) * (0.12 + 0.88 * perfil);
	} else {
		vec2 p = uv * 2.0 - 1.0;
		float r = length(p);
		float a = atan(p.y, p.x);
		float miolo = exp(-r * r * 9.0);
		float raios = pow(abs(cos(a * 4.0)), 40.0) * (1.0 - smoothstep(0.0, 1.0, r)) * 0.9;
		float halo = (1.0 - smoothstep(0.0, 1.0, r)) * 0.25;
		c = mix(cor.rgb, vec3(1.0), miolo) * (miolo * 1.6 + raios + halo);
	}
	ALBEDO = c * alfa;
}
