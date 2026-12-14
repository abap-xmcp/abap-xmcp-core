"! <p class="shorttext synchronized" lang="en">XMCP: Result of reading a resource</p>
"! The object behind {@link zif_xmcp_resource_result}.
CLASS zcl_xmcp_resource_result DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_resource_result.

    DATA uri TYPE string READ-ONLY.
    DATA mime_type TYPE string READ-ONLY.
    DATA text TYPE string READ-ONLY.
    DATA bytes TYPE xstring READ-ONLY.
    "! True when the content is in bytes, false when it is in text
    DATA is_binary TYPE abap_bool READ-ONLY.
    "! False as long as no content was set
    DATA is_set TYPE abap_bool READ-ONLY.

    "! @parameter mime_type | MIME type of the definition, used unless the handler names one
    METHODS constructor
      IMPORTING uri       TYPE string
                mime_type TYPE string OPTIONAL.

  PRIVATE SECTION.
    METHODS fill
      IMPORTING text      TYPE string OPTIONAL
                bytes     TYPE xstring OPTIONAL
                is_binary TYPE abap_bool
                mime_type TYPE string.

ENDCLASS.


CLASS zcl_xmcp_resource_result IMPLEMENTATION.

  METHOD constructor.
    me->uri = uri.
    me->mime_type = mime_type.
  ENDMETHOD.

  METHOD fill.
    me->text = text.
    me->bytes = bytes.
    me->is_binary = is_binary.
    IF mime_type IS NOT INITIAL.
      me->mime_type = mime_type.
    ENDIF.
    is_set = abap_true.
  ENDMETHOD.

  METHOD zif_xmcp_resource_result~set_text.
    fill( text      = text
          is_binary = abap_false
          mime_type = mime_type ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_resource_result~set_data.
    DATA(json) = zcl_xmcp_json=>from_data( source  = source
                                           options = options ).
    fill( text      = json->to_string( )
          is_binary = abap_false
          mime_type = mime_type ).
    IF me->mime_type IS INITIAL.
      me->mime_type = `application/json`.
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_resource_result~set_binary.
    fill( bytes     = bytes
          is_binary = abap_true
          mime_type = mime_type ).
    result = me.
  ENDMETHOD.

ENDCLASS.
