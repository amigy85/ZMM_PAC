*&---------------------------------------------------------------------*
*& Report ZMM_PAC_CATALOGO
*&---------------------------------------------------------------------*
*& Manutencao do catalogo PAC - alteracao do estado de um item PAC.
*& UI: selection-screen com blocos, descricoes ao lado, F4 encadeado,
*& semaforo do estado, listbox do novo estado e modo de teste.
*& A gravacao NAO e feita aqui: passa pelo nucleo testado
*&   ZCL_MM_PAC_MAINT -> ZCL_MM_PAC_LIFECYCLE (matriz D-03) + bloqueio +
*&   historico ZMM_PAC_LOG + COMMIT atomico (sem AND WAIT).
*& O modo de teste simula a transicao pela ZCL_MM_PAC_LIFECYCLE, sem gravar.
*&---------------------------------------------------------------------*
REPORT zmm_pac_catalogo.

TYPE-POOLS: icon, vrm.

TABLES sscrfields.

CONSTANTS:
  BEGIN OF gc_estado,
    rascunho  TYPE c LENGTH 1 VALUE 'D',
    activo    TYPE c LENGTH 1 VALUE 'A',
    bloqueado TYPE c LENGTH 1 VALUE 'B',
    cancelado TYPE c LENGTH 1 VALUE 'C',
    fechado   TYPE c LENGTH 1 VALUE 'F',
  END OF gc_estado,
  gc_motivo_min TYPE i VALUE 10.

*----------------------------------------------------------------------*
* Tela de seleccao
*----------------------------------------------------------------------*
SELECTION-SCREEN FUNCTION KEY 1.
SELECTION-SCREEN FUNCTION KEY 2.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-b01.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f01 FOR FIELD p_gjahr.
    SELECTION-SCREEN POSITION 27.
    PARAMETERS p_gjahr TYPE zmm_pac_item-pac_year OBLIGATORY.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f02 FOR FIELD p_categ.
    SELECTION-SCREEN POSITION 27.
    PARAMETERS p_categ TYPE zmm_pac_item-pac_cat OBLIGATORY.
    SELECTION-SCREEN COMMENT 42(38) t_categ.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f03 FOR FIELD p_subcat.
    SELECTION-SCREEN POSITION 27.
    PARAMETERS p_subcat TYPE zmm_pac_item-pac_subcat OBLIGATORY.
    SELECTION-SCREEN COMMENT 42(38) t_subcat.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f04 FOR FIELD p_item.
    SELECTION-SCREEN POSITION 27.
    PARAMETERS p_item TYPE zmm_pac_item-pac_item OBLIGATORY.
    SELECTION-SCREEN COMMENT 42(38) t_item.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-b02.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f05.
    SELECTION-SCREEN COMMENT 27(40) t_estact.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f06 FOR FIELD p_estnv.
    SELECTION-SCREEN POSITION 27.
    PARAMETERS p_estnv TYPE zmm_pac_item-status
                       AS LISTBOX VISIBLE LENGTH 25 USER-COMMAND est.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(24) TEXT-f07 FOR FIELD p_motiv.
    SELECTION-SCREEN POSITION 27.
    PARAMETERS p_motiv TYPE zmm_pac_reason VISIBLE LENGTH 60 LOWER CASE.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN COMMENT /27(50) t_audit.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-b03.
  PARAMETERS p_test AS CHECKBOX DEFAULT 'X'.
SELECTION-SCREEN END OF BLOCK b3.

*----------------------------------------------------------------------*
* Classe da aplicacao
*----------------------------------------------------------------------*
CLASS lcl_app DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-METHODS:
      initialization,
      on_output,
      on_pai,
      check_categoria,
      check_subcategoria,
      check_item,
      f4_categoria,
      f4_subcategoria,
      f4_item,
      execute.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_f4_cat,
        pac_cat      TYPE zmm_pac_catg-pac_cat,
        pac_cat_desc TYPE zmm_pac_catg-pac_cat_desc,
      END OF ty_f4_cat,
      BEGIN OF ty_f4_sub,
        pac_subcat      TYPE zmm_pac_subcatg-pac_subcat,
        pac_subcat_desc TYPE zmm_pac_subcatg-pac_subcat_desc,
        pac_cat         TYPE zmm_pac_subcatg-pac_cat,
      END OF ty_f4_sub,
      BEGIN OF ty_f4_item,
        pac_item    TYPE zmm_pac_item-pac_item,
        description TYPE zmm_pac_item-description,
        status      TYPE zmm_pac_item-status,
        pac_subcat  TYPE zmm_pac_item-pac_subcat,
        pac_cat     TYPE zmm_pac_item-pac_cat,
      END OF ty_f4_item,
      BEGIN OF ty_item_alv,
        pac_item    TYPE zmm_pac_item-pac_item,
        description TYPE zmm_pac_item-description,
        status      TYPE zmm_pac_item-status,
      END OF ty_item_alv,
      ty_dselc_t TYPE STANDARD TABLE OF dselc WITH DEFAULT KEY.

    CLASS-DATA:
      gs_item     TYPE zmm_pac_item,
      gv_found    TYPE abap_bool,
      gv_last_key TYPE string.

    CLASS-METHODS:
      load_item,
      get_estados RETURNING VALUE(rt_values) TYPE vrm_values,
      estado_texto
        IMPORTING iv_estado       TYPE clike
        RETURNING VALUE(rv_texto) TYPE string,
      estado_icone
        IMPORTING iv_estado      TYPE clike
        RETURNING VALUE(rv_icon) TYPE icon_d,
      requires_reason
        IMPORTING iv_estado    TYPE clike
        RETURNING VALUE(rv_on) TYPE abap_bool,
      read_dynp
        IMPORTING iv_field        TYPE dynfnam
        RETURNING VALUE(rv_value) TYPE string,
      call_f4
        IMPORTING iv_retfield  TYPE dfies-fieldname
                  iv_dynpfield TYPE help_info-dynprofld
                  it_mapping   TYPE ty_dselc_t OPTIONAL
        CHANGING  ct_values    TYPE STANDARD TABLE,
      show_itens_subcategoria,
      limpar.
ENDCLASS.

CLASS lcl_app IMPLEMENTATION.

  METHOD initialization.
    DATA ls_fkey TYPE smp_dyntxt.

    p_gjahr = sy-datum(4).

    ls_fkey = VALUE #( icon_id = icon_list icon_text = TEXT-k01 quickinfo = TEXT-k11 ).
    sscrfields-functxt_01 = ls_fkey.

    ls_fkey = VALUE #( icon_id = icon_refresh icon_text = TEXT-k02 quickinfo = TEXT-k12 ).
    sscrfields-functxt_02 = ls_fkey.
  ENDMETHOD.

  METHOD requires_reason.
    rv_on = xsdbool( iv_estado = gc_estado-bloqueado
                  OR iv_estado = gc_estado-cancelado
                  OR iv_estado = gc_estado-fechado ).
  ENDMETHOD.

  METHOD load_item.
    CLEAR: gs_item, gv_found, t_categ, t_subcat, t_item, t_estact, t_audit.

    IF p_categ IS NOT INITIAL.
      SELECT SINGLE pac_cat_desc FROM zmm_pac_catg INTO @t_categ
        WHERE pac_year = @p_gjahr AND pac_cat = @p_categ.
    ENDIF.

    IF p_subcat IS NOT INITIAL.
      SELECT SINGLE pac_subcat_desc FROM zmm_pac_subcatg INTO @t_subcat
        WHERE pac_year = @p_gjahr AND pac_subcat = @p_subcat.
    ENDIF.

    IF p_item IS INITIAL.
      RETURN.
    ENDIF.

    " Reutiliza o repositorio do nucleo (campos explicitos, sem SELECT *)
    DATA lo_repo TYPE REF TO zif_mm_pac_maint_repository.
    lo_repo = NEW zcl_mm_pac_maint_repository( ).
    lo_repo->read_item(
      EXPORTING iv_year   = p_gjahr
                iv_subcat = p_subcat
                iv_item   = p_item
      IMPORTING es_item   = gs_item
                ev_found  = gv_found ).
    IF gv_found = abap_false.
      RETURN.
    ENDIF.

    t_item   = gs_item-description.
    t_estact = |{ estado_icone( gs_item-status ) } { estado_texto( gs_item-status ) }|.

    IF gs_item-aenam IS NOT INITIAL.
      t_audit = |{ TEXT-a01 } { gs_item-aenam } - { gs_item-aedat DATE = USER }|.
    ENDIF.

    DATA(lv_key) = |{ p_gjahr }/{ p_subcat }/{ p_item }|.
    IF lv_key <> gv_last_key.
      gv_last_key = lv_key.
      p_estnv     = gs_item-status.
      CLEAR p_motiv.
    ENDIF.
  ENDMETHOD.

  METHOD get_estados.
    DATA lt_fixed TYPE ddfixvalues.

    DATA(lo_elem) = CAST cl_abap_elemdescr(
                      cl_abap_typedescr=>describe_by_data( p_estnv ) ).
    lo_elem->get_ddic_fixed_values(
      RECEIVING  p_fixed_values = lt_fixed
      EXCEPTIONS OTHERS         = 1 ).
    IF sy-subrc = 0.
      rt_values = VALUE #( FOR ls_fix IN lt_fixed
                           ( key = ls_fix-low text = ls_fix-ddtext ) ).
    ENDIF.
  ENDMETHOD.

  METHOD estado_texto.
    DATA(lt_values) = get_estados( ).
    rv_texto = VALUE #( lt_values[ key = iv_estado ]-text
                        DEFAULT CONV #( iv_estado ) ).
  ENDMETHOD.

  METHOD estado_icone.
    rv_icon = SWITCH #( iv_estado
                        WHEN gc_estado-activo    THEN icon_led_green
                        WHEN gc_estado-rascunho  THEN icon_led_yellow
                        WHEN gc_estado-bloqueado THEN icon_led_red
                        WHEN gc_estado-cancelado THEN icon_led_red
                        WHEN gc_estado-fechado   THEN icon_led_inactive
                        ELSE                          icon_led_yellow ).
  ENDMETHOD.

  METHOD on_output.
    load_item( ).

    CALL FUNCTION 'VRM_SET_VALUES'
      EXPORTING
        id              = 'P_ESTNV'
        values          = get_estados( )
      EXCEPTIONS
        id_illegal_name = 1
        OTHERS          = 2.

    DATA(lv_muda) = xsdbool( gv_found = abap_true
                         AND p_estnv <> gs_item-status ).
    DATA(lv_req)  = xsdbool( lv_muda = abap_true
                         AND requires_reason( p_estnv ) = abap_true ).

    LOOP AT SCREEN.
      CASE screen-name.
        WHEN 'P_ESTNV'.
          screen-input = COND #( WHEN gv_found = abap_true THEN '1' ELSE '0' ).
        WHEN 'P_MOTIV'.
          screen-input    = COND #( WHEN gv_found = abap_true THEN '1' ELSE '0' ).
          screen-required = COND #( WHEN lv_req = abap_true THEN '2' ELSE '0' ).
      ENDCASE.
      MODIFY SCREEN.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_categoria.
    SELECT SINGLE @abap_true FROM zmm_pac_catg INTO @DATA(lv_ok)
      WHERE pac_year = @p_gjahr AND pac_cat = @p_categ.
    IF sy-subrc <> 0.
      MESSAGE e398(00) WITH TEXT-m01 p_categ TEXT-m09 p_gjahr.
    ENDIF.
  ENDMETHOD.

  METHOD check_subcategoria.
    SELECT SINGLE @abap_true FROM zmm_pac_subcatg INTO @DATA(lv_ok)
      WHERE pac_year = @p_gjahr AND pac_subcat = @p_subcat AND pac_cat = @p_categ.
    IF sy-subrc <> 0.
      MESSAGE e398(00) WITH TEXT-m02 p_subcat TEXT-m10 p_categ.
    ENDIF.
  ENDMETHOD.

  METHOD check_item.
    SELECT SINGLE @abap_true FROM zmm_pac_item INTO @DATA(lv_ok)
      WHERE pac_year = @p_gjahr AND pac_cat = @p_categ
        AND pac_subcat = @p_subcat AND pac_item = @p_item.
    IF sy-subrc <> 0.
      MESSAGE e398(00) WITH TEXT-m13 p_item TEXT-m10 p_subcat.
    ENDIF.
  ENDMETHOD.

  METHOD on_pai.
    CASE sscrfields-ucomm.
      WHEN 'FC01'.
        show_itens_subcategoria( ).
        RETURN.
      WHEN 'FC02'.
        limpar( ).
        RETURN.
      WHEN 'ONLI'.
        " validacoes de gravacao abaixo
      WHEN OTHERS.
        RETURN.
    ENDCASE.

    load_item( ).

    IF gv_found = abap_false.
      MESSAGE TEXT-m03 TYPE 'E'.
    ENDIF.

    IF p_estnv IS INITIAL.
      SET CURSOR FIELD 'P_ESTNV'.
      MESSAGE TEXT-m04 TYPE 'E'.
    ENDIF.

    IF p_estnv = gs_item-status.
      SET CURSOR FIELD 'P_ESTNV'.
      MESSAGE TEXT-m05 TYPE 'E'.
    ENDIF.

    IF requires_reason( p_estnv ) = abap_true
       AND strlen( condense( val = p_motiv ) ) < gc_motivo_min.
      SET CURSOR FIELD 'P_MOTIV'.
      MESSAGE e398(00) WITH TEXT-m06 gc_motivo_min TEXT-m07.
    ENDIF.
  ENDMETHOD.

  METHOD read_dynp.
    DATA lt_fields TYPE STANDARD TABLE OF dynpread WITH EMPTY KEY.

    lt_fields = VALUE #( ( fieldname = iv_field ) ).
    CALL FUNCTION 'DYNP_VALUES_READ'
      EXPORTING
        dyname             = sy-repid
        dynumb             = sy-dynnr
        translate_to_upper = abap_true
      TABLES
        dynpfields         = lt_fields
      EXCEPTIONS
        OTHERS             = 1.
    IF sy-subrc = 0 AND lt_fields IS NOT INITIAL.
      rv_value = condense( val = lt_fields[ 1 ]-fieldvalue ).
    ENDIF.
  ENDMETHOD.

  METHOD call_f4.
    DATA lt_mapping TYPE ty_dselc_t.

    lt_mapping = it_mapping.
    CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
      EXPORTING
        retfield        = iv_retfield
        dynpprog        = sy-repid
        dynpnr          = sy-dynnr
        dynprofield     = iv_dynpfield
        value_org       = 'S'
      TABLES
        value_tab       = ct_values
        dynpfld_mapping = lt_mapping
      EXCEPTIONS
        OTHERS          = 1.
    IF sy-subrc <> 0.
      MESSAGE TEXT-m08 TYPE 'S' DISPLAY LIKE 'W'.
    ENDIF.
  ENDMETHOD.

  METHOD f4_categoria.
    DATA lt_values TYPE STANDARD TABLE OF ty_f4_cat WITH EMPTY KEY.
    DATA(lv_gjahr) = CONV zmm_pac_item-pac_year( read_dynp( 'P_GJAHR' ) ).

    SELECT pac_cat, pac_cat_desc FROM zmm_pac_catg
      INTO TABLE @lt_values
      WHERE pac_year = @lv_gjahr
      ORDER BY pac_cat.

    call_f4( EXPORTING iv_retfield  = 'PAC_CAT'
                       iv_dynpfield = 'P_CATEG'
             CHANGING  ct_values    = lt_values ).
  ENDMETHOD.

  METHOD f4_subcategoria.
    DATA lt_values TYPE STANDARD TABLE OF ty_f4_sub WITH EMPTY KEY.
    DATA lr_categ  TYPE RANGE OF zmm_pac_subcatg-pac_cat.

    DATA(lv_gjahr) = CONV zmm_pac_item-pac_year( read_dynp( 'P_GJAHR' ) ).
    DATA(lv_categ) = read_dynp( 'P_CATEG' ).
    IF lv_categ IS NOT INITIAL.
      lr_categ = VALUE #( ( sign = 'I' option = 'EQ' low = lv_categ ) ).
    ENDIF.

    SELECT pac_subcat, pac_subcat_desc, pac_cat FROM zmm_pac_subcatg
      INTO TABLE @lt_values
      WHERE pac_year = @lv_gjahr
        AND pac_cat IN @lr_categ
      ORDER BY pac_cat, pac_subcat.

    " F0003 = 3.a coluna (pac_cat) -> preenche P_CATEG automaticamente
    call_f4( EXPORTING iv_retfield  = 'PAC_SUBCAT'
                       iv_dynpfield = 'P_SUBCAT'
                       it_mapping   = VALUE #( ( fldname = 'F0001' dyfldname = 'P_SUBCAT' )
                                               ( fldname = 'F0003' dyfldname = 'P_CATEG' ) )
             CHANGING  ct_values    = lt_values ).
  ENDMETHOD.

  METHOD f4_item.
    DATA lt_values TYPE STANDARD TABLE OF ty_f4_item WITH EMPTY KEY.
    DATA lr_categ  TYPE RANGE OF zmm_pac_item-pac_cat.
    DATA lr_subcat TYPE RANGE OF zmm_pac_item-pac_subcat.

    DATA(lv_gjahr)  = CONV zmm_pac_item-pac_year( read_dynp( 'P_GJAHR' ) ).
    DATA(lv_categ)  = read_dynp( 'P_CATEG' ).
    DATA(lv_subcat) = read_dynp( 'P_SUBCAT' ).
    IF lv_categ IS NOT INITIAL.
      lr_categ = VALUE #( ( sign = 'I' option = 'EQ' low = lv_categ ) ).
    ENDIF.
    IF lv_subcat IS NOT INITIAL.
      lr_subcat = VALUE #( ( sign = 'I' option = 'EQ' low = lv_subcat ) ).
    ENDIF.

    SELECT pac_item, description, status, pac_subcat, pac_cat
      FROM zmm_pac_item
      INTO TABLE @lt_values
      WHERE pac_year = @lv_gjahr
        AND pac_cat IN @lr_categ
        AND pac_subcat IN @lr_subcat
      ORDER BY pac_cat, pac_subcat, pac_item.

    call_f4( EXPORTING iv_retfield  = 'PAC_ITEM'
                       iv_dynpfield = 'P_ITEM'
                       it_mapping   = VALUE #( ( fldname = 'F0001' dyfldname = 'P_ITEM' )
                                               ( fldname = 'F0004' dyfldname = 'P_SUBCAT' )
                                               ( fldname = 'F0005' dyfldname = 'P_CATEG' ) )
             CHANGING  ct_values    = lt_values ).
  ENDMETHOD.

  METHOD show_itens_subcategoria.
    DATA lt_itens TYPE STANDARD TABLE OF ty_item_alv WITH EMPTY KEY.

    SELECT pac_item, description, status FROM zmm_pac_item
      INTO TABLE @lt_itens
      WHERE pac_year = @p_gjahr AND pac_subcat = @p_subcat
      ORDER BY pac_item.
    IF lt_itens IS INITIAL.
      MESSAGE TEXT-m11 TYPE 'S' DISPLAY LIKE 'W'.
      RETURN.
    ENDIF.

    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_alv)
                                CHANGING  t_table      = lt_itens ).
        lo_alv->get_columns( )->set_optimize( ).
        lo_alv->get_display_settings( )->set_list_header(
          CONV #( |{ TEXT-k01 }: { p_subcat } - { t_subcat }| ) ).
        lo_alv->get_functions( )->set_default( ).
        lo_alv->set_screen_popup( start_column = 5  end_column = 90
                                  start_line   = 3  end_line   = 20 ).
        lo_alv->display( ).
      CATCH cx_salv_msg INTO DATA(lx_salv).
        MESSAGE lx_salv TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD limpar.
    CLEAR: p_categ, p_subcat, p_item, p_estnv, p_motiv,
           gs_item, gv_found, gv_last_key.
    p_test = abap_true.
  ENDMETHOD.

  METHOD execute.
    DATA lv_answer TYPE c LENGTH 1.

    load_item( ).
    IF gv_found = abap_false.
      MESSAGE TEXT-m03 TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.

    DATA(lv_de)   = estado_texto( gs_item-status ).
    DATA(lv_para) = estado_texto( p_estnv ).

    " --- Modo de teste: simula a transicao pela matriz, sem gravar ----
    IF p_test = abap_true.
      DATA(ls_sim) = NEW zcl_mm_pac_lifecycle( )->check_item_transition(
                       iv_from   = gs_item-status
                       iv_to     = p_estnv
                       iv_reason = p_motiv ).
      IF ls_sim-ok = abap_true.
        MESSAGE |{ TEXT-s02 } { p_item }: { lv_de } -> { lv_para }| TYPE 'S'.
      ELSE.
        MESSAGE ID 'ZMM_PAC' TYPE 'S' NUMBER ls_sim-msgno
                WITH ls_sim-msgv1 ls_sim-msgv2 DISPLAY LIKE 'E'.
      ENDIF.
      RETURN.
    ENDIF.

    " --- Confirmacao -------------------------------------------------
    DATA(lv_question) = |{ TEXT-q01 } { p_categ } / { p_subcat } / { p_item } | &&
                        |{ TEXT-q02 } "{ lv_de }" { TEXT-q03 } "{ lv_para }"?|.
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar              = TEXT-q00
        text_question         = lv_question
        text_button_1         = TEXT-q04
        icon_button_1         = 'ICON_OKAY'
        text_button_2         = TEXT-q05
        icon_button_2         = 'ICON_CANCEL'
        default_button        = '2'
        display_cancel_button = abap_false
      IMPORTING
        answer                = lv_answer
      EXCEPTIONS
        OTHERS                = 1.
    IF sy-subrc <> 0 OR lv_answer <> '1'.
      MESSAGE TEXT-s03 TYPE 'S' DISPLAY LIKE 'W'.
      RETURN.
    ENDIF.

    " --- Gravacao via nucleo (lifecycle + bloqueio + log + commit) ----
    DATA(ls_v) = NEW zcl_mm_pac_maint( NEW zcl_mm_pac_maint_repository( ) )->change_item(
                   iv_year   = p_gjahr
                   iv_subcat = p_subcat
                   iv_item   = p_item
                   iv_desc   = space
                   iv_status = p_estnv
                   iv_reason = p_motiv ).

    IF ls_v-ok = abap_true.
      MESSAGE |{ TEXT-s01 } { p_item }: { lv_de } -> { lv_para }| TYPE 'S'.
      CLEAR gv_last_key.
    ELSE.
      MESSAGE ID 'ZMM_PAC' TYPE 'S' NUMBER ls_v-msgno
              WITH ls_v-msgv1 ls_v-msgv2 DISPLAY LIKE 'E'.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Eventos
*----------------------------------------------------------------------*
INITIALIZATION.
  lcl_app=>initialization( ).

AT SELECTION-SCREEN OUTPUT.
  lcl_app=>on_output( ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_categ.
  lcl_app=>f4_categoria( ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_subcat.
  lcl_app=>f4_subcategoria( ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_item.
  lcl_app=>f4_item( ).

AT SELECTION-SCREEN ON p_categ.
  CHECK sscrfields-ucomm <> 'FC02'.
  lcl_app=>check_categoria( ).

AT SELECTION-SCREEN ON p_subcat.
  CHECK sscrfields-ucomm <> 'FC02'.
  lcl_app=>check_subcategoria( ).

AT SELECTION-SCREEN ON p_item.
  CHECK sscrfields-ucomm <> 'FC02'.
  lcl_app=>check_item( ).

AT SELECTION-SCREEN.
  lcl_app=>on_pai( ).

START-OF-SELECTION.
  lcl_app=>execute( ).
