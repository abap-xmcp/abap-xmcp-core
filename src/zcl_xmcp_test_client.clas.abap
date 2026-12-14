"! <p class="shorttext synchronized" lang="en">XMCP: Client for unit tests of a server</p>
"! Calls a server class directly, without HTTP, protocol and registry, on
"! the same path as a real request: definition, validation, exits, error
"! handling. Arguments are given as JSON text.
CLASS zcl_xmcp_test_client DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    CLASS-METHODS for_server
      IMPORTING server        TYPE REF TO zif_xmcp_server
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_test_client.

    "! Sets what the server sees as context of the following requests;
    "! returns this client
    METHODS with_context
      IMPORTING values        TYPE zcl_xmcp_context=>ty_values
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_test_client.

    "! What the server declared
    METHODS definition
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_definition.

    "! Calls a tool. When the tool declares an output schema, the returned
    "! data is checked against it.
    "! @parameter arguments | JSON object as text, for example <em>{"orderId":"4711"}</em>
    "! @raising zcx_xmcp_error | Unknown tool, refused user, arguments that
    "! are not JSON, or data that does not match the output schema
    METHODS call_tool
      IMPORTING name          TYPE string
                arguments     TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_result
      RAISING   zcx_xmcp_error.

    METHODS get_prompt
      IMPORTING name          TYPE string
                arguments     TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_prompt_result
      RAISING   zcx_xmcp_error.

    METHODS read_resource
      IMPORTING uri           TYPE string
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_resource_result
      RAISING   zcx_xmcp_error.

    "! Asks for the value help of a prompt argument or of a variable of a
    "! resource template
    METHODS complete
      IMPORTING prompt        TYPE string OPTIONAL
                uri_template  TYPE string OPTIONAL
                argument      TYPE string
                prefix        TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_completion
      RAISING   zcx_xmcp_error.

  PRIVATE SECTION.
    DATA server TYPE REF TO zif_xmcp_server.
    DATA context TYPE REF TO zif_xmcp_context.

    CLASS-METHODS parse
      IMPORTING arguments     TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS constructor
      IMPORTING server TYPE REF TO zif_xmcp_server.

ENDCLASS.


CLASS zcl_xmcp_test_client IMPLEMENTATION.

  METHOD for_server.
    result = NEW #( server ).
  ENDMETHOD.

  METHOD constructor.
    me->server = server.
  ENDMETHOD.

  METHOD with_context.
    context = NEW zcl_xmcp_context( values ).
    result = me.
  ENDMETHOD.

  METHOD definition.
    result = server->definition( ).
  ENDMETHOD.

  METHOD call_tool.
    result = server->run_tool( name      = name
                               arguments = parse( arguments )
                               context   = context ).
    IF result->is_error( ) = abap_true.
      RETURN.
    ENDIF.
    DATA(output) = server->definition( )->tool( name )->output_schema( ).
    IF output IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        output->validate( result->structured( ) ).
      CATCH zcx_xmcp_error INTO DATA(violation).
        " English by design: the text is for the developer of the server
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |Tool "{ name }" returned data that does not match its output schema: { violation->text }|
                    previous = violation ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

  METHOD get_prompt.
    result = server->run_prompt( name      = name
                                 arguments = parse( arguments )
                                 context   = context ).
  ENDMETHOD.

  METHOD read_resource.
    result = server->run_resource( uri     = uri
                                   context = context ).
  ENDMETHOD.

  METHOD complete.
    result = server->run_completion( prompt       = prompt
                                     uri_template = uri_template
                                     argument     = argument
                                     prefix       = prefix
                                     context      = context ).
  ENDMETHOD.

  METHOD parse.
    IF arguments IS INITIAL.
      result = zcl_xmcp_json=>new_object( ).
    ELSE.
      result = zcl_xmcp_json=>parse( arguments ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
