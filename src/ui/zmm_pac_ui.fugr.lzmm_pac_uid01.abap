*----------------------------------------------------------------------*
***INCLUDE LZMM_PAC_UID01.
*----------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*&       Class lcl_pac
*&---------------------------------------------------------------------*
*        Resolve PAC category / subcategory texts, year-aware, with buffering.
*----------------------------------------------------------------------*
CLASS lcl_pac DEFINITION.
    PUBLIC SECTION.
      CLASS-METHODS texto_categoria
        IMPORTING iv_year        TYPE zmm_pac_catg-pac_year
                  iv_cat         TYPE zmm_pac_catg-pac_cat
        RETURNING VALUE(rv_text) TYPE zmm_pac_catg-pac_cat_desc.

      CLASS-METHODS texto_subcategoria
        IMPORTING iv_year        TYPE zmm_pac_subcatg-pac_year
                  iv_cat         TYPE zmm_pac_subcatg-pac_cat
                  iv_subcat      TYPE zmm_pac_subcatg-pac_subcat
        RETURNING VALUE(rv_text) TYPE zmm_pac_subcatg-pac_subcat_desc.

    PRIVATE SECTION.
      TYPES: BEGIN OF ty_buf_cat,
               year TYPE zmm_pac_catg-pac_year,
               cat  TYPE zmm_pac_catg-pac_cat,
               text TYPE zmm_pac_catg-pac_cat_desc,
             END OF ty_buf_cat,

             BEGIN OF ty_buf_sub,
               year   TYPE zmm_pac_subcatg-pac_year,
               cat    TYPE zmm_pac_subcatg-pac_cat,
               subcat TYPE zmm_pac_subcatg-pac_subcat,
               text   TYPE zmm_pac_subcatg-pac_subcat_desc,
             END OF ty_buf_sub.

      CLASS-DATA: mt_buf_cat TYPE HASHED TABLE OF ty_buf_cat
                               WITH UNIQUE KEY year cat,
                  mt_buf_sub TYPE HASHED TABLE OF ty_buf_sub
                               WITH UNIQUE KEY year cat subcat.
ENDCLASS.
*&---------------------------------------------------------------------*
*&       Class (Implementation)  lcl_pac
*&---------------------------------------------------------------------*
*        Text
*----------------------------------------------------------------------*
CLASS lcl_pac IMPLEMENTATION.
   METHOD texto_categoria.
      IF iv_year IS INITIAL OR iv_cat IS INITIAL.
        RETURN.
      ENDIF.

      READ TABLE mt_buf_cat INTO DATA(ls_buf) WITH TABLE KEY year = iv_year
                                                              cat  = iv_cat.
      IF sy-subrc = 0.
        rv_text = ls_buf-text.
        RETURN.
      ENDIF.

      SELECT SINGLE pac_cat_desc FROM zmm_pac_catg
        INTO @ls_buf-text
        WHERE pac_year = @iv_year
          AND pac_cat  = @iv_cat.

      ls_buf-year = iv_year.
      ls_buf-cat  = iv_cat.
      INSERT ls_buf INTO TABLE mt_buf_cat.   "guarda mesmo quando não existe
      rv_text = ls_buf-text.
    ENDMETHOD.

    METHOD texto_subcategoria.
      IF iv_year IS INITIAL OR iv_cat IS INITIAL OR iv_subcat IS INITIAL.
        RETURN.
      ENDIF.

      READ TABLE mt_buf_sub INTO DATA(ls_buf) WITH TABLE KEY year   = iv_year
                                                              cat    = iv_cat
                                                              subcat = iv_subcat.
      IF sy-subrc = 0.
        rv_text = ls_buf-text.
        RETURN.
      ENDIF.

      SELECT SINGLE pac_subcat_desc FROM zmm_pac_subcatg
        INTO @ls_buf-text
        WHERE pac_year   = @iv_year
          AND pac_cat    = @iv_cat
          AND pac_subcat = @iv_subcat.

      ls_buf-year   = iv_year.
      ls_buf-cat    = iv_cat.
      ls_buf-subcat = iv_subcat.
      INSERT ls_buf INTO TABLE mt_buf_sub.
      rv_text = ls_buf-text.
    ENDMETHOD.
ENDCLASS.               "lcl_pac
