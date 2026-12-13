# Segredos de Teralume: plano dos modelos próprios

*Criado: 2026-12-12. Status: plano, nada feito ainda. Base: os 5 segredos de
[mundo-de-teralume.md](mundo-de-teralume.md#segredos-decisão-de-2026-12-12), montados hoje em blocos de pedra por
código (`prototipo/scripts/mundo/segredos_teralume.gd` e `travessia_teralume.gd`).*

> **Para que serve.** Os segredos funcionam, mas hoje são caixas e cilindros empilhados em fiadas. Este plano lista
> as peças que viram modelo próprio, com as medidas que cada uma precisa respeitar, a ordem de trabalho e como
> conferir. As imagens de hoje ficam em `production/qa/evidence/segredo-*.webp`. Para refazer:
>
> ```
> godot --path prototipo res://ferramentas/capturar_segredos.tscn
> ```

## Decisões que valem para todas as peças

1. **A colisão continua no código.** As caixas e os cilindros de `SegredosTeralume` seguem como estão. O modelo é
   **só visual** e se encaixa na mesma medida. Assim:
   - as regras não mudam (ilhota a 7 m, alturas acima do salto alto, vão de 3,6 m);
   - a navegação não precisa ser reassada;
   - os testes de `tests/integration/travessia/segredos_teralume_test.gd` continuam valendo.

   Se uma peça precisar mudar a forma de colisão, muda no código, a navegação é reassada
   (`mundo_gerar_terreno.tscn -- --so=navegacao`) e o teste confirma as medidas.
2. **Mesmo caminho das criaturas.**
   - Cada peça sai de um script de Blender (`bpy`, venv `~/.venvs/bpy` no WSL), como o
     `ferramentas/criaturas/gerar_criatura.py`.
   - Fica um script comum, `prototipo/ferramentas/cenario/gerar_peca.py`, e um arquivo por peça na mesma pasta.
   - A saída vai para `prototipo/assets/segredos/<peca>.glb`, com o `.import` versionado.
3. **Estilo do mundo.**
   - Low-poly com o shader `toon` (contorno), sem textura e com cores chapadas.
   - Paleta da região, a partir das cores já usadas no código (`COR_ROCHA_COSTA`, `COR_BASALTO`, `COR_ARENITO`,
     `COR_PEDRA_CLARA`, `COR_METAL`).
   - A forma tem que ser lida de longe pela silhueta.
4. **Convenções do arquivo.**
   - 1 unidade = 1 m, Y para cima, frente em −Z.
   - **Pivô no centro da base.** A altura é a do bloco que a peça substitui.
5. **Troca sem quebrar.**
   - `SegredosTeralume` instancia o GLB quando ele existe. Se não existir, volta às fiadas de hoje
     (`_camadas_caixa` e o visual em fiadas do `_cilindro`).
   - Peça modular (muro, coluna) é instanciada em série, com variação sorteada por semente fixa, como hoje.
6. **Orçamento.** Até ~3 mil triângulos por peça e ~20 mil por segredo montado. Os segredos ficam a 100 m ou mais
   uns dos outros, então só um aparece de perto por vez.

## Peças

### Comum: marco de cenário (aparece 3 vezes)

| Peça | Medida | Notas |
|---|---|---|
| `pedestal_marco` | base octogonal Ø 1,5 m embaixo, Ø 1,1 m em cima, 1 m de altura | Inscrições da Rede em relevo e um encaixe em cima, onde a carta "dorme". Uma faixa emissiva que apaga depois de escaneado (o código já liga e desliga). |
| carta flutuante | 0,9 × 1,26 m | Fica como está: moldura dourada e a cor do céu da carta, sem a arte real (decisão de 2026-12-12). |

### Bosque: Mirante da Grota

O rochedo e o marco de pedra já existem. Só entra o `pedestal_marco`.

### Costa: Ilhota

| Peça | Medida | Notas |
|---|---|---|
| `ilhota_rochedo` | Ø 9,2 m; 4,6 m acima do fundo da lagoa, mais 1,5 m enterrado | Rocha de recife em camadas, paredes que **não parecem escaláveis** (sem degraus). Topo plano com areia, coral rosa e uma poça rasa onde a Abissarca anciã dorme. |
| `pier_rochedo` | Ø 5 m, mesma altura do topo da ilhota | Mesma rocha. A beira voltada para a ilhota tem uma **laje saliente**, que mostra onde a ponte começa. |
| `rampa_lajes` | 13 m × 2,2 m, subindo do chão da praia até o topo do píer | Lajes empilhadas como degraus baixos. A colisão continua sendo a rampa lisa. |
| água funda | disco de ~8 m entre o píer e a ilhota | Água mais escura e um anel de espuma em volta da ilhota: a pista de "aqui é fundo" (por shader, sem colisão). |

### Encostas: Fenda da Fumaça

| Peça | Medida | Notas |
|---|---|---|
| `basalto_muro` (3 variações) | módulo de 2 × 2,6 m de base; altura de 6,5 a 7,7 m | Colunas hexagonais de basalto juntas, com topos em alturas diferentes e brilho de lava nas frestas. A série do corredor e da câmara usa as 3 variações. |
| `basalto_coluna` (2 variações) | Ø 1,4 m; de 3,2 a 4 m | Esconderijo dentro da câmara. Precisa bloquear a visão da criatura (a colisão já está em OBSTÁCULOS). |
| névoa | caixa de 3,8 × 3,4 × 1,2 m | Trocar a caixa translúcida por **fumaça em partículas** em camadas e uma cortina com ruído. Ao soprar, ela se abre para os lados; em 30 s volta rolando. |
| fumarolas | 3 a 4 bocas no chão do corredor | Só efeito (partículas de vapor). Dão vida e mostram que o lugar é "a fenda da fumaça". |

### Dunas: Ruína

| Peça | Medida | Notas |
|---|---|---|
| `ruina_muro` (3 variações) | módulos de 1 m de espessura e 3 m ou 9 m de comprimento; 3,8 a 4,4 m de altura | Arenito em blocos, com topo quebrado e areia acumulada na base (meio enterrada). |
| `ruina_portal` | vão de 3 m na parede Oeste | Arco com verga caída; é o lugar da corrente de vento. |
| `ruina_mureta` | 3 m × 1,2 m | Lida claramente como "dá para subir": topo plano e uma pedra de apoio. |
| `ruina_coluna` (inteira e quebrada) | Ø 0,9 m; 2,6 m e 1,4 m | Colunas da arena antiga, com o símbolo da Rede (o Pátio do Primeiro Eco era uma arena). |
| corrente de vento | caixa de 3,4 × 3,6 × 1,2 m | Trocar por **faixas de areia em partículas** atravessando a porta e um som contínuo. Parada, a areia assenta. |

### Colmeia: Andaime

| Peça | Medida | Notas |
|---|---|---|
| `andaime_patamar` | 5 × 5 m, 4,6 m de altura | Pedra cortada da instalação da Rede, com a borda do vão marcada (tábuas quebradas penduradas). |
| `andaime_plataforma` | 10 × 10 m, 4,6 m de altura | Piso de lajes com trilhos de metal. |
| `andaime_mirante` | 4 × 3 m, 5 m acima da plataforma | Torre baixa com o pedestal em cima. A face voltada ao poço é **lisa** (sem apoio), para ler "preciso de algo para subir". |
| `condutor` | Ø 0,36 m × 6,5 m | Pilar metálico com bobinas e uma ponta que solta faíscas de vez em quando (o Jardim dos Condutores atrai descargas). |
| `rampa_guarda` | 12 m × 2,2 m | Rampa com guarda-corpo de metal. |
| `poco_seco` | aro de Ø 3 m | Aro de pedra rachado, fundo seco com sal. Cheio: água com brilho. |
| `plataforma_flutuante` | 2,4 × 2,4 × 0,5 m | Laje com um cristal azul por baixo, que explica por que ela flutua. Sobe 1,2 s com bolhas. |

### Anciãs (sem modelo novo)

As anciãs usam o GLB da espécie a 140%. Para lerem como "antigas" além do tamanho e da aura prateada, a proposta é
**acessórios presos aos ossos**, gerados no mesmo script da espécie:
- **Abissarca anciã:** cracas e coral na carapaça e uma cicatriz clara.
- **Braseonte ancião:** placas de basalto rachadas com brasa fraca e chifres gastos.

Um parâmetro `ancia` no gerador da espécie liga os acessórios, e sai um GLB próprio (`<id>_ancia.glb`). A `Criatura`
escolhe esse GLB quando `ancia = true`.

**Decidido (2026-12-12, o William deixou a escolha comigo):** os acessórios saem **no gerador da espécie**, não como
peças soltas presas aos ossos. Assim eles se movem junto com a malha nas animações, sem atravessar o corpo, e cada
anciã fica com uma cara própria, que é o que a torna divertida de achar. Cada uma ganha também um detalhe que conta
onde ela vive:
- a Abissarca guarda uma pérola brilhando dentro da boca;
- o Braseonte deixa brasas caindo das costas quando anda.

## Ordem de trabalho

1. **`pedestal_marco`**: é usado 3 vezes e é o que mais aparece.
2. **Basalto modular** (muro e coluna) e a **névoa em partículas**: a Fenda é onde a caixa mais destoa.
3. **Ruína modular** e a **corrente de vento em partículas**.
4. **Ilhota, píer e rampa**, com a água funda.
5. **Andaime**: patamar, plataforma, mirante, condutores, poço e plataforma flutuante.
6. **Acessórios das anciãs.**

Cada passo fecha com uma captura de antes e depois e com os testes dos segredos rodando sem mudança.

## Como conferir cada peça

- A medida bate com o bloco que substitui, com até 5 cm de diferença. O pivô fica no centro da base.
- `tests/integration/travessia/segredos_teralume_test.gd` e `grota_teralume_test.gd` passam sem alteração.
- A captura em `production/qa/evidence/segredo-*.webp` mostra a peça de perto e o segredo reconhecível de longe.
- O orçamento de triângulos é respeitado (o script do Blender imprime a contagem).

## Decisões (2026-12-12)

| Pergunta | Decisão |
|---|---|
| Textura nas peças? | **Não.** Cor chapada e toon, igual ao resto do mundo. Textura agora puxaria o trabalho de texturizar o mundo inteiro. |
| A carta flutuante mostra a arte real? | **Não.** Fica a moldura com a cor do céu da carta. |
| Acessórios das anciãs: no gerador ou presos aos ossos? | **No gerador da espécie** (ver a seção das anciãs). |
