class_name Lembranca
extends Node
## Toca a lembrança de uma região (design/conteudo/historia-completa.md, seção 6): uma cena de câmera em que uma
## TelaDeLuz mostra gente que ninguém lembra mais. Os eventos da cena mandam na tela: `quadro_<id>` troca o desenho,
## `ultimo_<id>` mostra o último, que treme e apaga. Vista uma vez, dá para rever, sem os comentários do Lume.

## Acabou (ou foi pulada); `primeira` = ainda não tinha sido vista neste save.
signal acabou(primeira: bool)

const PREFIXO := "lembranca_"
const QUADRO := "quadro_"
const ULTIMO := "ultimo_"
## O último quadro: quando (s) começa a tremer e quando já apagou.
const TREME := 2.4
const APAGA := 4.4

var mundo: MundoTeralume
var tela: TelaDeLuz
var diretor: DiretorCena
var id: StringName

var _primeira := true


## Id da cena da lembrança de `regiao`.
static func cena_de(regiao: StringName) -> StringName:
	return StringName(PREFIXO + regiao)


static func vista(regiao: StringName) -> bool:
	return Jogo.estado != null and Jogo.estado.cenas_vistas.has(cena_de(regiao))


## Começa a lembrança de `regiao` com a tela em `onde`. `alvos` se soma a "marco" (a tela), "jogador" e "lume".
## null = a cena não existe.
static func tocar(p_mundo: MundoTeralume, regiao: StringName, figuras: FigurasDeLuz, onde: Transform3D, largura: float,
		alvos: Dictionary = {}) -> Lembranca:
	var cena := CenaDados.do_id(cena_de(regiao))
	if cena == null:
		return null
	var l := Lembranca.new()
	l.name = "Lembranca"
	l.mundo = p_mundo
	l.id = cena.id
	l._primeira = not vista(regiao)
	p_mundo.add_child(l)
	l._comecar(cena if l._primeira else sem_o_lume(cena), figuras, onde, largura, alvos)
	return l


## A cena só com o que a luz mostra: de novo, o Lume não se espanta.
static func sem_o_lume(cena: CenaDados) -> CenaDados:
	var c := cena.duplicate() as CenaDados
	c.planos = cena.planos.filter(func(p: PlanoDados) -> bool: return p.alvo != &"lume")
	c.fala_depois = null
	return c


func _comecar(cena: CenaDados, figuras: FigurasDeLuz, onde: Transform3D, largura: float, alvos: Dictionary) -> void:
	tela = TelaDeLuz.criar(figuras, largura)
	mundo.add_child(tela)
	tela.global_transform = onde
	var e := mundo.explorador
	var frente := onde.basis.z
	var rumo := atan2(-frente.x, -frente.z)
	var todos := {
		&"marco": func() -> Array: return [onde.origin, rumo],
		&"jogador": func() -> Array: return [e.global_position, e.global_rotation.y],
		&"lume": func() -> Array:
			var l := mundo.ouvinte_lume.lume if mundo.ouvinte_lume != null else null
			return [l.global_position, l.rumo_atual()] if l != null else [onde.origin, rumo],
	}
	todos.merge(alvos, true)
	diretor = DiretorCena.tocar(PalcoMundo.do_mundo(mundo), cena, todos)
	mundo.cenas.diretor = diretor
	diretor.evento.connect(_ao_evento)
	diretor.terminada.connect(_ao_terminar.bind(cena), CONNECT_ONE_SHOT)
	# O primeiro plano começou antes da ligação acima.
	_ao_evento(cena.planos[0].evento)


func _ao_evento(nome: StringName) -> void:
	var n := String(nome)
	if n.begins_with(QUADRO):
		tela.mostrar(StringName(n.trim_prefix(QUADRO)))
		tela.clarear(1.0, 0.7)
	elif n.begins_with(ULTIMO):
		tela.mostrar(StringName(n.trim_prefix(ULTIMO)))
		var t := create_tween()
		t.tween_interval(TREME)
		t.tween_method(tela.tremer, 0.0, 1.0, APAGA - TREME)
		t.parallel().tween_callback(tela.clarear.bind(0.0, 0.9)).set_delay(APAGA - TREME - 0.9)


func _ao_terminar(_completa: bool, cena: CenaDados) -> void:
	tela.queue_free()
	mundo.explorador.zerar_comando()
	if _primeira:
		Jogo.marcar_cena_vista(id)
		if cena.fala_depois != null and mundo.ouvinte_lume != null:
			mundo.ouvinte_lume.dizer_com_voz(cena.fala_depois)
		if Fluxo.cena() == mundo:
			Fluxo.autosalvar(&"cena")
	acabou.emit(_primeira)
	queue_free()
