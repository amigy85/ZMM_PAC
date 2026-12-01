CLASS zcl_mm_pac_maint DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    "! Veredicto de uma operação de manutenção: ok, ou nº de mensagem ZMM_PAC.
    TYPES: BEGIN OF ty_verdict,
             ok    TYPE abap_bool,
             msgno TYPE symsgno,
             msgv1 TYPE symsgv,
             msgv2 TYPE symsgv,
           END OF ty_verdict.

    METHODS constructor
      IMPORTING io_repo TYPE REF TO zif_mm_pac_maint_repository.

    "! Altera descrição e/ou estado (A/I) de uma categoria. Se o estado muda, valida a
    "! transição (ZCL_MM_PAC_LIFECYCLE) e regista o histórico. Grava de forma atómica
    "! sob bloqueio do ano; não grava se houver erro. REQ-41, REQ-42, REQ-45, REQ-46.
    METHODS change_category
      IMPORTING iv_year   TYPE zmm_pac_year
                iv_cat    TYPE zmm_pac_cat
                iv_desc   TYPE zmm_pac_cat_desc
                iv_status TYPE zmm_pac_status
                iv_reason TYPE zmm_pac_reason
      RETURNING VALUE(rs) TYPE ty_verdict.

    "! Altera descrição e/ou estado (D/A/B/C/F) de um item. REQ-41, REQ-43, REQ-45, REQ-46.
    METHODS change_item
      IMPORTING iv_year   TYPE zmm_pac_year
                iv_subcat TYPE zmm_pac_subcat
                iv_item   TYPE zmm_e_pac_item
                iv_desc   TYPE txz01
                iv_status TYPE zmm_pacitem_status
                iv_reason TYPE zmm_pac_reason
      RETURNING VALUE(rs) TYPE ty_verdict.

  PRIVATE SECTION.
    CONSTANTS:
      c_obj_catg   TYPE zmm_pac_obj_type VALUE 'CATG',
      c_obj_item   TYPE zmm_pac_obj_type VALUE 'ITEM',
      c_msg_nofind TYPE symsgno          VALUE '113',
      c_msg_locked TYPE symsgno          VALUE '115',
      c_msg_dberr  TYPE symsgno          VALUE '063'.
    DATA:
      mo_repo TYPE REF TO zif_mm_pac_maint_repository,
      mo_life TYPE REF TO zcl_mm_pac_lifecycle.
ENDCLASS.



CLASS zcl_mm_pac_maint IMPLEMENTATION.

  METHOD constructor.
    mo_repo = io_repo.
    mo_life = NEW #( ).
  ENDMETHOD.


  METHOD change_category.
    TRY.
        mo_repo->lock_year( iv_year ).
      CATCH zcx_mm_pac.
        rs = VALUE #( ok = abap_false msgno = c_msg_locked msgv1 = iv_year ).
        RETURN.
    ENDTRY.

    mo_repo->read_category( EXPORTING iv_year = iv_year iv_cat = iv_cat
                            IMPORTING es_catg = DATA(ls_catg) ev_found = DATA(lv_found) ).
    IF lv_found = abap_false.
      mo_repo->unlock_year( iv_year ).
      rs = VALUE #( ok = abap_false msgno = c_msg_nofind ).
      RETURN.
    ENDIF.

    DATA(lv_from) = ls_catg-status.
    IF iv_status <> lv_from.
      rs = mo_life->check_category_transition( iv_from = lv_from iv_to = iv_status iv_reason = iv_reason ).
      IF rs-ok = abap_false.
        mo_repo->unlock_year( iv_year ).
        RETURN.
      ENDIF.
    ELSE.
      rs-ok = abap_true.
    ENDIF.

    TRY.
        IF iv_desc IS NOT INITIAL.
          ls_catg-pac_cat_desc = iv_desc.
        ENDIF.
        ls_catg-status       = iv_status.
        ls_catg-aenam        = sy-uname.
        ls_catg-aedat        = sy-datum.
        mo_repo->update_category( ls_catg ).
        IF lv_from <> iv_status.
          mo_repo->log_transition( VALUE #( pac_year    = iv_year
                                            obj_type    = c_obj_catg
                                            pac_cat     = iv_cat
                                            status_from = lv_from
                                            status_to   = iv_status
                                            reason      = iv_reason
                                            aenam       = sy-uname
                                            aedat       = sy-datum
                                            aezet       = sy-uzeit ) ).
        ENDIF.
        mo_repo->commit( ).
      CATCH zcx_mm_pac.
        mo_repo->rollback( ).
        mo_repo->unlock_year( iv_year ).
        rs = VALUE #( ok = abap_false msgno = c_msg_dberr ).
        RETURN.
    ENDTRY.

    mo_repo->unlock_year( iv_year ).
    rs-ok = abap_true.
  ENDMETHOD.


  METHOD change_item.
    TRY.
        mo_repo->lock_year( iv_year ).
      CATCH zcx_mm_pac.
        rs = VALUE #( ok = abap_false msgno = c_msg_locked msgv1 = iv_year ).
        RETURN.
    ENDTRY.

    mo_repo->read_item( EXPORTING iv_year = iv_year iv_subcat = iv_subcat iv_item = iv_item
                        IMPORTING es_item = DATA(ls_item) ev_found = DATA(lv_found) ).
    IF lv_found = abap_false.
      mo_repo->unlock_year( iv_year ).
      rs = VALUE #( ok = abap_false msgno = c_msg_nofind ).
      RETURN.
    ENDIF.

    DATA(lv_from) = ls_item-status.
    IF iv_status <> lv_from.
      rs = mo_life->check_item_transition( iv_from = lv_from iv_to = iv_status iv_reason = iv_reason ).
      IF rs-ok = abap_false.
        mo_repo->unlock_year( iv_year ).
        RETURN.
      ENDIF.
    ELSE.
      rs-ok = abap_true.
    ENDIF.

    TRY.
        IF iv_desc IS NOT INITIAL.
          ls_item-description = iv_desc.
        ENDIF.
        ls_item-status      = iv_status.
        ls_item-aenam       = sy-uname.
        ls_item-aedat       = sy-datum.
        mo_repo->update_item( ls_item ).
        IF lv_from <> iv_status.
          mo_repo->log_transition( VALUE #( pac_year    = iv_year
                                            obj_type    = c_obj_item
                                            pac_cat     = ls_item-pac_cat
                                            pac_subcat  = iv_subcat
                                            pac_item    = iv_item
                                            status_from = lv_from
                                            status_to   = iv_status
                                            reason      = iv_reason
                                            aenam       = sy-uname
                                            aedat       = sy-datum
                                            aezet       = sy-uzeit ) ).
        ENDIF.
        mo_repo->commit( ).
      CATCH zcx_mm_pac.
        mo_repo->rollback( ).
        mo_repo->unlock_year( iv_year ).
        rs = VALUE #( ok = abap_false msgno = c_msg_dberr ).
        RETURN.
    ENDTRY.

    mo_repo->unlock_year( iv_year ).
    rs-ok = abap_true.
  ENDMETHOD.

ENDCLASS.
