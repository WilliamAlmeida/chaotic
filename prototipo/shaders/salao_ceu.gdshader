// Céu do Salão da Rede: crepúsculo em degradê, estrelas, uma lua com halo e um mar de nuvens recortado
// abaixo do horizonte (o átrio flutua). Estático de propósito (sem TIME): o céu não precisa ser refeito
// a cada quadro. Alvo: GL Compatibility. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type sky;

group_uniforms degrade;
uniform vec4 cor_zenite : source_color = vec4(0.04, 0.05, 0.17, 1.0);
uniform vec4 cor_meio : source_color = vec4(0.2, 0.17, 0.46, 1.0);
uniform vec4 cor_horizonte : source_color = vec4(0.98, 0.56, 0.5, 1.0);
uniform vec4 cor_nuvem : source_color = vec4(0.62, 0.45, 0.72, 1.0);
uniform vec4 cor_nuvem_sombra : source_color = vec4(0.28, 0.24, 0.52, 1.0);
uniform vec4 cor_abismo : source_color = vec4(0.1, 0.11, 0.28, 1.0);

group_uniforms astros;
// Células de estrela por unidade do plano do céu (mais = estrelas menores e mais juntas).
uniform float escala_estrelas = 26.0;
uniform float brilho_estrelas = 1.6;
// Direção da lua (não precisa estar normalizada).
uniform vec3 direcao_lua = vec3(-0.35, 0.42, -0.85);
uniform vec4 cor_lua : source_color = vec4(0.86, 0.95, 1.0, 1.0);
// Cosseno do raio angular da lua.
uniform float tamanho_lua = 0.9965;

// Fração de células que têm estrela.
const float CHANCE_ESTRELA = 0.22;
// Borda dura das nuvens (em unidades de EYEDIR.y).
const float BORDA_NUVEM = 0.004;

float sorteio(vec2 celula) {
	return fract(sin(dot(celula, vec2(127.1, 311.7))) * 43758.5453);
}

// Linha ondulada do topo de uma camada de nuvens, em função do ângulo em volta do horizonte.
float topo_nuvens(float angulo, float base, float amplitude, float semente) {
	return base + amplitude * (0.5 * sin(angulo * 3.0 + semente) + 0.3 * sin(angulo * 7.0 + semente * 2.3)
			+ 0.2 * sin(angulo * 13.0 + semente * 4.1));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;

	vec3 cor = mix(cor_horizonte.rgb, cor_meio.rgb, smoothstep(-0.02, 0.26, h));
	cor = mix(cor, cor_zenite.rgb, smoothstep(0.18, 0.8, h));

	// Estrelas: grade num plano acima da cabeça; somem perto do horizonte.
	vec2 uv = d.xz / (abs(h) + 0.4) * escala_estrelas;
	vec2 celula = floor(uv);
	vec2 dentro = fract(uv) - 0.5;
	vec2 centro = (vec2(sorteio(celula + 3.7), sorteio(celula + 9.1)) - 0.5) * 0.7;
	float tem = step(1.0 - CHANCE_ESTRELA, sorteio(celula));
	float tamanho = mix(0.03, 0.09, sorteio(celula + 21.3));
	float estrela = tem * (1.0 - smoothstep(tamanho * 0.5, tamanho, length(dentro - centro)));
	cor += vec3(0.85, 0.92, 1.0) * estrela * brilho_estrelas * smoothstep(0.08, 0.45, h);

	// Lua: disco de borda dura com halo.
	float alinhamento = max(dot(d, normalize(direcao_lua)), 0.0);
	float lua = smoothstep(tamanho_lua, tamanho_lua + 0.0006, alinhamento);
	float halo = pow(alinhamento, 60.0) * 0.35 + pow(alinhamento, 8.0) * 0.12;
	cor = mix(cor + cor_lua.rgb * halo, cor_lua.rgb * 0.92, lua);

	// Mar de nuvens: duas camadas recortadas; abaixo delas o céu escurece até o abismo.
	float angulo = atan(d.x, d.z);
	float fundo = topo_nuvens(angulo, 0.035, 0.06, 1.7);
	float frente = topo_nuvens(angulo, -0.03, 0.045, 5.2);
	cor = mix(cor, cor_nuvem.rgb, smoothstep(fundo + BORDA_NUVEM, fundo - BORDA_NUVEM, h));
	cor = mix(cor, cor_nuvem_sombra.rgb, smoothstep(frente + BORDA_NUVEM, frente - BORDA_NUVEM, h));
	cor = mix(cor, cor_abismo.rgb, smoothstep(-0.08, -0.6, h));

	COLOR = cor;
}
