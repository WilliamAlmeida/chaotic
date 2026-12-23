// Luneta da TelaTelescopio: tudo preto fora do círculo de raio `abertura` (fração da altura da tela), com o aro de
// latão, os riscos de medida, a sombra da borda do vidro e uma cruz fina no meio. A mesma íris fecha sobre o Salão.
shader_type canvas_item;

uniform vec2 tamanho = vec2(1920.0, 1080.0);
uniform float abertura = 0.46;
// 0 = íris sobre o Salão (sem vidro nem cruz); 1 = olhando pela lente.
uniform float vidro : hint_range(0.0, 1.0) = 1.0;
uniform vec4 cor_aro : source_color = vec4(0.91, 0.72, 0.35, 1.0);
uniform vec4 cor_aro_escuro : source_color = vec4(0.36, 0.23, 0.1, 1.0);

void fragment() {
	vec2 p = (UV - 0.5) * tamanho / tamanho.y;
	float r = length(p);
	float px = 1.5 / tamanho.y;
	float ang = atan(p.y, p.x);
	// Vidro: sombra suave perto da borda, um azul leve e o reflexo no alto à esquerda.
	float borda = smoothstep(abertura * 0.72, abertura, r);
	vec4 c = vec4(0.01, 0.015, 0.05, borda * 0.85 * vidro);
	float reflexo = smoothstep(0.02, 0.0, abs(r - abertura * 0.9)) * smoothstep(0.75, 0.0, abs(ang + 2.3));
	c = mix(c, vec4(0.75, 0.9, 1.0, 0.22), reflexo * vidro);
	// Cruz de mira aberta no centro e riscos nos eixos.
	vec2 q = abs(p);
	float linha = (1.0 - smoothstep(px * 0.5, px * 1.2, min(q.x, q.y))) * step(0.045, r) * step(r, abertura * 0.94);
	float eixo = max(q.x, q.y);
	float risco = (1.0 - smoothstep(px * 0.6, px * 1.4, abs(fract(eixo / 0.05 + 0.5) - 0.5) * 0.05)) * step(min(q.x, q.y), 0.006)
			* step(0.06, r) * step(r, abertura * 0.94);
	c = mix(c, vec4(0.85, 0.95, 1.0, 0.3), max(linha * 0.55, risco) * vidro);
	// Aro de latão com riscos de medida e, fora dele, o tubo escuro.
	float espessura = 0.026 * smoothstep(0.0, 0.2, abertura);
	float fora = smoothstep(abertura - px, abertura, r);
	float no_aro = (r - abertura) / max(espessura, 0.0001);
	vec3 latao = mix(cor_aro.rgb, cor_aro_escuro.rgb, abs(no_aro - 0.35) * 1.3);
	float marca = step(0.86, fract(ang * 72.0 / TAU)) * step(0.25, no_aro) * step(no_aro, 0.75);
	latao = mix(latao, cor_aro_escuro.rgb * 0.6, marca * 0.8);
	float tubo_r = clamp((r - abertura - espessura) / 0.5, 0.0, 1.0);
	vec3 tubo = mix(vec3(0.045, 0.04, 0.075), vec3(0.008, 0.008, 0.018), pow(tubo_r, 0.5));
	vec3 externo = mix(latao, tubo, smoothstep(espessura - px, espessura, r - abertura));
	COLOR = mix(c, vec4(externo, 1.0), fora);
}
