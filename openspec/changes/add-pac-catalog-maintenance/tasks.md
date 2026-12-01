# Tasks

Cada tarefa marca-se `- [x]` **depois** de activar no SAP e o teste passar (o utilizador
confirma). Referência de commit: `[refs: add-pac-catalog-maintenance <n.º>]`. **Depende
das mudanças 1 e 5** (catálogo e itens activos). Não transportar antes delas.

## 0. Preparação
- [x] 0.1 Decisões **D3-01** (programa próprio), **D3-02** (tabela `ZMM_PAC_LOG`),
      **D3-03** (categorias+itens) registadas como decididas em `proposal.md` (2026-11-30) — bloqueavam o apply
- [ ] 0.2 D3-04 (transições com motivo) e D3-05 (manutenção altera valor/centro/conta) confirmadas; nº da ordem de transporte registado em `proposal.md`

## 1. Dicionário de dados e mensagens
- [x] 1.1 `ZMM_PAC_LOG` (chave GUID `SYSUUID_X16`) + domínios/data elements `ZMM_PAC_OBJ_TYPE` (CATG/ITEM), `ZMM_PAC_REASON` (CHAR 120, minúsculas), `ZMM_PAC_LOG_STATUS` (D/A/B/C/F/I); `ZMM_PAC_STATUS` corrigido para A/I — tabela e domínios activos no DEV, confirmado via ARC-1 (2026-12-01) [D3-02]
- [x] 1.2 Objecto de autorização `ZMM_PAC`: `ACTVT 02` já activo no DEV (`TACTZ`: 01/02/03, D-09) e serializado — confirmado via ARC-1 (2026-11-30) [REQ-40]
- [x] 1.3 Mensagens `110`–`115` (transição inválida, motivo obrigatório, não autorizado, nada alterado, gravado, ano bloqueado) na classe `ZMM_PAC` — activas no DEV, confirmado via ARC-1 (2026-12-01) [REQ-40..REQ-46]

## 2. Núcleo
- [x] 2.1 `ZIF_MM_PAC_MAINT_REPOSITORY` (read_category/read_item, lock/unlock ano, update_category/update_item, log_transition, commit, rollback) — activa no DEV (2026-12-01) [REQ-41..REQ-46]
- [x] 2.2 `ZCL_MM_PAC_LIFECYCLE` (matriz de transições categoria + item; exigência de motivo) — 12 ABAP Unit verdes via ARC-1, activo no DEV (2026-11-30) [REQ-42, REQ-43, REQ-44, REQ-45]
- [x] 2.3 `ZCL_MM_PAC_MAINT_REPOSITORY` (Open SQL; `ENQUEUE/DEQUEUE` das duas tabelas por ano; `UPDATE … FROM` preserva auditoria de criação; `log_transition` gera GUID e `INSERT ZMM_PAC_LOG`; commit sem `AND WAIT`) — activo no DEV, sintaxe verde via ARC-1 (2026-12-01) [REQ-41, REQ-46]
- [x] 2.4 `ZCL_MM_PAC_MAINT` orquestrador (valida transição, grava sob bloqueio, histórico, commit) + 8 testes por duplo (promoção, descrição-só, motivo em falta, transição inválida, não encontrado, erro de BD→rollback, ano bloqueado, inactivar categoria) — 8/8 verdes via ARC-1 (2026-12-01) [REQ-40..REQ-46]

## 3. Interface
- [x] 3.1 UI de manutenção de item: **report `ZMM_PAC_CATALOGO`** (selection-screen do mockup: blocos, descrições, F4 encadeado, semáforo, listbox de estado, modo de teste), gravação pelo núcleo `ZCL_MM_PAC_MAINT` (sem UPDATE/AND WAIT; motivo→`ZMM_PAC_LOG`) — **provado em DEV via ARC-1 (2026-12-01)**: item 00007 `D→A`, `ZMM_PAC_ITEM` STATUS=A + `ZMM_PAC_LOG` (GUID/motivo/auditoria). Ecrã 9000 + módulos `*_9000` a deprecar (órfãos) [REQ-41..REQ-45]
- [ ] 3.2 Transacção `ZMM_PAC_MAINT` (SE93 → `SAPLZMM_PAC_UI`/9000) **criada e verificada** via ARC-1; 3.º botão no `ZMM_PAC_MENU` acrescentado no código (ucomm `MANT`) — falta criar o símbolo de texto `P03` (SE38) e activar/stage [ADR-05]

## 4. Verificação
- [x] 4.1 ABAP Unit de toda a suite verde via ARC-1 (2026-12-01): lifecycle 12 + maint 8 (M3) + M1 36 + M5 31 + M4 7 = **94/94**, sem regressão [REQ-40..REQ-47]
- [x] 4.2 ATC (ARC-1, 2026-12-01): report `ZMM_PAC_CATALOGO` + classes + tabela + domínios **sem P1/P2** (só P3 infos: SLIN `CHECK`/literais/`MESSAGE WITH` + `ROLLBACK` — aceites como na M5). A UI passou a **selection-screen**, pelo que os **P1/P2 do dynpro deixaram de existir**. Residual no FUGR é do ecrã 9000 (órfão, a apagar) e do 9903 (legado M4)
- [ ] 4.3 Testes manuais em DEV: corrigir descrição; `A→I` e `I→A` de categoria com motivo; `D→A`, `A→B`, `A→F` de item; transição inválida (`F→A`) rejeitada; motivo em falta rejeitado; categoria `I` passa a bloquear no ME51N (REQ-47) [REQ-41..REQ-47]
- [ ] 4.4 `abapgit_meta.py check` sem erros; pull limpo no DEV

## Nota de âmbito
Se a secção de itens tornar o conjunto demasiado grande (> ~20 tarefas ao detalhar),
dividir a manutenção de itens numa mudança própria `add-pac-item-maintenance` (D3-03).
