// Cel shading estilo anime: luz em 2 tons com transição dura, brilho de borda
// (rim light) e um ponto de brilho especular "chapado".
shader_type spatial;

uniform vec4 cor : source_color = vec4(1.0);
// Tom multiplicado pela luz no lado da sombra (sombra colorida, nunca preta).
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;
uniform float intensidade_rim : hint_range(0.0, 2.0) = 0.45;
uniform float largura_rim : hint_range(0.0, 1.0) = 0.72;
uniform float brilho_especular : hint_range(0.0, 1.0) = 0.2;
uniform vec4 emissao : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float forca_emissao = 0.0;
// 0..1: perde a cor (criatura que esqueceu quem é).
uniform float desbotado : hint_range(0.0, 1.0) = 0.0;
// 0..1: pisca branco quando o monstro leva dano.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Modelos importados (ex.: GLB riggado) trazem a pintura nas cores de vértice.
uniform bool usar_cor_vertice = false;
// Com usar_cor_vertice: o alfa da cor de vértice guarda 1 - brilho, e as partes que brilham (fissuras, núcleos,
// olhos) acendem com esta força. Quem grava o alfa: ferramentas/criaturas/gerar_criatura.py.
uniform float forca_brilho_vertice : hint_range(0.0, 4.0) = 0.0;
// Modelos com textura pintada (atlas de cor no material do GLB, ex.: o Pirocanto feito no Blender): com usar_textura,
// a cor base vem da textura (vezes `cor`) e a cor de vértice deixa de pintar; o alfa da cor de vértice continua sendo
// a máscara de brilho. Quem liga: ModeloGlb (scripts/modelos/modelo_glb.gd), quando o material do GLB tem textura.
uniform bool usar_textura = false;
uniform sampler2D textura_base : source_color, hint_default_white, filter_linear_mipmap, repeat_disable;

#include "res://shaders/onda_fumaca.gdshaderinc"

void vertex() {
	// Fumaça e chama ondulando (forca_onda = 0 por padrão: nada muda nos outros modelos).
	VERTEX += deslocamento_onda(VERTEX, UV2, TIME);
}

void fragment() {
	// A cor de vértice do glTF chega convertida para linear duas vezes; desfaz uma.
	vec3 base = usar_cor_vertice ? cor.rgb * pow(COLOR.rgb, vec3(1.0 / 2.2)) : cor.rgb;
	// Sem desvio: sem textura o fator é 0 e a amostra (branca por padrão) não muda nada.
	base = mix(base, cor.rgb * texture(textura_base, UV).rgb, float(usar_textura));
	base = mix(base, vec3(dot(base, vec3(0.3, 0.59, 0.11))) * vec3(0.92, 0.96, 1.08), desbotado);
	ALBEDO = mix(base, vec3(1.0), flash);
	EMISSION = emissao.rgb * forca_emissao * (1.0 - desbotado) + vec3(flash * 0.6);
	// Sem desvio: sem cor de vértice o fator é 0 (o alfa padrão de COLOR é 1, que também dá 0).
	float brilho_vertice = float(usar_cor_vertice) * (1.0 - COLOR.a);
	EMISSION += base * brilho_vertice * forca_brilho_vertice;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float sombra = LIGHT_IS_DIRECTIONAL ? smoothstep(0.35, 0.55, ATTENUATION) : 1.0;
	float queda = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	float ndl = dot(NORMAL, LIGHT);
	float iluminado = smoothstep(limiar - suavidade, limiar + suavidade, ndl) * sombra;
	vec3 tom = mix(cor_sombra.rgb, vec3(1.0), iluminado);
	DIFFUSE_LIGHT += tom * LIGHT_COLOR * queda / PI;

	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	rim = smoothstep(largura_rim - 0.03, largura_rim + 0.03, rim) * iluminado;
	DIFFUSE_LIGHT += rim * intensidade_rim * LIGHT_COLOR * queda / PI;

	vec3 meio = normalize(LIGHT + VIEW);
	float especular = step(0.985, dot(NORMAL, meio)) * iluminado * brilho_especular;
	SPECULAR_LIGHT += especular * LIGHT_COLOR * queda / PI;
}
