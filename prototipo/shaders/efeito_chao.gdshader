// Desenhos no chão: aviso do golpe (telégrafo) e marca que fica depois do impacto.
// forma 0 = círculo (UV 0..1 cobre o diâmetro); forma 1 = faixa (UV.x atravessa, UV.y ao longo, 1 = começo).
// A borda tem um filete escuro por fora para não sumir em chão claro; o preenchimento cresce com
// `preenchimento` (0..1) e o desenho do `estilo` diz que golpe é. Tamanho e tempo são do código, não daqui.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec4 cor : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform vec4 cor_borda : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform vec4 cor_escura : source_color = vec4(0.07, 0.05, 0.09, 1.0);
uniform float preenchimento : hint_range(0.0, 1.0) = 1.0;
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
// 0 padrao, 1 ondas, 2 rachaduras, 3 chamas, 4 espiral, 5 runa, 6 alvo, 7 pauta, 8 placas, 9 fumaca,
// 10 sol, 11 setas, 12 queimado, 13 molhado, 14 eletrico (marca da Tempestade).
uniform int estilo = 0;
uniform int forma = 0;
// Marca: sem borda e sem preenchimento progressivo (só o desenho, que esmaece).
uniform bool marca = false;
uniform float largura_borda = 0.07;
// Faixa: tamanho em metros (largura, comprimento) para o desenho não esticar.
uniform vec2 metros = vec2(1.0, 1.0);
uniform float semente = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + semente * 17.0) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Linha de 0 a 1 (1 em cima da linha) com meia-largura w.
float linha(float d, float w) {
	return 1.0 - smoothstep(w * 0.6, w, abs(d));
}

// Desenho do estilo em coordenadas p (círculo: -1..1; faixa: metros), r = distância ao centro, ang = ângulo.
float desenho(vec2 p, float r, float ang) {
	float t = TIME;
	if (estilo == 1) {
		return smoothstep(0.55, 0.9, sin(r * 26.0 - t * 7.0));
	} else if (estilo == 2) {
		float n = 7.0;
		float a = ang / 6.2831853 * n + 0.18 * sin(r * 11.0 + semente) + 0.08 * sin(r * 37.0);
		float raio = linha(fract(a) - 0.5, 0.045) * step(0.12, r);
		float galho = linha(fract(a * 2.0 + 0.3 * r) - 0.5, 0.03) * step(0.55, r) * step(r, 0.85);
		return max(raio, galho * 0.8);
	} else if (estilo == 3) {
		float lingua = 0.72 - 0.16 * abs(sin(ang * 7.0 + t * 5.0)) - 0.06 * sin(ang * 13.0 - t * 9.0);
		return smoothstep(lingua - 0.02, lingua + 0.02, r) * 0.9;
	} else if (estilo == 4) {
		return smoothstep(0.75, 0.95, fract(ang / 6.2831853 * 3.0 + r * 1.6 - t * 0.9)) * step(0.08, r);
	} else if (estilo == 5) {
		// Hexágono e triângulo inscrito (runa do cristal).
		vec2 q = abs(p);
		float hex = max(q.x * 0.866 + q.y * 0.5, q.y);
		float tri = max(p.y * -1.0, max(p.x * 0.866 + p.y * 0.5, -p.x * 0.866 + p.y * 0.5));
		return max(linha(hex - 0.62, 0.045), linha(tri - 0.34, 0.035));
	} else if (estilo == 6) {
		float cruz = max(linha(p.x, 0.035), linha(p.y, 0.035)) * step(0.22, r) * step(r, 0.88);
		return max(cruz, max(linha(r - 0.5, 0.035), linha(r - 0.18, 0.03)));
	} else if (estilo == 7) {
		// Pauta: cinco linhas que ondulam.
		float y = p.y * 2.2 + 0.12 * sin(p.x * 5.0 + t * 3.0);
		return linha(fract(y + 0.5) - 0.5, 0.06) * step(abs(p.y), 0.95);
	} else if (estilo == 8) {
		// Placas: grade hexagonal de pedra.
		vec2 g = p * 3.2;
		vec2 c = vec2(g.x + g.y * 0.5, g.y * 0.866);
		vec2 f = fract(c) - 0.5;
		return linha(max(abs(f.x), abs(f.y)) - 0.46, 0.05);
	} else if (estilo == 9) {
		return smoothstep(0.45, 0.75, ruido(p * 3.5 + vec2(t * 0.4, -t * 0.25)));
	} else if (estilo == 10) {
		return smoothstep(0.86, 0.97, abs(sin(ang * 6.0 + t * 1.5))) * step(0.15, r);
	} else if (estilo == 11) {
		// Setas (divisas) que correm para a frente.
		return smoothstep(0.62, 0.8, fract(p.y * 0.9 - abs(p.x) * 0.9 - t * 2.4));
	} else if (estilo == 12) {
		float n = ruido(p * 5.0);
		return smoothstep(0.35, 0.6, n) * (1.0 - smoothstep(0.75, 1.0, r));
	} else if (estilo == 13) {
		float n = ruido(p * 2.5);
		return smoothstep(0.3, 0.5, n) * 0.8;
	} else if (estilo == 14) {
		// Elétrico: seis riscos em zigue-zague saindo do centro, com um ponto chamuscado no meio.
		float n = 6.0;
		float zig = 0.07 * sin(r * 31.0 + semente * 3.0) + 0.05 * sign(sin(r * 17.0 + semente));
		float a = ang / 6.2831853 * n + zig;
		float risco = linha(fract(a) - 0.5, 0.05 * (1.0 - r * 0.6)) * step(0.1, r) * (1.0 - smoothstep(0.7, 0.95, r));
		float miolo = 1.0 - smoothstep(0.12, 0.28, r);
		return max(risco, miolo * 0.7);
	}
	return 0.0;
}

void fragment() {
	vec2 p;
	float r;
	float ang;
	float borda_d;
	float progresso;
	if (forma == 0) {
		p = (UV - 0.5) * 2.0;
		r = length(p);
		ang = atan(p.y, p.x);
		if (r > 1.0) {
			discard;
		}
		borda_d = 1.0 - r;
		progresso = r;
	} else {
		float x = (UV.x - 0.5) * 2.0;
		float ao_longo = 1.0 - UV.y;
		p = vec2(x * metros.x * 0.5, ao_longo * metros.y);
		r = abs(x);
		ang = 0.0;
		borda_d = min(1.0 - abs(x), min(ao_longo, 1.0 - ao_longo) * metros.y / max(metros.x, 0.01));
		progresso = ao_longo;
	}
	float d = desenho(p, r, ang);
	vec3 c;
	float a;
	if (marca) {
		c = estilo == 12 ? mix(cor_escura.rgb, cor.rgb, 0.25) : cor.rgb;
		a = d * 0.85;
		if (estilo == 12) {
			// Queimado: miolo escuro e borda que ainda brilha.
			c = mix(c, cor_borda.rgb * 1.6, smoothstep(0.6, 0.8, r) * (1.0 - smoothstep(0.85, 1.0, r)));
			a = max(a, 0.6 * (1.0 - smoothstep(0.7, 1.0, r)));
		}
		if (estilo == 14) {
			// Elétrico: chamuscado escuro com o risco ainda aceso na cor de detalhe.
			c = mix(cor_escura.rgb, cor_borda.rgb * 1.4, smoothstep(0.75, 1.0, d));
		}
	} else {
		// Fundo leve em toda a área, para ela ser lida desde o primeiro quadro.
		c = cor.rgb;
		a = 0.16;
		float cheio = step(progresso, preenchimento);
		a = max(a, 0.36 * cheio);
		// Frente do preenchimento: linha clara.
		float frente = linha(progresso - preenchimento, 0.03) * step(0.02, preenchimento);
		c = mix(c, cor_borda.rgb, frente);
		a = max(a, frente * 0.95);
		// Desenho do golpe na cor de detalhe.
		c = mix(c, cor_borda.rgb, d * 0.85);
		a = max(a, d * mix(0.45, 0.8, cheio));
		// Borda: anel claro e filete escuro por fora.
		float lb = largura_borda;
		if (borda_d < lb) {
			c = borda_d < lb * 0.38 ? cor_escura.rgb : cor_borda.rgb * 1.25;
			a = 0.95;
		}
	}
	ALBEDO = c;
	ALPHA = clamp(a * alfa, 0.0, 1.0);
}
