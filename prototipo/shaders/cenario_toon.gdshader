// Cel shading do cenário gerado por código (ConstrutorMalha: relevo, props, obstáculos).
// Mesma luz em 2 tons do toon.gdshader, mas a pintura vem das cores de vértice e cada vértice
// diz se a face é facetada (UV.y) e quanto emite (UV.x). O contorno continua sendo o
// contorno.gdshader como next_pass.
// Alvo: GL Compatibility (desktop e mobile). Custo: sem textura; 2 derivadas por fragmento.
shader_type spatial;

group_uniforms cor;
// Multiplica a cor de vértice (tinge o conjunto inteiro).
uniform vec4 tinta : source_color = vec4(1.0);
// Tom multiplicado pela luz no lado da sombra (sombra colorida, nunca preta).
uniform vec4 cor_sombra : source_color = vec4(0.52, 0.48, 0.72, 1.0);
// Brilho das partes marcadas como emissivas (UV.x = 1).
uniform float forca_emissao : hint_range(0.0, 8.0) = 2.0;

group_uniforms luz;
uniform float limiar : hint_range(-1.0, 1.0) = 0.05;
uniform float suavidade : hint_range(0.0, 0.3) = 0.03;
uniform float intensidade_rim : hint_range(0.0, 2.0) = 0.2;
uniform float largura_rim : hint_range(0.0, 1.0) = 0.74;

group_uniforms vento;
// Deslocamento da ponta (m por m de altura) no balanço; 0 = parado (tudo menos o capim alto das arenas).
uniform float forca_vento : hint_range(0.0, 0.5) = 0.0;
// Quanto a ponta fica inclinada a favor do vento, sem balançar (m por m de altura).
uniform float inclinacao_vento : hint_range(0.0, 0.5) = 0.05;
// Direção do vento no plano XZ do mundo (a mesma em que as folhas da arena são levadas).
uniform vec2 direcao_vento = vec2(1.0, 0.3);
// Velocidade (rad/s) e comprimento da onda (rad por metro) que atravessa a moita.
uniform float velocidade_vento : hint_range(0.0, 8.0) = 1.6;
uniform float frequencia_vento : hint_range(0.0, 4.0) = 0.9;
// Altura (m, na malha) em que o balanço é total; a base fica presa no chão.
uniform float altura_vento = 1.75;

#ifdef DISSOLVER
// Variante montada por FormasCenario.material_dissolvido(): 0 = inteira, 1 = sumiu.
uniform float dissolver : hint_range(0.0, 1.0) = 0.0;
#endif

// Expoente da conversão sRGB -> linear da cor de vértice (gravada em sRGB de 8 bits).
const float GAMA = 2.2;

varying vec3 cor_linear;
varying float emissao_vertice;
varying float facetado;

void vertex() {
	cor_linear = pow(COLOR.rgb, vec3(GAMA));
	emissao_vertice = UV.x;
	facetado = UV.y;
	if (forca_vento > 0.0) {
		vec3 raiz = MODEL_MATRIX[3].xyz;
		float rel = clamp(VERTEX.y / altura_vento, 0.0, 1.0);
		float peso = rel * rel * altura_vento * length(MODEL_MATRIX[1].xyz);
		vec2 dir = normalize(direcao_vento);
		// Fase própria de cada folha (pela raiz), para a moita não balançar em bloco.
		float fase = fract(sin(dot(raiz.xz, vec2(12.9898, 78.233))) * 43758.5453) * 1.8;
		float onda = sin(TIME * velocidade_vento - dot(raiz.xz, dir) * frequencia_vento + fase);
		onda += 0.35 * sin(TIME * velocidade_vento * 2.3 + fase * 3.7);
		vec2 desloca = dir * (onda * forca_vento + inclinacao_vento) * peso;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(desloca.x, 0.0, desloca.y);
	}
}

void fragment() {
#ifdef DISSOLVER
	// Pontilhado fino de tela (interleaved gradient noise): a peça se desfaz aos poucos sem virar transparente.
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < dissolver) {
		discard;
	}
#endif
	// Normal da face a partir das derivadas da posição (dá o facetado sem duplicar vértices).
	vec3 normal_face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	normal_face = dot(normal_face, VIEW) < 0.0 ? -normal_face : normal_face;
	NORMAL = normalize(mix(NORMAL, normal_face, step(0.5, facetado)));
	ALBEDO = cor_linear * tinta.rgb;
	EMISSION = ALBEDO * emissao_vertice * forca_emissao;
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
}
