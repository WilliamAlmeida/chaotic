// Movimento dos cristais flutuantes do Salão, dividido por salao_cristal.gdshader e pelo contorno dele
// (salao_cristal_contorno.gdshader): os dois passes precisam mexer o vértice do mesmo jeito.
// Os cristais são instâncias de um MultiMesh; cada um traz seus números em INSTANCE_CUSTOM, então não há
// nó nem script por cristal. Alvo: GL Compatibility. Orçamento: 2 senos e 1 cosseno por vértice.

// dados.x = fase (0 a 1); dados.y = altura do sobe-e-desce (unidades da malha);
// dados.z = giro (voltas por segundo); dados.w = período do sobe-e-desce (s).
void mover_cristal(inout vec3 vertice, inout vec3 normal, vec4 dados, float tempo) {
	float angulo = (tempo * dados.z + dados.x) * TAU;
	float c = cos(angulo);
	float s = sin(angulo);
	vertice.xz = vec2(c * vertice.x + s * vertice.z, c * vertice.z - s * vertice.x);
	normal.xz = vec2(c * normal.x + s * normal.z, c * normal.z - s * normal.x);
	vertice.y += sin((tempo / max(dados.w, 0.1) + dados.x) * TAU) * dados.y;
}
