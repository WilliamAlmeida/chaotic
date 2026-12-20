class_name RetratoMonstro
extends SubViewport
## Renderiza a cena de um monstro (com o mesmo cel shading da luta) numa textura,
## usada como "arte" das cartas e como retrato na HUD (cena retrato_monstro.tscn).
## Com a imagem já gerada (res://ui/criaturas/<id>_<enquadramento>.webp, ferramentas/gerar_miniaturas.gd), não
## carrega o modelo 3D: mostra a imagem e desenha uma vez só (playtest 2026-12-12). Sem a imagem, cai no modelo.

const PASTA_ASSADOS := "res://ui/criaturas/"

## "corpo" (carta) ou "rosto" (HUD).
@export_enum("corpo", "rosto") var enquadramento := "corpo"
@export var balancar := true
## Ignora a imagem gerada e renderiza o modelo (é o que a ferramenta que gera as imagens usa).
@export var forcar_modelo := false

var monstro: MonstroDados

var _t := 0.0
## `definir` pediu uma única renderização (imagem parada); trocar para o modelo desfaz.
var _pediu_uma_vez := false

@onready var _pivo: Node3D = $Pivo
@onready var _camera: Camera3D = $Camera


func definir(novo: MonstroDados) -> void:
	if novo == monstro and is_node_ready() and _pivo.get_child_count() > 0:
		return
	monstro = novo
	if not is_node_ready():
		return
	for filho in _pivo.get_children():
		_pivo.remove_child(filho)
		filho.queue_free()
	var antiga := get_node_or_null(^"Imagem")
	if antiga != null:
		remove_child(antiga)
		antiga.queue_free()
	var caminho := caminho_assado(monstro.id, enquadramento)
	if not forcar_modelo and ResourceLoader.exists(caminho):
		var img := TextureRect.new()
		img.name = "Imagem"
		img.texture = load(caminho) as Texture2D
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(img)
		balancar = false
		# Imagem parada: uma passada de renderização basta (a textura do viewport guarda o resultado). Os retratos
		# com o modelo 3D e o balanço continuam atualizando todo quadro (modo da cena).
		render_target_update_mode = SubViewport.UPDATE_ONCE
		_pediu_uma_vez = true
		return
	if _pediu_uma_vez:
		# Trocou de imagem parada para o modelo: volta a atualizar todo quadro.
		_pediu_uma_vez = false
		render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var modelo: ModeloMonstro = monstro.cena.instantiate()
	modelo.escala_base = monstro.escala
	_pivo.add_child(modelo)
	var e := monstro.escala
	var foco := Vector3(0, 1.15 * e, 0)
	var distancia := 5.0 * e
	if enquadramento == "rosto":
		foco = Vector3(0, 1.55 * e, 0)
		distancia = 2.6 * e
	distancia *= modelo.distancia_retrato
	foco.y *= modelo.altura_retrato
	var lateral := 0.0
	if enquadramento == "rosto":
		distancia *= monstro.rosto_distancia
		foco.y *= monstro.rosto_altura
		lateral = monstro.rosto_lateral * e
	_camera.position = Vector3(0.9 * e, foco.y + 0.35 * e, -distancia)
	_camera.look_at(foco, Vector3.UP)
	if lateral != 0.0:
		# Desloca câmera e foco juntos pelo eixo direito da imagem: a cabeça sai da borda sem mudar o ângulo.
		var direita := _camera.transform.basis.x
		_camera.position += direita * lateral
		_camera.look_at(foco + direita * lateral, Vector3.UP)


## Caminho da imagem gerada de uma espécie num enquadramento ("corpo" ou "rosto").
static func caminho_assado(id: String, enq: String) -> String:
	return PASTA_ASSADOS + "%s_%s.webp" % [id, enq]


## true quando mostra a imagem gerada em vez do modelo.
func usa_imagem() -> bool:
	return get_node_or_null(^"Imagem") != null


func _ready() -> void:
	if monstro:
		definir(monstro)


func _process(delta: float) -> void:
	if balancar:
		_t += delta
		_pivo.rotation.y = sin(_t * 0.7) * 0.45
