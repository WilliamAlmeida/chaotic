class_name RolagemAnalogico
extends RefCounted
## Rolagem pelo analógico direito (melhorias P4, 2026-12-13): no controle, os painéis de texto longo (detalhe do
## Acervo, log do Treino e do Bestiário) só rolavam com a roda do mouse. Nas telas de menu e na luta o analógico
## direito está livre; na exploração ele é a câmera, e aí não rola nada.

## Pixels por segundo com o analógico no fundo.
const VELOCIDADE := 900.0
const ZONA_MORTA := 0.25


## Quanto rolar neste quadro (px; positivo = para baixo). 0 na exploração ou com o analógico parado.
static func passo(delta: float) -> float:
	if Entrada.em(Entrada.Contexto.EXPLORACAO):
		return 0.0
	var eixo := Input.get_axis(&"camera_cima", &"camera_baixo")
	if absf(eixo) < ZONA_MORTA:
		return 0.0
	return eixo * VELOCIDADE * delta


## Rola o texto `rotulo` pelo analógico (chamar no _process de quem o mostra).
static func rolar(rotulo: RichTextLabel, delta: float) -> void:
	if rotulo == null or not rotulo.is_visible_in_tree():
		return
	var d := passo(delta)
	if d == 0.0:
		return
	var barra := rotulo.get_v_scroll_bar()
	barra.value = clampf(barra.value + d, barra.min_value, barra.max_value)
