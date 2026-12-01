# Tasks

Cada tarefa marca-se `- [x]` **depois** de activar no SAP e o teste passar (o utilizador
confirma). Referência de commit: `[refs: add-pac-pr-integration <n.º>]`. **Depende das
mudanças 1 e 5** (catálogo e itens activos). Não transportar antes delas.

## 0. Preparação
- [ ] 0.1 Decisões D4-00..D4-06 registadas (D4-05 = `ZMANB ∈ {CP,CL,AD,DF}` + item não eliminado; D4-06 = sem autorização adicional); proposta revista e aprovada
- [ ] 0.2 Nº da ordem de transporte registado em `proposal.md`

## 1. Mensagens (classe `ZMM_PAC`)
- [x] 1.1 Mensagens `100`–`106` criadas e serializadas (SE91); search helps `ZMM_PAC_CATG`/`SUBCATG` versionadas (2026-10-30) [REQ-30..REQ-34]
      (`100` item inexistente, `101` incoerência ano/cat/subcat, `102` categoria inactiva,
      `103` estado não utilizável, `104` atribuição obrigatória em falta, `105`/`106` subtela)

## 2. Núcleo (pacote `ZMM_PAC_CORE`, abapGit)
- [x] 2.1 `ZIF/ZCL_MM_PAC_REQ_READER` (SELECT SINGLE + buffer `HASHED`) + `ZCL_MM_PAC_REQ_VALIDATOR` (veredicto `100`–`104`) — activo (2026-10-30) [REQ-30..REQ-33]
- [x] 2.2 ABAP Unit do validador — 7 testes verdes (`104` obrigatório, opcional-OK, `100`, `101`, `102`, `103`, caso válido) (2026-10-30) [REQ-30..REQ-33]

## 3. Ganchos (pacote `ZMM`, entrega por transporte; só chamam o validador)
- [x] 3.1 Bloco PAC no `IF_EX_ME_PROCESS_REQ_CUST~CHECK` (`ZCL_IM_ME_PROCESS_REQ_CUST`): lê o cabeçalho (`ZMANB`), calcula a obrigatoriedade (`∈ {CP,CL,AD,DF}`), por item não eliminado chama `ZCL_MM_PAC_REQ_VALIDATOR` e emite `mmpur_message 'E' 'ZMM_PAC' …`; não grava — activo (2026-11-10) [REQ-30, REQ-33, REQ-35]
      (integrado no 2.º loop do `CHECK` refeito — `ls_item_data`/`ls_header_data`, a seguir à validação 047; bloco de referência em `docs/analise/mudanca4_check_pac_block.abap`)
- [x] 3.2 **(N/A — 2026-11-10)** Não aplicável: a subtela PAC 9903 (que tinha os `MESSAGE s001`/`s002`) foi desligada no refactor do FG `ZME51N_HEADER_ENHM` (tab add do 9903 comentado; módulos `*_9903` comentados). A subtela activa é a 9900 (`pbo_9900`/`pai_9900`), que usa a classe `ZCL_MEREQ_HDR_BUFFER` e não tem `MESSAGE` literal para o utilizador. Sem objecto a corrigir → tarefa fechada como N/A [REQ-34, D4-03]

## 4. Verificação
- [ ] 4.1 ABAP Unit do validador verdes (com os do catálogo/itens, sem regressão)
- [ ] 4.2 ATC sem findings P1/P2 nos objectos novos/alterados
- [ ] 4.3 Testes manuais em DEV (ME51N/ME52N): item inexistente→erro; subcat/ano trocados→erro; categoria inactiva→erro; item em `D`→erro; `KNTTP='K'` sem PAC→erro; item opcional sem PAC→grava; atribuição válida→grava; legado `AFNAM`/`BEDNR` intacto [REQ-30..REQ-35]
- [ ] 4.4 `abapgit_meta.py check` sem erros; pull limpo no DEV (validador + `MSAG`)

## 5. Defeitos encontrados em revisão (2026-12-01)

- [x] 5.1 **Campos PAC editáveis em exibição (ME53N / ME52N→exibir)** — subtela do enhancement
      MEREQ001 (`SAPLXM02`, ecrã `0111`, ligada em `SAPLMEGUI`/0014, área `SUB0`), pacote `ZMM`.
      **Resolvido em DEV (2026-12-01):** ME53N bloqueado e com valores visíveis; ME52N editável.
      **Causa:** `gv_aktyp` (`ZXM02TOP`) declarado mas **nunca atribuído** no exit
      `EXIT_SAPLMEREQ_001` (`ZXM02U01`); o PBO `pbo_preenche_textos_0111` (`ZXM02O01`) só
      desligava o botão `ASSIG_PAC`, não os campos; e o campo **Exercício** no dynpro 0111
      tinha "Entrada" mas não "Saída" → ficava vazio quando posto em só-leitura.
      **Correcção (SE80/SE51; transporta com a M4):**
      1. `ZXM02U01` — popular o modo directamente (o `GET_ACTIVITY( )` já devolve `H`/`V`/`A`,
         **sem conversão**; reflecte o toggle exibir/modificar do ME52N):
         ```abap
         gv_aktyp = 'A'.                               " default: só leitura (seguro)
         IF im_req_item IS BOUND.
           gv_aktyp = im_req_item->get_activity( ).    " ja devolve H / V / A
           ...
         ENDIF.
         ```
      2. `ZXM02O01` (PBO 0111) — desligar todos os campos em exibição:
         ```abap
         LOOP AT SCREEN.
           IF gv_aktyp = 'A'.
             screen-input = 0.
           ELSEIF screen-name = 'ASSIG_PAC' AND zmm_pac_subcatg-pac_subcat IS INITIAL.
             screen-input = 0.
           ENDIF.
           MODIFY SCREEN.
         ENDLOOP.
         ```
      3. **Dynpro 0111 (SE51):** o campo Exercício (`ZMM_PAC_CATG-PAC_YEAR`) precisa do atributo
         **"Saída" (Output)** marcado (senão fica vazio em só-leitura); confirmar que todos os
         campos PAC têm Entrada + Saída.
      **Nota:** clarifica a 3.2 — a subtela PAC visível é a `0111` (MEREQ001), não a 9900/9903 da tabstrip `ZME51N_HEADER_ENHM`.
