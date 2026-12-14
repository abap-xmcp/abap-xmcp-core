"! <p class="shorttext synchronized" lang="en">XMCP: Result of a value help</p>
"! The object behind {@link zif_xmcp_completion}.
CLASS zcl_xmcp_completion DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_completion.

    "! The proposed values in the order they were added
    DATA values TYPE zif_xmcp_json=>ty_names READ-ONLY.

ENDCLASS.


CLASS zcl_xmcp_completion IMPLEMENTATION.

  METHOD zif_xmcp_completion~add.
    result = me.
    READ TABLE values TRANSPORTING NO FIELDS WITH KEY table_line = value.
    IF sy-subrc <> 0.
      APPEND value TO values.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
