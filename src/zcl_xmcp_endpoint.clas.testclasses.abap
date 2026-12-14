*"* use this source file for your ABAP unit test classes

"! A server with every kind of offer
CLASS ltd_shop DEFINITION INHERITING FROM zcl_xmcp_server FINAL FOR TESTING.

  PUBLIC SECTION.
    DATA refuse_user TYPE abap_bool.

  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS call_tool REDEFINITION.
    METHODS read_resource REDEFINITION.
    METHODS check_authorization REDEFINITION.

ENDCLASS.


CLASS ltd_shop IMPLEMENTATION.

  METHOD define.
    server->set_title( `Shop` )->set_version( `2.1` )->set_instructions( `Start with find.` )->set_cache( 60 ).

    DATA(tool) = server->add_tool( name        = `find`
                                   description = `Finds articles.` ).
    tool->set_title( `Find` )->read_only( )->open_world( abap_false ).
    tool->input( )->add_string( name     = `text`
                                required = abap_true ).
    tool->output( )->add_integer( name     = `count`
                                  required = abap_true ).

    server->add_tool( name        = `whoami`
                      description = `Tells who calls.` ).
    server->add_tool( name        = `files`
                      description = `Returns documents.` ).
    server->add_tool( name        = `broken`
                      description = `Breaks its output schema.`
      )->output( )->add_string( name     = `id`
                                required = abap_true ).

    server->add_prompt( name        = `greet`
                        description = `Greets somebody.`
      )->add_argument( name        = `name`
                       description = `Who is greeted`
                       required    = abap_true
      )->add_argument( name        = `tone`
                       description = `How it sounds`
                       values      = `formal,friendly`
      )->user_text( `Greet {{name}}.` ).

    server->add_resource( uri       = `xmcp://shop/guide`
                          name      = `Guide`
                          mime_type = `text/markdown` )->set_text( `# Guide` ).
    server->add_resource_template( uri_template = `xmcp://shop/articles/{id}`
                                   name         = `Article`
                                   mime_type    = `application/json` ).
    server->add_resource_template( uri_template = `xmcp://shop/images/{id}`
                                   name         = `Image`
                                   mime_type    = `image/png` ).
  ENDMETHOD.

  METHOD call_tool.
    DATA bytes TYPE xstring.
    bytes = 'FFD8'.

    CASE call->name( ).
      WHEN `find`.
        IF call->get( `text` )->as_string( ) = `nothing`.
          result->fail( `No article found` ).
          RETURN.
        ENDIF.
        result->set_text( `Found 2 articles` ).
        result->set_json( zcl_xmcp_json=>new_object( )->put_number( name  = `count`
                                                                    value = 2 ) ).
      WHEN `whoami`.
        result->set_text( |{ context( )->user( ) }, { context( )->language( ) }, { context( )->client_name( ) } { context( )->client_version( ) }, | &&
                          |{ context( )->protocol_revision( ) }, { context( )->server_area( ) }/{ context( )->server_name( ) }| ).
      WHEN `files`.
        result->add_document( text      = `a;b`
                              mime_type = `text/csv` ).
        result->add_binary( bytes     = bytes
                            mime_type = `application/pdf`
                            uri       = `xmcp://shop/files/1` ).
        result->add_image( bytes     = bytes
                           mime_type = `image/png` ).
        result->add_link( uri  = `xmcp://shop/guide`
                          name = `Guide` ).
      WHEN `broken`.
        result->set_json( zcl_xmcp_json=>new_object( )->put_number( name  = `other`
                                                                    value = 1 ) ).
    ENDCASE.
  ENDMETHOD.

  METHOD read_resource.
    DATA bytes TYPE xstring.
    bytes = 'FFD8'.

    CASE request->template( ).
      WHEN `xmcp://shop/articles/{id}`.
        IF request->get( `id` )->as_string( ) <> `0`.
          result->set_text( |Article { request->get( `id` )->as_string( ) }| ).
        ENDIF.
      WHEN `xmcp://shop/images/{id}`.
        result->set_binary( bytes ).
    ENDCASE.
  ENDMETHOD.

  METHOD check_authorization.
    IF refuse_user = abap_true.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = `Not allowed`
                  category = zcx_xmcp_error=>c_category-forbidden.
    ENDIF.
  ENDMETHOD.

ENDCLASS.


"! A server that offers one tool and nothing else
CLASS ltd_bare DEFINITION INHERITING FROM zcl_xmcp_server FINAL FOR TESTING.

  PROTECTED SECTION.
    METHODS define REDEFINITION.

ENDCLASS.


CLASS ltd_bare IMPLEMENTATION.

  METHOD define.
    server->add_tool( name        = `noop`
                      description = `Does nothing.` ).
  ENDMETHOD.

ENDCLASS.


CLASS ltc_endpoint DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS c_revision TYPE string VALUE `2026-07-28`.

    DATA shop TYPE REF TO ltd_shop.
    DATA server TYPE REF TO zif_xmcp_server.
    DATA request TYPE zif_xmcp_protocol=>ty_request.
    DATA response TYPE zif_xmcp_protocol=>ty_response.
    DATA answer TYPE REF TO zif_xmcp_json.

    METHODS setup.

    "! Builds a correct request; a test may change it before it is sent
    METHODS prepare
      IMPORTING method TYPE string
                params TYPE string DEFAULT `{}`
                name   TYPE string OPTIONAL
      RAISING   zcx_xmcp_error.

    METHODS send
      RAISING zcx_xmcp_error.

    METHODS call
      IMPORTING method TYPE string
                params TYPE string DEFAULT `{}`
                name   TYPE string OPTIONAL
      RAISING   zcx_xmcp_error.

    METHODS set_header
      IMPORTING name  TYPE string
                value TYPE string.

    METHODS text_at
      IMPORTING path          TYPE string
      RETURNING VALUE(result) TYPE string.

    METHODS assert_text
      IMPORTING path     TYPE string
                expected TYPE string.

    METHODS assert_error
      IMPORTING code   TYPE i
                status TYPE i DEFAULT 400.

    METHODS refuses_get FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_broken_json FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_batch FOR TESTING RAISING zcx_xmcp_error.
    METHODS accepts_notification FOR TESTING RAISING zcx_xmcp_error.
    METHODS answers_old_handshake FOR TESTING RAISING zcx_xmcp_error.
    METHODS needs_revision_in_meta FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_other_revision FOR TESTING RAISING zcx_xmcp_error.
    METHODS needs_capabilities_in_meta FOR TESTING RAISING zcx_xmcp_error.
    METHODS needs_revision_header FOR TESTING RAISING zcx_xmcp_error.
    METHODS needs_matching_method_header FOR TESTING RAISING zcx_xmcp_error.
    METHODS needs_matching_name_header FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_encoded_name_header FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_unknown_method FOR TESTING RAISING zcx_xmcp_error.
    METHODS echoes_text_id FOR TESTING RAISING zcx_xmcp_error.
    METHODS discovers_server FOR TESTING RAISING zcx_xmcp_error.
    METHODS lists_tools FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_cursor FOR TESTING RAISING zcx_xmcp_error.
    METHODS calls_tool FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_tool_failure FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_wrong_arguments FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_unknown_tool FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_arguments_as_list FOR TESTING RAISING zcx_xmcp_error.
    METHODS guards_output_schema FOR TESTING RAISING zcx_xmcp_error.
    METHODS shapes_documents FOR TESTING RAISING zcx_xmcp_error.
    METHODS passes_context FOR TESTING RAISING zcx_xmcp_error.
    METHODS lists_prompts FOR TESTING RAISING zcx_xmcp_error.
    METHODS gets_prompt FOR TESTING RAISING zcx_xmcp_error.
    METHODS needs_prompt_argument FOR TESTING RAISING zcx_xmcp_error.
    METHODS lists_resources FOR TESTING RAISING zcx_xmcp_error.
    METHODS lists_templates FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_text_resource FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_binary_resource FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_missing_resource FOR TESTING RAISING zcx_xmcp_error.
    METHODS completes_prompt_argument FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_unknown_reference FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_user FOR TESTING RAISING zcx_xmcp_error.
    METHODS hides_features_not_offered FOR TESTING RAISING zcx_xmcp_error.
    METHODS fills_user_from_logon FOR TESTING RAISING zcx_xmcp_error.

ENDCLASS.


CLASS ltc_endpoint IMPLEMENTATION.

  METHOD setup.
    shop = NEW #( ).
    server = shop.
  ENDMETHOD.

  METHOD prepare.
    DATA(message) = zcl_xmcp_json=>new_object( ).
    message->put_string( name  = `jsonrpc`
                         value = `2.0` ).
    message->put_number( name  = `id`
                         value = 7 ).
    message->put_string( name  = `method`
                         value = method ).
    DATA(parameters) = zcl_xmcp_json=>parse( params ).
    DATA(meta) = parameters->put_object( `_meta` ).
    meta->put_string( name  = `io.modelcontextprotocol/protocolVersion`
                      value = c_revision ).
    meta->put_object( `io.modelcontextprotocol/clientCapabilities` ).
    meta->put_object( `io.modelcontextprotocol/clientInfo` )->put_string( name  = `name`
                                                                          value = `Tester`
      )->put_string( name  = `version`
                     value = `1.2` ).
    message->put_json( name  = `params`
                       value = parameters ).

    CLEAR request.
    request-method = `POST`.
    request-path = `/demo/shop`.
    request-body = message->to_string( ).
    set_header( name  = `Content-Type`
                value = `application/json` ).
    set_header( name  = `mcp-protocol-version`
                value = c_revision ).
    set_header( name  = `Mcp-Method`
                value = method ).
    IF name IS NOT INITIAL.
      set_header( name  = `Mcp-Name`
                  value = name ).
    ENDIF.
  ENDMETHOD.

  METHOD send.
    response = zcl_xmcp_endpoint=>handle( request = request
                                          server  = server
                                          session = VALUE #( user        = `TESTER`
                                                             language    = `en`
                                                             server_area = `demo`
                                                             server_name = `shop` ) ).
    " Holds for every answer: a body is never left to the guess of a browser
    DATA(sniffing) = VALUE string( ).
    LOOP AT response-headers ASSIGNING FIELD-SYMBOL(<header>) WHERE name = `X-Content-Type-Options`.
      sniffing = sniffing && <header>-value.
    ENDLOOP.
    IF response-body IS INITIAL.
      cl_abap_unit_assert=>assert_initial( sniffing ).
      answer = zcl_xmcp_json=>missing( ).
    ELSE.
      cl_abap_unit_assert=>assert_equals( exp = `nosniff`
                                          act = sniffing ).
      answer = zcl_xmcp_json=>parse( response-body ).
    ENDIF.
  ENDMETHOD.

  METHOD call.
    prepare( method = method
             params = params
             name   = name ).
    send( ).
  ENDMETHOD.

  METHOD set_header.
    DELETE request-headers WHERE name = name.
    APPEND VALUE #( name  = name
                    value = value ) TO request-headers.
  ENDMETHOD.

  METHOD text_at.
    result = answer->get( path )->as_string( ).
  ENDMETHOD.

  METHOD assert_text.
    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = text_at( path )
                                        msg = path ).
  ENDMETHOD.

  METHOD assert_error.
    cl_abap_unit_assert=>assert_equals( exp = code
                                        act = answer->get( `error/code` )->as_integer( )
                                        msg = response-body ).
    cl_abap_unit_assert=>assert_equals( exp = status
                                        act = response-status ).
    cl_abap_unit_assert=>assert_false( answer->get( `result` )->exists( ) ).
  ENDMETHOD.

  METHOD refuses_get.
    prepare( `server/discover` ).
    request-method = `GET`.
    send( ).
    cl_abap_unit_assert=>assert_equals( exp = 405
                                        act = response-status ).
    cl_abap_unit_assert=>assert_initial( response-body ).
    cl_abap_unit_assert=>assert_equals( exp = `POST`
                                        act = response-headers[ name = `Allow` ]-value ).
  ENDMETHOD.

  METHOD refuses_broken_json.
    prepare( `server/discover` ).
    request-body = `{"jsonrpc":`.
    send( ).
    assert_error( -32700 ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-null
                                        act = answer->get( `id` )->kind( ) ).
  ENDMETHOD.

  METHOD refuses_batch.
    prepare( `server/discover` ).
    request-body = |[{ request-body }]|.
    send( ).
    assert_error( -32600 ).
  ENDMETHOD.

  METHOD accepts_notification.
    prepare( `server/discover` ).
    request-body = `{"jsonrpc":"2.0","method":"notifications/cancelled"}`.
    send( ).
    cl_abap_unit_assert=>assert_equals( exp = 202
                                        act = response-status ).
    cl_abap_unit_assert=>assert_initial( response-body ).
  ENDMETHOD.

  METHOD answers_old_handshake.
    CLEAR request.
    request-method = `POST`.
    request-body = `{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25"}}`.
    send( ).
    assert_error( -32022 ).
    assert_text( path     = `error/data/supported/0`
                 expected = c_revision ).
    assert_text( path     = `error/data/requested`
                 expected = `2025-11-25` ).
  ENDMETHOD.

  METHOD needs_revision_in_meta.
    prepare( `server/discover` ).
    request-body = `{"jsonrpc":"2.0","id":1,"method":"server/discover","params":{"_meta":{}}}`.
    send( ).
    assert_error( -32602 ).
  ENDMETHOD.

  METHOD refuses_other_revision.
    prepare( `server/discover` ).
    request-body = replace( val  = request-body
                            sub  = c_revision
                            with = `2031-01-01` ).
    set_header( name  = `mcp-protocol-version`
                value = `2031-01-01` ).
    send( ).
    assert_error( -32022 ).
    assert_text( path     = `error/data/requested`
                 expected = `2031-01-01` ).
  ENDMETHOD.

  METHOD needs_capabilities_in_meta.
    prepare( `server/discover` ).
    request-body = replace( val  = request-body
                            sub  = `clientCapabilities`
                            with = `somethingElse` ).
    send( ).
    assert_error( -32602 ).
  ENDMETHOD.

  METHOD needs_revision_header.
    prepare( `server/discover` ).
    DELETE request-headers WHERE name = `mcp-protocol-version`.
    send( ).
    assert_error( -32020 ).
  ENDMETHOD.

  METHOD needs_matching_method_header.
    prepare( `server/discover` ).
    set_header( name  = `Mcp-Method`
                value = `tools/list` ).
    send( ).
    assert_error( -32020 ).
  ENDMETHOD.

  METHOD needs_matching_name_header.
    call( method = `tools/call`
          params = `{"name":"find","arguments":{"text":"pen"}}`
          name   = `whoami` ).
    assert_error( -32020 ).

    call( method = `tools/call`
          params = `{"name":"find","arguments":{"text":"pen"}}` ).
    assert_error( -32020 ).
  ENDMETHOD.

  METHOD reads_encoded_name_header.
    " xmcp://shop/guide in the form a client uses for values outside plain ASCII
    call( method = `resources/read`
          params = `{"uri":"xmcp://shop/guide"}`
          name   = |=?base64?{ zcl_xmcp_platform_text=>base64_encode( zcl_xmcp_platform_text=>string_to_utf8( `xmcp://shop/guide` ) ) }?=| ).
    assert_text( path     = `result/contents/0/text`
                 expected = `# Guide` ).
  ENDMETHOD.

  METHOD refuses_unknown_method.
    call( `ping` ).
    assert_error( code   = -32601
                  status = 404 ).
  ENDMETHOD.

  METHOD echoes_text_id.
    prepare( `server/discover` ).
    request-body = replace( val  = request-body
                            sub  = `"id":7`
                            with = `"id":"a-1"` ).
    send( ).
    assert_text( path     = `id`
                 expected = `a-1` ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-string
                                        act = answer->get( `id` )->kind( ) ).
  ENDMETHOD.

  METHOD discovers_server.
    call( `server/discover` ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = response-status ).
    cl_abap_unit_assert=>assert_equals( exp = `application/json`
                                        act = response-headers[ name = `Content-Type` ]-value ).
    assert_text( path     = `jsonrpc`
                 expected = `2.0` ).
    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = answer->get( `id` )->as_integer( ) ).
    assert_text( path     = `result/resultType`
                 expected = `complete` ).
    assert_text( path     = `result/supportedVersions/0`
                 expected = c_revision ).
    cl_abap_unit_assert=>assert_true( answer->get( `result/capabilities/tools` )->exists( ) ).
    cl_abap_unit_assert=>assert_true( answer->get( `result/capabilities/prompts` )->exists( ) ).
    cl_abap_unit_assert=>assert_true( answer->get( `result/capabilities/resources` )->exists( ) ).
    cl_abap_unit_assert=>assert_true( answer->get( `result/capabilities/completions` )->exists( ) ).
    assert_text( path     = `result/_meta/io.modelcontextprotocol~1serverInfo/name`
                 expected = `shop` ).
    assert_text( path     = `result/_meta/io.modelcontextprotocol~1serverInfo/title`
                 expected = `Shop` ).
    assert_text( path     = `result/_meta/io.modelcontextprotocol~1serverInfo/version`
                 expected = `2.1` ).
    assert_text( path     = `result/instructions`
                 expected = `Start with find.` ).
    cl_abap_unit_assert=>assert_equals( exp = 60000
                                        act = answer->get( `result/ttlMs` )->as_integer( ) ).
    assert_text( path     = `result/cacheScope`
                 expected = `private` ).
  ENDMETHOD.

  METHOD lists_tools.
    call( `tools/list` ).
    assert_text( path     = `result/resultType`
                 expected = `complete` ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( answer->get( `result/tools` )->items( ) ) ).
    assert_text( path     = `result/tools/0/name`
                 expected = `find` ).
    assert_text( path     = `result/tools/0/title`
                 expected = `Find` ).
    assert_text( path     = `result/tools/0/description`
                 expected = `Finds articles.` ).
    assert_text( path     = `result/tools/0/inputSchema/type`
                 expected = `object` ).
    assert_text( path     = `result/tools/0/inputSchema/properties/text/type`
                 expected = `string` ).
    assert_text( path     = `result/tools/0/outputSchema/properties/count/type`
                 expected = `integer` ).
    assert_text( path     = `result/tools/0/annotations/readOnlyHint`
                 expected = `true` ).
    assert_text( path     = `result/tools/0/annotations/openWorldHint`
                 expected = `false` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/tools/0/annotations/destructiveHint` )->exists( ) ).
    assert_text( path     = `result/tools/1/inputSchema/type`
                 expected = `object` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/tools/1/annotations` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/tools/1/outputSchema` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/nextCursor` )->exists( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 60000
                                        act = answer->get( `result/ttlMs` )->as_integer( ) ).
  ENDMETHOD.

  METHOD refuses_cursor.
    call( method = `tools/list`
          params = `{"cursor":"abc"}` ).
    assert_error( -32602 ).
  ENDMETHOD.

  METHOD calls_tool.
    call( method = `tools/call`
          params = `{"name":"find","arguments":{"text":"pen"}}`
          name   = `find` ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = response-status ).
    assert_text( path     = `result/resultType`
                 expected = `complete` ).
    assert_text( path     = `result/isError`
                 expected = `false` ).
    assert_text( path     = `result/content/0/type`
                 expected = `text` ).
    assert_text( path     = `result/content/0/text`
                 expected = `Found 2 articles` ).
    assert_text( path     = `result/content/1/text`
                 expected = `{"count":2}` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = answer->get( `result/structuredContent/count` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/ttlMs` )->exists( ) ).
  ENDMETHOD.

  METHOD reports_tool_failure.
    call( method = `tools/call`
          params = `{"name":"find","arguments":{"text":"nothing"}}`
          name   = `find` ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = response-status ).
    assert_text( path     = `result/isError`
                 expected = `true` ).
    assert_text( path     = `result/content/0/text`
                 expected = `No article found` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/structuredContent` )->exists( ) ).
  ENDMETHOD.

  METHOD reports_wrong_arguments.
    " Arguments that break the input schema are for the model to correct
    call( method = `tools/call`
          params = `{"name":"find","arguments":{}}`
          name   = `find` ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = response-status ).
    assert_text( path     = `result/isError`
                 expected = `true` ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*text is required*`
                                         act = text_at( `result/content/0/text` ) ).
  ENDMETHOD.

  METHOD refuses_unknown_tool.
    call( method = `tools/call`
          params = `{"name":"nope"}`
          name   = `nope` ).
    assert_error( -32602 ).
    assert_text( path     = `error/message`
                 expected = `Unknown tool: nope` ).
  ENDMETHOD.

  METHOD refuses_arguments_as_list.
    call( method = `tools/call`
          params = `{"name":"find","arguments":[1]}`
          name   = `find` ).
    assert_error( -32602 ).
  ENDMETHOD.

  METHOD guards_output_schema.
    call( method = `tools/call`
          params = `{"name":"broken"}`
          name   = `broken` ).
    assert_text( path     = `result/isError`
                 expected = `true` ).
    assert_text( path     = `result/content/0/text`
                 expected = `The tool failed because of an internal error` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/structuredContent` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/content/1` )->exists( ) ).
  ENDMETHOD.

  METHOD shapes_documents.
    call( method = `tools/call`
          params = `{"name":"files"}`
          name   = `files` ).
    assert_text( path     = `result/content/0/type`
                 expected = `resource` ).
    assert_text( path     = `result/content/0/resource/uri`
                 expected = `xmcp://content/1` ).
    assert_text( path     = `result/content/0/resource/mimeType`
                 expected = `text/csv` ).
    assert_text( path     = `result/content/0/resource/text`
                 expected = `a;b` ).
    assert_text( path     = `result/content/1/resource/uri`
                 expected = `xmcp://shop/files/1` ).
    assert_text( path     = `result/content/1/resource/blob`
                 expected = `/9g=` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/content/1/resource/text` )->exists( ) ).
    assert_text( path     = `result/content/2/type`
                 expected = `image` ).
    assert_text( path     = `result/content/2/data`
                 expected = `/9g=` ).
    assert_text( path     = `result/content/2/mimeType`
                 expected = `image/png` ).
    assert_text( path     = `result/content/3/type`
                 expected = `resource_link` ).
    assert_text( path     = `result/content/3/uri`
                 expected = `xmcp://shop/guide` ).
    assert_text( path     = `result/content/3/name`
                 expected = `Guide` ).
  ENDMETHOD.

  METHOD passes_context.
    call( method = `tools/call`
          params = `{"name":"whoami"}`
          name   = `whoami` ).
    assert_text( path     = `result/content/0/text`
                 expected = `TESTER, en, Tester 1.2, 2026-07-28, demo/shop` ).
  ENDMETHOD.

  METHOD lists_prompts.
    call( `prompts/list` ).
    assert_text( path     = `result/prompts/0/name`
                 expected = `greet` ).
    assert_text( path     = `result/prompts/0/description`
                 expected = `Greets somebody.` ).
    assert_text( path     = `result/prompts/0/arguments/0/name`
                 expected = `name` ).
    assert_text( path     = `result/prompts/0/arguments/0/required`
                 expected = `true` ).
    assert_text( path     = `result/prompts/0/arguments/1/required`
                 expected = `false` ).
    assert_text( path     = `result/cacheScope`
                 expected = `private` ).
  ENDMETHOD.

  METHOD gets_prompt.
    call( method = `prompts/get`
          params = `{"name":"greet","arguments":{"name":"Ada"}}`
          name   = `greet` ).
    assert_text( path     = `result/resultType`
                 expected = `complete` ).
    assert_text( path     = `result/messages/0/role`
                 expected = `user` ).
    assert_text( path     = `result/messages/0/content/type`
                 expected = `text` ).
    assert_text( path     = `result/messages/0/content/text`
                 expected = `Greet Ada.` ).
  ENDMETHOD.

  METHOD needs_prompt_argument.
    call( method = `prompts/get`
          params = `{"name":"greet"}`
          name   = `greet` ).
    assert_error( -32602 ).
    assert_text( path     = `error/message`
                 expected = `Argument "name" of prompt "greet" is required` ).
  ENDMETHOD.

  METHOD lists_resources.
    call( `resources/list` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( answer->get( `result/resources` )->items( ) ) ).
    assert_text( path     = `result/resources/0/uri`
                 expected = `xmcp://shop/guide` ).
    assert_text( path     = `result/resources/0/name`
                 expected = `Guide` ).
    assert_text( path     = `result/resources/0/mimeType`
                 expected = `text/markdown` ).
  ENDMETHOD.

  METHOD lists_templates.
    call( `resources/templates/list` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( answer->get( `result/resourceTemplates` )->items( ) ) ).
    assert_text( path     = `result/resourceTemplates/0/uriTemplate`
                 expected = `xmcp://shop/articles/{id}` ).
    assert_text( path     = `result/resourceTemplates/1/name`
                 expected = `Image` ).
  ENDMETHOD.

  METHOD reads_text_resource.
    call( method = `resources/read`
          params = `{"uri":"xmcp://shop/articles/42"}`
          name   = `xmcp://shop/articles/42` ).
    assert_text( path     = `result/contents/0/uri`
                 expected = `xmcp://shop/articles/42` ).
    assert_text( path     = `result/contents/0/mimeType`
                 expected = `application/json` ).
    assert_text( path     = `result/contents/0/text`
                 expected = `Article 42` ).
    cl_abap_unit_assert=>assert_equals( exp = 60000
                                        act = answer->get( `result/ttlMs` )->as_integer( ) ).
  ENDMETHOD.

  METHOD reads_binary_resource.
    call( method = `resources/read`
          params = `{"uri":"xmcp://shop/images/1"}`
          name   = `xmcp://shop/images/1` ).
    assert_text( path     = `result/contents/0/blob`
                 expected = `/9g=` ).
    assert_text( path     = `result/contents/0/mimeType`
                 expected = `image/png` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/contents/0/text` )->exists( ) ).
  ENDMETHOD.

  METHOD reports_missing_resource.
    call( method = `resources/read`
          params = `{"uri":"xmcp://shop/articles/0"}`
          name   = `xmcp://shop/articles/0` ).
    assert_error( -32602 ).
    assert_text( path     = `error/message`
                 expected = `Resource not found` ).
    assert_text( path     = `error/data/uri`
                 expected = `xmcp://shop/articles/0` ).

    call( method = `resources/read`
          params = `{"uri":"other://thing"}`
          name   = `other://thing` ).
    assert_error( -32602 ).
    assert_text( path     = `error/data/uri`
                 expected = `other://thing` ).
  ENDMETHOD.

  METHOD completes_prompt_argument.
    call( method = `completion/complete`
          params = `{"ref":{"type":"ref/prompt","name":"greet"},"argument":{"name":"tone","value":"fo"}}` ).
    assert_text( path     = `result/resultType`
                 expected = `complete` ).
    assert_text( path     = `result/completion/values/0`
                 expected = `formal` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = answer->get( `result/completion/total` )->as_integer( ) ).
    assert_text( path     = `result/completion/hasMore`
                 expected = `false` ).

    call( method = `completion/complete`
          params = `{"ref":{"type":"ref/resource","uri":"xmcp://shop/articles/{id}"},"argument":{"name":"id","value":""}}` ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = answer->get( `result/completion/total` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-array
                                        act = answer->get( `result/completion/values` )->kind( ) ).
  ENDMETHOD.

  METHOD refuses_unknown_reference.
    call( method = `completion/complete`
          params = `{"ref":{"type":"ref/tool","name":"find"},"argument":{"name":"text","value":""}}` ).
    assert_error( -32602 ).

    call( method = `completion/complete`
          params = `{"ref":{"type":"ref/prompt","name":"greet"}}` ).
    assert_error( -32602 ).
  ENDMETHOD.

  METHOD refuses_user.
    shop->refuse_user = abap_true.
    call( method = `tools/call`
          params = `{"name":"whoami"}`
          name   = `whoami` ).
    assert_error( code   = -32600
                  status = 403 ).
    assert_text( path     = `error/message`
                 expected = `Not allowed` ).
  ENDMETHOD.

  METHOD hides_features_not_offered.
    server = NEW ltd_bare( ).
    call( `server/discover` ).
    cl_abap_unit_assert=>assert_true( answer->get( `result/capabilities/tools` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/capabilities/prompts` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/capabilities/completions` )->exists( ) ).
    assert_text( path     = `result/_meta/io.modelcontextprotocol~1serverInfo/version`
                 expected = `0.0.0` ).
    cl_abap_unit_assert=>assert_false( answer->get( `result/instructions` )->exists( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = answer->get( `result/ttlMs` )->as_integer( -1 ) ).

    call( `prompts/list` ).
    assert_error( code   = -32601
                  status = 404 ).
    call( `resources/list` ).
    assert_error( code   = -32601
                  status = 404 ).
  ENDMETHOD.

  METHOD fills_user_from_logon.
    prepare( method = `tools/call`
             params = `{"name":"whoami"}`
             name   = `whoami` ).
    response = zcl_xmcp_endpoint=>handle( request = request
                                          server  = server ).
    answer = zcl_xmcp_json=>parse( response-body ).
    cl_abap_unit_assert=>assert_char_cp( exp = |{ zcl_xmcp_platform_session=>user( ) }, { zcl_xmcp_platform_session=>language( ) }, *|
                                         act = text_at( `result/content/0/text` ) ).
    cl_abap_unit_assert=>assert_not_initial( zcl_xmcp_platform_session=>user( ) ).
    cl_abap_unit_assert=>assert_not_initial( zcl_xmcp_platform_session=>language( ) ).
  ENDMETHOD.

ENDCLASS.
