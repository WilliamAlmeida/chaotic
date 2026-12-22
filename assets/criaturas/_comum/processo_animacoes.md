# Processo: melhorar as animações de uma criatura e dar a ela 2 cartas exclusivas

Feito primeiro no Dunamonte (2026-12-20). Uma criatura por vez.

## 1. Revisar

1. Capturar as folhas de poses no Godot (sem `--headless`, de dentro de `prototipo/`):
   - `godot --path . res://ferramentas/capturar_animacoes_glb.tscn -- --id=<id> --pasta=<pasta>` gera 3 folhas
     com os 16 movimentos comuns (6 quadros cada, vista 3/4). As linhas seguem a `ORDEM` do script: parado, andar,
     correr, atacar, conjurar, investida / salto, esquiva, cantar, dano, atordoado, derrota / recuo, vitoria,
     espera_olhar, espera_sacudir.
   - O mesmo comando com `--proprios` gera a folha só dos clipes de habilidade (`clipe_NNN`, 8 quadros cada).
2. Ler os ataques da espécie em `prototipo/dados/monstros/<id>.tres` (`poderes_assinatura`) e
   `prototipo/dados/poderes/*.tres` (arquétipo, clipe).
3. Prioridades de sempre: os **2 ataques próprios**, **atacar** e **derrota**. Procurar: golpe sem preparo (sem
   antecipação), golpe que não combina com o corpo (ex.: empurrão fraco num bicho pesado), membro atravessando o
   modelo novo (casco, asas, capa), membro apontando para cima na derrota, peça afundando no chão.

## 2. Escrever os clipes

Tudo em `prototipo/ferramentas/criaturas/<id>.py` (o gerador antigo, `gerar_criatura.py`, é o dono do esqueleto e
das chaves; os modelos novos do Blender reaproveitam os mesmos clipes):

- `CLIPES = {"clipe_NNN": (quadros, funcao(t, a))}`: clipes próprios de habilidade. `t` vai de 0 a 1; **a primeira
  metade (0 a 0,5) é o preparo**, que o jogo encaixa no aviso; em `t = 0,5` o golpe sai (área acerta, investida e
  salto arrancam). A segunda metade é o golpe e a volta à pose de descanso (`t = 1` igual a `t = 0`).
- `CLIPES_BASE = {"atacar": (18, f), "derrota": (36, f)}`: troca um clipe comum do corpo pelo da espécie **antes**
  das revisões de `animacoes_vida.py` (a derrota própria ganha o cambaleio, a queda acelerada e o quique). Manter o
  número de quadros do clipe comum.
- Ajuda em `a`: `a.X/a.Y/a.Z` (eixos), `a.mescla`, `a.pesar`, `a.suave`; `"Hips_loc"` desloca o corpo (em
  unidades de altura). Eixos: X negativo leva o membro para a frente; no tronco, X positivo inclina para a frente.
- `AJUSTAR_POSE = funcao(nome, t, pose, a)` (opcional): correção de postura aplicada por último a **todos** os clipes
  (Fumarel: junta as patas de trás e ergue o corpo). Mudou a função, refaça todos os clipes.
- **Passada** (andar e correr): a pata em apoio recua em velocidade constante, senão a criatura parece arrastada.
  Cada espécie com pernas declara `PASSADA = {"andar": Ciclo(...), "correr": Ciclo(...)}` (`passada.py`), que refaz as
  pernas por cima do clipe do corpo; o Fumarel tem os dois clipes próprios. Mudou o `Ciclo`: rode
  `reanimar.sh <id> andar,correr` e depois, no WSL, `~/.venvs/bpy/bin/python passada.py <id>`, que grava a velocidade
  natural na cena (`ModeloGlb`, grupo "Passada"). `tests/unit/modelos/passada_test.gd` mede as 9 criaturas com pernas.
- Ids novos: registrar em `design/conteudo/criaturas-modelos.md` ("Clipes de habilidade") e avançar o
  "Próximo id livre".

## 3. Pôr no modelo do jogo

```
bash assets/criaturas/_comum/reanimar.sh <id> atacar,derrota,clipe_AAA,clipe_BBB,clipe_NNN,clipe_MMM
```
(no WSL: `MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' wsl -d Ubuntu-22.04 -- bash /mnt/c/.../reanimar.sh ...`)

- Gera o GLB "portador" pelo gerador (malha velha + clipes, em `assets/criaturas/<id>/clipes/`, ignorado no git) e
  troca **só os clipes da lista** no `prototipo/modelos/<id>/<id>.glb` (`trocar_clipes.py`). Malha, pesos, textura
  (inclusive UV2 do Fumarel) e esqueleto ficam iguais.
- **A lista é obrigatória**: um clipe pode ter sido corrigido à mão no GLB sem estar no `.py`
  (era o caso do atacar, correr e clipe_001 do Fumarel v3, hoje todos refeitos no `.py`). Trocar tudo apagaria uma
  correção assim; confira o `comparacao.txt`.
- A base de cada rodada é sempre o GLB do último commit (`clipes/base.glb`, criado na 1ª vez): cada passada pelo Blender divide alguns vértices, e partir da base evita acumular. Depois do commit, apague `clipes/base.glb` antes de mexer de novo. A pasta `clipes/` não vai para o git.
- O relatório `assets/criaturas/<id>/clipes/comparacao.txt` compara com o GLB antigo: só os clipes da lista podem
  aparecer como ERRO; malha e bind têm de bater.
- Cinzalar mudou o descanso da cauda (Tail1–Tail9): clipe novo de cauda precisa ser escrito para esse descanso.
- Dunamonte tem o próprio `assets/criaturas/dunamonte/v2/build/reanimar.sh` (reconstrói a malha); o comum serve
  igual.

Depois, em `prototipo/`: `godot --headless --path . --import` e, se entrou clipe novo,
`python ferramentas/criaturas/criar_cena_glb.py <id> --so-arvore` (a AnimationTree da cena precisa do nó do clipe;
o teste `clipes_habilidade_test` cobra isso).

## 3b. Armadilhas achadas na 1ª rodada (2026-12-20)

- O `agachar` genérico do gerador não serve nos modelos novos: no Fumarel as patas **afundavam** (até 0,45 m) e no
  Velamar, de pernas compridas, os pés **subiam** (até 0,20 m). Calibrar a descida no GLB do jogo (Fumarel: `_apoio`;
  Velamar: termo extra em `_agachar_b`) e medir quadro a quadro a altura mínima da malha.
- Braço erguido + giro em Y: abaixo da horizontal o braço abre para fora; acima, o mesmo giro o leva para dentro
  (Miralume: mão entrando na auréola). Usar `Z` para cruzar e `abrir < 0` com o braço erguido.
- Peças rígidas (casco, anel, concha, pérola) não acompanham: limite os ângulos (Prismolito: braço até 104°) e meça
  a interseção com a malha deformada.
- Clipe antigo podia citar ossos que o esqueleto não tem (Sirocal: Tail6–8); só os de `00_ossos.py` valem.
- Checadores úteis (no scratch da sessão, copie para a criatura): altura mínima por grupo de ossos (Fumarel/Velamar
  `checar.py`), vértices de braço dentro de um volume (Prismolito `checar_anel.py`), vistas extras (Aerisca `lado.gd`).

## 4. Cartas exclusivas (2 por criatura)

Regra 11a de `design/gdd/poderes-assinatura.md`: carta de deck que **só a própria espécie** leva; o jogador ganha
**uma por scan repetido** (scan concluído de uma criatura cujas habilidades inatas ele já tinha).

1. `prototipo/dados/poderes/<nome>.tres`: `origem = &"<id>"`, `exclusiva = true`, `clipe = &"clipe_NNN"`, valores
   copiados de uma carta parecida do mesmo arquétipo (**o equilíbrio fica para depois**). De preferência,
   arquétipos que a espécie ainda não tem (projetil, area, investida, salto).
2. Acrescentar em `prototipo/dados/catalogo.tres` (`poderes`) e em `cartas_exclusivas` do `dados/monstros/<id>.tres`.

## 5. Conferir

- Recapturar as folhas (passo 1) e montar uma folha rotulada com as 6 animações (4 refeitas + 2 novas) em
  `production/qa/evidence/<id>-anim-novas.webp`. Olhar: nada atravessando, nada afundando, golpe legível.
- Testes: `tests/unit/modelos`, `tests/unit/dados`, `tests/unit/pasta`, `tests/integration/criatura`.
- A galeria (porta 8000) mostra os clipes novos sozinha.
