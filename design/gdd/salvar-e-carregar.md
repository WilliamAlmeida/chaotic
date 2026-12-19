# Salvar e carregar

> **Status**: Designed (aguardando `/design-review`)
> **Author**: William + Claude
> **Last Updated**: 2026-12-12
> **Last Verified**: 2026-12-12
> **Workflow level**: standard
> **Implements Pillar**: Momento Capturado (as cartas escaneadas e o momento do mundo sobrevivem entre sessões)
> **Sistema**: 27 do `systems-index.md` (Persistence, Vertical Slice)

> **Quick reference** — Layer: `Persistence` · Priority: `Vertical Slice` · Key deps: `Fluxo de cenas`,
> `Tempo e clima`, `Acervo e Formação`

## Overview

Até aqui nada sobrevivia ao fechar o jogo: a Pasta (cartas escaneadas, poderes registrados, Formação), o relógio
do mundo, o último Nó usado e o progresso na Rede viviam só na memória, no `EstadoJogo` da autoload `Jogo`. Este
sistema grava esse estado num **arquivo único** em `user://` e o traz de volta na **tela inicial** (Continuar). O
conceito diz que "a sessão termina num portal: salvar ali"; por isso o jogo salva sozinho ao chegar ao Salão
(vindo de um Nó/Portal, do Resultado ou de um jogo novo), ao terminar uma luta da Rede e quando o jogador escolhe
**Salvar e sair** na Pausa. Não há botão "Salvar" solto nem vários slots no MVP.

## Player Fantasy

O jogador fecha o jogo depois de um bom scan e, ao voltar, a carta está na Pasta, o mundo está na mesma hora e
com o mesmo clima, e ele sai do Salão pelo mesmo Nó por onde voltou. Nunca precisa lembrar de salvar.

## Detailed Design

### Regras

1. **Um slot só.** O save fica em `user://salvamento.json` (`Salvamento.CAMINHO_PADRAO`). O caminho é um campo
   do `Salvamento`; testes e ferramentas usam outro caminho e nunca tocam neste.
2. **O que entra no save: todo o `EstadoJogo`.** Toda propriedade `@export` (ou `@export_storage`) do
   `EstadoJogo` e dos Resources dentro dele entra, de forma genérica. Hoje isso é:
   - **Pasta/Acervo**: `colecao` (cartas escaneadas `ScanDados` com atributos, estado, traços, data e selo NOVA;
     poderes registrados; equipamentos; ecos; Locais), `montagens` (Formação) e `cartas_novas_pendentes`;
   - **Mundo**: `semente_mundo`, `regioes` (caminhos abertos, objetos destruídos, itens), `ultimo_no`;
   - **Rede**: `npcs_vencidos` e qualquer campo que a escada de NPCs acrescentar;
   - **Relógio do mundo**: `periodo`, `tempo_no_periodo`, `viradas`, `climas` (clima atual de cada região) e
     `historico_climas` (os últimos climas de cada região, usados pela regra de não repetir).
   Um campo `@export` novo no `EstadoJogo` é salvo e carregado **sem mudar o código do save**.
3. **O que não entra:** criaturas no mundo (renascem da `semente_mundo`, ADR-0005), a posição do explorador, a
   cena atual, o estado dos geradores (`rng.state`), a luta em andamento e o volume (já fica em `user://som.cfg`).
   Como o sorteio do clima é derivado de `semente_mundo` + número da virada + histórico, salvar esses três basta
   para a próxima virada sortear igual à de um jogo que não foi fechado.
4. **Quando salva (automático):**
   - ao **chegar ao Salão**, qualquer que seja a origem: voltar pelo Nó/Portal (grava o Nó usado), Voltar ao Salão
     do Resultado ou da Pausa, e o início de um jogo novo ou continuado. A gravação acontece depois que o Salão
     tirou as cartas novas pendentes para o painel, para o arquivo ficar igual à memória;
   - ao **terminar uma luta da Rede** (não de treino, não de simulação), logo depois de registrar a vitória;
   - **Salvar e sair** na Pausa: grava e fecha o jogo. Se a gravação falhar, a Pausa mostra o aviso e o jogo
     **não** fecha. Com o save ligado, o antigo "Sair do jogo" passa a se chamar "Sair sem salvar".
   Entrar numa região, escanear e trocar de cena para a luta não salvam: o progresso no mundo vai para o disco
   na próxima chegada ao Salão (que é onde a sessão termina, pelo conceito).
5. **Onde o jogo continua:** Continuar sempre começa **no Salão**; a Saída do Salão leva ao último Nó usado
   (fluxo de cenas, R10). O relógio fica parado no Salão, como sempre.
6. **Tela inicial.** Com o save ligado (o jogo aberto normalmente), a primeira tela tem:
   - **Continuar** — só aparece quando há um save **legível**; mostra a data do último save;
   - **Novo jogo** — se já existe save, pede confirmação ("um jogo novo substitui esse progresso assim que o jogo
     salvar"); sem save, começa direto. O jogo novo usa uma semente nova do relógio do sistema;
   - **Sair**.
   O atalho global da Sala de Treino (F2) fica desligado na tela inicial. Interface provisória: o visual será
   revisto com Menus e configurações (sistema 31).
7. **Gravação desligada por padrão.** O `Jogo` cria um jogo novo na memória ao iniciar, mas só lê ou grava disco
   depois que a tela inicial liga o save (`Jogo.ativar_salvamento()`). `Jogo.novo_jogo(n)` nunca lê nem grava
   disco. Ferramentas e testes que instanciam `main.tscn` como filha de outra cena vão direto ao Salão, sem tela
   inicial e sem save; `--autoteste` e `--simular` também não salvam.
8. **Formato.** JSON de texto, gravado de forma atômica (escreve `salvamento.json.tmp` e troca pelo antigo):
   ```json
   {"formato": "ecos-de-aetheris/salvamento", "versao": 1, "salvo_em": "2026-12-12T16:03:00",
    "estado": { "$id": 1, "semente_mundo": 1765555380, "colecao": {"$id": 2, "scans": [ ... ]}, ... }}
   ```
   - cada objeto é um dicionário com os campos do script e um `$id`; o mesmo objeto em dois lugares (a carta nova
     pendente é a mesma da coleção) vira `{"$ref": id}` e volta como **o mesmo objeto**;
   - `StringName`, inteiros e floats voltam com o tipo declarado no script; inteiro acima de 2^53 vai como
     texto e float vai com precisão total (a ida e volta é exata);
   - dicionário vira lista de pares `[chave, valor]`; valor em Array/Dictionary **sem tipo** (como
     `historico_climas`) leva a etiqueta `{"$tipo": "StringName", "v": "chuva"}`.
9. **Segurança.** O arquivo é só dados: lido com `JSON.parse`, nunca com `str_to_var`, `ResourceLoader` ou
   `.tres`. O tipo de cada valor vem da **declaração no script**, não do arquivo. Onde o arquivo pode nomear uma
   classe (valor sem tipo declarado), só vale classe do projeto (`class_name` em `res://`) que seja Resource;
   classe nativa, `Script`, `Node` e campo `script` são recusados. Nenhum script é carregado do arquivo.
10. **Tolerância de campos.** Campo que falta no arquivo fica com o valor padrão do script. Campo que o script não
    tem é ignorado. Campo com valor de tipo errado fica com o padrão e o resto carrega. Tudo isso vira aviso no
    log (`push_warning`), não erro.
11. **Versão e migração.** O arquivo tem `versao` (hoje **2**, `Salvamento.VERSAO`; a 2 entrou na v1.0, em
    2026-12-19, com `final_visto` e `tempo_jogo`, e a migração 1→2 preenche os dois). Ao carregar:
    - versão menor que a atual: aplica, em ordem, as migrações registradas (`migracoes[N]` leva da N para a N+1;
      versão sem migração passa direto, porque a tolerância já cobre campo novo e removido). A versão só sobe
      quando a tolerância não basta: campo renomeado, unidade trocada, dado reorganizado;
    - versão maior que a atual (save de um jogo mais novo): tratada como **versão desconhecida** (regra 12).
12. **Save ruim não trava.** JSON inválido, arquivo que não é save deste jogo, `versao` ausente ou inválida,
    `estado` ausente ou versão desconhecida: o arquivo é **renomeado ao lado**
    (`salvamento.corrompido-<data>.json` ou `salvamento.versao-desconhecida-<data>.json`), a tela inicial mostra
    um aviso com o nome do arquivo guardado, esconde Continuar e deixa Novo jogo (sem confirmação, porque o slot
    ficou livre). O jogador nunca perde o arquivo: pode ser recuperado à mão.
13. **Correções ao carregar.** `ultimo_no` vazio vira o Nó inicial; período desconhecido vira "dia" com 0 s;
    tempo negativo ou não finito vira 0; `viradas` negativo vira 0. Estado sem climas recebe o sorteio inicial do
    relógio.

### Estados

```
[Jogo aberto] ──main é a cena principal──► [Tela inicial] ──Continuar (save legível)──► carregar ──► [Salão]
      │                                         │──Novo jogo (confirmado)──► jogo novo ──────────► [Salão]
      │                                         └──save ruim──► guarda o arquivo + aviso (fica na tela)
      └──ferramenta / teste / --simular──► [Salão] (save desligado)
[Salão] ◄──Nó/Portal, Resultado, Pausa──  (cada chegada ao Salão salva)
[Luta da Rede] ──terminou──► registra vitória ──► salva
[Pausa] ──Salvar e sair──► salva ──OK──► fecha  |  ──falhou──► aviso, continua aberto
```

### Interações com outros sistemas

| Sistema | O que troca |
|---|---|
| `Jogo` (autoload, ADR-0002) | dono do `EstadoJogo`; `ativar_salvamento()`, `salvar_jogo()`, `carregar_jogo()`, `comecar_jogo_novo()`. Carregar troca o estado inteiro e religa o `RelogioMundo` (`ligar`) |
| `Fluxo` (ADR-0004) | `autosalvar(motivo)` na chegada ao Salão e no fim da luta da Rede; `salvar_e_sair()` da Pausa; sinal `jogo_salvo(motivo, erro)` |
| `main.gd` / Tela inicial | liga o save, verifica o arquivo, mostra Continuar/Novo jogo, chama `Jogo` e depois `Fluxo.iniciar()` |
| Tempo e clima | estado do relógio mora no `EstadoJogo`; nada muda no `RelogioMundo` |
| Escada de NPCs (outra frente) | campos novos no fim do `EstadoJogo` entram no save sozinhos |

## Formulas

Não há fórmula de jogo. Os únicos números são de formato:

| Variável | Valor | Por quê |
|---|---|---|
| `VERSAO` | 2 | 1 = primeira versão; 2 = v1.0, com `final_visto` e `tempo_jogo` (migração 1→2) |
| `INT_SEGURO` | 2^53 = 9 007 199 254 740 992 | maior inteiro que o double do JSON guarda sem perda; acima disso o inteiro vai como texto |

## Edge Cases

- **Fechar o jogo no meio de uma região sem passar por um Nó**: o que não chegou ao Salão não foi salvo, exceto
  se o jogador usou Salvar e sair (que grava o estado atual, inclusive scans já feitos e o relógio). Continuar
  começa no Salão em qualquer caso.
- **Queda de energia durante a gravação**: a gravação é atômica (`.tmp` + troca); o save antigo continua inteiro.
  Se sobrar um `.tmp`, ele é ignorado e sobrescrito na próxima gravação.
- **Disco cheio / sem permissão**: o autosave só avisa no log e o jogo segue; Salvar e sair mostra o aviso na
  Pausa e não fecha.
- **Save apagado ou estragado entre a tela inicial e o clique em Continuar**: o carregamento falha, a tela mostra o
  aviso e deixa só Novo jogo.
- **Save de versão mais nova**: guardado como `versao-desconhecida`, nunca sobrescrito em silêncio.
- **Carta de espécie removida do catálogo**: a `ScanDados` só guarda `especie_id`; ela carrega e fica
  "indisponível" como já previsto em `dados-de-cartas.md`.
- **Campo novo no `EstadoJogo` com referência a Resource do catálogo** (ex.: um `NpcDados` em vez do id): seria
  salvo como **cópia** dos dados, não como referência ao catálogo. Regra da ADR-0002 continua valendo: o estado
  guarda ids, não Resources do catálogo.
- **Subclasse no lugar do tipo declarado** (ex.: um Resource filho de `ScanDados`): volta como o tipo declarado.
  Não há uso disso hoje.
- **Dicionário tipado dentro de um valor sem tipo**: volta sem tipo (os valores voltam com o tipo certo).
- **Testes**: cada teste usa o próprio arquivo em `user://` e apaga ao terminar; `Jogo.novo_jogo(n)` não lê nem
  grava disco, e o save fica desligado (`Jogo.salvamento == null`) fora da tela inicial.

## Dependencies

- **Fluxo de cenas** (`fluxo-de-cenas.md`): chegada ao Salão e fim de luta são os pontos de autosave; o
  Continuar entra pelo Salão (R10).
- **Tempo e clima** (`tempo-e-clima.md`): período, tempo, viradas, clima e histórico por região.
- **Acervo e Formação** (`pasta.md`) e **Dados de cartas** (`dados-de-cartas.md`): `Colecao`, `Montagem`,
  `ScanDados`.
- **Scan por observação**: cartas novas pendentes e selo NOVA (R12).
- **Bestiário** (sistema 25, ainda não desenhado): quando existir no `EstadoJogo`, entra sozinho.
- **Arquitetura**: ADR-0002 (`EstadoJogo` só de dados; escrita pelo `Jogo`), ADR-0004 (Fluxo), ADR-0005
  (sementes; `rng.state` não é salvo). A ADR-0018 prevista ("Save e formato de serialização") ainda não foi
  escrita; as decisões de formato estão neste documento e devem ser copiadas para ela.

## Tuning Knobs

| Knob | Onde | Padrão |
|---|---|---|
| Caminho do slot | `Salvamento.CAMINHO_PADRAO` | `user://salvamento.json` |
| Versão do formato | `Salvamento.VERSAO` | 2 |
| Migrações | `Salvamento.migracoes` | nenhuma |

## Acceptance Criteria

Testes em `prototipo/tests/unit/salvar/` e `prototipo/tests/integration/salvar/`.

1. Salvar e carregar o `EstadoJogo` completo devolve todos os campos iguais, com os mesmos tipos (StringName não
   vira String), inteiro acima de 2^53 e float com todas as casas.
2. A carta nova pendente e a carta da coleção continuam sendo o mesmo objeto depois de carregar.
3. Um campo `@export` novo num `EstadoJogo` (dublê de teste) é salvo e carregado sem mudar o código do save.
4. Campo faltando no arquivo fica com o padrão; o resto carrega.
5. Campo a mais no arquivo é ignorado (com aviso); campo com tipo errado fica com o padrão.
6. Save de versão antiga passa pelas migrações em ordem; versão sem migração carrega pela tolerância.
7. Save de versão mais nova e arquivo corrompido (JSON inválido ou de outro formato) não carregam, são guardados
   com outro nome (o conteúdo fica intacto) e o slot fica livre.
8. Com a gravação desligada, `salvar_jogo()` devolve `ERR_UNAVAILABLE` e `novo_jogo()` não toca no disco.
9. Carregar devolve ao `RelogioMundo` o período, o tempo, os climas e o histórico; a virada seguinte sorteia o mesmo
   clima de um jogo que não foi fechado.
10. Save editado com período inválido ou Nó vazio carrega corrigido (dia, 0 s, Nó inicial).
11. Voltar ao Salão pelo Nó (Portal) grava o save; carregar traz a mesma Pasta, o mesmo último Nó e o mesmo
    período.
12. O fim de uma luta da Rede grava o save com a vitória; luta de treino não grava.
13. `main.tscn` como filha de outra cena vai direto ao Salão, sem tela inicial e sem ligar a gravação.
14. Tela inicial sem save não mostra Continuar; com save mostra Continuar com foco, e Continuar leva ao Salão com o
    estado carregado.
15. Novo jogo com save pede confirmação (Voltar cancela); confirmado, começa com semente nova e a chegada ao Salão
    substitui o save.
16. Save corrompido na tela inicial: aviso visível, Continuar escondido, arquivo guardado com outro nome, Novo
    jogo sem confirmação.
17. Pausa com o save ligado mostra "Salvar e sair" (e "Sair sem salvar"); Salvar e sair grava e encerra; sem o save
    ligado, só "Sair do jogo".
18. Se a gravação falhar, Salvar e sair mostra o aviso e não encerra.
19. Evidência: `production/qa/evidence/salvar-continuar.webp` (tela inicial com Continuar) e
    `salvar-confirmar-novo-jogo.webp`, gerados por `prototipo/ferramentas/capturar_salvar.tscn` com janela.

## Open Questions

- Vários slots e "Carregar" com lista: decidir com Menus e configurações (sistema 31).
- Salvar também ao sair de uma região por motivo que não seja o Nó (se surgir, ex.: morte do explorador).
- Indicador visual de "salvando" no HUD: hoje só existe o sinal `Fluxo.jogo_salvo`.
- Escrever a ADR-0018 com o formato daqui.
