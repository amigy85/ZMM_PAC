FUNCTION-POOL zmm_pac_ui               MESSAGE-ID zmm_pac.

TABLES: zmm_pac_catg,
        zmm_pac_subcatg,
        zmm_pac_item.

* Manutencao do catalogo PAC (ecra 9000) - mudanca 3
DATA: gv_okcode TYPE sy-ucomm,
      gv_estado TYPE zmm_pac_log_status,
      gv_motivo TYPE zmm_pac_reason.

* INCLUDE LZMM_PAC_UID...                    " Local class definition

INCLUDE lzmm_pac_uid01.
