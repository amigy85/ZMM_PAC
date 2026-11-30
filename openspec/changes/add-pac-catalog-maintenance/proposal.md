# Proposal

## Why

O catálogo PAC (mudança 1) e os itens de planeamento (mudança 5) estão activos em DEV,
mas **não há forma de os manter depois de criados**: não se corrige uma descrição, não
se inactiva uma categoria (`A → I`), nem se promove ou transita um item
(`D → A → B/C/F`). As decisões **D-02/D-03** colocaram este ciclo de vida na manutenção
(esta mudança); a **ADR-01/D-05** encaminha para aqui as correcções de descrição (o
upload só cria). E o bloqueio PAC no ME51N (mudança 4) **exige itens em estado `A`** —
hoje inalcançável sem SE16N, porque o upload cria sempre em `D`.

Esta é a **mudança 3 de 6**. Fecha a lacuna funcional entre "carregar" (M1/M5) e "usar"
(M4) e torna o ciclo de vida do catálogo operável por um gestor autorizado, de forma
auditada e com motivo registado.

## What Changes

- **Manutenção autorizada** das entradas do catálogo PAC (objecto `ZMM_PAC`, `ACTVT 02`):
  - **Correcção de descrições** de categorias, subcategorias e itens — nunca altera
    chaves nem a auditoria de criação (`ERNAM/ERDAT/ERZET`); preenche a auditoria de
    alteração (`AENAM/AEDAT`).
  - **Transições de status da categoria** `A ↔ I` conforme a matriz da D-03.
  - **Transições de status do item** `D/A/B/C/F` conforme a matriz da D-03; **motivo
    obrigatório** nas transições para `B/C/F`.
  - **Validação das transições** reutilizando o padrão log/excepção/mensagens já
    existente; transições fora da matriz são rejeitadas.
  - **Motivo da transição persistido e auditável** (ver D3-02).
  - **Bloqueio exclusivo por ano** durante a manutenção; nunca grava parcialmente.
- **Não cria** categorias/subcategorias/itens novos (isso é upload) e **não elimina**.

## Capabilities

### Modified Capabilities
- `plano-anual-compras`: acrescenta os requisitos de manutenção (correcção de
  descrição e ciclo de vida de status com motivo e matriz de transições). Os
  requisitos de criação (M1), itens (M5) e uso em PR (M4) mantêm-se.

## Impact

- **Reutiliza** o modelo de dados e a classe de mensagens `ZMM_PAC` da M1/M5, e o padrão
  `ZCL_MM_PAC_LOG` / `ZCX_MM_PAC`.
- **Possível alteração DDIC** para guardar o motivo (D3-02): ou um novo campo
  `STATUS_REASON` em `ZMM_PAC_CATG`/`ZMM_PAC_ITEM` (reactivação das tabelas + data
  element novo), ou uma **tabela de histórico** `ZMM_PAC_STATUS_LOG` nova.
- **Objectos novos previstos:** validador de transições (`ZCL_MM_PAC_LIFECYCLE` + testes),
  métodos de actualização/bloqueio no repositório, interface de manutenção (SM30+evento
  **ou** programa próprio — D3-01), mensagens novas na `ZMM_PAC`, e eventualmente a
  tabela de histórico.
- **Sem impacto** nos uploads nem no gancho do ME51N (que passam a beneficiar: itens em
  `A` tornam-se utilizáveis; categorias em `I` passam a bloquear a jusante).
- **Depende** da mudança 1 e da mudança 5 (ambas activas em DEV).

## Âmbito e faseamento

| # | Mudança | Entrega | Depende de |
|---|---|---|---|
| 1 | `add-pac-catalog-upload` | Catálogo + upload | — |
| 5 | `add-pac-planning-items` | Itens de planeamento | 1 |
| 4 | `add-pac-pr-integration` | Bloqueio PAC no ME51N | 1, 5 |
| **3** | **`add-pac-catalog-maintenance`** | **Manutenção de descrições e status** | **1, 5** |
| 2 | `add-pac-catalog-query` | Consulta | 1 |
| 6 | `add-pac-execution-report` | Relatório de execução | 4, 5 |

### Fora de âmbito da mudança 3
- Criar ou eliminar categorias/subcategorias/itens.
- Status na subcategoria (a subcategoria não tem status — D-02).
- Manutenção em massa ou em fundo.
- Alteração de valores/quantidade/centro/conta do item que mudem dados-mestre já
  validados no upload (a rever: ver D3-05).

## Decisões

| ID | Decisão | Recomendação | Quem decide | Estado |
|---|---|---|---|---|
| D3-01 (= D-04) | Interface de manutenção: SM30 ou programa próprio | Programa próprio OO, coerente com a arquitectura testável (ADR-04) | Equipa SAP | **decidida (2026-11-30): programa próprio `ZMM_PAC_MAINT`** |
| D3-02 | Onde persistir o **motivo** da transição (as tabelas não têm campo) | Tabela de histórico (motivo + estado origem/destino + quem/quando) | Aprovisionamento + SAP | **decidida (2026-11-30): tabela `ZMM_PAC_STATUS_LOG`** |
| D3-03 | Âmbito: só categorias ou categorias + itens | Ambos (o `D→A` do item desbloqueia o ME51N) | Aprovisionamento | **decidida (2026-11-30): categorias + itens** |
| D3-04 | Transições que exigem motivo | Categoria `A→I` e `I→A`; item `→B`, `→C`, `→F` (o `D→A` não exige) | Aprovisionamento | pendente (não bloqueia) |
| D3-05 | A manutenção pode alterar valor/quantidade/centro/conta do item? | Sim, com as mesmas validações de dados-mestre do upload (D5-08) | Aprovisionamento | pendente (não bloqueia) |

As três decisões bloqueadoras do `apply` (D3-01, D3-02, D3-03) estão **decididas**. Faltam
só D3-04 e D3-05 (não bloqueiam; confirmam detalhe da UI e do validador).

## Riscos

| Risco | Prob. | Impacto | Mitigação |
|---|---|---|---|
| SM30 por evento não cobrir a matriz/motivo e obrigar a refazer como programa | Média | Médio | Decidir D3-01 antes do apply; recomendação é programa próprio |
| Campo de motivo em falta leva a perder a justificação | Alta | Médio | D3-02 — tabela de histórico ou coluna nova decidida antes do apply |
| Reactivar `ZMM_PAC_CATG`/`ZMM_PAC_ITEM` para acrescentar coluna afecta dados já carregados | Baixa | Médio | Preferir tabela de histórico (D3-02 opção b), que não mexe nas tabelas |
| Manutenção colide com upload do mesmo ano | Baixa | Médio | Mesmo bloqueio `ENQUEUE` por ano das M1/M5 |

## Ordem de transporte

- **Nº da ordem de transporte**: _a registar no DEV antes do primeiro objecto_ (tarefa 0.2).
  Commits: `feat(pac): … [refs: add-pac-catalog-maintenance <n.º>]`.
