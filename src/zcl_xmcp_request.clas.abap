"! <p class="shorttext synchronized" lang="en">XMCP: Request handed to a handler</p>
"! The object behind {@link zif_xmcp_call} and {@link zif_xmcp_request}.
CLASS zcl_xmcp_request DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_call.
    INTERFACES zif_xmcp_request.

    "! @parameter arguments | JSON object; without it the request has no arguments
    METHODS constructor
      IMPORTING name      TYPE string OPTIONAL
                arguments TYPE REF TO zif_xmcp_json OPTIONAL
                uri       TYPE string OPTIONAL
                template  TYPE string OPTIONAL
                argument  TYPE string OPTIONAL
                prefix    TYPE string OPTIONAL.

  PRIVATE SECTION.
    DATA name TYPE string.
    DATA arguments TYPE REF TO zif_xmcp_json.
    DATA uri TYPE string.
    DATA template TYPE string.
    DATA argument TYPE string.
    DATA prefix TYPE string.

ENDCLASS.


CLASS zcl_xmcp_request IMPLEMENTATION.

  METHOD constructor.
    me->name = name.
    me->uri = uri.
    me->template = template.
    me->argument = argument.
    me->prefix = prefix.
    IF arguments IS BOUND.
      me->arguments = arguments.
    ELSE.
      me->arguments = zcl_xmcp_json=>new_object( ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_call~name.
    result = name.
  ENDMETHOD.

  METHOD zif_xmcp_call~get.
    result = arguments->get( path ).
  ENDMETHOD.

  METHOD zif_xmcp_call~arguments.
    result = arguments.
  ENDMETHOD.

  METHOD zif_xmcp_call~to_data.
    arguments->to_data( EXPORTING options = options
                        CHANGING  target  = target ).
  ENDMETHOD.

  METHOD zif_xmcp_request~name.
    result = name.
  ENDMETHOD.

  METHOD zif_xmcp_request~uri.
    result = uri.
  ENDMETHOD.

  METHOD zif_xmcp_request~template.
    result = template.
  ENDMETHOD.

  METHOD zif_xmcp_request~argument.
    result = argument.
  ENDMETHOD.

  METHOD zif_xmcp_request~prefix.
    result = prefix.
  ENDMETHOD.

  METHOD zif_xmcp_request~get.
    result = arguments->get( path ).
  ENDMETHOD.

  METHOD zif_xmcp_request~arguments.
    result = arguments.
  ENDMETHOD.

ENDCLASS.
