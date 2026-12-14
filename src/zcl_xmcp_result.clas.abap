"! <p class="shorttext synchronized" lang="en">XMCP: Result of a tool</p>
"! The object behind {@link zif_xmcp_result}. The reading methods are for
"! the protocol classes and for tests.
CLASS zcl_xmcp_result DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_result.

    "! The exception behind an internal error, for logs and tests
    DATA internal_error TYPE REF TO cx_root READ-ONLY.

    METHODS is_error
      RETURNING VALUE(result) TYPE abap_bool.

    "! The texts the handler set, joined by line breaks
    METHODS text
      RETURNING VALUE(result) TYPE string.

    "! The structured data; a missing value when there is none
    METHODS structured
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    "! Everything the client gets as content. Structured data is repeated
    "! as JSON text at the end.
    METHODS content
      RETURNING VALUE(result) TYPE zif_xmcp_content=>ty_contents.

    "! Turns the result into the answer for an unexpected exception
    METHODS fail_internally
      IMPORTING text  TYPE string
                error TYPE REF TO cx_root.

  PRIVATE SECTION.
    DATA failed TYPE abap_bool.
    DATA blocks TYPE zif_xmcp_content=>ty_contents.
    DATA structured_content TYPE REF TO zif_xmcp_json.

ENDCLASS.


CLASS zcl_xmcp_result IMPLEMENTATION.

  METHOD is_error.
    result = failed.
  ENDMETHOD.

  METHOD text.
    LOOP AT blocks ASSIGNING FIELD-SYMBOL(<block>) WHERE kind = zif_xmcp_content=>c_kind-text.
      IF result IS INITIAL.
        result = <block>-text.
      ELSE.
        result = |{ result }\n{ <block>-text }|.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD structured.
    IF structured_content IS BOUND.
      result = structured_content.
    ELSE.
      result = zcl_xmcp_json=>missing( ).
    ENDIF.
  ENDMETHOD.

  METHOD content.
    result = blocks.
    IF structured_content IS BOUND.
      APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                      text = structured_content->to_string( ) ) TO result.
    ENDIF.
  ENDMETHOD.

  METHOD fail_internally.
    zif_xmcp_result~fail( text ).
    internal_error = error.
  ENDMETHOD.

  METHOD zif_xmcp_result~set_text.
    DELETE blocks WHERE kind = zif_xmcp_content=>c_kind-text.
    INSERT VALUE #( kind = zif_xmcp_content=>c_kind-text
                    text = text ) INTO blocks INDEX 1.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~add_text.
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    text = text ) TO blocks.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~set_data.
    DATA(json) = zcl_xmcp_json=>from_data( source  = source
                                           options = options ).
    IF json->kind( ) <> zif_xmcp_json=>c_kind-object.
      " English by design: the text is for the developer of the server
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING text = `set_data needs a structure; use set_table for an internal table` ##NO_TEXT.
    ENDIF.
    structured_content = json.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~set_table.
    IF name IS INITIAL.
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING text = `set_table needs a name for the member that holds the rows` ##NO_TEXT.
    ENDIF.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_json( name  = name
                    value = zcl_xmcp_json=>from_data( source  = rows
                                                      options = options ) ).
    structured_content = json.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~set_json.
    IF json IS NOT BOUND OR json->kind( ) <> zif_xmcp_json=>c_kind-object.
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING text = `set_json needs a JSON object` ##NO_TEXT.
    ENDIF.
    structured_content = json.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~add_document.
    APPEND VALUE #( kind      = zif_xmcp_content=>c_kind-document
                    text      = text
                    mime_type = mime_type
                    uri       = uri ) TO blocks.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~add_binary.
    APPEND VALUE #( kind      = zif_xmcp_content=>c_kind-binary
                    bytes     = bytes
                    mime_type = mime_type
                    uri       = uri ) TO blocks.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~add_image.
    APPEND VALUE #( kind      = zif_xmcp_content=>c_kind-image
                    bytes     = bytes
                    mime_type = mime_type ) TO blocks.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~add_link.
    APPEND VALUE #( kind        = zif_xmcp_content=>c_kind-link
                    uri         = uri
                    name        = name
                    description = description
                    mime_type   = mime_type ) TO blocks.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_result~fail.
    " The exception behind an internal error stays: the error exit of a
    " server may call this method to set its own text
    CLEAR: blocks, structured_content.
    failed = abap_true.
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    text = text ) TO blocks.
    result = me.
  ENDMETHOD.

ENDCLASS.
