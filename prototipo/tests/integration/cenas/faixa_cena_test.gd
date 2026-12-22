extends GdUnitTestSuite
## Legenda das cenas de câmera: fica dentro da faixa preta de baixo, sem cobrir a imagem, com a fala curta (uma linha)
## ou comprida (duas).


func _legendar(texto: String, quem := "Lume") -> FaixaCena:
	var f := auto_free(FaixaCena.new()) as FaixaCena
	add_child(f)
	var fala := FalaCenaDados.new()
	fala.quem = quem
	fala.texto = texto
	f.legendar(fala)
	return f


func test_fala_curta_e_comprida_ficam_dentro_da_faixa_preta() -> void:
	for caso: Array in [["Vamos ler o que a água ainda guarda.", 1], ["Uma fala bem comprida do Lume. ".repeat(4), 2]]:
		var f := _legendar(caso[0])
		await get_tree().process_frame
		await get_tree().process_frame
		assert_int(f._texto.get_line_count()).is_equal(caso[1])
		var tela := f.get_global_rect()
		assert_float(f._nome.get_global_rect().position.y).is_greater_equal(tela.size.y * (1.0 - FaixaCena.ALTURA) - 1.0)
		assert_float(f._texto.get_global_rect().end.y).is_less_equal(tela.end.y + 1.0)


func test_fala_sem_dono_nao_mostra_o_nome() -> void:
	assert_bool(_legendar("Silêncio.", "")._nome.visible).is_false()
