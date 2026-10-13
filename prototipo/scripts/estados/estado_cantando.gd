class_name EstadoCantando
extends Estado
## Cantando: o jogador toca a sequência de notas (a IA conclui sozinha após 1,8 s).
## Dano, atordoamento ou erro interrompem e gastam a carga.

const COR_NOME := Color(0.85, 0.65, 1.0)


func entrar() -> void:
	var c := lutador.cantico
	c.comecar(lutador.atributo("mente"))
	lutador.mostrar_texto(c.dados.nome, COR_NOME, 44)
	Efeitos.telegrafo(lutador.get_parent(), lutador.global_position, 2.0, c.dados.cor(), 0.6)


func fisica(delta: float) -> Vector3:
	var c := lutador.cantico
	c.t += delta
	if not lutador.e_jogador and c.t >= 1.8:
		concluir()
	elif lutador.e_jogador and c.t >= c.limite:
		falhar("tempo esgotado")
	return Vector3.ZERO


## Uma nota da sequência (mini-ritmo).
func tecla(acao_nome: String) -> void:
	var c := lutador.cantico
	if acao_nome == c.sequencia[c.progresso]:
		c.progresso += 1
		if c.progresso >= c.sequencia.size():
			concluir()
	else:
		falhar("nota errada")


func concluir() -> void:
	maquina.ir(&"Livre")
	var l := lutador
	var c := l.cantico
	c.gastar_carga()
	var mult := l.mult_cantico()
	var cor := c.dados.cor()
	match c.dados.tipo:
		"cura":
			Efeitos.explosao(l.get_parent(), l.centro(), Color(0.4, 1.0, 0.6), 2.2, 0.5)
			l.curar(c.dados.valor * mult)
		"dano":
			var alcance := c.dados.alcance
			Efeitos.telegrafo(l.get_parent(), l.global_position, alcance, cor, 0.4)
			var alvo := l.alvo
			if alvo and alvo.vivo() and l.distancia_plana(alvo) <= alcance:
				var dano := alvo.modificar_dano_recebido(c.dados.valor * mult, null)
				Efeitos.explosao(l.get_parent(), alvo.centro(), cor, 1.8, 0.4)
				alvo.receber_dano(dano, l)
				alvo.mostrar_texto("%d" % roundi(dano), cor.lightened(0.4), 72)
				alvo.atordoar(c.dados.atordoar)
		"escudo":
			l.ativar_escudo(c.dados.valor * mult, cor)
	l.passivas.ao_concluir_cantico()


func falhar(motivo: String) -> void:
	maquina.ir(&"Livre")
	lutador.cantico.gastar_carga()
	lutador.mostrar_texto("Cântico falhou (%s)" % motivo, Color(0.7, 0.7, 0.75), 40)
