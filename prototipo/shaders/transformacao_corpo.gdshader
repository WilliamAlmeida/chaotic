// Alvo: GL Compatibility, passe opaco; sem textura, sem laço.
// Transformação na entrada da luta (H6): o corpo vira grade digital. Serve a qualquer malha (Explorador, figura do
// rival, criatura GLB com esqueleto), sem depender de nomes: o corte é pela altura no mundo.
// - Como `material_overlay`: abaixo da linha desenha a grade por cima do corpo; acima da faixa descarta e o material
//   original aparece (a varredura "converte" o corpo).
// - Como `material_override`: o corpo inteiro é grade (linha acima da cabeça) e `dissolver` apaga pixels inteiros
//   (a pessoa se desfaz, a criatura se monta).
// Quem aplica e devolve os materiais: TransformacaoLutador.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;

// Cor viva da grade (linhas, pixels acesos, borda).
uniform vec4 cor : source_color = vec4(0.35, 0.9, 1.0, 1.0);
// Fundo escuro dos pixels.
uniform vec4 cor_fundo : source_color = vec4(0.02, 0.06, 0.14, 1.0);
// Altura (m, no mundo) da linha da varredura; acima da faixa nada é desenhado.
uniform float linha = 100.0;
// Largura da faixa de luz (m).
uniform float largura = 0.14;
// Tamanho do pixel da grade (m).
uniform float pixel = 0.07;
// 0..1: fração dos pixels apagados (descartados).
uniform float dissolver = 0.0;
// 0..1: tudo puxa para o branco (instante do clarão).
uniform float branco = 0.0;
// Velocidade com que as colunas de dados sobem (pixels/s).
uniform float subida = 9.0;

varying vec3 p_mundo;

void vertex() {
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float sorteio(vec3 c) {
	return fract(sin(dot(c, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float d = p_mundo.y - linha;
	if (d > largura * 0.5) {
		discard;
	}
	vec3 q = p_mundo / pixel;
	vec3 cel = floor(q);
	vec3 f = fract(q);
	float r = sorteio(cel);
	if (r < dissolver) {
		discard;
	}
	// Borda rasgada logo abaixo da faixa: pixels soltos (o corpo de verdade aparece entre eles).
	float perto = clamp(1.0 + d / (pixel * 3.0), 0.0, 1.0);
	if (d < -largura * 0.5 && r < perto * 0.55) {
		discard;
	}
	// Grade: as paredes das células cortando a superfície viram linhas.
	vec3 g = min(f, 1.0 - f);
	float parede = min(min(g.x, g.y), g.z);
	float grade = 1.0 - smoothstep(0.03, 0.11, parede);
	// Pixel cintilando e colunas de dados subindo.
	float cintila = sorteio(cel + floor(TIME * 11.0));
	float dado = step(0.8, sorteio(vec3(cel.x, floor(q.y - TIME * subida), cel.z)));
	// Linhas de varredura finas correndo para cima.
	float varre = smoothstep(0.75, 1.0, sin(p_mundo.y * 70.0 - TIME * 18.0));
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);

	vec3 c = cor_fundo.rgb * (0.7 + 1.6 * cintila);
	c = mix(c, cor.rgb, grade * 0.85);
	c += cor.rgb * (dado * 0.75 + varre * 0.18 + borda * 0.7);
	// Faixa de luz: branca no meio, na cor nas beiradas.
	float faixa = 1.0 - smoothstep(0.0, largura * 0.5, abs(d));
	c = mix(c, mix(cor.rgb, vec3(1.0), 0.75), faixa);
	c = mix(c, vec3(1.0), branco);
	ALBEDO = c;
}
