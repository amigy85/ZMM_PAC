# Fecho da mudança 3 — `add-pac-catalog-maintenance`

**Data:** 2026-12-01 · **Sistema:** HCB DEV (CBD/010) · **Ramo:** `change/add-pac-catalog-maintenance`

## 1. Âmbito entregue

Manutenção do catálogo PAC pela transacção **`ZMM_PAC_MAINT`** (report `ZMM_PAC_CATALOGO`):
alteração de **estado de itens** (`D/A/B/C/F`) controlada por **matriz de transições** (D-03),
com **motivo** obrigatório nas transições para `B/C/F`, **histórico** auditado, gravação
**atómica** sob **bloqueio por ano**. Inclui correcção de descrição do item e um **modo de
teste** (simula sem gravar).

**Fora de âmbito (decidido):** manutenção de **categorias** `A/I` (opção "só itens", D3-03);
alteração de valor/quantidade/centro/conta do item (D3-05, em aberto).

## 2. Decisões

| ID | Decisão |
|---|---|
| D3-01 | Programa próprio (report `ZMM_PAC_CATALOGO`, selection-screen) — não SM30 |
| D3-02 | Histórico em tabela própria **`ZMM_PAC_LOG`** (chave GUID `SYSUUID_X16`) |
| D3-03 | Âmbito **só itens** |
| D3-04 | Motivo obrigatório (mín. 10 car.) nas transições para `B/C/F` (`D→A` não exige) |
| D3-05 | Manutenção de valor/centro/conta — **em aberto** (não bloqueou) |

## 3. Inventário de objectos (entram no transporte)

**`ZMM_PAC_DATA`**
- `ZMM_PAC_LOG` (TABL) — histórico de transições (GUID, obj_type, chaves, estado de→para, motivo, auditoria).
- Domínios + data elements: `ZMM_PAC_OBJ_TYPE`, `ZMM_PAC_REASON`, `ZMM_PAC_LOG_STATUS`.
- `ZMM_PAC_STATUS` (DOMA) **alterado** → valores `A`/`I` (correcção D-02).
- `ZMM_PAC` (MSAG) — mensagens **110–115**.

**`ZMM_PAC_CORE`**
- `ZCL_MM_PAC_LIFECYCLE` (matriz de transições) + testes.
- `ZIF_MM_PAC_MAINT_REPOSITORY` / `ZCL_MM_PAC_MAINT_REPOSITORY` (Open SQL, `ENQUEUE`, GUID, `INSERT ZMM_PAC_LOG`).
- `ZCL_MM_PAC_MAINT` (orquestrador) + testes.
- Objecto de autorização `ZMM_PAC`: `ACTVT 02` (já existia; sem alteração).

**`ZMM_PAC_UI`**
- `ZMM_PAC_CATALOGO` (PROG) + textos (TPOOL).
- Transacção `ZMM_PAC_MAINT` (→ `ZMM_PAC_CATALOGO`).
- `ZMM_PAC_MENU` — 3.º botão (símbolo de texto `P03`).
- **Removido:** ecrã 9000 e módulos/globais `*_9000` (UI passou ao report).

## 4. Definition of Done — verificação (via ARC-1, 2026-12-01)

| Critério | Resultado |
|---|---|
| ABAP Unit da mudança 3 | ✅ lifecycle 12 + maint 8 = **20 verdes** |
| ABAP Unit — suite completa (regressão) | ✅ **94/94** (M1 36 · M5 31 · M4 7 · M3 20) |
| ATC — report + classes + DDIC | ✅ **sem P1/P2** (só P3 infos: SLIN `CHECK`/literais/`MESSAGE WITH`, `ROLLBACK` — aceites como na M5) |
| ATC — FUGR `ZMM_PAC_UI` | ⚠️ 1 P1 + 5 P2 **do ecrã legado 9903 (M4)**, não da mudança 3 |
| `abapgit_meta.py check` | ✅ verde |
| Teste manual DEV | ✅ `D→A` (item 00007) e `A→F` (item 00001) gravados; `ZMM_PAC_LOG` com GUID/motivo/auditoria; item promovido fica utilizável no ME51N |
| Teste manual — caso de erro (opcional) | ⬜ a registar: `→B/C/F` sem motivo → `111`; item `A→I` → `110` |

## 5. Entrega (transporte DEV → QAS → PRD)

**Dependências:** a mudança 3 depende de **M1** (catálogo) e **M5** (itens).

**Ordem de transporte:** `M1 → M5 → (M4, M3)` — M3 e M4 são independentes entre si.

**Acções:**
1. Capturar o **nº da ordem de transporte** que contém os objectos da M3 (SE09/abapGit) e registar em `proposal.md` (tarefa 0.2).
2. Transportar **depois** de M1 e M5 estarem em QAS/PRD.
3. **Dados:** `ZMM_PAC_LOG` é de aplicação (classe de entrega A) — não transporta dados; o histórico gera-se em cada mandante pelo uso.

## 6. Pendentes / follow-ups

- **4.3** — registar um caso de erro em DEV (`110`/`111`) para evidência completa dos testes manuais.
- **D3-05** — decidir se a manutenção também altera valor/quantidade/centro/conta do item.
- **Categorias `A/I`** — manutenção fora de âmbito (só itens); adição futura se o negócio precisar (mesmo padrão: `change_category` já existe no orquestrador).
- **FUGR 9903 (M4)** — os P1/P2 do ecrã legado ficam para a verificação da mudança 4.
- **`openspec archive`** — só depois de aceite em PRD (não arquivar cedo).
