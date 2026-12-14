"! <p class="shorttext synchronized" lang="en">XMCP: Error</p>
"! The one checked exception of the add-on. The category tells the caller
"! what kind of answer the client should get.
CLASS zcx_xmcp_error DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_category TYPE c LENGTH 1.

    CONSTANTS:
      BEGIN OF c_category,
        "! The request does not follow the protocol
        protocol      TYPE ty_category VALUE 'P',
        "! The input is wrong; the text tells the client how to correct it
        invalid_input TYPE ty_category VALUE 'I',
        "! A tool could not do its work; the text is meant for the model
        tool_failed   TYPE ty_category VALUE 'T',
        "! What was asked for does not exist (resource)
        not_found     TYPE ty_category VALUE 'N',
        "! The user is not allowed to do this
        forbidden     TYPE ty_category VALUE 'F',
        "! Everything else; the text is not shown to the client
        internal      TYPE ty_category VALUE 'X',
      END OF c_category.

    DATA text TYPE string READ-ONLY.
    DATA category TYPE ty_category READ-ONLY.

    METHODS constructor
      IMPORTING
        text     TYPE string
        category TYPE ty_category DEFAULT c_category-internal
        previous TYPE REF TO cx_root OPTIONAL.

    METHODS if_message~get_text REDEFINITION.

ENDCLASS.


CLASS zcx_xmcp_error IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).
    me->text = text.
    me->category = category.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = text.
  ENDMETHOD.

ENDCLASS.

