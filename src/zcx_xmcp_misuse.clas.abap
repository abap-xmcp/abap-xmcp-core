"! <p class="shorttext synchronized" lang="en">XMCP: Programming error in the calling code</p>
"! Raised when an API is used in a way that can never work, for example adding
"! a member to a JSON array. Unchecked, so builder signatures stay free of RAISING.
CLASS zcx_xmcp_misuse DEFINITION
  PUBLIC
  INHERITING FROM cx_no_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    DATA text TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        text     TYPE string
        previous TYPE REF TO cx_root OPTIONAL.

    METHODS if_message~get_text REDEFINITION.

ENDCLASS.


CLASS zcx_xmcp_misuse IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).
    me->text = text.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = text.
  ENDMETHOD.

ENDCLASS.

