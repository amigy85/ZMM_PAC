INTERFACE zif_mm_pac_maint_repository
  PUBLIC .

  "! Lê uma categoria do ano (estado e descrição actuais). ev_found = abap_false
  "! quando não existe.
  METHODS read_category
    IMPORTING iv_year  TYPE zmm_pac_year
              iv_cat   TYPE zmm_pac_cat
    EXPORTING es_catg  TYPE zmm_pac_catg
              ev_found TYPE abap_bool.

  "! Lê um item de planeamento (estado e descrição actuais).
  METHODS read_item
    IMPORTING iv_year   TYPE zmm_pac_year
              iv_subcat TYPE zmm_pac_subcat
              iv_item   TYPE zmm_e_pac_item
    EXPORTING es_item   TYPE zmm_pac_item
              ev_found  TYPE abap_bool.

  "! Bloqueio exclusivo por mandante+ano. Falha -> ZCX_MM_PAC (year_locked / 115).
  METHODS lock_year
    IMPORTING iv_year TYPE zmm_pac_year
    RAISING   zcx_mm_pac.

  "! Liberta o bloqueio do ano. Deve ser sempre chamado, também em excepção.
  METHODS unlock_year
    IMPORTING iv_year TYPE zmm_pac_year.

  "! Actualiza a categoria (descrição/estado/auditoria de alteração). NÃO faz COMMIT.
  METHODS update_category
    IMPORTING is_catg TYPE zmm_pac_catg
    RAISING   zcx_mm_pac.

  "! Actualiza o item (descrição/estado/auditoria de alteração). NÃO faz COMMIT.
  METHODS update_item
    IMPORTING is_item TYPE zmm_pac_item
    RAISING   zcx_mm_pac.

  "! Insere uma linha no histórico ZMM_PAC_LOG (o LOG_ID/GUID é gerado aqui).
  "! NÃO faz COMMIT. Falha de BD -> ZCX_MM_PAC (063).
  METHODS log_transition
    IMPORTING is_log TYPE zmm_pac_log
    RAISING   zcx_mm_pac.

  "! Único ponto de COMMIT WORK (sem AND WAIT).
  METHODS commit.

  "! ROLLBACK WORK.
  METHODS rollback.

ENDINTERFACE.
