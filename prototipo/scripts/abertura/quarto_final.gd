class_name QuartoFinal
extends CenaAParte
## A volta ao quarto (cena "quarto_final"): ainda são 3:07, a história está inteira no tablet, com uma linha nova, e a luz
## da tela pisca três vezes. O jogo não diz se foi sonho. Depois, os créditos; só então o Salão aparece de novo.

const ENTRAR := 1.4

var quarto: Quarto
var creditos: TelaCreditos


static func criar(salao: Salao, cena: CenaDados) -> QuartoFinal:
	var q := QuartoFinal.new()
	q.name = "QuartoFinal"
	q.quarto = (load(AberturaQuarto.CENA) as PackedScene).instantiate() as Quarto
	q.quarto.de_volta = true
	var alvos := {}
	for nome: StringName in [&"jogador", &"tablet", &"relogio"]:
		alvos[nome] = q.quarto.alvo.bind(nome)
	q.comecar(salao, cena, q.quarto, alvos, Color.BLACK)
	q._cobertura.color.a = 1.0
	q.create_tween().tween_property(q._cobertura, ^"color:a", 0.0, ENTRAR)
	return q


func _ao_evento(nome: StringName) -> void:
	quarto.ao_evento(nome)


func _ao_terminar(completa: bool) -> void:
	diretor = null
	creditos = TelaCreditos.new()
	creditos.terminada.connect(_ao_acabar_creditos.bind(completa), CONNECT_ONE_SHOT)
	if not Fluxo.abrir_camada_no(creditos):
		add_child(creditos)


func _ao_acabar_creditos(completa: bool) -> void:
	if creditos.get_parent() == self:
		creditos.queue_free()
	else:
		Fluxo.fechar_camada(creditos)
	super._ao_terminar(completa)
	Som.trocar_musica(&"musica_salao", abrir * 2.0)
