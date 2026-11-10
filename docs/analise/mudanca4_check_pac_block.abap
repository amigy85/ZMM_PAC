*&---------------------------------------------------------------------*
*& Bloco de validacao PAC (mudanca 4, REQ-30..REQ-33) adaptado a nova
*& versao do IF_EX_ME_PROCESS_REQ_CUST~CHECK (refactor 2026-11-10:
*& cache ZREQ, centro de custo por tabela HASHED, SUM/COUNT).
*&
*& Nomes desta versao: ls_item_data (mereq_item), ls_header_data (mereq_header).
*& Item nao eliminado ja garantido pelo CONTINUE no topo do 2.o loop.
*& Entrega por TRANSPORTE. Classes ZCL_MM_PAC_REQ_VALIDATOR / _READER activas (abapGit).
*&---------------------------------------------------------------------*

* ====================================================================
* INSERCAO 1 - junto das restantes DATA do metodo (seccao DATA no topo)
* ====================================================================
  DATA:
    lo_pac_val  TYPE REF TO zcl_mm_pac_req_validator,
    lv_pac_mand TYPE abap_bool,
    ls_pac_v    TYPE zcl_mm_pac_req_validator=>ty_verdict.

* ====================================================================
* INSERCAO 2 - antes do "SECOND LOOP" (depois de ls_header_data lido e
*              do SELECT das autorizacoes de centro de custo)
* --------------------------------------------------------------------
* PAC: obrigatoriedade pelo metodo de procurement do cabecalho
*      (ZMANB preenchido e <> 'NS'); validador instanciado uma vez.
* ====================================================================
  lv_pac_mand = xsdbool( ls_header_data-zmanb IS NOT INITIAL
                         AND ls_header_data-zmanb <> 'NS' ).

  lo_pac_val = NEW zcl_mm_pac_req_validator( NEW zcl_mm_pac_req_reader( ) ).

* ====================================================================
* INSERCAO 3 - no 2.o LOOP, ao nivel do corpo (a seguir a VALIDATION
*              047, antes do ENDLOOP). NAO colocar dentro do bloco
*              IF lv_base_found ... ELSE: a PAC corre para TODOS os
*              itens nao eliminados, nao so para os itens nao-base.
* --------------------------------------------------------------------*
* VALIDATION PAC - ASSIGNMENT CONSISTENCY (change 4)
* Blocking: item inexistente (100), ano/cat/subcat incoerentes (101),
* categoria inactiva (102), estado nao utilizavel (103),
* atribuicao obrigatoria em falta (104).
* ====================================================================
    ls_pac_v = lo_pac_val->validate_item(
                 iv_year      = ls_item_data-pac_year
                 iv_cat       = ls_item_data-pac_cat
                 iv_subcat    = ls_item_data-pac_subcat
                 iv_item      = ls_item_data-pac_item
                 iv_mandatory = lv_pac_mand ).

    IF ls_pac_v-ok = abap_false.
      mmpur_message 'E' 'ZMM_PAC' ls_pac_v-msgno
        ls_pac_v-msgv1 ls_pac_v-msgv2 ls_pac_v-msgv3 space.
    ENDIF.
