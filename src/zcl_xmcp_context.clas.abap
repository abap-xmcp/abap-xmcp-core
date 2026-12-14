"! <p class="shorttext synchronized" lang="en">XMCP: Context of a request</p>
"! Value object behind {@link zif_xmcp_context}; filled by the endpoint or
"! by a test.
CLASS zcl_xmcp_context DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_context.

    TYPES:
      BEGIN OF ty_header,
        name  TYPE string,
        value TYPE string,
      END OF ty_header.
    TYPES ty_headers TYPE STANDARD TABLE OF ty_header WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_values,
        user              TYPE string,
        language          TYPE string,
        client_name       TYPE string,
        client_version    TYPE string,
        protocol_revision TYPE string,
        server_area       TYPE string,
        server_name       TYPE string,
        headers           TYPE ty_headers,
      END OF ty_values.

    METHODS constructor
      IMPORTING values TYPE ty_values OPTIONAL.

  PRIVATE SECTION.
    DATA values TYPE ty_values.

ENDCLASS.


CLASS zcl_xmcp_context IMPLEMENTATION.

  METHOD constructor.
    me->values = values.
  ENDMETHOD.

  METHOD zif_xmcp_context~user.
    result = values-user.
  ENDMETHOD.

  METHOD zif_xmcp_context~language.
    result = values-language.
  ENDMETHOD.

  METHOD zif_xmcp_context~client_name.
    result = values-client_name.
  ENDMETHOD.

  METHOD zif_xmcp_context~client_version.
    result = values-client_version.
  ENDMETHOD.

  METHOD zif_xmcp_context~protocol_revision.
    result = values-protocol_revision.
  ENDMETHOD.

  METHOD zif_xmcp_context~server_area.
    result = values-server_area.
  ENDMETHOD.

  METHOD zif_xmcp_context~server_name.
    result = values-server_name.
  ENDMETHOD.

  METHOD zif_xmcp_context~header.
    DATA(wanted) = to_lower( name ).
    LOOP AT values-headers ASSIGNING FIELD-SYMBOL(<header>).
      IF to_lower( <header>-name ) = wanted.
        result = <header>-value.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
