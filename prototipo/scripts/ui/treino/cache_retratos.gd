class_name CacheRetratosTreino
extends Node
## Renderiza o rosto de cada espécie UMA vez (RetratoMonstro com UPDATE_ONCE), copia para uma ImageTexture e
## guarda num cache estático por id de espécie. As grades de miniaturas da Sala de Treino compartilham essas
## texturas; os SubViewports usados na renderização são soltos logo depois da cópia.

## A textura de uma espécie ficou pronta.
signal retrato_pronto(especie_id: StringName, textura: Texture2D)

const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")
## Lado (px) da textura de cada rosto.
const LADO := 192
## Quadros de espera entre pedir o desenho e copiar a imagem.
const QUADROS_DE_ESPERA := 3

static var _texturas: Dictionary = {}

var _pendentes: Dictionary = {}


## Textura do rosto já renderizada (null se ainda não foi).
static func textura(especie_id: StringName) -> Texture2D:
	return _texturas.get(especie_id) as Texture2D


## Esquece as texturas (testes e troca de modelos).
static func limpar() -> void:
	_texturas.clear()


## Renderiza os rostos que ainda não estão no cache. Emite retrato_pronto para cada um quando termina.
func pedir(monstros: Array[MonstroDados]) -> void:
	var novos := false
	for m in monstros:
		var id := StringName(m.id)
		if m.cena == null or _texturas.has(id) or _pendentes.has(id):
			continue
		var retrato: RetratoMonstro = CENA_RETRATO.instantiate()
		retrato.enquadramento = "rosto"
		retrato.balancar = false
		retrato.size = Vector2i(LADO, LADO)
		retrato.monstro = m
		add_child(retrato)
		retrato.render_target_update_mode = SubViewport.UPDATE_ONCE
		_pendentes[id] = retrato
		novos = true
	if novos:
		_copiar_quando_pronto()


func _copiar_quando_pronto() -> void:
	var lote: Dictionary = _pendentes.duplicate()
	for i in QUADROS_DE_ESPERA:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for id: StringName in lote:
		var retrato: RetratoMonstro = lote[id]
		_pendentes.erase(id)
		if not is_instance_valid(retrato):
			continue
		# Sem tela (testes --headless) não há imagem: a miniatura fica com o desenho reserva.
		var imagem: Image = retrato.get_texture().get_image()
		if imagem != null and not imagem.is_empty():
			imagem.generate_mipmaps()
			var tex := ImageTexture.create_from_image(imagem)
			_texturas[id] = tex
			retrato_pronto.emit(id, tex)
		retrato.queue_free()
