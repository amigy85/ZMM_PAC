PROCESS BEFORE OUTPUT.
  MODULE status_9000.

PROCESS AFTER INPUT.
  MODULE user_command_9000.

PROCESS ON VALUE-REQUEST.
  FIELD zmm_pac_catg-pac_cat       MODULE f4_categoria_9903.
  FIELD zmm_pac_subcatg-pac_subcat MODULE f4_subcategoria_9903.
