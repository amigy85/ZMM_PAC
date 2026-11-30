CLASS ltc_lifecycle DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS make_cut RETURNING VALUE(ro) TYPE REF TO zcl_mm_pac_lifecycle.

    " Categoria
    METHODS cat_deactivate_with_reason FOR TESTING.
    METHODS cat_activate_needs_reason  FOR TESTING.
    METHODS cat_noop_no_reason_ok      FOR TESTING.
    METHODS cat_invalid_target         FOR TESTING.

    " Item
    METHODS item_draft_to_active_ok    FOR TESTING.
    METHODS item_draft_noop_ok         FOR TESTING.
    METHODS item_unblock_ok            FOR TESTING.
    METHODS item_block_needs_reason    FOR TESTING.
    METHODS item_block_with_reason_ok  FOR TESTING.
    METHODS item_close_with_reason_ok  FOR TESTING.
    METHODS item_draft_cancel_reason   FOR TESTING.
    METHODS item_closed_to_active_bad  FOR TESTING.
ENDCLASS.


CLASS ltc_lifecycle IMPLEMENTATION.

  METHOD make_cut.
    ro = NEW #( ).
  ENDMETHOD.

  " ---- Categoria -------------------------------------------------------

  METHOD cat_deactivate_with_reason.
    DATA(rs) = make_cut( )->check_category_transition(
      iv_from = 'A' iv_to = 'I' iv_reason = 'Reestruturacao' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD cat_activate_needs_reason.
    DATA(rs) = make_cut( )->check_category_transition(
      iv_from = 'I' iv_to = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '111' ).
  ENDMETHOD.

  METHOD cat_noop_no_reason_ok.
    DATA(rs) = make_cut( )->check_category_transition(
      iv_from = 'A' iv_to = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD cat_invalid_target.
    DATA(rs) = make_cut( )->check_category_transition(
      iv_from = 'A' iv_to = 'X' iv_reason = 'x' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '110' ).
  ENDMETHOD.

  " ---- Item ------------------------------------------------------------

  METHOD item_draft_to_active_ok.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'D' iv_to = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD item_draft_noop_ok.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'D' iv_to = 'D' iv_reason = '' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD item_unblock_ok.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'B' iv_to = 'A' iv_reason = '' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD item_block_needs_reason.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'A' iv_to = 'B' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '111' ).
  ENDMETHOD.

  METHOD item_block_with_reason_ok.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'A' iv_to = 'B' iv_reason = 'Suspenso' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD item_close_with_reason_ok.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'A' iv_to = 'F' iv_reason = 'Concluido' ).
    cl_abap_unit_assert=>assert_true( rs-ok ).
  ENDMETHOD.

  METHOD item_draft_cancel_reason.
    " D->C é permitido, mas ->C exige motivo
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'D' iv_to = 'C' iv_reason = '' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '111' ).
  ENDMETHOD.

  METHOD item_closed_to_active_bad.
    DATA(rs) = make_cut( )->check_item_transition(
      iv_from = 'F' iv_to = 'A' iv_reason = 'x' ).
    cl_abap_unit_assert=>assert_false( rs-ok ).
    cl_abap_unit_assert=>assert_equals( act = rs-msgno exp = '110' ).
  ENDMETHOD.

ENDCLASS.
*"* use this source file for your ABAP unit test classes
