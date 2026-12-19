class_name BarraAtributoTreino
extends HBoxContainer
## Uma linha de atributo (cena barra_atributo.tscn): ícone, nome, barra e número. Serve para Agilidade, Força,
## Mente e Coragem (0 a 100) e para a Vida (chave "energia", com o maior valor do catálogo como teto).

const COR_TRILHO := Color("#0a0f17")

var _chave := "agilidade"
var _valor := 0.0
var _maximo := 100.0
var _mostrado := 0.0
var _animacao: Tween


func _ready() -> void:
	%Icone.draw.connect(_desenhar_icone)
	%Barra.draw.connect(_desenhar_barra)
	# Sem foco (playtest de 2026-12-19): só recebe foco o que faz algo com o A. A ajuda fica no mouse (tooltip).
	focus_mode = Control.FOCUS_NONE
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(Vector2(-6, -3), size + Vector2(12, 6)), Tema.OURO, false, 2.0)


## Mostra o atributo `chave` ("agilidade", "forca", "mente", "animo" ou "energia") com `valor` de `maximo`.
func definir(chave: String, valor: float, maximo: float) -> void:
	_chave = chave
	_valor = valor
	_maximo = maxf(1.0, maximo)
	%Nome.text = "Vida" if chave == "energia" else str(Regras.ATRIBUTOS.get(chave, chave))
	%Valor.text = str(int(valor))
	tooltip_text = str(Regras.AJUDA_ATRIBUTOS.get(chave, ""))
	%Icone.queue_redraw()
	if _animacao != null:
		_animacao.kill()
	if is_inside_tree():
		_animacao = create_tween()
		_animacao.tween_method(_mostrar, _mostrado, _valor, 0.18).set_ease(Tween.EASE_OUT)
	else:
		_mostrar(_valor)


## Valor mostrado (testes).
func valor() -> float:
	return _valor


func _mostrar(v: float) -> void:
	_mostrado = v
	%Barra.queue_redraw()


func _cor() -> Color:
	return EstiloTreino.COR_ENERGIA if _chave == "energia" else Icones.CORES_ATRIBUTO.get(_chave, Color.WHITE)


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	var c := ci.size / 2.0
	if _chave == "energia":
		EstiloTreino.coracao(ci, c, 11.0)
	else:
		Icones.atributo(ci, _chave, c, 14.0)


func _desenhar_barra() -> void:
	var ci: Control = %Barra
	var r := Rect2(0, (ci.size.y - 12.0) / 2.0, ci.size.x, 12.0)
	ci.draw_style_box(Tema.caixa(COR_TRILHO, Color(Tema.MEDIO, 0.8), 1, 6), r)
	var fracao := clampf(_mostrado / _maximo, 0.0, 1.0)
	if fracao > 0.0:
		var cheio := Rect2(r.position + Vector2(2, 2), Vector2(maxf(8.0, (r.size.x - 4.0) * fracao), r.size.y - 4.0))
		ci.draw_style_box(Tema.caixa(_cor(), Color(0, 0, 0, 0), 0, 4), cheio)
