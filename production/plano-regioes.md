# Plano: regiões de Teralume em cenas próprias

> Decidido com o William em 2026-12-13: passagens nas bordas + mapa "Para onde?"; regiões de ~250 m de lado;
> piloto nas **Cinzas**; destino direto liberado **só pelo 1º scan concluído** na região.
> Design: `design/gdd/fluxo-de-cenas.md` (regras 1, 5, 5a, 9; AC 19–21) e `design/gdd/ia-de-criatura.md` (regra 2a).
> Lista geral: `production/melhorias.md`. Cada etapa é explicada e debatida antes de implementar.

## Onde o código prende tudo numa cena só (levantamento de 2026-12-13)

1. **`MapaTeralume`** (`scripts/mundo/mapa_teralume.gd`): uma função de altura global que mistura as 5 regiões
   por setores de 90° (Cinzas ao Norte, Marés ao Sul, Rocha a Oeste, Dunas a Leste, Bosque num disco central de
   55 m), com lago, lava, cânion e os 5 Nós em coordenadas absolutas. Terreno, cenário, clima, segredos, som e HUD
   dependem dele.
2. **Caminhos fixos dos pré-assados**: `teralume_grade.res`, `teralume_terreno_malha.res` e
   `teralume_navegacao.res` são constantes, não `@export`. O gerador (`ferramentas/mundo_gerar_terreno.gd`) só
   conhece `teralume.tscn`.
3. **Ids do save**: região `"teralume"`, bloqueios `teralume:*`, anciãs pelo nome do nó, semente das criaturas
   pelo índice na lista (separar muda os sorteios).
4. **Conteúdo montado de uma vez** para o mundo todo: `segredos_teralume.gd` (4 segredos), `travessia_teralume.gd`,
   `cenario_teralume.gd`; criaturas e pontos de interesse na `.tscn`, gerados por `ferramentas/mundo_gerar_cena.py`.
5. **Testes**: 7 suítes carregam `teralume.tscn` (43 casos); `mapa_teralume_test` e `relogio_mundo_test` usam as
   5 regiões; 12 ferramentas de captura carregam a cena.

O que já serve: `Regiao` (base de região, já usada pela `regiao_cinza.tscn` de um portal só), `NoTeralume`
(Portal genérico com id e chegada) e `Fluxo.ir_para_regiao` com a tabela `AjustesFluxo.cenas_regiao`.

## Etapas

### E1. Base comum (o jogo não muda de cara) — feita em 2026-12-13
- `GeografiaRegiao` / `GeografiaTeralume` (`scripts/mundo/`): relevo, tamanho, cor e arquivos por cena; o
  `TerrenoTeralume` lê a do `id_geografia`. O chão de Teralume sai idêntico (teste `geografia_regiao_test`).
- Gerador: `--geografia=<id> --cena=<res://...>`.
- `Passagem` (`scripts/mundo/passagem.gd`): `id_passagem`, `destino`, `chegada_no_destino`; `Regiao.posicionar_explorador`
  aceita o id de uma passagem.
- Save: `EstadoJogo.destinos_liberados`, `Jogo.liberar_destino` no scan concluído (`Regiao.regiao_do_scan`); save antigo
  deduz pelos traços das cartas. `RegrasViagem` (destinos, mapa, chegada por região; hoje todas em Teralume pelos Nós).
- `TabelaAparicoes` + `AparicaoDados` (sorteio por ponto, período, clima e chance; pista "fora de hora").
- Ainda não ligado a nenhuma cena: a E2 usa tudo isso.

Itens originais:
- Terreno por região: um recurso de geografia por região (altura, cor e superfície do chão) no lugar das
  constantes globais; caminhos de grade, malha e navegação como `@export` da cena.
- Gerador de terreno e navegação recebe a cena alvo por argumento.
- Nó **Passagem** na borda: ao entrar, carrega a região vizinha e põe o explorador na passagem correspondente.
- Save: `destinos_liberados` e a região onde cada carta foi escaneada (para liberar o destino e montar saves
  antigos); ids de bloqueio e anciã com a região certa.
- Tabela de aparições (recurso + sorteio por período e clima, com testes de regra).

### E2. Piloto: Cinzas em cena própria (~250 m)
- Terreno novo das Cinzas no quadrado inteiro (rios e poças de lava, fenda), Portal, anciã Braseonte, segredo da
  fenda, bloqueios das Cinzas, criaturas pela tabela de aparições (dia/noite), navegação própria e testes próprios.
- Teralume continua com as outras 4 regiões; no Norte, a borda vira uma **passagem para as Cinzas**.
- Migração do save: `teralume:*` das Cinzas → `cinzas:*`.

### E3. Mapa "Para onde?" ao sair do Salão
- Abre com 2+ destinos liberados; foco na origem; regiões fechadas apagadas com a dica; por região: período,
  clima, "x de y espécies" e a pista de horário. Controle: D-pad/analógico, A viaja, B volta.

### E4. Migrar as outras regiões, uma por vez
- Marés, Dunas, Rocha e por fim o Bosque. A cena única de Teralume deixa de existir; "Teralume" fica sendo o
  mundo e o mapa.

### E5. Limpeza
- Tirar os setores do `MapaTeralume`, ajustar som, HUD, ferramentas e testes que ainda o usem.

## Riscos combinados
- As criaturas serão sorteadas de novo (a semente muda): aceito.
- Cada etapa roda as suítes que tocar; a suíte completa antes de cada commit grande.
