// Feixe de longe do auge (aura_auge.gd): quad que gira só em torno do Y para a câmera e alarga com a distância para
// manter uns poucos pixels na tela, para achar a criatura de longe (quando o modelo já sumiu). Some no topo e ignora a
// névoa (é um marcador: precisa furar a neblina do Bosque).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0, 0.82, 0.32, 1.0);
uniform float altura = 30.0;
uniform float alfa : hint_range(0.0, 1.0) = 1.0;
// Largura mínima (m) e largura por metro de distância (mantém o feixe com largura parecida na tela).
uniform float largura_min = 0.5;
uniform float largura_por_metro = 0.03;

varying float h;

void vertex() {
	h = clamp(VERTEX.y / altura + 0.5, 0.0, 1.0);
	vec3 olho = INV_VIEW_MATRIX[3].xyz;
	vec3 origem = MODEL_MATRIX[3].xyz;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), olho - origem + vec3(0.0001, 0.0, 0.0)));
	float largura = max(largura_min, distance(olho.xz, origem.xz) * largura_por_metro);
	vec3 mundo = origem + lado * VERTEX.x * largura + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float miolo = pow(1.0 - x, 1.5);
	float sobe = pow(1.0 - h, 1.2) * smoothstep(0.0, 0.03, h);
	ALBEDO = mix(cor.rgb, vec3(1.0, 0.95, 0.75), miolo * miolo * 0.6) * 1.3;
	ALPHA = clamp(alfa * miolo * sobe, 0.0, 1.0);
}
