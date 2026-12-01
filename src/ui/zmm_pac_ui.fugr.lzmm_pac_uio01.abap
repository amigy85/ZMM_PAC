*----------------------------------------------------------------------*
***INCLUDE LZMM_PAC_UIO01.
*----------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*----------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*&      Module  PBO_PREENCHE_TEXTOS_9903  OUTPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE pbo_preenche_textos_9903 OUTPUT.

  zmm_pac_catg-pac_cat_desc =
    lcl_pac=>texto_categoria( iv_year = zmm_pac_catg-pac_year
                              iv_cat  = zmm_pac_catg-pac_cat ).

  zmm_pac_subcatg-pac_cat  = zmm_pac_catg-pac_cat.
  zmm_pac_subcatg-pac_year = zmm_pac_catg-pac_year.   " keep struct in sync

  zmm_pac_subcatg-pac_subcat_desc =
    lcl_pac=>texto_subcategoria( iv_year   = zmm_pac_catg-pac_year
                                 iv_cat    = zmm_pac_catg-pac_cat
                                 iv_subcat = zmm_pac_subcatg-pac_subcat ).
ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  PAI_CHECK_CATEGORIA_9903  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE pai_check_categoria_9903 INPUT.

  IF zmm_pac_catg-pac_cat IS INITIAL.
    CLEAR: zmm_pac_catg-pac_cat_desc,
           zmm_pac_subcatg-pac_subcat,
           zmm_pac_subcatg-pac_subcat_desc.
    RETURN.
  ENDIF.

  zmm_pac_catg-pac_cat_desc =
   lcl_pac=>texto_categoria( iv_year = zmm_pac_catg-pac_year
                             iv_cat  = zmm_pac_catg-pac_cat ).

  IF zmm_pac_catg-pac_cat_desc IS INITIAL.
    MESSAGE s001 WITH zmm_pac_catg-pac_cat DISPLAY LIKE 'W'.
    CLEAR zmm_pac_catg-pac_cat.
  ENDIF.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  F4_SUBCATEGORIA_9903  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE f4_subcategoria_9903 INPUT.

  DATA: lt_dynp TYPE TABLE OF dynpread,
        lt_map  TYPE TABLE OF dselc,
        ls_map  TYPE dselc.

  lt_dynp = VALUE #( ( fieldname = 'ZMM_PAC_CATG-PAC_YEAR' )
                     ( fieldname = 'ZMM_PAC_CATG-PAC_CAT' ) ).

  CALL FUNCTION 'DYNP_VALUES_READ'
    EXPORTING
      dyname             = sy-repid
      dynumb             = sy-dynnr
      translate_to_upper = abap_true
    TABLES
      dynpfields         = lt_dynp
    EXCEPTIONS
      OTHERS             = 1.

  DATA(lv_year) = VALUE #( lt_dynp[ 1 ]-fieldvalue OPTIONAL ).
  DATA(lv_cat) = VALUE #( lt_dynp[ 2 ]-fieldvalue OPTIONAL ).


  SELECT pac_subcat, pac_subcat_desc
    FROM zmm_pac_subcatg
    INTO TABLE @DATA(lt_valores)
    WHERE pac_year = @lv_year AND
          pac_cat  = @lv_cat.

  ls_map-fldname   = 'PAC_SUBCAT'.
  ls_map-dyfldname = 'ZMM_PAC_SUBCATG-PAC_SUBCAT'.
  APPEND ls_map TO lt_map.

  ls_map-fldname   = 'PAC_SUBCAT_DESC'.
  ls_map-dyfldname = 'ZMM_PAC_SUBCATG-PAC_SUBCAT_DESC'.
  APPEND ls_map TO lt_map.

  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield        = 'PAC_SUBCAT'
      dynpprog        = sy-repid
      dynpnr          = sy-dynnr
      dynprofield     = 'ZMM_PAC_SUBCATG-PAC_SUBCAT'
      value_org       = 'S'
    TABLES
      value_tab       = lt_valores
      dynpfld_mapping = lt_map
    EXCEPTIONS
      OTHERS          = 3.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  PAI_CHECK_SUBCATEGORIA_9903  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE pai_check_subcategoria_9903 INPUT.

  IF zmm_pac_subcatg-pac_subcat IS INITIAL.
    CLEAR zmm_pac_subcatg-pac_subcat_desc.
    RETURN.
  ENDIF.

  zmm_pac_subcatg-pac_subcat_desc =
       lcl_pac=>texto_subcategoria( iv_year   = zmm_pac_catg-pac_year
                                    iv_cat    = zmm_pac_catg-pac_cat
                                    iv_subcat = zmm_pac_subcatg-pac_subcat ).

  IF zmm_pac_subcatg-pac_subcat_desc IS INITIAL.
    MESSAGE s002 WITH zmm_pac_subcatg-pac_subcat zmm_pac_catg-pac_cat
            DISPLAY LIKE 'W'.
    CLEAR zmm_pac_subcatg-pac_subcat.
  ENDIF.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  F4_CATEGORIA_9903  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
MODULE f4_categoria_9903 INPUT.

  DATA: ls_shlp TYPE shlp_descr,
        lt_ret  TYPE TABLE OF ddshretval,
        lt_upd  TYPE TABLE OF dynpread,
        lv_rc   TYPE sy-subrc.

  CALL FUNCTION 'F4IF_GET_SHLP_DESCR'
    EXPORTING
      shlpname = 'ZMM_PAC_CATG'
      shlptype = 'SH'
    IMPORTING
      shlp     = ls_shlp.

  DATA(lv_curyear) = sy-datum(4).
  ls_shlp-selopt = VALUE #( BASE ls_shlp-selopt
  ( shlpname  = ls_shlp-shlpname
    shlpfield = 'STATUS'
    sign      = 'I'  option = 'EQ'  low = 'A' )
  ( shlpname  = ls_shlp-shlpname
    shlpfield = 'PAC_YEAR'
    sign      = 'I'  option = 'EQ'  low = lv_curyear ) ).


  " 1) marcar como parâmetros de exportação
*  LOOP AT ls_shlp-fieldprop ASSIGNING FIELD-SYMBOL(<ls_prop>).
*    CASE <ls_prop>-fieldname.
*      WHEN 'PAC_CAT' OR 'PAC_YEAR' OR 'PAC_CAT_DESC'.
*        <ls_prop>-shlpoutput = 'X'.
*      WHEN 'STATUS'.
*        <ls_prop>-shlpselpos = 0.      "esconde o filtro fixo
*        <ls_prop>-shlplispos = 0.
*    ENDCASE.
*  ENDLOOP.

  " 2) dar um alvo de mapeamento a cada parâmetro da interface
  LOOP AT ls_shlp-interface ASSIGNING FIELD-SYMBOL(<ls_if>).
    CLEAR <ls_if>-internal.            "INTERNAL = 'X' exclui do retorno
    <ls_if>-valtabname = 'RET'.        "nome livre, só precisa de existir
    <ls_if>-valfield   = <ls_if>-shlpfield.
  ENDLOOP.

  CALL FUNCTION 'F4IF_START_VALUE_REQUEST'
    EXPORTING
      shlp          = ls_shlp
      disponly      = space
    IMPORTING
      rc            = lv_rc
    TABLES
      return_values = lt_ret.

  IF lv_rc <> 0 OR lt_ret IS INITIAL.
    RETURN.                            "cancelou
  ENDIF.

  lv_year = VALUE #( lt_ret[ fieldname = 'PAC_YEAR'     ]-fieldval OPTIONAL ).
  lv_cat  = VALUE #( lt_ret[ fieldname  = 'PAC_CAT'      ]-fieldval OPTIONAL ).
  DATA(lv_desc) = VALUE #( lt_ret[ fieldname  = 'PAC_CAT_DESC' ]-fieldval OPTIONAL ).

  IF lv_cat IS INITIAL.
    RETURN.
  ENDIF.

  lt_upd = VALUE #(
    ( fieldname = 'ZMM_PAC_CATG-PAC_YEAR'         fieldvalue = lv_year )
    ( fieldname = 'ZMM_PAC_CATG-PAC_CAT'          fieldvalue = lv_cat )
    ( fieldname = 'ZMM_PAC_CATG-PAC_CAT_DESC'     fieldvalue = lv_desc )
    ( fieldname = 'ZMM_PAC_SUBCATG-PAC_SUBCAT'      fieldvalue = space )
    ( fieldname = 'ZMM_PAC_SUBCATG-PAC_SUBCAT_DESC' fieldvalue = space ) ).

  CALL FUNCTION 'DYNP_VALUES_UPDATE'
    EXPORTING
      dyname     = sy-repid
      dynumb     = sy-dynnr
    TABLES
      dynpfields = lt_upd
    EXCEPTIONS
      OTHERS     = 8.

  zmm_pac_catg-pac_year     = lv_year.
  zmm_pac_catg-pac_cat      = lv_cat.
  zmm_pac_catg-pac_cat_desc = lv_desc.
  CLEAR: zmm_pac_subcatg-pac_subcat, zmm_pac_subcatg-pac_subcat_desc.

ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  STATUS_9000  OUTPUT   (manutencao do catalogo - mudanca 3)
*&---------------------------------------------------------------------*
MODULE status_9000 OUTPUT.
  SET PF-STATUS 'S9000'.
  SET TITLEBAR 'T9000'.
ENDMODULE.
*&---------------------------------------------------------------------*
*&      Module  USER_COMMAND_9000  INPUT
*&---------------------------------------------------------------------*
*  Item preenchido -> manutencao de item (D/A/B/C/F); senao -> categoria (A/I).
*  A descricao nao e alterada aqui (so estado); gv_estado/gv_motivo vem do ecra.
MODULE user_command_9000 INPUT.
  CASE gv_okcode.
    WHEN 'BACK' OR 'EXIT' OR 'CANC'.
      CLEAR gv_okcode.
      LEAVE TO SCREEN 0.

    WHEN 'EXEC'.
      CLEAR gv_okcode.
      DATA(lo_maint) = NEW zcl_mm_pac_maint( NEW zcl_mm_pac_maint_repository( ) ).
      DATA ls_v TYPE zcl_mm_pac_maint=>ty_verdict.

      IF zmm_pac_item-pac_item IS NOT INITIAL.
        ls_v = lo_maint->change_item( iv_year   = zmm_pac_catg-pac_year
                                      iv_subcat = zmm_pac_subcatg-pac_subcat
                                      iv_item   = zmm_pac_item-pac_item
                                      iv_desc   = space
                                      iv_status = gv_estado
                                      iv_reason = gv_motivo ).
      ELSE.
        ls_v = lo_maint->change_category( iv_year   = zmm_pac_catg-pac_year
                                          iv_cat    = zmm_pac_catg-pac_cat
                                          iv_desc   = space
                                          iv_status = gv_estado
                                          iv_reason = gv_motivo ).
      ENDIF.

      IF ls_v-ok = abap_true.
        MESSAGE s114 WITH '1'.
        CLEAR: gv_estado, gv_motivo.
      ELSE.
        MESSAGE ID 'ZMM_PAC' TYPE 'S' NUMBER ls_v-msgno
                WITH ls_v-msgv1 ls_v-msgv2 DISPLAY LIKE 'E'.
      ENDIF.
  ENDCASE.
ENDMODULE.
