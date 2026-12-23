shader_type canvas_item;
// Véu da tela de Resultado: deixa a arena ao fundo como cenário. Desfoca e escurece o lado esquerdo (onde ficam os
// textos), tira a cor aos poucos (derrota), tinge e fecha uma vinheta. O lado da criatura fica nítido.

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 tinta : source_color = vec4(1.0, 0.9, 0.72, 1.0);
uniform float saturacao : hint_range(0.0, 1.5) = 1.0;
uniform float brilho : hint_range(0.0, 1.5) = 0.85;
uniform vec4 sombra : source_color = vec4(0.03, 0.045, 0.08, 1.0);
uniform float desfoque : hint_range(0.0, 5.0) = 2.6;
// Fração da largura em que o lado escuro termina (o Guia de controles tem duas colunas e usa mais).
uniform float fim_esquerda : hint_range(0.3, 1.0) = 0.62;

void fragment() {
	float esquerda = 1.0 - smoothstep(fim_esquerda - 0.37, fim_esquerda, UV.x);
	vec3 c = textureLod(tela, SCREEN_UV, desfoque * esquerda).rgb;
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, saturacao) * tinta.rgb * brilho;
	vec2 p = UV - vec2(0.6, 0.5);
	float vinheta = smoothstep(0.35, 0.85, length(p * vec2(1.0, 0.9)));
	float base = smoothstep(0.78, 1.0, UV.y);
	float escuro = clamp(esquerda * 0.62 + vinheta * 0.5 + base * 0.45, 0.0, 0.88);
	COLOR = vec4(mix(c, sombra.rgb, escuro), COLOR.a);
}
