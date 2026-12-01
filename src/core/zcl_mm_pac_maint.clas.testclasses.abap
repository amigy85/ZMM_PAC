"! Duplo do repositório de manutenção: devolve um item/categoria configurados, sem BD,
"! e conta chamadas a update/log/commit/rollback/lock/unlock.
CLASS ltd_repo DEFINITION.
  PUBLIC SECTION.
    INTERFACES zif_mm_pac_maint_repository.
    DATA:
      ms_item       TYPE zmm_pac_item,
      mv_item_found TYPE abap_bool,
      ms_catg       TYPE zmm_pac_catg,
      mv_catg_found TYPE abap_bool,
      mv_raise_lock TYPE abap_bool,
      mv_raise_db   TYPE abap_bool,
      mv_updates    TYPE i,
      mv_logs       TYPE i,
      mv_commits    TYPE i,
      mv_rollbacks  TYPE i,
      mv_locks      TYPE i,
      mv_unlocks    TYPE i.
ENDCLASS.

CLASS ltd_repo IMPLEMENTATION.
  METHOD zif_mm_pac_maint_repository~read_item.
    es_item  = ms_item.
    ev_found = mv_item_found.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~read_category.
    es_catg  = ms_catg.
    ev_found = mv_catg_found.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~lock_year.
    mv_locks = mv_locks + 1.
    IF mv_raise_lock = abap_true.
      RAISE EXCEPTION TYPE zcx_mm_pac EXPORTING textid = zcx_mm_pac=>year_locked.
    ENDIF.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~unlock_year.
    mv_unlocks = mv_unlocks + 1.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~update_category.
    mv_updates = mv_updates + 1.
    IF mv_raise_db = abap_true.
      RAISE EXCEPTION TYPE zcx_mm_pac EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDIF.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~update_item.
    mv_updates = mv_updates + 1.
    IF mv_raise_db = abap_true.
      RAISE EXCEPTION TYPE zcx_mm_pac EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDIF.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~log_transition.
    mv_logs = mv_logs + 1.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~commit.
    mv_commits = mv_commits + 1.
  ENDMETHOD.
  METHOD zif_mm_pac_maint_repository~rollback.
    mv_rollbacks = mv_rollbacks + 1.
  ENDMETHOD.
ENDCLASS.


CLASS ltc_maint DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_repo TYPE REF TO ltd_repo.
    METHODS make_cut RETURNING VALUE(ro) TYPE REF TO zcl_mm_pac_maint.
    METHODS given_item
      IMPORTING iv_status TYPE zmm_pacitem_status.
    METHODS given_category
      IMPORTING iv_status TYPE zmm_pac_status.

    METHODS item_promote_commits     FOR TESTING.
    METHODS item_desc_only_no_log    FOR TESTING.
    METHODS item_block_needs_reason  FOR TESTING.
    METHODS item_invalid_no_write    FOR TESTING.
    METHODS item_not_found           FOR TESTING.
    METHODS item_db_error_rolls_back FOR TESTING.
    METHODS year_locked_no_write     FOR TESTING.
    METHODS cat_deactivate_commits   FOR TESTING.
ENDCLASS.

CLASS ltc_maint IMPLEMENTATION.

  METHOD make_cut.
    mo_repo = NEW #( ).
    ro = NEW #( mo_repo ).
  ENDMETHOD.

  METHOD given_item.
    mo_repo->mv_item_found = abap_true.
    mo_repo->ms_item = VALUE #( pac_year = '2026' pac_cat = 'PAC-E065'
                               pac_subcat = 'PAC-E065.1' pac_item = '00001'
                               description = 'Antiga' status = iv_status ).
  ENDMETHOD.

  METHOD given_category.
    mo_repo->mv_catg_found = abap_true.
    mo_repo->ms_catg = VALUE #( pac_year = '2026' pac_cat = 'PAC-E065'
                               pac_cat_desc = 'Antiga' status = iv_status ).
  ENDMETHOD.

  METHOD item_promote_commits.
    given_item( 'D' ).
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '00001' iv_desc = 'Antiga' iv_status = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_updates exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_logs    exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_unlocks exp = 1 ).
  ENDMETHOD.

  METHOD item_desc_only_no_log.
    given_item( 'A' ).
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '00001' iv_desc = 'Nova descricao' iv_status = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_updates exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_logs    exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 1 ).
  ENDMETHOD.

  METHOD item_block_needs_reason.
    given_item( 'A' ).
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '00001' iv_desc = 'Antiga' iv_status = 'B' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '111' ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_updates exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_unlocks exp = 1 ).
  ENDMETHOD.

  METHOD item_invalid_no_write.
    given_item( 'F' ).
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '00001' iv_desc = 'Antiga' iv_status = 'A' iv_reason = 'x' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '110' ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 0 ).
  ENDMETHOD.

  METHOD item_not_found.
    mo_repo->mv_item_found = abap_false.
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '09999' iv_desc = 'x' iv_status = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_unlocks exp = 1 ).
  ENDMETHOD.

  METHOD item_db_error_rolls_back.
    given_item( 'D' ).
    mo_repo->mv_raise_db = abap_true.
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '00001' iv_desc = 'Antiga' iv_status = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '063' ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_rollbacks exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits   exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_unlocks   exp = 1 ).
  ENDMETHOD.

  METHOD year_locked_no_write.
    given_item( 'D' ).
    mo_repo->mv_raise_lock = abap_true.
    DATA(rs) = make_cut( )->change_item( iv_year = '2026' iv_subcat = 'PAC-E065.1'
      iv_item = '00001' iv_desc = 'Antiga' iv_status = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '115' ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_updates exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 0 ).
  ENDMETHOD.

  METHOD cat_deactivate_commits.
    given_category( 'A' ).
    DATA(rs) = make_cut( )->change_category( iv_year = '2026' iv_cat = 'PAC-E065'
      iv_desc = 'Antiga' iv_status = 'I' iv_reason = 'Reestruturacao' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_updates exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_logs    exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_repo->mv_commits exp = 1 ).
  ENDMETHOD.

ENDCLASS.
*"* use this source file for your ABAP unit test classes
