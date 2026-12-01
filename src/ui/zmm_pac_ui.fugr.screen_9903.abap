PROCESS BEFORE OUTPUT.
  MODULE status_9903.
  MODULE pbo_preenche_textos_9903.


PROCESS AFTER INPUT.
  CHAIN.
    FIELD zmm_pac_catg-pac_cat.
    MODULE pai_check_categoria_9903 ON CHAIN-REQUEST.
  ENDCHAIN.

  CHAIN.
    FIELD: zmm_pac_catg-pac_cat,zmm_pac_catg-pac_year.
    FIELD zmm_pac_subcatg-pac_subcat.
    MODULE pai_check_subcategoria_9903 ON CHAIN-REQUEST.
  ENDCHAIN.

PROCESS ON VALUE-REQUEST.
  FIELD zmm_pac_catg-pac_cat    MODULE f4_categoria_9903.
  FIELD zmm_pac_subcatg-pac_subcat MODULE f4_subcategoria_9903.
