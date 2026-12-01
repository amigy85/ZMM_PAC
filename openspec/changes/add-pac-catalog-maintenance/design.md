# Design

## Context

Ver `proposal.md` para motivação e âmbito. Este documento cobre o **como**: modelo de
dados (reutilização + motivo), matriz de transições, arquitectura, interface de
manutenção, mensagens e entrega. Reutiliza integralmente o modelo da M1/M5.

Factos confirmados via ARC-1/serialização (2026-11-30):
- `ZMM_PAC_CATG`: `STATUS` (`ZMM_PAC_STATUS`, `A/I`), `PAC_CAT_DESC`, `AENAM/AEDAT`
  existem; **não há** campo de motivo nem `AEZET`.
- `ZMM_PAC_ITEM`: `STATUS` (`ZMM_PACITEM_STATUS`, `D/A/B/C/F`), `DESCRIPTION`,
  `AENAM/AEDAT` existem; **não há** campo de motivo nem `AEZET`.
- `ZMM_PAC_SUBCATG`: sem status (D-02) — só descrição é manutenível.
- **Desalinhamento encontrado e corrigido nesta mudança:** o domínio `ZMM_PAC_STATUS`
  (estado da categoria) tinha os valores fixos `D/A/B/C/F` em vez de `A/I` (D-02). Só é
  usado por `ZMM_PAC_CATG-STATUS` (DD03L) e não há categorias fora de `A/I`; passa a
  `A` Activa / `I` Inactiva (só metadados — sem conversão de tabela).
- `ACTVT 02` do objecto `ZMM_PAC` já existe e está activo (`TACTZ`).

## Matriz de transições (D-03, fonte de verdade desta mudança)

**Categoria** (`A` = Activa, `I` = Inactiva):

| De → Para | A | I |
|---|---|---|
| **A** | ✔ | ✔ (motivo) |
| **I** | ✔ (motivo) | ✔ |

**Item** (`D` Rascunho, `A` Activo, `B` Bloqueado, `C` Cancelado, `F` Fechado):

| De → Para | D | A | B | C | F |
|---|---|---|---|---|---|
| **D** | ✔ | ✔ | — | ✔ | — |
| **A** | — | — | ✔ (motivo) | ✔ (motivo) | ✔ (motivo) |
| **B** | — | ✔ | — | ✔ (motivo) | — |
| **C** | — | — | — | — | — |
| **F** | — | — | — | — | — |

Qualquer par não marcado é transição inválida (REQ-44). `C` e `F` são terminais.

## Decisões de design

### D3-01 — Interface: programa próprio (recomendado) vs SM30
**Recomendado: programa próprio OO** (`ZMM_PAC_MAINT`), coerente com a arquitectura
testável da M1/M5 (ADR-04): ecrã de selecção (ano) → ALV editável ou subtela de
detalhe → popup de motivo quando exigido → orquestrador `prepare`/`write`/`release`.
Alternativa SM30 + evento: gera menos código, mas o evento (`01`/`05`) não impõe
limpamente a matriz nem o popup de motivo, e o ALV de SM30 não cabe no padrão de testes.
**Bloqueia o apply.**

### D3-02 — Persistência do motivo: tabela de histórico (recomendado)
As tabelas não têm campo de motivo. Recomendado: **tabela nova `ZMM_PAC_LOG`**
(chave `MANDT + LOG_ID`, GUID), com
`OBJ_TYPE` (CATG/ITEM), chave do objecto, `STATUS_FROM`, `STATUS_TO`, `REASON`,
`AENAM`, `AEDAT`, `AEZET`. Vantagens: histórico completo de todas as transições, não
reactiva as tabelas existentes, o motivo fica sempre registado. Alternativas rejeitadas:
coluna `STATUS_REASON` nas tabelas (só guarda o último motivo; obriga a reactivar
`ZMM_PAC_CATG`/`ZMM_PAC_ITEM` com dados já carregados); só SCU3 (não guarda motivo
estruturado). **Bloqueia o apply.**

### D3-03 — Âmbito: categorias + itens (recomendado)
Uma só capacidade coerente; o `D→A` do item é o que desbloqueia o ME51N. **Bloqueia o
apply.** Se o volume de tarefas crescer demasiado, a manutenção de itens pode sair para
uma mudança própria `add-pac-item-maintenance` — assinalado em `tasks.md`.

## Arquitectura

Reutiliza `ZIF_MM_PAC_TYPES`, `ZCL_MM_PAC_LOG`, `ZCX_MM_PAC`, a classe de mensagens
`ZMM_PAC` e o bloqueio `ENQUEUE/DEQUEUE` por ano.

```text
ZMM_PAC_MAINT (PROG) ──► ZCL_MM_PAC_MAINT (orquestrador prepare/write/release)
        │                     ├──► ZCL_MM_PAC_LIFECYCLE  (matriz de transições + motivo; testável)
        │                     ├──► ZCL_MM_PAC_LOG
        │                     └──► ZIF_MM_PAC_MAINT_REPOSITORY ◄── ZCL_MM_PAC_MAINT_REPOSITORY
        └──► CL_SALV_TABLE / subtela de detalhe
```

| Objecto | Tipo | Responsabilidade | ABAP Unit |
|---|---|---|---|
| `ZCL_MM_PAC_LIFECYCLE` | CLAS | Valida transição (matriz D-03) e exigência de motivo | **Sim** |
| `ZIF_MM_PAC_MAINT_REPOSITORY` | INTF | Ler, bloquear, actualizar descrição/status, escrever log, commit/rollback | — |
| `ZCL_MM_PAC_MAINT_REPOSITORY` | CLAS | Implementação Open SQL + `ENQUEUE` por ano | Não (integração) |
| `ZCL_MM_PAC_MAINT` | CLAS | Orquestração `prepare`/`write`/`release`; confirmação/motivo no programa | **Sim** (duplos) |
| `ZMM_PAC_MAINT` | PROG | Ecrã, ALV/detalhe, popup de motivo | Não (fino) |
| `ZMM_PAC_LOG` | TABL | Histórico de transições com motivo (D3-02; nome ≤ 16 car.) | — |

**Regras herdadas (invioláveis):** `COMMIT WORK` só no repositório, sem `AND WAIT`; zona
sem diálogos entre a primeira escrita e o commit; bloqueio antes de ler/gravar; auditoria
de alteração (`AENAM/AEDAT`) preenchida, criação intacta; mensagens só pela `ZMM_PAC`.

## Mensagens (novas, classe `ZMM_PAC`, intervalo 110–119)
`110` transição inválida (origem→destino); `111` motivo obrigatório; `112` não autorizado
para manutenção (`ACTVT 02`); `113` nada alterado; `114` alterações gravadas (&1);
`115` ano bloqueado por &1. Números finais a confirmar na tarefa 1.x.

## ADRs
- **ADR-M3-01 — Programa próprio em vez de SM30** (ver D3-01): testabilidade e controlo
  da matriz/motivo acima da economia de código do SM30.
- **ADR-M3-02 — Histórico de motivo em tabela própria** (ver D3-02): auditoria completa
  sem reactivar tabelas com dados.
- **ADR-M3-03 — Reutilização do bloqueio por ano**: a manutenção partilha o `ENQUEUE`
  da M1/M5, impedindo colisão upload↔manutenção do mesmo ano.

## Entrega abapGit
Objectos nos pacotes existentes: `ZMM_PAC_DATA` (TABL `ZMM_PAC_LOG`, data
elements/domínio de motivo e de tipo de objecto, mensagens), `ZMM_PAC_CORE` (INTF/CLAS),
`ZMM_PAC_UI` (PROG, TRAN). Objecto de autorização `ZMM_PAC` já existe (acrescentar/activar
`ACTVT 02`). Metafiles por `abapgit_meta.py`; `TABL`/`MSAG` pelos moldes; `.abap` sem BOM.

## Open Questions
- D3-04 (transições que exigem motivo) e D3-05 (manutenção altera valor/centro/conta do
  item?) — não bloqueiam o apply, mas confirmam o âmbito da UI e do validador.
- ~~Chave da `ZMM_PAC_LOG`~~ — **decidida (2026-11-30): GUID `LOG_ID` com
  `SYSUUID_X16`**, seguindo a tabela de log do repo `ZFI_H2H`. Nome da tabela encurtado
  de `ZMM_PAC_STATUS_LOG` (18 car.) para **`ZMM_PAC_LOG`** (limite DDIC de 16 car.).
  Serialização das tabelas
  e domínios segue os moldes desse repo (sem `MAINFLAG`, `TABKAT 1`, `DD07V_TAB`).
