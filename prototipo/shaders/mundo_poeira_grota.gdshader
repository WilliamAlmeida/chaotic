// Poeira no ar da Grota Velha (frente H4; ArGrota.poeira): cada instância do MultiMesh é um pontinho virado para a
// câmera, que flutua devagar em volta do seu lugar e pisca. INSTANCE_CUSTOM = (semente, velocidade, tamanho, fase).
// Some bem perto da lente e longe. Aditivo, sem luz. Todo o movimento é no shader (nada por quadro no GDScript).
// Alvo: GL Compatibility (desktop e mobile). Custo: mínimo, sem textura.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.95, 0.8, 1.0);
// Tamanho (m) de um ponto e força do brilho.
uniform float tamanho = 0.05;
uniform float forca : hint_range(0.0, 4.0) = 1.1;
// Quanto (m) cada ponto passeia em volta do seu lugar.
uniform float deriva = 0.55;
// Distâncias (m) da lente: some perto e longe.
uniform float apagar_perto = 1.2;
uniform float apagar_longe = 40.0;

varying float brilho;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	float t = TIME * (0.12 + 0.22 * d.y);
	vec3 desvio = vec3(sin(t + d.x * 6.283), sin(t * 0.7 + d.w * 6.283) * 0.6, cos(t * 0.9 + d.x * 12.0)) * deriva;
	vec4 centro = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + desvio, 1.0);
	centro.xy += VERTEX.xy * tamanho * d.z;
	POSITION = PROJECTION_MATRIX * centro;
	float pisca = 0.5 + 0.5 * sin(TIME * (1.1 + d.y * 1.8) + d.w * 40.0);
	float dist = -centro.z;
	brilho = pisca * pisca * smoothstep(apagar_perto * 0.5, apagar_perto * 2.0, dist)
			* (1.0 - smoothstep(apagar_longe * 0.6, apagar_longe, dist));
}

void fragment() {
	float r = length(UV);
	ALBEDO = cor.rgb * forca;
	ALPHA = (1.0 - smoothstep(0.15, 1.0, r)) * brilho;
}
