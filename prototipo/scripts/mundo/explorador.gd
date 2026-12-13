class_name Explorador
extends CharacterBody3D
## Explorador do mundo (movimento-do-explorador.md; ADR-0007): andar, correr, agachar, pular e mirar; ruído por
## passo e Fôlego (golpes das criaturas, janela de 1,0 s, regeneração; derrota em 0).
## Movido por move_and_slide() no _physics_process. O comando do quadro (direção, correr, mirar, agachar, pulo) é
## escrito pelo ControleExplorador (filho), que só roda no contexto EXPLORACAO; sem comando, o explorador para.
## Publica o ruído (posição e raio) a cada passo, pulo e aterrissagem; quem ouve é a Percepção (regra 5).

## Grupo do explorador (o capim lê a posição dele para afastar as lâminas).
const GRUPO: StringName = &"explorador"

## Emitido ao sair do chão num pulo.
signal pulou()
## Um evento de ruído: posição e raio (m) publicados para a Percepção (movimento-do-explorador.md, regra 5).
signal ruido(posicao: Vector3, raio: float)
## Um golpe foi aceito: dano ao Fôlego e de onde veio.
signal golpeado(dano: float, origem: Vector3)
## Fôlego chegou a 0 (regra 10). A raiz da Região processa a derrota.
signal derrotado()

## Escala do pivô da câmera (o explorador usa 1).
var escala := 1.0
## Comando do quadro: direção 2D já filtrada pela zona morta, no espaço da câmera.
var direcao := Vector2.ZERO
var correr := false
## Corrida alternada (Shift / L3 liga e desliga; playtest do Marco A). O ControleExplorador escreve; a HUD lê.
var corrida_ligada := false
var mirando := false
## Agachado (alterna com C / B; regra 1). Pular levanta.
var agachado := false
var pulo_pedido := false
## Sentado num banco (Salão; playtest de 2026-12-12): parado no assento até levantar.
var sentado := false
## Giro da câmera; o movimento é relativo a ela.
var yaw_camera := 0.0
## Ritmo calculado no último quadro de física.
var ritmo: RegrasMovimento.Ritmo = RegrasMovimento.Ritmo.PARADO
var ajustes: AjustesExploracao
## Fôlego (regras 9 e 10).
var folego: Folego
## Moitas de capim alto da Região: Vector4(x, y, z, raio). A raiz injeta (Percepção, regra 3).
var zonas_capim: Array[Vector4] = []

var _travado := 0.0
var _revelado := 0.0
var _empurrado := 0.0
var _ate_passo := 0.0
var _no_chao := true
## Efeitos de movimento dos ecos (poderes-assinatura.md, regra 6): avanço do investir (velocidade e tempo que falta)
## e planar (tempo que falta; acaba ao tocar o chão).
var _investida := Vector3.ZERO
var _investida_t := 0.0
var _planar_t := 0.0
var _planar_queda := 2.2
## No ar depois de um saltar_alto: sobe reto e, no alto, paira e avança até pousar.
var _salto_eco := false
var _salto_no_alto := false
var _salto_avanco := Vector3.ZERO
var _salto_pairar := 0.0
## Transparência do corpo por fonte (0 opaco, 1 invisível): a câmera perto demais e o escondido no capim
## (suavizado). O corpo usa a maior das duas (transparencia_combinada), uma não apaga a outra.
var _t_camera := 0.0
var _t_escondido := 0.0
var _t_aplicada := 0.0
var _materiais_transparentes: Dictionary[MeshInstance3D, StandardMaterial3D] = {}

## Onde o Explorador fica de pé ao levantar do banco.
var _ao_levantar := Transform3D.IDENTITY

@onready var _malha: Node3D = $Malha


func _ready() -> void:
	add_to_group(GRUPO)
	ajustes = Dados.ajustes(&"exploracao") as AjustesExploracao
	collision_layer = Camadas.ATORES
	collision_mask = Camadas.TERRENO | Camadas.OBSTACULOS | Camadas.CRIATURAS
	floor_max_angle = deg_to_rad(ajustes.rampa_max_graus)
	folego = Folego.new(ajustes)
	folego.esgotado.connect(func() -> void: derrotado.emit())


## Alterna agachado (regra 1).
func alternar_agachar() -> void:
	agachado = not agachado


## Dentro de capim alto (zonas_capim)?
func no_capim() -> bool:
	return RegrasPercepcao.dentro_de_capim(global_position, zonas_capim)


## Escondido (Percepção, regra 3): agachado no capim alto e não revelado por um arremesso ou eco.
func escondido() -> bool:
	return RegrasPercepcao.escondido(agachado, no_capim(), _revelado > 0.0)


## Usar um eco ou arremessar algo revela por `segundos` (Percepção, regra 3).
func revelar(segundos: float) -> void:
	_revelado = maxf(_revelado, segundos)


## true sem comando de movimento (a Percepção não sente o escondido parado, regra 5).
func parado() -> bool:
	return ritmo == RegrasMovimento.Ritmo.PARADO


## Golpe de uma criatura (ia-de-criatura.md, regra 12): tira Fôlego e empurra para longe de `origem`. Recusado na
## janela de 1,0 s (A5). Devolve true se foi aceito.
func receber_golpe(dano: float, origem: Vector3) -> bool:
	if folego == null or not folego.golpe(dano):
		return false
	var fora := global_position - origem
	fora.y = 0.0
	if fora.length() < 0.01:
		fora = global_basis.z
	fora = fora.normalized() * ajustes.empurrao_golpe
	velocity.x = fora.x
	velocity.z = fora.z
	_empurrado = ajustes.tempo_empurrao
	golpeado.emit(dano, origem)
	return true


## Eco saltar_alto: pulo que alcança uma borda de `altura` m (a escalada normal vai até 1,8 m; travessia-e-bloqueios.md,
## regra 4). Sobe reto; no alto, paira `pairar` s e se projeta para a frente (`direcao`, `avanco` m/s) para pousar
## em cima da borda.
func saltar_alto(altura: float, direcao: Vector3, avanco: float, pairar := 0.25) -> void:
	_investida_t = 0.0
	var plano := Vector3(direcao.x, 0.0, direcao.z)
	_salto_avanco = plano.normalized() * avanco if plano.length() > 0.01 else Vector3.ZERO
	_salto_pairar = pairar
	_salto_no_alto = false
	velocity.x = 0.0
	velocity.z = 0.0
	# Um pouco acima da borda para os pés passarem por cima.
	velocity.y = RegrasMovimento.velocidade_pulo(altura + 0.35, ajustes.gravidade)
	_salto_eco = true
	agachado = false
	pulou.emit()


## Eco investir: avança `distancia` m em linha reta na `direcao`, sem cair (cruza vãos de até 4 m).
func investir(direcao: Vector3, distancia: float, velocidade_investida: float) -> void:
	var plano := Vector3(direcao.x, 0.0, direcao.z)
	if plano.length() < 0.01 or velocidade_investida <= 0.0:
		return
	_investida = plano.normalized() * velocidade_investida
	_investida_t = distancia / velocidade_investida
	agachado = false


## Eco planar: até tocar o chão (ou `duracao` s), a queda não passa de `queda_max` m/s (a queda com planar não fere).
func planar(duracao: float, queda_max: float) -> void:
	_planar_t = duracao
	_planar_queda = queda_max


## Ponto do aparelho do scanner (a tela no pulso esquerdo), de onde saem o feixe do scan e o disparo do eco.
func ponto_scanner() -> Vector3:
	var tela := get_node_or_null(^"Malha/Quadril/Tronco/BracoEsq/Antebraco/Tela") as Node3D
	return tela.global_position if tela != null else global_position + Vector3.UP * 1.3


## Gesto de disparo do eco: o braço do scanner sobe e dá um tranco (ModeloExplorador).
func gesto_disparo() -> void:
	if _malha != null and _malha.has_method(&"gesto_disparo"):
		_malha.call(&"gesto_disparo")


## true com os pés no chão firme: no chão e não em cima de uma estrutura de eco (ponte ou pilar). O salto alto e o
## avanço só saem daqui (RegrasTravessia.movimento_pede_chao).
func pisando_firme() -> bool:
	if not is_on_floor():
		return false
	for i: int in get_slide_collision_count():
		var col := get_slide_collision(i)
		if col.get_normal().dot(up_direction) > 0.7 and col.get_collider() is EstruturaEco:
			return false
	return true


## true durante o avanço do investir.
func investindo() -> bool:
	return _investida_t > 0.0


## true enquanto plana.
func planando() -> bool:
	return _planar_t > 0.0


## Senta no assento `t` (origem no chão, sob o quadril; -Z = para onde olha) e guarda onde ficar ao levantar.
func sentar(t: Transform3D, ao_levantar: Transform3D) -> void:
	teleportar(t)
	_ao_levantar = ao_levantar
	corrida_ligada = false
	sentado = true


## Levanta do banco para a frente dele. Sem efeito se não estiver sentado.
func levantar() -> void:
	if not sentado:
		return
	sentado = false
	teleportar(_ao_levantar)


## Zera o comando (contexto fora da Exploração).
func zerar_comando() -> void:
	direcao = Vector2.ZERO
	correr = false
	mirando = false
	pulo_pedido = false


## Para o explorador por `segundos` (animação do arremesso; movimento-do-explorador.md, regra 12).
func travar(segundos: float) -> void:
	_travado = maxf(_travado, segundos)


## Velocidade no plano do chão (m/s).
func velocidade_plana() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Transparência pedida pela câmera quando chega perto demais (camera-terceira-pessoa.md, regra 7).
func definir_transparencia_camera(t: float) -> void:
	_t_camera = clampf(t, 0.0, 1.0)
	_aplicar_transparencia()


## Transparência pedida pelo escondido no capim (já suavizada). O _process chama com o valor do quadro.
func definir_transparencia_escondido(t: float) -> void:
	_t_escondido = clampf(t, 0.0, 1.0)
	_aplicar_transparencia()


## Transparência que o corpo mostra agora (a maior das fontes).
func transparencia_atual() -> float:
	return transparencia_combinada(_t_camera, _t_escondido)


## Combina as fontes de transparência: vale a maior, para uma não apagar a outra.
static func transparencia_combinada(t_camera: float, t_escondido: float) -> float:
	return clampf(maxf(t_camera, t_escondido), 0.0, 1.0)


## Suaviza a transparência do escondido (fórmula exponencial, como o pivô da câmera) e aplica.
func _process(delta: float) -> void:
	if ajustes == null:
		return
	var alvo := ajustes.transparencia_escondido if escondido() else 0.0
	var t := lerpf(_t_escondido, alvo, 1.0 - exp(-ajustes.k_transparencia_escondido * delta))
	if absf(t - alvo) < 0.005:
		t = alvo
	if not is_equal_approx(t, _t_escondido):
		definir_transparencia_escondido(t)


## Troca o material das peças pelo StandardMaterial3D transparente só quando a transparência combinada muda; os
## materiais ficam guardados por peça (o fade do escondido só muda o alfa, sem criar material por quadro).
func _aplicar_transparencia() -> void:
	var t := transparencia_atual()
	if is_equal_approx(t, _t_aplicada):
		return
	_t_aplicada = t
	for g in _malha.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if t <= 0.0:
			m.material_override = null
			continue
		var mat: StandardMaterial3D = _materiais_transparentes.get(m)
		if mat == null:
			mat = StandardMaterial3D.new()
			mat.albedo_color = _cor_da_malha(m)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_materiais_transparentes[m] = mat
		mat.albedo_color.a = 1.0 - t
		m.material_override = mat


## Cor de uma peça do boneco: o material é o toon do projeto (uniform `cor`) ou um StandardMaterial3D.
func _cor_da_malha(m: MeshInstance3D) -> Color:
	var base: Material = m.get_surface_override_material(0) if m.get_surface_override_material_count() > 0 else null
	if base == null and m.mesh and m.mesh.get_surface_count() > 0:
		base = m.mesh.surface_get_material(0)
	if base is StandardMaterial3D:
		return (base as StandardMaterial3D).albedo_color
	if base is ShaderMaterial:
		var valor: Variant = (base as ShaderMaterial).get_shader_parameter(&"cor")
		if valor is Color:
			return valor
	return Color.WHITE


## Coloca o explorador num ponto sem "risco" da interpolação (início de cena / reaparecer).
func teleportar(t: Transform3D) -> void:
	global_position = t.origin
	rotation = Vector3(0, t.basis.get_euler().y, 0)
	velocity = Vector3.ZERO
	zerar_comando()
	agachado = false
	sentado = false
	_empurrado = 0.0
	_revelado = 0.0
	_investida_t = 0.0
	_planar_t = 0.0
	_salto_eco = false
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_travado = maxf(0.0, _travado - delta)
	_revelado = maxf(0.0, _revelado - delta)
	_empurrado = maxf(0.0, _empurrado - delta)
	if folego != null:
		folego.passo(delta)
	if sentado:
		# No banco: parado no assento (sem gravidade nem colisão com o banco) até levantar.
		velocity = Vector3.ZERO
		ritmo = RegrasMovimento.Ritmo.PARADO
		pulo_pedido = false
		return
	var comando: Vector2 = Vector2.ZERO if _travado > 0.0 or _empurrado > 0.0 else direcao
	var intensidade := comando.length()
	ritmo = RegrasMovimento.ritmo(intensidade, correr, mirando, agachado)
	var v := RegrasMovimento.velocidade_alvo(ritmo, intensidade, mirando, ajustes)
	var dir3 := RegrasMovimento.direcao_mundo(comando, yaw_camera)
	var plano := Vector2(dir3.x, dir3.z)
	var alvo := plano.normalized() * v if plano.length() > 0.0 else Vector2.ZERO
	if _empurrado <= 0.0 and not _salto_eco:
		var h := RegrasMovimento.acelerar(Vector2(velocity.x, velocity.z), alvo, delta, ajustes.aceleracao,
				ajustes.desaceleracao)
		velocity.x = h.x
		velocity.z = h.y
	if is_on_floor() and pulo_pedido:
		velocity.y = RegrasMovimento.velocidade_pulo(ajustes.altura_pulo, ajustes.gravidade)
		agachado = false
		pulou.emit()
		ruido.emit(global_position, ajustes.raio_ruido_base * ajustes.nivel_pulo)
	else:
		velocity.y = maxf(velocity.y - ajustes.gravidade * delta, -ajustes.velocidade_queda_max)
	pulo_pedido = false
	if _investida_t > 0.0:
		# Investir: velocidade fixa em linha reta, sem gravidade, até acabar a distância.
		_investida_t -= delta
		velocity.x = _investida.x
		velocity.z = _investida.z
		velocity.y = 0.0
	if _planar_t > 0.0:
		_planar_t -= delta
		velocity.y = maxf(velocity.y, -_planar_queda)
	if _salto_eco:
		if not _salto_no_alto and velocity.y <= 0.0:
			_salto_no_alto = true
		if _salto_no_alto:
			velocity.x = _salto_avanco.x
			velocity.z = _salto_avanco.z
			if _salto_pairar > 0.0:
				_salto_pairar -= delta
				velocity.y = maxf(velocity.y, -0.5)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	move_and_slide()
	if is_on_floor() and velocity.y <= 0.0:
		_planar_t = 0.0
		_salto_eco = false
	_publicar_ruido(delta)

	# Mirando fica de frente para a mira e anda de lado (regra 3); senão vira para onde anda.
	var peso := 1.0 - exp(-ajustes.k_giro * delta)
	if mirando:
		rotation.y = lerp_angle(rotation.y, yaw_camera, peso)
	elif plano.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir3.x, -dir3.z), peso)


## Um evento de ruído por passo (cadência do ritmo) e um pontual ao aterrissar (movimento-do-explorador.md, regra 5).
func _publicar_ruido(delta: float) -> void:
	var no_chao := is_on_floor()
	if no_chao and not _no_chao:
		ruido.emit(global_position, ajustes.raio_ruido_base * ajustes.nivel_aterrissagem)
	_no_chao = no_chao
	if not no_chao or ritmo == RegrasMovimento.Ritmo.PARADO:
		_ate_passo = 0.0
		return
	_ate_passo -= delta
	if _ate_passo <= 0.0:
		_ate_passo += RegrasMovimento.intervalo_passo(ritmo, ajustes)
		ruido.emit(global_position, RegrasMovimento.raio_ruido(ritmo, ajustes))
