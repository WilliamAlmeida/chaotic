class_name VozCena
extends AudioStreamPlayer
## Toca a voz de uma fala de cena no barramento "Voz" (que abaixa a música e o ambiente enquanto ela soa) e diz o
## volume dela agora, para o Lume acompanhar com os olhos e o brilho.

const BARRAMENTO: StringName = &"Voz"


func _init() -> void:
	bus = BARRAMENTO if AudioServer.get_bus_index(BARRAMENTO) != -1 else &"Master"


## Começa a voz da fala (corta a anterior). Devolve a duração (s); 0 = fala sem gravação.
func falar(fala: FalaCenaDados) -> float:
	stop()
	var caminho := RegrasCena.caminho_voz(fala.voz, TranslationServer.get_locale()) if fala != null else ""
	if caminho == "" or not Som.ativo:
		return 0.0
	stream = load(caminho) as AudioStream
	play()
	return stream.get_length()


## Volume da voz agora, de 0 a 1.
func energia() -> float:
	if not playing:
		return 0.0
	var i := AudioServer.get_bus_index(bus)
	var pico := maxf(AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0))
	return clampf(db_to_linear(pico) * 2.2, 0.0, 1.0)
