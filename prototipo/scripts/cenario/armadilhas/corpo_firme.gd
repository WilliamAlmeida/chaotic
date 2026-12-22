@tool
class_name CorpoFirme
extends Obstaculo
## Corpo de armadilha que bloqueia e dá cobertura, mas não quebra: só estremece quando apanha.


func danificar(_dano: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "scale", Vector3(0.94, 1.0, 0.94), 0.05)
	_tween.tween_property(self, "scale", Vector3.ONE, 0.12)
