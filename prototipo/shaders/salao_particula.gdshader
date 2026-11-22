// Partícula do Salão (poeira luminosa, fagulhas do Nó): ponto redondo de borda suave, sempre de frente para
// a câmera, que some quando chega perto dela. Sem isso, uma partícula a centímetros da lente vira um
// quadrado branco enorme na tela. A cor e o sumiço ao longo da vida vêm de COLOR (CPUParticles3D).
// Alvo: GL Compatibility, passe transparente aditivo. Orçamento: nenhuma textura, nenhum laço. Sem variantes.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.85, 0.95, 1.0, 1.0);
// Distância (m) da câmera em que a partícula começa a aparecer e em que já está inteira.
uniform float perto_some = 1.5;
uniform float perto_inteira = 4.0;
// Raio (fração do quad) em que o miolo do ponto termina; daí até a borda ele esmaece.
uniform float miolo : hint_range(0.0, 1.0) = 0.35;

void vertex() {
	// Billboard que mantém a escala da partícula.
	mat4 mundo = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]),
			normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	mundo = mundo * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mundo;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float raio = length(UV - 0.5) * 2.0;
	float ponto = 1.0 - smoothstep(miolo, 1.0, raio);
	float longe = smoothstep(perto_some, perto_inteira, -VERTEX.z);
	ALBEDO = cor.rgb * COLOR.rgb;
	ALPHA = COLOR.a * ponto * longe;
}
