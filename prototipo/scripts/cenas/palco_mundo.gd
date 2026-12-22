class_name PalcoMundo
extends PalcoCena
## Palco de uma região: além do comum, as criaturas voltam à rotina e não percebem o Leitor, o relógio do mundo para e
## as falas soltas do Lume esperam a cena acabar.

var mundo: MundoTeralume


static func do_mundo(p_mundo: MundoTeralume) -> PalcoMundo:
	var p := PalcoMundo.new()
	p.mundo = p_mundo
	p.definir(p_mundo, p_mundo.explorador, p_mundo.camera, p_mundo.get_node_or_null(^"HUD") as CanvasLayer)
	return p


func lume() -> Companheiro:
	return mundo.ouvinte_lume.lume if mundo.ouvinte_lume != null else null


func altura_chao(x: float, z: float) -> float:
	return mundo.altura_chao(x, z)


func proteger(ligar: bool, esconder_hud: bool) -> void:
	super.proteger(ligar, esconder_hud)
	for c in mundo.lista_criaturas():
		if is_instance_valid(c) and c.percepcao != null:
			c.percepcao.suspensa = ligar
			if ligar:
				c.percepcao.medidor.zerar()
				c.cerebro.voltar_a_rotina()
	if mundo.relogio != null:
		if ligar:
			mundo.relogio.pausar()
		else:
			mundo.relogio.retomar()
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.mudo = ligar
