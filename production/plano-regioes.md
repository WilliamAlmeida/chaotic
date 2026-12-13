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

### E2. Piloto: Cinzas em cena própria (~250 m) — feita em 2026-12-13

**Como ficou:**
- `cenas/mundo/cinzas.tscn` (gerada por `ferramentas/mundo_gerar_cena.py`, junto com Teralume), com
  `GeografiaCinzas` (250 m; planalto, lava a Leste, campo de cinzas a Oeste, fenda ao Norte, corredor ao Sul) e os
  pré-gerados `cinzas_grade/terreno_malha/navegacao.res`.
- `MundoTeralume`, `CenarioTeralume` e `ClimaTeralume` leem a geografia da cena; o mesmo script serve às duas cenas.
- Criaturas pela tabela `dados/regioes/cinzas_aparicoes.tres` (8 pontos; mín. 2 por período); a anciã fica sempre.
- Teralume: setor Norte virou serra com desfiladeiro; passagem `norte_cinzas` ↔ `sul_bosque`.
- Save: `teralume:fenda_fumaca` → `cinzas:fenda_fumaca`; o Salão sai pela região do último Portal (`RegrasViagem`).
- Testes: `cinzas_cena_test` (8), ida e volta pelo Fluxo em `mundo_fluxo_nos_test`; suítes de Teralume ajustadas.
- Evidência: `cinzas-chegada/lava/fenda/campo.webp`, `teralume-desfiladeiro.webp` (`ferramentas/capturar_cinzas.tscn`).

**Proposta aprovada (2026-12-13):**
- Mapa da cena (quadrado de 250 m, área jogável ~200 m, serra na borda):
  - **Sul**: chegada pela passagem do Bosque e o **Portal da Rede** perto dela.
  - **Centro**: planalto de basalto em degraus, com fumarolas.
  - **Leste**: o rio de lava em arco e as poças.
  - **Oeste**: campo de cinzas, mais aberto.
  - **Norte**: a fenda da fumaça (segredo) que leva à câmara da **anciã Braseonte**.
- Tabela de aparições (8 pontos; a anciã fica sempre):
  - Cindravil de **dia**; Fumarel de **noite**; Pirocanto no **entardecer**; Cinzalar no **amanhecer**;
    Braseonte de **dia e entardecer**. Chances que deixam 4–6 criaturas por período, nunca a região vazia.
- Teralume: o setor Norte vira **serra** com um **desfiladeiro** onde fica a passagem para as Cinzas; criaturas,
  Nó e segredo das Cinzas saem de Teralume. Regerar terreno e navegação das duas cenas.
- Save: `teralume:fenda_fumaca` → `cinzas:fenda_fumaca`; a anciã mantém o nome do nó (sem migração).
- RegrasViagem: `cinzas` passa a chegar em `[cinzas, portal]`.
- Testes: suíte própria das Cinzas (passagem nos dois sentidos, aparições por período, fenda, anciã) e ajuste
  das suítes de Teralume que contavam as Cinzas.

Itens originais:
- Terreno novo das Cinzas no quadrado inteiro (rios e poças de lava, fenda), Portal, anciã Braseonte, segredo da
  fenda, bloqueios das Cinzas, criaturas pela tabela de aparições (dia/noite), navegação própria e testes próprios.
- Teralume continua com as outras 4 regiões; no Norte, a borda vira uma **passagem para as Cinzas**.
- Migração do save: `teralume:*` das Cinzas → `cinzas:*`.

### E3. Mapa "Para onde?" ao sair do Salão — feita em 2026-12-13
- Direção escolhida: fila de cartões de destino (conceito 2 de `docs/gui-conceito/mapa-para-onde-conceitos.jpg`)
  com o mapinha das regiões e borda dourada no escolhido. `scripts/salao/mapa_destinos.gd`, `cenas/ui/mapa_destinos.tscn`.
- Regra esclarecida com o William: o mapa só abre com uma região liberada por scan além da de origem; senão a
  saída é direta para a origem (GDD regra 5a atualizada). Viajar registra o Portal de chegada como o último usado.
- Testes AC 19–21 em `mundo_fluxo_nos_test`; evidência `mapa-para-onde-origem/fechada.webp`.

Itens originais:
- Abre com 2+ destinos liberados; foco na origem; regiões fechadas apagadas com a dica; por região: período,
  clima, "x de y espécies" e a pista de horário. Controle: D-pad/analógico, A viaja, B volta.

### E4. Migrar as outras regiões, uma por vez

**Costa das Marés — feita em 2026-12-13**
- `cenas/mundo/mares.tscn` com `GeografiaMares` (perfil da Costa de Teralume contado a partir da entrada Norte:
  praia, lagoa, recife com poças, mar aberto e o farol), a ilhota da anciã com o píer, tabela
  `dados/regioes/mares_aparicoes.tres` (as três espécies em todo período, mais à noite; de dia dormem).
- Teralume: setor Sul virou costão com enseada e a passagem `sul_mares` ↔ `norte_bosque`; lago do Bosque mantido.
- O cenário sorteia os enfeites no quadrado da região e filtra pelo perfil (`r_virtual`); a água de cada região vem
  da geografia. Save: `teralume:ilhota_mares` → `mares:ilhota_mares`.
- Testes: `mares_cena_test` (7) e `atalhos_mares_test` (4, vindos de Teralume). Evidência `mares-*.webp`,
  `teralume-enseada.webp` (`ferramentas/capturar_mares.tscn`).

**Mar de Dunas — feito em 2026-12-13**
- `cenas/mundo/dunas.tscn` com `GeografiaDunas` (as dunas de Teralume contadas a partir da entrada Oeste, dunas
  altas na borda, chão plano em volta da ruína), a ruína do vento com o marco do Pátio (`SegredosTeralume.montar_ruina`)
  e a tabela `dados/regioes/dunas_aparicoes.tres` (as quatro espécies em todo período, mais no delas; de noite
  dormem). Nenhuma criatura fixa.
- Enfeites por canto: `GeografiaRegiao.aceita_enfeite` (cristais ao Norte; ossadas e restos de ruína ao Sul). O arco
  de ossada é o marco, atrás das dunas do Leste.
- Teralume: setor Leste virou serra com desfiladeiro e a passagem `leste_dunas` ↔ `oeste_bosque`
  (`MapaTeralume._serra` agora aceita qualquer eixo). Save: `teralume:ruina_dunas` → `dunas:ruina_dunas`.
- Testes: `dunas_cena_test` (11, com o da ruína vindo de `atalhos_teralume_test` e o das pedras de
  `mundo_teralume_test`). Evidência `dunas-*.webp`, `teralume-desfiladeiro-leste.webp` (`ferramentas/capturar_dunas.tscn`).

**Proposta aprovada (2026-12-13): Mar de Dunas**
- Mapa (250 m; serra nas bordas):
  - **Oeste**: passagem para o Bosque e o Portal das Dunas (a entrada fica do lado do Bosque).
  - **Centro**: o mar de dunas, com ondas de areia altas e vales entre elas.
  - **Meio-Leste**: a ruína do segredo do vento, com o marco do Pátio no segundo cômodo.
  - **Norte**: campo de cristais; **Sul**: ossadas e cacos de ruína.
  - **Leste**: o arco de ossada gigante como marco, atrás da serra.
- Espécies: Sirocal (dia; vento), Miralume (dia; calor e limpo), Dunamonte (entardecer; calor e vento), Aerisca
  (amanhecer; voa). Nenhuma é da noite: **de noite elas ficam, dormindo** (o mesmo que decidimos para as Marés, ao
  contrário); espécies noturnas do deserto entram depois.
- Teralume: o setor Leste vira serra com desfiladeiro e a passagem; criaturas, Nó e ruína saem.
- Save: `teralume:ruina_dunas` → `dunas:ruina_dunas`.

**Proposta aprovada (2026-12-13): Costa das Marés**
- Mapa (250 m; a borda Sul é o mar aberto, as outras são serra/costão):
  - **Norte**: passagem para o Bosque e o Portal das Marés.
  - **Centro**: praia larga com poças de maré.
  - **Leste**: costão de pedra com a poça funda (Abissarca comum).
  - **Oeste**: a ilhota da anciã Abissarca com o píer (segredo da água funda; só a ponte cruza).
  - **Sul**: a lagoa protegida pelo recife e o mar aberto, com o farol numa ilha além do recife.
- Espécies da região: Velamar (noite e amanhecer; chuva), Abissarca (noite; chuva e névoa), Nacarim (noite; névoa
  e limpo). As três são da noite: de dia a costa ficaria quase vazia.
- **Decidido (2026-12-13): (a)** de dia elas continuam lá, dormindo (regra de sono). Espécies diurnas novas da costa
  entram depois, quando o William criar mais criaturas.
- Teralume: o setor Sul vira costão com uma enseada estreita onde fica a passagem; criaturas, Nó e ilhota saem.
- Save: `teralume:ilhota_mares` → `mares:ilhota_mares`; a anciã mantém o nome.


- Marés, Dunas, Rocha e por fim o Bosque. A cena única de Teralume deixa de existir; "Teralume" fica sendo o
  mundo e o mapa.

### E5. Limpeza
- Tirar os setores do `MapaTeralume`, ajustar som, HUD, ferramentas e testes que ainda o usem.

## Riscos combinados
- As criaturas serão sorteadas de novo (a semente muda): aceito.
- Cada etapa roda as suítes que tocar; a suíte completa antes de cada commit grande.
