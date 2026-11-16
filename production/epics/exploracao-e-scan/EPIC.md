# Epic: Exploração e Scan

> **Layer**: Core + Feature (Explorador e Câmera são Core; Criatura e Scan são Feature)
> **GDD**: `design/gdd/movimento-do-explorador.md`, `design/gdd/camera-terceira-pessoa.md`, `design/gdd/ia-de-criatura.md`,
> `design/gdd/poderes-assinatura.md`, `design/gdd/scan-por-observacao.md`, `design/gdd/hud-exploracao.md`
> **Architecture Module**: `scripts/mundo/` (família Exploração), `ExecutorPoder`, `CameraOrbita`
> **Marco**: A (laço mínimo)
> **Status**: Ready
> **Stories**: 3 stories (ver tabela abaixo)

## Overview

É a metade "descobrir" do laço: o jogador anda numa Região cinza, mira uma criatura que usa um poder com anúncio e a
escaneia **só observando**, e o jogo cria uma `ScanDados` com estado fixo `normal`. Inclui o Explorador
(`CharacterBody3D`, Jolt), a câmera nos modos Explorar e Mirar, uma criatura mínima (Rotina e poder espontâneo, sem
Percepção) com o `ExecutorPoder` no perfil CRIATURA, e o Scan (marcar, acompanhar, registrar poderes e criar a carta).
A criatura **não ataca** o Explorador no Marco A (sem Fôlego nem derrota). Relógio, clima, estados ferida/auge, Percepção e
Provocação são o Marco B.

## Governing ADRs

| ADR | Decision Summary | Engine Risk |
|-----|------------------|-------------|
| ADR-0007: Física Jolt e `CharacterBody3D` | Atores são `CharacterBody3D`; câmera testa só `terreno`; camadas nomeadas | HIGH |
| ADR-0010: IA de criatura | Criatura = Cérebro + NavigationAgent3D + ExecutorPoder; Agendador 10 Hz escalonado | MEDIUM |
| ADR-0009: Executor de poder e `alvo_terreno` | Um `ExecutorPoder` com perfis; `poder_anunciado` no início do anúncio | MEDIUM |
| ADR-0005: Determinismo | Scan em `process_priority` +100; RNG injetado | MEDIUM |
| ADR-0002: Autoloads e sinais | Sinal sobe à raiz, que chama `Jogo.registrar_scan` | LOW |
| ADR-0006: Entrada | `ControleExplorador` só em `EXPLORACAO`; ações `expl_*` | HIGH |

## GDD Requirements

| TR-ID | Requirement | ADR Coverage |
|-------|-------------|--------------|
| TR-movimento-001 | Explorador `CharacterBody3D`: andar, correr, agachar, escalar, água, queda (no Marco A: andar, correr, pular) | ADR-0007 ✅ |
| TR-camera-001 | Câmera orbital Explorar / Luta / Mirar; visor a 40% da altura | ❌ No ADR (ADR-0012 não escrita; vale o GDD) |
| TR-camera-003 | Colisão da câmera: só o terreno empurra; grupo `fino` fica transparente | ADR-0007 ✅ |
| TR-iacriatura-001 | Camadas de comportamento por prioridade; decisões a 10 Hz (no Marco A: Rotina) | ADR-0010 ✅ |
| TR-iacriatura-003 | Poder espontâneo a cada 20–35 s; anúncio do poder para o Scan | ADR-0010 ✅ |
| TR-iacriatura-006 | Recálculo no sinal de virada; renascimento semeado (no Marco A: só o renascimento) | ADR-0010 ✅, ADR-0005 ✅ |
| TR-poderes-002 | O mesmo poder executado por lutador, explorador (eco) e criatura (no Marco A: perfil CRIATURA) | ADR-0009 ✅ |
| TR-scan-001 | Marcar (mirando) e acompanhar sem mirar; raio pelo visor | ❌ No ADR (ADR-0014 não escrita; vale o GDD e a ADR-0005) |
| TR-scan-002 | Cada poder visto é registrado; progresso se perde se a criatura sai de cena | ❌ No ADR (ADR-0014) |
| TR-scan-003 | A conclusão cria a `ScanDados` no fim do quadro e tem prioridade sobre a derrota | ADR-0005 ✅ |
| TR-scan-004 | Atributos capturados calculados por fórmula | ❌ No ADR (ADR-0014) |

**Untraced Requirements**: `TR-camera-001`, `TR-scan-001`, `TR-scan-002`, `TR-scan-004` (ADRs 0012 e 0014 ainda não
escritas). No nível `standard` só Foundation gera aviso: aqui é **informação**. As stories seguem o GDD e as ADRs
vizinhas, e o `/architecture-review` deve atribuir a cobertura quando as ADRs forem escritas.

## Definition of Done

- Todas as stories implementadas, revisadas e fechadas com `/story-done`
- Todo critério de aceitação dos GDDs recortado ao Marco A verificado
- Logic e Integration com testes em `prototipo/tests/` que passam
- Visual/Feel e UI com capturas retidas em `production/qa/evidence/` (sign-off para Visual/Feel)
- Dívida registrada: `Lutador` ainda fora do `ExecutorPoder` (Marco C)

## Stories

| # | Story | Type | Status | ADR |
|---|-------|------|--------|-----|
| 001 | Explorador, câmera Explorar/Mirar e Região cinza | Visual/Feel | Ready | ADR-0007 |
| 002 | Criatura mínima (Rotina e poder espontâneo com anúncio) e ExecutorPoder | Integration | Ready | ADR-0010 |
| 003 | Scan por observação: marcar, acompanhar e criar a ScanDados | Logic | Ready | ADR-0005 |
