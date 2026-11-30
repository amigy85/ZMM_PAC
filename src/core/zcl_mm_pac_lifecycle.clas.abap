CLASS zcl_mm_pac_lifecycle DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    "! Veredicto de uma transição: ok, ou nº de mensagem ZMM_PAC + variáveis a preencher.
    TYPES: BEGIN OF ty_verdict,
             ok    TYPE abap_bool,
             msgno TYPE symsgno,
             msgv1 TYPE symsgv,
             msgv2 TYPE symsgv,
           END OF ty_verdict.

    "! Valida uma transição de status da CATEGORIA (A/I) — REQ-42, REQ-44, REQ-45.
    "! Todas as combinações A/I são permitidas; motivo obrigatório quando o estado
    "! muda (A<->I), conforme D3-04.
    METHODS check_category_transition
      IMPORTING iv_from   TYPE zmm_pac_status
                iv_to     TYPE zmm_pac_status
                iv_reason TYPE clike
      RETURNING VALUE(rs) TYPE ty_verdict.

    "! Valida uma transição de status do ITEM (D/A/B/C/F) — REQ-43, REQ-44, REQ-45.
    "! Transições permitidas (matriz D-03): D->D, D->A, D->C, A->B, A->C, A->F,
    "! B->A, B->C. C e F são terminais. Motivo obrigatório quando o destino é
    "! B, C ou F (D3-04).
    METHODS check_item_transition
      IMPORTING iv_from   TYPE zmm_pacitem_status
                iv_to     TYPE zmm_pacitem_status
                iv_reason TYPE clike
      RETURNING VALUE(rs) TYPE ty_verdict.

  PRIVATE SECTION.
    CONSTANTS:
      c_cat_active     TYPE zmm_pac_status     VALUE 'A',
      c_cat_inactive   TYPE zmm_pac_status     VALUE 'I',
      c_item_draft     TYPE zmm_pacitem_status VALUE 'D',
      c_item_active    TYPE zmm_pacitem_status VALUE 'A',
      c_item_blocked   TYPE zmm_pacitem_status VALUE 'B',
      c_item_cancelled TYPE zmm_pacitem_status VALUE 'C',
      c_item_closed    TYPE zmm_pacitem_status VALUE 'F',
      c_msg_invalid    TYPE symsgno            VALUE '110',
      c_msg_reason     TYPE symsgno            VALUE '111'.

    METHODS cat_allowed
      IMPORTING iv_from   TYPE zmm_pac_status
                iv_to     TYPE zmm_pac_status
      RETURNING VALUE(rv) TYPE abap_bool.

    METHODS item_allowed
      IMPORTING iv_from   TYPE zmm_pacitem_status
                iv_to     TYPE zmm_pacitem_status
      RETURNING VALUE(rv) TYPE abap_bool.
ENDCLASS.



CLASS zcl_mm_pac_lifecycle IMPLEMENTATION.

  METHOD check_category_transition.
    rs-ok = abap_true.

    IF cat_allowed( iv_from = iv_from iv_to = iv_to ) = abap_false.
      rs = VALUE #( ok = abap_false msgno = c_msg_invalid msgv1 = iv_from msgv2 = iv_to ).
      RETURN.
    ENDIF.

    " Motivo obrigatório quando o estado muda (A<->I)
    IF iv_from <> iv_to AND iv_reason IS INITIAL.
      rs = VALUE #( ok = abap_false msgno = c_msg_reason msgv1 = iv_from msgv2 = iv_to ).
      RETURN.
    ENDIF.
  ENDMETHOD.


  METHOD check_item_transition.
    rs-ok = abap_true.

    IF item_allowed( iv_from = iv_from iv_to = iv_to ) = abap_false.
      rs = VALUE #( ok = abap_false msgno = c_msg_invalid msgv1 = iv_from msgv2 = iv_to ).
      RETURN.
    ENDIF.

    " Motivo obrigatório quando o destino é B, C ou F
    IF ( iv_to = c_item_blocked OR iv_to = c_item_cancelled OR iv_to = c_item_closed )
       AND iv_reason IS INITIAL.
      rs = VALUE #( ok = abap_false msgno = c_msg_reason msgv1 = iv_from msgv2 = iv_to ).
      RETURN.
    ENDIF.
  ENDMETHOD.


  METHOD cat_allowed.
    " Todas as combinações entre A e I são permitidas (D-03)
    rv = xsdbool( ( iv_from = c_cat_active OR iv_from = c_cat_inactive )
             AND  ( iv_to   = c_cat_active OR iv_to   = c_cat_inactive ) ).
  ENDMETHOD.


  METHOD item_allowed.
    CASE iv_from.
      WHEN c_item_draft.     " D -> D, A, C
        rv = xsdbool( iv_to = c_item_draft
                   OR iv_to = c_item_active
                   OR iv_to = c_item_cancelled ).
      WHEN c_item_active.    " A -> B, C, F
        rv = xsdbool( iv_to = c_item_blocked
                   OR iv_to = c_item_cancelled
                   OR iv_to = c_item_closed ).
      WHEN c_item_blocked.   " B -> A, C
        rv = xsdbool( iv_to = c_item_active
                   OR iv_to = c_item_cancelled ).
      WHEN OTHERS.           " C e F são terminais
        rv = abap_false.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
