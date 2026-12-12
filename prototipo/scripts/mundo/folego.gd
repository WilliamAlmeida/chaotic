class_name Folego
extends RefCounted
## Fôlego do explorador (movimento-do-explorador.md, regras 9 e 10; Formulas janela_pos_golpe e
## regeneracao_folego). Só estado e regras, sem cena: o Explorador avança e a IA de criatura golpeia.
## Correr NÃO gasta Fôlego (decidido 2026-11-15 no GDD: o custo de correr é o ruído).

## O valor mudou (a HUD mostra a barra abaixo do máximo).
signal mudou(valor: float)
## Um golpe foi aceito (dano já aplicado).
signal golpeado(dano: float)
## Chegou a 0 (derrota).
signal esgotado()

var ajustes: AjustesExploracao
var valor := 100.0
## Segundos desde o último dano de qualquer tipo (a regeneração espera espera_regen).
var desde_dano := 999.0
## Segundos desde o último golpe aceito (a janela de 1,0 s, A5).
var desde_golpe := 999.0


func _init(p_ajustes: AjustesExploracao = null) -> void:
	ajustes = p_ajustes if p_ajustes else AjustesExploracao.new()
	valor = ajustes.folego_max


## Um golpe (ataque de criatura, armadilha). Recusado na janela após golpe: sem dano e sem reiniciar a janela.
## Devolve true se foi aceito.
func golpe(dano: float) -> bool:
	if valor <= 0.0 or desde_golpe < ajustes.janela_pos_golpe:
		return false
	desde_golpe = 0.0
	_tirar(dano)
	golpeado.emit(dano)
	return true


## Dano que não é golpe (perigo contínuo, queda): não abre nem respeita a janela.
func dano_continuo(dano: float) -> void:
	if valor <= 0.0:
		return
	_tirar(dano)


## Avança o tempo: janela, espera e regeneração (20/s depois de 4 s sem dano).
func passo(dt: float) -> void:
	desde_golpe += dt
	desde_dano += dt
	if valor <= 0.0 or valor >= ajustes.folego_max:
		return
	if desde_dano >= ajustes.espera_regen:
		valor = minf(ajustes.folego_max, valor + ajustes.taxa_regen * dt)
		mudou.emit(valor)


## Fôlego cheio de novo (ao sair do Salão / reaparecer).
func restaurar() -> void:
	valor = ajustes.folego_max
	desde_dano = 999.0
	desde_golpe = 999.0
	mudou.emit(valor)


func esgotou() -> bool:
	return valor <= 0.0


## 0..1.
func fracao() -> float:
	return valor / ajustes.folego_max


func _tirar(dano: float) -> void:
	desde_dano = 0.0
	valor = maxf(0.0, valor - maxf(dano, 0.0))
	mudou.emit(valor)
	if valor <= 0.0:
		esgotado.emit()
