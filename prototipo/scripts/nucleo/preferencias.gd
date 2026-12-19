class_name Preferencias
extends RefCounted
## Preferências do jogador que valem para qualquer jogo salvo (playtest de 2026-12-12): câmera (lado da mira,
## sensibilidade, eixo Y), tela cheia, intensidade dos efeitos de tela e quais guias de controles já foram vistos.
## Ficam em user://preferencias.cfg, à parte do jogo salvo e dos volumes (Som, user://som.cfg). Tudo estático: lido
## uma vez e mantido em memória; os testes trocam o `caminho`. O painel Opções (scripts/ui/opcoes/) é quem edita.

const LADO_DIREITO := 1.0
const LADO_ESQUERDO := -1.0
## Limites e passo das sensibilidades: multiplicador sobre o valor dos dados (AjustesExploracao); 1 = o padrão.
const SENSIBILIDADE_MIN := 0.5
const SENSIBILIDADE_MAX := 2.0
const SENSIBILIDADE_PASSO := 0.1

## Arquivo das preferências. Vazio = o padrão: user://preferencias.cfg com tela e user://preferencias_headless.cfg
## sem tela (testes e ferramentas não leem nem mudam o que o jogador escolheu). Os testes podem apontar para outro.
static var caminho := ""
## Força o guia automático mesmo sem tela (os testes da própria regra ligam; os demais rodam sem ele).
static var forcar_guia_automatico := false

static var _cfg: ConfigFile


## Lado da câmera em 3ª pessoa: 1 = personagem à esquerda e lente sobre o ombro direito (padrão); -1 = espelhado.
static func lado_mira() -> float:
	return LADO_ESQUERDO if float(_arquivo().get_value("camera", "lado_mira", LADO_DIREITO)) < 0.0 else LADO_DIREITO


## Grava o lado da câmera (1 ou -1).
static func definir_lado_mira(lado: float) -> void:
	_arquivo().set_value("camera", "lado_mira", LADO_ESQUERDO if lado < 0.0 else LADO_DIREITO)
	_gravar()


## Multiplicador da sensibilidade do analógico direito (0,5 a 2; 1 = padrão dos dados).
static func sensibilidade_analogico() -> float:
	return _sensibilidade("analogico")


## Grava a sensibilidade do analógico (limitada a SENSIBILIDADE_MIN..SENSIBILIDADE_MAX).
static func definir_sensibilidade_analogico(valor: float) -> void:
	_arquivo().set_value("camera", "sens_analogico", limitar_sensibilidade(valor))
	_gravar()


## Multiplicador da sensibilidade do mouse (0,5 a 2; 1 = padrão dos dados).
static func sensibilidade_mouse() -> float:
	return _sensibilidade("mouse")


## Grava a sensibilidade do mouse (limitada a SENSIBILIDADE_MIN..SENSIBILIDADE_MAX).
static func definir_sensibilidade_mouse(valor: float) -> void:
	_arquivo().set_value("camera", "sens_mouse", limitar_sensibilidade(valor))
	_gravar()


## Eixo Y da câmera invertido (mouse e analógico, na exploração e na luta).
static func inverter_y() -> bool:
	return bool(_arquivo().get_value("camera", "inverter_y", false))


static func definir_inverter_y(invertido: bool) -> void:
	_arquivo().set_value("camera", "inverter_y", invertido)
	_gravar()


## Sinal que multiplica o giro vertical da câmera: 1 normal, -1 invertido.
static func sinal_eixo_y() -> float:
	return -1.0 if inverter_y() else 1.0


## Jogo em tela cheia (aplicado ao abrir o jogo e ao mudar a opção).
static func tela_cheia() -> bool:
	return bool(_arquivo().get_value("tela", "cheia", false))


static func definir_tela_cheia(ligada: bool) -> void:
	_arquivo().set_value("tela", "cheia", ligada)
	_gravar()


## `valor` dentro dos limites da sensibilidade, arredondado ao passo (evita 1,0000001 na tela).
static func limitar_sensibilidade(valor: float) -> float:
	return snappedf(clampf(valor, SENSIBILIDADE_MIN, SENSIBILIDADE_MAX), 0.01)


## true depois que o guia de controles da cena (&"salao", &"regiao", &"luta") foi mostrado uma vez.
static func guia_visto(cena: StringName) -> bool:
	return bool(_arquivo().get_value("guia", String(cena), false))


## O guia de controles deve abrir sozinho na cena: ainda não visto e o jogo tem tela (headless = testes e
## ferramentas de simulação, que não param para um painel).
static func mostrar_guia_automatico(cena: StringName) -> bool:
	if guia_visto(cena):
		return false
	return forcar_guia_automatico or DisplayServer.get_name() != "headless"


static func marcar_guia_visto(cena: StringName) -> void:
	_arquivo().set_value("guia", String(cena), true)
	_gravar()


## Intensidade do tremor de câmera, dos socos de FOV e dos flashes de tela (acessibilidade; juice, etapa 4):
## 1 = normal, 0,5 = reduzido, 0 = desligado.
static func intensidade_efeitos() -> float:
	return clampf(float(_arquivo().get_value("acessibilidade", "efeitos_tela", 1.0)), 0.0, 1.0)


## Grava a intensidade dos efeitos de tela (0 a 1).
static func definir_intensidade_efeitos(valor: float) -> void:
	_arquivo().set_value("acessibilidade", "efeitos_tela", clampf(valor, 0.0, 1.0))
	_gravar()


## Próximo nível da opção "Tremor e flash" no menu: normal → reduzido → desligado → normal.
static func proxima_intensidade_efeitos(atual: float) -> float:
	if atual > 0.75:
		return 0.5
	if atual > 0.25:
		return 0.0
	return 1.0


## Lições do tutorial já aprendidas (TutorLicoes).
static func licoes_aprendidas() -> Array[StringName]:
	var r: Array[StringName] = []
	for id: String in _arquivo().get_value("licoes", "aprendidas", PackedStringArray()):
		r.append(StringName(id))
	return r


static func marcar_licao(id: StringName) -> void:
	var lista: PackedStringArray = _arquivo().get_value("licoes", "aprendidas", PackedStringArray())
	if lista.has(String(id)):
		return
	lista.append(String(id))
	_arquivo().set_value("licoes", "aprendidas", lista)
	_gravar()


## Esquece as lições aprendidas (testes e ferramentas).
static func esquecer_licoes() -> void:
	_arquivo().set_value("licoes", "aprendidas", PackedStringArray())
	_gravar()


## Esquece o que foi lido (testes; o próximo acesso lê `caminho` de novo).
static func recarregar() -> void:
	_cfg = null


static func _sensibilidade(chave: String) -> float:
	return limitar_sensibilidade(float(_arquivo().get_value("camera", "sens_" + chave, 1.0)))


static func _arquivo() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(_caminho()) # sem arquivo: fica vazio e vale o padrão
	return _cfg


static func _gravar() -> void:
	var erro := _cfg.save(_caminho())
	if erro != OK:
		push_warning("Preferencias: não gravou %s (%s)" % [_caminho(), error_string(erro)])


static func _caminho() -> String:
	if caminho != "":
		return caminho
	return "user://preferencias_headless.cfg" if DisplayServer.get_name() == "headless" else "user://preferencias.cfg"
