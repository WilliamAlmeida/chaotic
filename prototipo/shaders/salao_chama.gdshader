// Chama do Salão (braseiros da Arena e dos portões): labareda de desenho animado em 3 tons, num quad sempre virado para
// a câmera na horizontal. A forma é uma gota que ondula com ruído subindo; a fase vem da posição no mundo, então as
// chamas vizinhas não se mexem juntas. Origem do quad no meio dele, base da chama embaixo.
// Alvo: GL Compatibility, passe opaco com recorte (sem ordenar transparência). Orçamento: nenhuma textura, 2 ruídos.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 cor_fora : source_color = vec4(0.95, 0.27, 0.1, 1.0);
uniform vec4 cor_meio : source_color = vec4(1.0, 0.58, 0.14, 1.0);
uniform vec4 cor_dentro : source_color = vec4(1.0, 0.93, 0.6, 1.0);
uniform float velocidade = 1.7;

varying float fase;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sorteio(i), sorteio(i + vec2(1.0, 0.0)), f.x),
			mix(sorteio(i + vec2(0.0, 1.0)), sorteio(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	fase = fract(dot(MODEL_MATRIX[3].xz, vec2(0.731, 0.417))) * 50.0;
	// Gira só em volta do eixo vertical.
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 centro = MODEL_MATRIX[3].xyz;
	float ex = length(MODEL_MATRIX[0].xyz);
	float ey = length(MODEL_MATRIX[1].xyz);
	vec3 mundo = centro + lado * VERTEX.x * ex + vec3(0.0, VERTEX.y * ey, 0.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mundo, 1.0)).xyz;
}

void fragment() {
	float t = TIME * velocidade + fase;
	float y = 1.0 - UV.y;
	float onda = (ruido(vec2(UV.x * 3.0, y * 2.6 - t * 1.5) + fase) - 0.5) * 0.42
			+ (ruido(vec2(UV.x * 6.0, y * 5.0 - t * 2.6) + fase) - 0.5) * 0.2;
	float x = (UV.x - 0.5) * 2.0 + onda * smoothstep(0.05, 0.9, y);
	// Meia-largura da gota: larga embaixo, fina na ponta.
	float topo = 0.86 + 0.12 * sin(t * 3.1);
	float larg = 0.66 * sqrt(clamp(y / 0.22, 0.0, 1.0)) * pow(clamp(1.0 - y / topo, 0.0, 1.0), 0.72);
	float d = larg - abs(x);
	ALBEDO = mix(cor_fora.rgb, cor_meio.rgb, step(0.13, d));
	ALBEDO = mix(ALBEDO, cor_dentro.rgb, step(0.3, d + (0.3 - y) * 0.3));
	ALPHA = step(0.0, d);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
