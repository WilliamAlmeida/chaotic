class_name PainelCombatenteTreino
extends PanelContainer
## Painel de um lado do confronto da Sala de Treino (cena painel_combatente.tscn): o retrato pintado do monstro
## (ui/retratos/, ArteHud; sem ele, o modelo 3D animado do RetratoMonstro), nome, emblema da facção, elementos, os 4 atributos e a Energia em barras, as assinaturas e,
## embaixo, a grade de miniaturas para trocar de espécie. A tela liga os dados; o painel só mostra e avisa a escolha.

## Uma miniatura foi escolhida (clique ou A/Enter).
signal monstro_escolhido(monstro: MonstroDados)

const CENA_MINIATURA := preload("res://cenas/ui/treino/miniatura_monstro.tscn")
const SHADER_CANTOS := preload("res://shaders/cantos_arredondados.gdshader")

## Texto do selo no canto do retrato ("VOCÊ", "OPONENTE", "CRIATURA").
@export var titulo := "VOCÊ"
## Cor do lado (selo e moldura do retrato).
@export var cor_lado := Color("#5fb8ff")
## Teclas das assinaturas (vazio = sem tecla, como no oponente).
@export var teclas: PackedStringArray = PackedStringArray()
## Colunas da grade de miniaturas.
@export var colunas := 5
## Lado (px) de cada miniatura.
@export var lado_miniatura := 66.0
## Título acima da grade.
@export var rotulo_grade := "Trocar criatura"
## Onde fica a grade de miniaturas: 0 = embaixo do cartão; -1 = numa coluna à esquerda; 1 = à direita (pedido de
## 2026-12-20: na etapa Lutadores, a grade do Você à esquerda e a do Oponente à direita, ocupando a tela toda).
@export_range(-1, 1) var grade_ao_lado := 0
## Texto da linha de assinatura quando a espécie não tem nenhuma.
@export var texto_sem_assinatura := "Sem habilidade inata"

## Espécie mostrada.
var monstro: MonstroDados

var _miniaturas: Array[MiniaturaMonstroTreino] = []
var _energia_max := 1.0
## Retrato pintado da espécie mostrada (null = usa o modelo 3D).
var _pintado: Texture2D
var _animar := true


func _ready() -> void:
	%RotuloLado.text = titulo
	%Lado.add_theme_stylebox_override(&"panel", EstiloTreino.moldura(Color(cor_lado.darkened(0.55), 0.95), cor_lado, 2, 8, 12, 2))
	%RotuloGrade.text = rotulo_grade
	%Grade.columns = colunas
	if grade_ao_lado != 0:
		_grade_ao_lado()
	%Imagem.texture = %Retrato.get_texture()
	# A imagem fica dentro da moldura de cantos arredondados (pedido de 2026-12-20: o retrato passava da borda).
	var recorte := ShaderMaterial.new()
	recorte.shader = SHADER_CANTOS
	recorte.set_shader_parameter(&"raio", 8.0)
	%Imagem.material = recorte
	%Imagem.resized.connect(func() -> void: recorte.set_shader_parameter(&"tamanho", %Imagem.size))
	recorte.set_shader_parameter(&"tamanho", %Imagem.size)
	%Palco.draw.connect(_desenhar_palco)
	%Sombra.draw.connect(_desenhar_sombra)
	%Elementos.draw.connect(_desenhar_elementos)
	%Emblema.draw.connect(_desenhar_emblema)
	for m: MonstroDados in Dados.catalogo.monstros:
		_energia_max = maxf(_energia_max, float(m.energia))


## Leva o título e a grade de miniaturas para uma coluna ao lado do cartão (esquerda ou direita).
func _grade_ao_lado() -> void:
	var coluna: Control = $Coluna
	# O cartão mantém a largura de antes (nomes das habilidades inteiros); a grade ocupa o resto ao lado.
	coluna.custom_minimum_size.x = maxf(coluna.custom_minimum_size.x, custom_minimum_size.x)
	var linha := HBoxContainer.new()
	linha.name = "Linha"
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override(&"separation", 18)
	add_child(linha)
	var lateral := VBoxContainer.new()
	lateral.name = "Lateral"
	lateral.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lateral.add_theme_constant_override(&"separation", 10)
	linha.add_child(lateral)
	_mover(%CabecalhoGrade, lateral)
	_mover(%Grade, lateral)
	_mover(coluna, linha)
	linha.move_child(lateral, 0 if grade_ao_lado < 0 else 1)


## Move `no` para `novo_pai` sem perder os nomes únicos (%): guarda o dono e a marca de cada nó da cena e põe de
## volta depois (mudar de pai tira o registro do nome único).
func _mover(no: Node, novo_pai: Node) -> void:
	var nos: Array[Node] = [no]
	nos.append_array(no.find_children("*", "", true, false))
	var donos := {}
	var unicos: Array[Node] = []
	for n in nos:
		donos[n] = n.owner
		if n.unique_name_in_owner:
			unicos.append(n)
	no.reparent(novo_pai)
	for n in nos:
		if n.owner != donos[n]:
			n.owner = donos[n]
	for n in unicos:
		n.unique_name_in_owner = false
		n.unique_name_in_owner = true


## Monta a grade com as espécies de `monstros`; `cache` entrega os rostos (uma textura por espécie).
func preparar(monstros: Array[MonstroDados], cache: CacheRetratosTreino) -> void:
	for antiga in _miniaturas:
		%Grade.remove_child(antiga)
		antiga.queue_free()
	_miniaturas.clear()
	for m in monstros:
		var mini: MiniaturaMonstroTreino = CENA_MINIATURA.instantiate()
		mini.custom_minimum_size = Vector2(lado_miniatura, lado_miniatura)
		mini.name = "Miniatura_%s" % m.id
		%Grade.add_child(mini)
		mini.definir(m, CacheRetratosTreino.textura(StringName(m.id)))
		mini.selecionada = m == monstro
		mini.escolhida.connect(_ao_escolher)
		mini.realcada.connect(_ao_realcar)
		mini.solta.connect(_ao_soltar)
		_miniaturas.append(mini)
	if cache != null and not cache.retrato_pronto.is_connected(_ao_retrato_pronto):
		cache.retrato_pronto.connect(_ao_retrato_pronto)


## Mostra a espécie `m` com as assinaturas `assinaturas` (até 2; as da espécie ou as trocadas).
func mostrar(m: MonstroDados, assinaturas: Array[PoderDados]) -> void:
	monstro = m
	for mini in _miniaturas:
		mini.selecionada = mini.monstro == m
	%Identidade.visible = m != null
	if m == null:
		return
	# Retrato pintado cobrindo o palco (pedido de 2026-12-20: o treino com os retratos, como o Acervo); sem ele, o
	# modelo 3D animado.
	_pintado = ArteHud.retrato(m.id)
	var imagem: TextureRect = %Imagem
	if _pintado != null:
		imagem.texture = _pintado
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		%Retrato.definir(m)
		imagem.texture = %Retrato.get_texture()
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	animar(_animar)
	%Nome.text = m.nome
	# A facção fica só no emblema (menos texto no cartão); o nome aparece na dica do mouse.
	%Faccao.visible = false
	%Emblema.tooltip_text = m.faccao.nome if m.faccao != null else ""
	%Emblema.mouse_filter = Control.MOUSE_FILTER_PASS
	%NomeRealce.text = m.nome
	%Agilidade.definir("agilidade", m.agilidade, 100.0)
	%Forca.definir("forca", m.forca, 100.0)
	%Mente.definir("mente", m.mente, 100.0)
	%Animo.definir("animo", m.animo, 100.0)
	%Energia.definir("energia", m.energia, _energia_max)
	var linhas: Array[LinhaAssinaturaTreino] = [%Assinatura1 as LinhaAssinaturaTreino, %Assinatura2 as LinhaAssinaturaTreino]
	for i in linhas.size():
		var p: PoderDados = assinaturas[i] if i < assinaturas.size() else null
		var tecla: String = teclas[i] if i < teclas.size() and p != null else ""
		linhas[i].definir(p, tecla, texto_sem_assinatura if i == 0 and assinaturas.is_empty() else "")
	%Palco.queue_redraw()
	%Elementos.queue_redraw()
	%Emblema.queue_redraw()


## Liga ou desliga a renderização do modelo 3D (desligada com a aba escondida).
func animar(ativo: bool) -> void:
	_animar = ativo
	var modelo := ativo and _pintado == null
	%Retrato.render_target_update_mode = SubViewport.UPDATE_ALWAYS if modelo else SubViewport.UPDATE_DISABLED


## Miniaturas da grade, na ordem da tela.
func miniaturas() -> Array[MiniaturaMonstroTreino]:
	return _miniaturas


## Miniatura da espécie escolhida (null se a grade não tem a espécie).
func miniatura_escolhida() -> MiniaturaMonstroTreino:
	for mini in _miniaturas:
		if mini.selecionada:
			return mini
	return null


## Nome mostrado acima da grade (o da miniatura em foco ou o da espécie escolhida).
func nome_realcado() -> String:
	return %NomeRealce.text


## Textos das duas linhas de assinatura (testes).
func nomes_assinaturas() -> PackedStringArray:
	return PackedStringArray([%Assinatura1.get_node("%Nome").text, %Assinatura2.get_node("%Nome").text])


func _ao_escolher(m: MonstroDados) -> void:
	monstro_escolhido.emit(m)


func _ao_realcar(m: MonstroDados) -> void:
	%NomeRealce.text = m.nome


func _ao_soltar(_m: MonstroDados) -> void:
	%NomeRealce.text = monstro.nome if monstro != null else ""


func _ao_retrato_pronto(especie_id: StringName, textura: Texture2D) -> void:
	for mini in _miniaturas:
		if mini.monstro != null and StringName(mini.monstro.id) == especie_id:
			mini.definir_textura(textura)


func _cores() -> Array[Color]:
	var f: FaccaoDados = monstro.faccao if monstro != null else null
	return [f.cor_escura if f != null else Tema.PAINEL, f.cor if f != null else Tema.MEDIO]


func _desenhar_palco() -> void:
	var ci: Control = %Palco
	var r := Rect2(Vector2.ZERO, ci.size)
	var cores := _cores()
	ci.draw_style_box(Tema.caixa(cores[0].lerp(Tema.CARVAO, 0.5), Color(0, 0, 0, 0), 0, 10), r)
	var c := Vector2(r.size.x * 0.5, r.size.y * 0.46)
	Tema.brilho_radial(ci, c, minf(r.size.x, r.size.y) * 0.5, Color(cores[1], 0.55), 14)
	# Raios de luz atrás do monstro.
	for i in 12:
		var a := TAU * float(i) / 12.0 + 0.2
		var d := Vector2(cos(a), sin(a))
		var q := Vector2(-d.y, d.x)
		var alcance := minf(r.size.x, r.size.y) * 0.48
		ci.draw_colored_polygon(PackedVector2Array([c + d * alcance * 0.25, c + d * alcance + q * alcance * 0.09,
			c + d * alcance - q * alcance * 0.09]), Color(cores[1].lightened(0.3), 0.07))
	if _pintado != null:
		return
	# Chão: elipse escura debaixo do monstro.
	var chao := PackedVector2Array()
	for i in 28:
		var a := TAU * float(i) / 28.0
		chao.append(Vector2(r.size.x * 0.5 + cos(a) * r.size.x * 0.3, r.size.y * 0.86 + sin(a) * r.size.y * 0.055))
	ci.draw_colored_polygon(chao, Color(0, 0, 0, 0.35))


func _desenhar_sombra() -> void:
	var ci: Control = %Sombra
	var altura := ci.size.y * 0.42
	Tema.gradiente(ci, Rect2(3, ci.size.y - altura - 3, ci.size.x - 6, altura), Color(0.02, 0.03, 0.05, 0.0), Color(0.02, 0.03, 0.05, 0.92))
	ci.draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Color(cor_lado, 0.85), 2, 10, Color(0, 0, 0, 0), 0, false),
		Rect2(Vector2.ZERO, ci.size))


func _desenhar_elementos() -> void:
	if monstro == null:
		return
	var ci: Control = %Elementos
	for i in monstro.elementos.size():
		Icones.elemento(ci, monstro.elementos[i], Vector2(ci.size.x - 22.0 - i * 46.0, ci.size.y / 2.0), 20.0)


func _desenhar_emblema() -> void:
	if monstro == null or monstro.faccao == null:
		return
	Icones.emblema(%Emblema, monstro.faccao, %Emblema.size / 2.0, 13.0)
