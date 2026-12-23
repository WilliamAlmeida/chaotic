class_name AberturaQuarto
extends CenaAParte
## Abertura do jogo novo (cena "abertura"): mostra o Quarto por cima do Salão e termina num clarão que se abre no
## prólogo. Enquanto dura, o Salão não tem música.

const CENA := "res://cenas/abertura/quarto.tscn"
const ID: StringName = &"abertura"

var quarto: Quarto


static func criar(salao: Salao, cena: CenaDados) -> AberturaQuarto:
	var a := AberturaQuarto.new()
	a.name = "AberturaQuarto"
	a.quarto = (load(CENA) as PackedScene).instantiate() as Quarto
	var alvos := {}
	for nome: StringName in [&"jogador", &"tablet", &"relogio"]:
		alvos[nome] = a.quarto.alvo.bind(nome)
	Som.parar_musica()
	a.comecar(salao, cena, a.quarto, alvos, Color.WHITE)
	return a


func _ao_evento(nome: StringName) -> void:
	quarto.ao_evento(nome)
	if nome == Quarto.EVENTO_TOCAR and is_inside_tree():
		var t := create_tween()
		t.tween_interval(1.1)
		t.tween_property(_cobertura, ^"color:a", 1.0, 0.7)


func _ao_terminar(completa: bool) -> void:
	super(completa)
	Som.trocar_musica(&"musica_salao", abrir * 2.0)
