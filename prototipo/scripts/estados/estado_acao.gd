class_name EstadoAcao
extends Estado
## Executando um golpe: básico, projétil, área, investida ou salto. Cada um tem o seu tempo de aviso
## (Lutador.tempo_preparo: AjustesCombate × mult_preparo do NPC), o seu instante de acerto e a sua duração;
## ao terminar, volta para Livre.

## Intervalo (s) entre as imagens residuais do rastro da investida.
const PASSO_RASTRO := 0.05
## Cor do arco do golpe básico (dourado: branco some no chão claro das arenas).
const COR_BASICO := Color(1.0, 0.78, 0.2)

var tipo := ""
var t := 0.0
var ataque: PoderDados

var _feito := false
var _direcao := Vector3.ZERO
var _inicio := Vector3.ZERO
var _destino := Vector3.ZERO
var _preparo := 0.0
var _rastro_t := 0.0
## Aparência do golpe (só visual) e se os rastros/peça do corpo já saíram neste golpe.
var _vis: VisualPoder
var _arrancou := false


## direcao: investida. inicio/destino: salto (destino também é o centro da área lançada).
func preparar(ataque_: PoderDados, direcao := Vector3.ZERO, inicio := Vector3.ZERO, destino := Vector3.ZERO) -> void:
	ataque = ataque_
	_direcao = direcao
	_inicio = inicio
	_destino = destino


func entrar() -> void:
	tipo = ataque.arquetipo
	t = 0.0
	_feito = false
	_rastro_t = 0.0
	_arrancou = false
	_vis = VisualPoder.de(ataque)
	_preparo = lutador.tempo_preparo(ataque)
	# O salto move o lutador por uma parábola, sem física.
	usa_fisica = tipo != "salto"


func sair() -> void:
	tipo = ""


func fisica(delta: float) -> Vector3:
	t += delta
	var l := lutador
	var resultado := Vector3.ZERO
	match tipo:
		"basico":
			if not _feito and t >= 0.15:
				_feito = true
				var ponto := l.global_position + l.frente() * 1.2 * l.escala + Vector3(0, 1.0 * l.escala, 0)
				Efeitos.arco_corte(l.get_parent(), ponto, l.frente(), COR_BASICO, 1.7 * l.escala, 0.5, 0.2)
				if l.alvo and l.distancia_plana(l.alvo) <= Lutador.ALCANCE_BASICO * maxf(l.escala, l.alvo.escala) \
						and absf(l.alvo.global_position.y - l.global_position.y) < 2.2:
					Combate.aplicar_ataque(ataque, l, l.alvo, l.local)
			if t >= 0.35:
				_terminar()
		"projetil":
			if not _feito and t >= _preparo:
				_feito = true
				l.encarar_alvo()
				l.disparar_projetil(ataque)
			if t >= _preparo + 0.2:
				_terminar()
		"area":
			if ataque.area_lancada():
				# Área lançada: o impacto é agendado pelo Lutador; aqui é só o gesto de lançar.
				if t >= 0.35:
					_terminar()
			else:
				if not _feito and t >= _preparo:
					_feito = true
					l.golpe_em_area(ataque, l.global_position)
				if t >= _preparo + 0.25:
					_terminar()
		"investida":
			if t < _preparo:
				pass
			elif t < _preparo + ataque.duracao_investida(Lutador.DURACAO_INVESTIDA):
				resultado = _avancar(delta)
			else:
				_terminar()
		"salto":
			# Preparação no chão (_preparo) e depois o voo em parábola.
			var voo: float = l.ajustes.duracao_salto
			var k := clampf((t - _preparo) / voo, 0.0, 1.0)
			l.global_position = _inicio.lerp(_destino, k) + Vector3(0, sin(k * PI) * 4.5, 0)
			l.velocity = Vector3.ZERO
			if k > 0.0:
				if not _arrancou:
					_arrancou = true
					var rumo_salto: Vector3 = _destino - _inicio
					EfeitoPoder.arrancada(l, _vis, l.cor_ataque(ataque), rumo_salto, voo, l.escala)
				_deixar_rastro(delta)
			if k >= 1.0 and not _feito:
				_feito = true
				l.golpe_em_area(ataque, l.global_position)
				l.passivas.ao_saltar(_inicio)
			if t >= _preparo + voo + 0.2:
				_terminar()
	return resultado


## Investida: avança, corrige de leve o rumo se o poder é teleguiado, deixa rastro e acerta ao encostar.
func _avancar(delta: float) -> Vector3:
	var l := lutador
	if not _arrancou:
		_arrancou = true
		EfeitoPoder.arrancada(l, _vis, l.cor_ataque(ataque), _direcao,
			ataque.duracao_investida(Lutador.DURACAO_INVESTIDA), l.escala)
	if l.alvo and not _feito:
		var para_alvo: Vector3 = l.alvo.global_position - l.global_position
		para_alvo.y = 0.0
		if l.alvo.miragem_t <= 0.0 and not l.alvo.escondido:
			_direcao = Combate.guiar(_direcao, para_alvo, ataque.teleguiado, ataque.raio_teleguiado,
				l.ajustes.cone_teleguiado_graus, delta)
		l.virar_para(_direcao, 1.0)
	_deixar_rastro(delta)
	if not _feito and l.alvo \
			and l.global_position.distance_to(l.alvo.global_position) <= 1.9 * maxf(l.escala, l.alvo.escala):
		_feito = true
		EfeitoPoder.impacto_investida(l.get_parent(), l.alvo.centro(), _direcao, _vis, l.cor_ataque(ataque), l.escala)
		var antes: float = l.alvo.energia
		Combate.aplicar_ataque(ataque, l, l.alvo, l.local)
		EfeitoPoder.apos_acerto(l, _vis, antes - l.alvo.energia, l.ajustes)
	return _direcao * ataque.velocidade_investida()


## Rastro do corpo na investida e no salto (imagens residuais, chamas, fumaça, areia... pelo VisualPoder).
func _deixar_rastro(delta: float) -> void:
	_rastro_t -= delta
	if _rastro_t > 0.0:
		return
	_rastro_t = PASSO_RASTRO
	var l := lutador
	var rumo: Vector3 = _direcao if tipo == "investida" else _destino - _inicio
	EfeitoPoder.rastro_corpo(l.get_parent(), l.global_position, _vis, l.cor_ataque(ataque), 1.8 * l.escala, rumo, l)


func _terminar() -> void:
	maquina.ir(&"Livre")
