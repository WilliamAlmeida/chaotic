# Ecos de Aetheris

Jogo de ação 3D em Godot em que as cartas são o loadout (inspirado em *Chaotic*, sem usar marca, nomes ou arte).
O projeto Godot fica em `prototipo/`; o design e a pesquisa originais ficam em `docs/` (`conceito-jogo-3d.md`,
`design-teralume.md`, `gui-conceito.md`, `pesquisa-chaotic.md`, `prompts-codex.md`).

- Engine: **Godot 4.7** (GDScript, renderer GL Compatibility). Executável local:
  `C:\Users\willi\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`.
- Código, nomes de nós, arquivos e comentários em **português**.
- Versionar os arquivos `*.uid` e `*.import` que o editor gera.

## Idioma (vale para o Claude principal, todos os agentes e todas as skills)

- **Toda comunicação com o usuário é em português do Brasil**: respostas, resumos, relatórios,
  perguntas (inclusive as do `AskUserQuestion` e o "Posso gravar em [arquivo]?"), opções e avisos.
  O usuário lê inglês, mas não com fluência.
- As skills e agentes deste framework estão escritos em inglês: siga as instruções deles, mas
  **traduza para pt-BR tudo o que for mostrado ao usuário**. Termos técnicos sem tradução comum
  (GDD, ADR, sprint, playtest, smoke check) podem ficar em inglês.
- Documentos que o framework gerar (`design/`, `docs/`, `production/`) são escritos em pt-BR.
  Mantenha em inglês só os **títulos de seção** que os scripts do framework procuram por nome
  (ex.: as 8 seções do GDD), para os checks continuarem funcionando.
- Código segue a regra do projeto: identificadores, nós, arquivos e comentários em português.

## Atualizações do framework

O Claude Code Game Studios (v1.3.0) foi instalado a partir de uma cópia do repositório oficial.
A checagem automática de versão nova está **desligada** (`updates.check: false` no `project.yaml`):
**o usuário decide quando atualizar**. Não sugira nem faça upgrade sem ele pedir; quando pedir, siga
`UPGRADING.md`.

O clone oficial fica em `vendor/Claude-Code-Game-Studios/` (ignorado pelo git; é um repositório
próprio). Use-o só como fonte de upgrade e não edite nada lá. **Nunca** crie, mova ou copie arquivos
para fora da pasta `chaotic`: a pasta-mãe (`C:\wamp\www\claude\projects\`) tem outros projetos do usuário.

## GodotPrompter

Antes de implementar ou refatorar qualquer sistema Godot, carregue a skill `godot-prompter:*`
correspondente (ex.: `scene-organization`, `resource-pattern`, `state-machine`, `animation-system`,
`godot-code-review`) quando ela estiver disponível. O projeto deve seguir os padrões de construção do
Godot: cenas `.tscn` compostas por nós, Resources tipados para dados e sinais para comunicação.
Vale também para subagentes.

---

# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 coordinated Claude Code subagents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

## Technology Stack

- **Engine**: [CHOOSE: Web / Godot 4 / Unity / Unreal Engine 5]
- **Language**: [CHOOSE: TypeScript / GDScript / C# / C++ / Blueprint]
- **Version Control**: Git with trunk-based development
- **Build System**: [SPECIFY after choosing engine]
- **Asset Pipeline**: [SPECIFY after choosing engine]

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.

## Project Structure

@.claude/docs/directory-structure.md

## Engine Version Reference

<!-- ENGINE-REFERENCE-IMPORT: the line under this comment is engine-specific,
     and there is none until an engine is set. /setup-engine, the grow's record
     step and /project-settings (engine.name) write
     @docs/engine-reference/<engine>/VERSION.md here for the chosen engine. Skills
     that need the pinned version read that file on demand either way. -->


## Technical Preferences

`project.yaml` at the repo root is the primary config store — engine, specialists,
naming, platform, performance, modes. Skills resolve it via `resolve_config`
(see `.claude/docs/config-resolution.md`).

`.claude/docs/technical-preferences.md` is the **legacy fallback**, read on demand
when a key is absent from `project.yaml`. It is not imported here: before
`/setup-engine` runs it is almost entirely `[TO BE CONFIGURED]` placeholders, and
after it runs `project.yaml` holds the real values.

## Coordination Rules

@.claude/docs/coordination-rules.md

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- Agents MUST ask "May I write this to [filepath]?" before using Write/Edit tools
  (exempt: `active.md` appends, agent memory, a subagent's new file at the path
  its orchestrating skill named; see `.claude/rules/agent-memory.md`)
- Agents MUST show drafts or summaries before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** Say "make me a game" (`/prototype`), or run `/start` to begin
> the guided onboarding flow.

## Coding Standards

@.claude/docs/coding-standards.md

## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)
