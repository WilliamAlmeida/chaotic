shader_type canvas_item;
// Fundo da Preparação: duas arenas, uma de cada lado de uma diagonal de luz. A sua entra pela esquerda, em luz quente;
// a do oponente, pela direita, em luz fria. Cada textura cobre LARGURA da tela, encostada na borda do seu lado.

uniform sampler2D esquerda : source_color, filter_linear, repeat_disable;
uniform sampler2D direita : source_color, filter_linear, repeat_disable;
// Fração da largura da tela que cada textura cobre.
uniform float largura = 0.62;
// 0 a 1: quanto cada lado já entrou (desliza da borda e clareia).
uniform float entrada_esquerda : hint_range(0.0, 1.0) = 1.0;
uniform float entrada_direita : hint_range(0.0, 1.0) = 1.0;
// Clarão do impacto do VS (1 a 0).
uniform float clarao : hint_range(0.0, 1.0) = 0.0;
uniform vec4 quente : source_color = vec4(1.0, 0.97, 0.92, 1.0);
uniform vec4 fria : source_color = vec4(0.8, 0.88, 1.0, 1.0);
uniform vec4 fundo : source_color = vec4(0.047, 0.07, 0.11, 1.0);
uniform float aspecto = 1.7778;

void fragment() {
	// Diagonal: de 56% da largura no alto a 45% embaixo; `d` é a distância até ela, em alturas de tela.
	float linha = mix(0.56, 0.45, UV.y);
	float d = (UV.x - linha) * aspecto;
	vec2 ue = vec2(UV.x / largura + (1.0 - entrada_esquerda) * 0.35, UV.y);
	vec2 ud = vec2((UV.x - 1.0 + largura) / largura - (1.0 - entrada_direita) * 0.35, UV.y);
	vec3 e = mix(fundo.rgb, texture(esquerda, clamp(ue, 0.0, 1.0)).rgb * quente.rgb * 0.86, entrada_esquerda);
	vec3 r = mix(fundo.rgb, texture(direita, clamp(ud, 0.0, 1.0)).rgb * fria.rgb * 0.82, entrada_direita);
	vec3 c = mix(e, r, smoothstep(-0.002, 0.002, d));
	// Alto e base escuros para o título, a barra e os botões.
	float escuro = smoothstep(0.62, 1.0, UV.y) * 0.72 + smoothstep(0.3, 0.0, UV.y) * 0.3;
	escuro += smoothstep(0.38, 0.6, abs(UV.x - 0.5)) * 0.35;
	c = mix(c, fundo.rgb, clamp(escuro, 0.0, 0.85));
	// A diagonal: fio claro, brilho dourado em volta e uma faísca que sobe por ela.
	float faisca = exp(-pow((fract(TIME * 0.22) * 1.4 - 0.2 - (1.0 - UV.y)) * 7.0, 2.0));
	float pronta = min(entrada_esquerda, entrada_direita);
	c += vec3(1.0, 0.82, 0.45) * (exp(-abs(d) * 26.0) * (0.35 + 0.45 * faisca)) * pronta;
	c = mix(c, vec3(1.0, 0.95, 0.8), smoothstep(0.0045, 0.0015, abs(d)) * pronta);
	c += vec3(1.0, 0.9, 0.7) * clarao * exp(-length(vec2(d, (UV.y - 0.42) * 0.9)) * 2.2);
	COLOR = vec4(c, COLOR.a);
}
