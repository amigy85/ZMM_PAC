CLASS zcl_mm_pac_maint_repository DEFINITION
  PUBLIC
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES zif_mm_pac_maint_repository .

  PROTECTED SECTION.
  PRIVATE SECTION.
    CONSTANTS:
      c_tab_catg TYPE tabname VALUE 'ZMM_PAC_CATG',
      c_tab_item TYPE tabname VALUE 'ZMM_PAC_ITEM'.

    METHODS enqueue
      IMPORTING iv_tab  TYPE tabname
                iv_year TYPE zmm_pac_year
      RAISING   zcx_mm_pac.

    METHODS dequeue
      IMPORTING iv_tab  TYPE tabname
                iv_year TYPE zmm_pac_year.
ENDCLASS.



CLASS zcl_mm_pac_maint_repository IMPLEMENTATION.

  METHOD zif_mm_pac_maint_repository~read_category.
    SELECT SINGLE mandt, pac_year, pac_cat, pac_cat_desc, status,
                  valid_from, valid_to, ernam, erdat, erzet, aenam, aedat
      FROM zmm_pac_catg
      WHERE pac_year = @iv_year
        AND pac_cat  = @iv_cat
      INTO CORRESPONDING FIELDS OF @es_catg.
    ev_found = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~read_item.
    SELECT SINGLE mandt, pac_year, pac_item, pac_cat, pac_subcat, description,
                  quantidade, meins, valor, moeda, centro, saknr, status,
                  ernam, erdat, aenam, aedat, erzet
      FROM zmm_pac_item
      WHERE pac_year   = @iv_year
        AND pac_subcat = @iv_subcat
        AND pac_item   = @iv_item
      INTO CORRESPONDING FIELDS OF @es_item.
    ev_found = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~lock_year.
    " Bloqueia as duas tabelas do ano: a manutenção fica mutuamente exclusiva
    " com o upload do catálogo (ZMM_PAC_CATG) e o dos itens (ZMM_PAC_ITEM).
    enqueue( iv_tab = c_tab_catg iv_year = iv_year ).
    TRY.
        enqueue( iv_tab = c_tab_item iv_year = iv_year ).
      CATCH zcx_mm_pac.
        dequeue( iv_tab = c_tab_catg iv_year = iv_year ).
        RAISE EXCEPTION TYPE zcx_mm_pac
          EXPORTING textid = zcx_mm_pac=>year_locked.
    ENDTRY.
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~unlock_year.
    dequeue( iv_tab = c_tab_item iv_year = iv_year ).
    dequeue( iv_tab = c_tab_catg iv_year = iv_year ).
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~update_category.
    UPDATE zmm_pac_catg FROM @is_catg.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_mm_pac
        EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDIF.
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~update_item.
    UPDATE zmm_pac_item FROM @is_item.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_mm_pac
        EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDIF.
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~log_transition.
    DATA(ls_log) = is_log.
    TRY.
        ls_log-log_id = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RAISE EXCEPTION TYPE zcx_mm_pac
          EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDTRY.
    TRY.
        INSERT zmm_pac_log FROM @ls_log.
      CATCH cx_sy_open_sql_db.
        RAISE EXCEPTION TYPE zcx_mm_pac
          EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDTRY.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_mm_pac
        EXPORTING textid = zcx_mm_pac=>db_insert_failed.
    ENDIF.
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~commit.
    COMMIT WORK.
  ENDMETHOD.


  METHOD zif_mm_pac_maint_repository~rollback.
    ROLLBACK WORK.
  ENDMETHOD.


  METHOD enqueue.
    DATA lv_varkey TYPE rstable-varkey.
    lv_varkey = iv_year.
    CALL FUNCTION 'ENQUEUE_E_TABLE'
      EXPORTING
        mode_rstable   = 'E'
        tabname        = iv_tab
        varkey         = lv_varkey
        _scope         = '1'
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_mm_pac
        EXPORTING textid = zcx_mm_pac=>year_locked.
    ENDIF.
  ENDMETHOD.


  METHOD dequeue.
    DATA lv_varkey TYPE rstable-varkey.
    lv_varkey = iv_year.
    CALL FUNCTION 'DEQUEUE_E_TABLE'
      EXPORTING
        mode_rstable = 'E'
        tabname      = iv_tab
        varkey       = lv_varkey
        _scope       = '1'.
  ENDMETHOD.

ENDCLASS.
