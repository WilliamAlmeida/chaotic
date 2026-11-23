# ADR-0011: Autoload Som: som e música provisórios gerados por código, ligados por sinais

## Status
Accepted

## Date
2026-11-22

## Last Verified
2026-11-22

## Decision Makers
Decidido pelo Claude (frente 6 da rodada de 2026-11-22, `production/planos/rodada-mundo-skills-audio.md`), a partir do
pedido do dono do projeto: "sons também no jogo: menu, música, de ações, batalha, skills". Altera D2 de
`docs/architecture/architecture.md` (quatro autoloads) para cinco: a ordem Dados, Entrada, Jogo, Fluxo continua e `Som`
vem depois de `Fluxo`.

## Summary
O jogo era mudo. Criamos o autoload `Som` (`scripts/som.gd`), que toca efeitos e música por id a partir de uma tabela
em dados (`AjustesSom`, `dados/ajustes/som.tres`) e que se liga ao jogo de fora, ouvindo sinais e grupos. Os arquivos
são provisórios, sintetizados por `ferramentas/gerar_sons.py` (como os modelos 3D provisórios); trocar um som é trocar
o arquivo.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 (instalado 4.7.2.stable) |
| **Domain** | Audio |
| **Knowledge Risk** | LOW (`AudioStreamPlayer`, `AudioStreamPlayer3D`, `AudioServer`, `AudioEffectLowPassFilter`, `ConfigFile`, loop de `AudioStreamWAV`/`AudioStreamOggVorbis`: sem mudança relevante pós-4.3) |
| **Verification Required** | Rodar os testes em `tests/unit/som/` em `--headless`; conferir ouvindo (ninguém ouviu) |

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0002 (autoloads e sinais), ADR-0004 (Fluxo e camadas), ADR-0005 (RNG por domínio: o som não o usa) |
| **Enables** | Troca dos sons provisórios pelos definitivos só por arquivo |
| **Blocks** | Nada |

## GDD Requirements Addressed
Nenhum GDD cobre áudio ainda; a decisão atende ao pedido do dono do projeto (rodada de 2026-11-22, frente 6).

## Context

### Problem Statement
Faltavam som de interface, música por lugar, ruído de exploração e de luta e um timbre para cada poder, sem tocar nos
sistemas que outras frentes editavam ao mesmo tempo (luta, cartas, mundo, câmera) e sem arriscar o determinismo da luta
(ADR-0005).

### Constraints
- Nenhum arquivo de áudio existia; pacotes de terceiros trazem licença para conferir.
- O som não pode consumir o `Sorteio` nem nenhum gerador dos domínios de jogo (ADR-0005).
- Roda com `--headless` (driver de áudio falso) e com volume zerado; fica inativo nas simulações (`--autoteste`, `--simular`).
- Pausa: o jogador regula Música, Efeitos e Interface e a escolha persiste.

## Decision
1. **Autoload `Som`** depois de `Fluxo`. Sem estado de jogo: só tocadores, uma tabela e `user://som.cfg` (volumes).
2. **Barramentos** em `default_bus_layout.tres`: `Master`, `Musica` (com um filtro passa-baixa para abafar na Pausa),
   `Efeitos` e `Interface`. O `Som` recria o que faltar.
3. **Tabela como dados**: `AjustesSom` (`entradas: Array[EntradaSom]`) carregada pelo caminho, fora do `catalogo.tres`.
   Cada `EntradaSom` guarda id, arquivos (variações), volume, variação de tom e de volume, barramento, intervalo
   mínimo, prioridade e laço. `ferramentas/gerar_sons.py --tabela` gera os valores padrão.
4. **Tocadores reaproveitados**: 12 `AudioStreamPlayer` (2D) e 8 `AudioStreamPlayer3D`, criados uma vez. Sem voz livre,
   corta a voz mais antiga de prioridade menor; senão o toque é descartado. Intervalo mínimo por id. Variação leve de
   tom e de volume por um `RandomNumberGenerator` próprio, com semente fixa.
5. **Poderes**: o id do som vem de arquétipo × elemento (`lancar_<arq>_<el>`, `impacto_<arq>_<el>`; sem elemento,
   `neutro`) mais um desvio de tom fixo derivado do id do poder (função própria, sem `hash()` do motor).
6. **Ligação de fora**, sem editar os donos dos sistemas: o `Som` conecta todo `BaseButton` que entra na árvore
   (`node_added`), observa a `CamadaInterface` e os sinais do `Fluxo` (`cena_trocada`, `pausa_mudou`, `luta_terminou`);
   `SomLuta` (filho da `Batalha`, a única edição em `batalha.gd`) ouve os dois `Lutador` e a `Batalha`; `SomMundo`
   (criado pelo `Som` no Salão e nas regiões) acha o `Explorador` na árvore e ouve `Scan`, `Provocacao` e as criaturas.
7. Em simulação o `Som` fica inativo e a `Batalha` não cria `SomLuta`.

## Alternatives Considered
- **Baixar pacotes de efeitos e músicas**: som melhor de saída, mas licenças a conferir e fora da regra do projeto de
  arte provisória por código. Rejeitado; a tabela permite trocar depois.
- **Chamar `Som.tocar` de dentro de `lutador.gd`, `hud.gd` e das cenas**: acopla o som a arquivos que outras frentes
  editavam ao mesmo tempo e espalha chamadas. Rejeitado em favor de ouvir sinais.
- **Um `AudioStreamPlayer` novo por som**: cria e libera nós a cada golpe. Rejeitado; vozes reaproveitadas.
- **Usar o `Sorteio` para a variação**: mexeria no determinismo da luta (ADR-0005). Rejeitado.
- **Sem autoload, um nó na moldura**: a música e os botões precisam sobreviver às trocas de cena. Rejeitado.

## Consequences
- Positivas: o som muda só nos dados; nenhuma regra de jogo depende dele; a luta simulada não muda.
- Negativas: eventos sem sinal (carta entra ou sai do deck, superfície do chão, "golpe sai" da criatura) são
  aproximados por nome, sondagem ou clique; quando os donos dos arquivos emitirem sinais a ligação fica exata.
- Risco: os sons sintetizados não foram ouvidos por quem os fez; só passaram por medição (pico, RMS, emenda do laço).
