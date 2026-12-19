// Raios de sol entre as copas do Bosque (frente G5): fachos inclinados, somados à cena (aditivo), que somem nas
// pontas, nas bordas, de perto da câmera (não viram uma parede clara quando ela entra num) e com a força do período
// (o script RaiosSol põe `forca`: 1 de dia, 0 à noite). Cada instância tem uma fase própria (INSTANCE_CUSTOM.x) para
// o brilho respirar devagar.
// Alvo: GL Compatibility. Transparente, sem luz e sem sombra; uma chamada de desenho para todos os fachos.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.94, 0.7, 1.0);
uniform float forca : hint_range(0.0, 1.0) = 1.0;
uniform float intensidade : hint_range(0.0, 1.0) = 0.16;
// Distância (m) da câmera em que o facho some de todo (perto) e começa a aparecer inteiro.
uniform float perto_some = 3.0;
uniform float perto_inteiro = 9.0;
// Distância (m) em que some ao longe.
uniform float longe = 70.0;

varying float fase;

void vertex() {
	fase = INSTANCE_CUSTOM.x;
}

void fragment() {
	float pontas = smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.7, 1.0, UV.y));
	float bordas = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 1.6);
	float d = length(VERTEX);
	float dist = smoothstep(perto_some, perto_inteiro, d) * (1.0 - smoothstep(longe * 0.7, longe, d));
	float respira = 0.75 + 0.25 * sin(TIME * 0.35 + fase * 6.2832);
	ALBEDO = cor.rgb * intensidade * forca * pontas * bordas * dist * respira;
}
