"! <p class="shorttext synchronized" lang="en">XMCP: Protocol revision 2026-07-28</p>
"! Stateless revision: no handshake and no session. Every request names the
"! revision and the client in params._meta; the HTTP headers repeat revision,
"! method and name. Every answer is one JSON document (no event stream).
"! One instance answers one message.
CLASS zcl_xmcp_protocol_2026_07 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_protocol.

    CONSTANTS:
      "! JSON-RPC error codes of this revision
      BEGIN OF c_code,
        parse_error         TYPE i VALUE -32700,
        invalid_request     TYPE i VALUE -32600,
        method_not_found    TYPE i VALUE -32601,
        invalid_params      TYPE i VALUE -32602,
        internal_error      TYPE i VALUE -32603,
        header_mismatch     TYPE i VALUE -32020,
        unsupported_version TYPE i VALUE -32022,
      END OF c_code.

  PRIVATE SECTION.
    CONSTANTS:
      "! Paths below params._meta; ~1 stands for the slash in the member name
      BEGIN OF c_meta_path,
        protocol_version    TYPE string VALUE `io.modelcontextprotocol~1protocolVersion`,
        client_capabilities TYPE string VALUE `io.modelcontextprotocol~1clientCapabilities`,
        client_name         TYPE string VALUE `io.modelcontextprotocol~1clientInfo/name`,
        client_version      TYPE string VALUE `io.modelcontextprotocol~1clientInfo/version`,
      END OF c_meta_path.

    CONSTANTS c_server_info TYPE string VALUE `io.modelcontextprotocol/serverInfo`.
    CONSTANTS c_max_completions TYPE i VALUE 100.

    DATA server TYPE REF TO zif_xmcp_server.
    DATA definition TYPE REF TO zcl_xmcp_definition.
    DATA context TYPE REF TO zif_xmcp_context.
    DATA session TYPE zif_xmcp_protocol=>ty_session.
    DATA headers TYPE zif_xmcp_protocol=>ty_headers.
    DATA supported TYPE zif_xmcp_protocol=>ty_revisions.
    DATA request_id TYPE REF TO zif_xmcp_json.
    DATA asked_uri TYPE string.

    "! The answer that refuses a request before it reaches the server;
    "! initial when the request may pass
    METHODS refusal
      IMPORTING method        TYPE string
                params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    "! @parameter result | Unbound when this server does not offer the method
    METHODS dispatch
      IMPORTING method        TYPE string
                params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS discover
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS list_tools
      IMPORTING params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS call_tool
      IMPORTING params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS list_prompts
      IMPORTING params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS get_prompt
      IMPORTING params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS list_resources
      IMPORTING params        TYPE REF TO zif_xmcp_json
                templates     TYPE abap_bool
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS read_resource
      IMPORTING params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS complete
      IMPORTING params        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    "! One content block of a tool result or a prompt message
    "! @parameter index | Position in the result, for the URI of an embedded
    "! document that has none
    METHODS block
      IMPORTING content       TYPE zif_xmcp_content=>ty_content
                index         TYPE i
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS new_result
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS add_cache_hints
      IMPORTING target TYPE REF TO zif_xmcp_json.

    METHODS put_text
      IMPORTING target TYPE REF TO zif_xmcp_json
                name   TYPE string
                value  TYPE string.

    METHODS put_hint
      IMPORTING target TYPE REF TO zif_xmcp_json
                name   TYPE string
                hint   TYPE zcl_xmcp_tool=>ty_hint.

    "! The lists are answered in one piece, so no cursor is ever issued
    METHODS refuse_cursor
      IMPORTING params TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS invalid
      IMPORTING text TYPE string
      RAISING   zcx_xmcp_error.

    METHODS new_context
      IMPORTING meta          TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_context.

    "! Value of a request header; the name is not case-sensitive. A value
    "! sent in the form =?base64?...?= is decoded.
    METHODS header
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE string.

    METHODS success
      IMPORTING answer        TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    METHODS failure
      IMPORTING code          TYPE i
                text          TYPE string
                status        TYPE i DEFAULT zif_xmcp_protocol=>c_status-bad_request
                details       TYPE REF TO zif_xmcp_json OPTIONAL
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    METHODS failure_for
      IMPORTING error         TYPE REF TO zcx_xmcp_error
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    METHODS unsupported_version
      IMPORTING requested     TYPE string
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    METHODS reply
      IMPORTING status        TYPE i
                member        TYPE string
                value         TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

ENDCLASS.


CLASS zcl_xmcp_protocol_2026_07 IMPLEMENTATION.

  METHOD zif_xmcp_protocol~revision.
    result = zif_xmcp_version=>c_revision-r_2026_07_28.
  ENDMETHOD.

  METHOD zif_xmcp_protocol~handle.
    me->server = server.
    me->session = session.
    me->headers = headers.
    me->supported = supported.
    request_id = message->get( `id` ).

    IF message->kind( ) <> zif_xmcp_json=>c_kind-object
       OR message->get( `jsonrpc` )->as_string( ) <> `2.0`
       OR message->get( `method` )->kind( ) <> zif_xmcp_json=>c_kind-string.
      " English by design: the texts of this class go to the client
      result = failure( code = c_code-invalid_request
                        text = `The body must be one JSON-RPC 2.0 request or notification` ) ##NO_TEXT.
      RETURN.
    ENDIF.
    IF request_id->exists( ) = abap_false.
      " A notification gets no answer
      result-status = zif_xmcp_protocol=>c_status-accepted.
      RETURN.
    ENDIF.

    DATA(method) = message->get( `method` )->as_string( ).
    DATA(params) = message->get( `params` ).
    result = refusal( method = method
                      params = params ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    TRY.
        definition = server->definition( ).
        context = new_context( params->get( `_meta` ) ).
        DATA(answer) = dispatch( method = method
                                 params = params ).
        IF answer IS BOUND.
          result = success( answer ).
        ELSE.
          result = failure( code   = c_code-method_not_found
                            text   = |Method not found: { method }|
                            status = zif_xmcp_protocol=>c_status-not_found ) ##NO_TEXT.
        ENDIF.
      CATCH zcx_xmcp_error INTO DATA(known).
        result = failure_for( known ).
      CATCH cx_root ##CATCH_ALL.
        result = failure( code   = c_code-internal_error
                          text   = `Internal error`
                          status = zif_xmcp_protocol=>c_status-internal_error ) ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

  METHOD refusal.
    DATA name TYPE string.

    IF method = `initialize`.
      " A client of an older revision starts with a handshake
      result = unsupported_version( params->get( `protocolVersion` )->as_string( ) ).
      RETURN.
    ENDIF.

    DATA(meta) = params->get( `_meta` ).
    DATA(requested) = meta->get( c_meta_path-protocol_version )->as_string( ).
    IF requested IS INITIAL.
      result = failure( code = c_code-invalid_params
                        text = `params._meta["io.modelcontextprotocol/protocolVersion"] is required` ) ##NO_TEXT.
      RETURN.
    ENDIF.
    IF requested <> zif_xmcp_version=>c_revision-r_2026_07_28.
      result = unsupported_version( requested ).
      RETURN.
    ENDIF.
    IF meta->get( c_meta_path-client_capabilities )->kind( ) <> zif_xmcp_json=>c_kind-object.
      result = failure( code = c_code-invalid_params
                        text = `params._meta["io.modelcontextprotocol/clientCapabilities"] is required` ) ##NO_TEXT.
      RETURN.
    ENDIF.

    IF header( `MCP-Protocol-Version` ) <> requested.
      result = failure( code = c_code-header_mismatch
                        text = |Header MCP-Protocol-Version must be { requested }| ) ##NO_TEXT.
      RETURN.
    ENDIF.
    IF header( `Mcp-Method` ) <> method.
      result = failure( code = c_code-header_mismatch
                        text = |Header Mcp-Method must be { method }| ) ##NO_TEXT.
      RETURN.
    ENDIF.

    CASE method.
      WHEN `tools/call` OR `prompts/get`.
        name = params->get( `name` )->as_string( ).
      WHEN `resources/read`.
        name = params->get( `uri` )->as_string( ).
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    IF header( `Mcp-Name` ) <> name.
      result = failure( code = c_code-header_mismatch
                        text = |Header Mcp-Name must be { name }| ) ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD dispatch.
    " A method of a feature the server does not offer is answered like an unknown method
    CASE method.
      WHEN `server/discover`.
        result = discover( ).
      WHEN `tools/list`.
        IF definition->tools IS NOT INITIAL.
          result = list_tools( params ).
        ENDIF.
      WHEN `tools/call`.
        IF definition->tools IS NOT INITIAL.
          result = call_tool( params ).
        ENDIF.
      WHEN `prompts/list`.
        IF definition->prompts IS NOT INITIAL.
          result = list_prompts( params ).
        ENDIF.
      WHEN `prompts/get`.
        IF definition->prompts IS NOT INITIAL.
          result = get_prompt( params ).
        ENDIF.
      WHEN `resources/list`.
        IF definition->resources IS NOT INITIAL.
          result = list_resources( params    = params
                                   templates = abap_false ).
        ENDIF.
      WHEN `resources/templates/list`.
        IF definition->resources IS NOT INITIAL.
          result = list_resources( params    = params
                                   templates = abap_true ).
        ENDIF.
      WHEN `resources/read`.
        IF definition->resources IS NOT INITIAL.
          result = read_resource( params ).
        ENDIF.
      WHEN `completion/complete`.
        IF definition->prompts IS NOT INITIAL OR definition->resources IS NOT INITIAL.
          result = complete( params ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD discover.
    result = new_result( ).
    DATA(versions) = result->put_array( `supportedVersions` ).
    LOOP AT supported INTO DATA(revision).
      versions->add_string( revision ).
    ENDLOOP.

    DATA(capabilities) = result->put_object( `capabilities` ).
    IF definition->tools IS NOT INITIAL.
      capabilities->put_object( `tools` ).
    ENDIF.
    IF definition->prompts IS NOT INITIAL.
      capabilities->put_object( `prompts` ).
    ENDIF.
    IF definition->resources IS NOT INITIAL.
      capabilities->put_object( `resources` ).
    ENDIF.
    IF definition->prompts IS NOT INITIAL OR definition->resources IS NOT INITIAL.
      capabilities->put_object( `completions` ).
    ENDIF.

    DATA(name) = session-server_name.
    IF name IS INITIAL.
      name = `xmcp`.
    ENDIF.
    DATA(version) = definition->version.
    IF version IS INITIAL.
      version = `0.0.0`.
    ENDIF.
    DATA(info) = result->put_object( `_meta` )->put_object( c_server_info ).
    info->put_string( name  = `name`
                      value = name ).
    put_text( target = info
              name   = `title`
              value  = definition->title ).
    info->put_string( name  = `version`
                      value = version ).

    put_text( target = result
              name   = `instructions`
              value  = definition->instructions ).
    add_cache_hints( result ).
  ENDMETHOD.

  METHOD list_tools.
    refuse_cursor( params ).
    result = new_result( ).
    DATA(list) = result->put_array( `tools` ).
    LOOP AT definition->tools INTO DATA(tool).
      DATA(entry) = list->add_object( ).
      entry->put_string( name  = `name`
                         value = tool->name ).
      put_text( target = entry
                name   = `title`
                value  = tool->title ).
      put_text( target = entry
                name   = `description`
                value  = tool->description ).
      entry->put_json( name  = `inputSchema`
                       value = tool->input_schema( )->to_json( ) ).
      DATA(output) = tool->output_schema( ).
      IF output IS BOUND.
        entry->put_json( name  = `outputSchema`
                         value = output->to_json( ) ).
      ENDIF.
      IF tool->read_only_hint <> zcl_xmcp_tool=>c_hint-not_set
         OR tool->destructive_hint <> zcl_xmcp_tool=>c_hint-not_set
         OR tool->idempotent_hint <> zcl_xmcp_tool=>c_hint-not_set
         OR tool->open_world_hint <> zcl_xmcp_tool=>c_hint-not_set.
        DATA(annotations) = entry->put_object( `annotations` ).
        put_hint( target = annotations
                  name   = `readOnlyHint`
                  hint   = tool->read_only_hint ).
        put_hint( target = annotations
                  name   = `destructiveHint`
                  hint   = tool->destructive_hint ).
        put_hint( target = annotations
                  name   = `idempotentHint`
                  hint   = tool->idempotent_hint ).
        put_hint( target = annotations
                  name   = `openWorldHint`
                  hint   = tool->open_world_hint ).
      ENDIF.
    ENDLOOP.
    add_cache_hints( result ).
  ENDMETHOD.

  METHOD call_tool.
    DATA(name) = params->get( `name` ).
    IF name->kind( ) <> zif_xmcp_json=>c_kind-string.
      invalid( `params.name is required` ) ##NO_TEXT.
    ENDIF.
    DATA(arguments) = params->get( `arguments` ).
    IF arguments->exists( ) = abap_true
       AND arguments->kind( ) <> zif_xmcp_json=>c_kind-object
       AND arguments->kind( ) <> zif_xmcp_json=>c_kind-null.
      invalid( `params.arguments must be an object` ) ##NO_TEXT.
    ENDIF.

    DATA(answer) = server->run_tool( name      = name->as_string( )
                                     arguments = arguments
                                     context   = context ).
    DATA(failed) = answer->is_error( ).
    DATA(contents) = answer->content( ).
    DATA(structured) = answer->structured( ).

    IF failed = abap_false.
      " A tool that declares an output schema must keep it; a client relies on it
      DATA(output) = definition->tool( name->as_string( ) )->output_schema( ).
      IF output IS BOUND.
        TRY.
            output->validate( structured ).
          CATCH zcx_xmcp_error.
            failed = abap_true.
            structured = zcl_xmcp_json=>missing( ).
            CLEAR contents.
            APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                            text = `The tool failed because of an internal error` ) TO contents ##NO_TEXT.
        ENDTRY.
      ENDIF.
    ENDIF.

    result = new_result( ).
    DATA(blocks) = result->put_array( `content` ).
    LOOP AT contents ASSIGNING FIELD-SYMBOL(<content>).
      blocks->add_json( block( content = <content>
                               index   = sy-tabix ) ).
    ENDLOOP.
    IF structured->exists( ) = abap_true.
      result->put_json( name  = `structuredContent`
                        value = structured ).
    ENDIF.
    result->put_boolean( name  = `isError`
                         value = failed ).
  ENDMETHOD.

  METHOD list_prompts.
    refuse_cursor( params ).
    result = new_result( ).
    DATA(list) = result->put_array( `prompts` ).
    LOOP AT definition->prompts INTO DATA(prompt).
      DATA(entry) = list->add_object( ).
      entry->put_string( name  = `name`
                         value = prompt->name ).
      put_text( target = entry
                name   = `title`
                value  = prompt->title ).
      put_text( target = entry
                name   = `description`
                value  = prompt->description ).
      IF prompt->arguments IS NOT INITIAL.
        DATA(arguments) = entry->put_array( `arguments` ).
        LOOP AT prompt->arguments ASSIGNING FIELD-SYMBOL(<argument>).
          DATA(argument) = arguments->add_object( ).
          argument->put_string( name  = `name`
                                value = <argument>-name ).
          put_text( target = argument
                    name   = `description`
                    value  = <argument>-description ).
          argument->put_boolean( name  = `required`
                                 value = <argument>-required ).
        ENDLOOP.
      ENDIF.
    ENDLOOP.
    add_cache_hints( result ).
  ENDMETHOD.

  METHOD get_prompt.
    DATA(name) = params->get( `name` ).
    IF name->kind( ) <> zif_xmcp_json=>c_kind-string.
      invalid( `params.name is required` ) ##NO_TEXT.
    ENDIF.
    DATA(arguments) = params->get( `arguments` ).
    IF arguments->exists( ) = abap_true
       AND arguments->kind( ) <> zif_xmcp_json=>c_kind-object
       AND arguments->kind( ) <> zif_xmcp_json=>c_kind-null.
      invalid( `params.arguments must be an object` ) ##NO_TEXT.
    ENDIF.

    DATA(answer) = server->run_prompt( name      = name->as_string( )
                                       arguments = arguments
                                       context   = context ).
    result = new_result( ).
    put_text( target = result
              name   = `description`
              value  = answer->description ).
    DATA(messages) = result->put_array( `messages` ).
    LOOP AT answer->messages ASSIGNING FIELD-SYMBOL(<message>).
      DATA(entry) = messages->add_object( ).
      IF <message>-role = zif_xmcp_content=>c_role-assistant.
        entry->put_string( name  = `role`
                           value = `assistant` ).
      ELSE.
        entry->put_string( name  = `role`
                           value = `user` ).
      ENDIF.
      entry->put_json( name  = `content`
                       value = block( content = <message>
                                      index   = sy-tabix ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD list_resources.
    refuse_cursor( params ).
    result = new_result( ).
    DATA(list_name) = `resources`.
    DATA(uri_name) = `uri`.
    IF templates = abap_true.
      list_name = `resourceTemplates`.
      uri_name = `uriTemplate`.
    ENDIF.
    DATA(list) = result->put_array( list_name ).
    LOOP AT definition->resources INTO DATA(resource).
      IF resource->is_template <> templates.
        CONTINUE.
      ENDIF.
      DATA(entry) = list->add_object( ).
      entry->put_string( name  = uri_name
                         value = resource->uri ).
      entry->put_string( name  = `name`
                         value = resource->name ).
      put_text( target = entry
                name   = `title`
                value  = resource->title ).
      put_text( target = entry
                name   = `description`
                value  = resource->description ).
      put_text( target = entry
                name   = `mimeType`
                value  = resource->mime_type ).
    ENDLOOP.
    add_cache_hints( result ).
  ENDMETHOD.

  METHOD read_resource.
    DATA(uri) = params->get( `uri` ).
    IF uri->kind( ) <> zif_xmcp_json=>c_kind-string OR uri->as_string( ) IS INITIAL.
      invalid( `params.uri is required` ) ##NO_TEXT.
    ENDIF.
    asked_uri = uri->as_string( ).

    DATA(answer) = server->run_resource( uri     = asked_uri
                                         context = context ).
    result = new_result( ).
    DATA(entry) = result->put_array( `contents` )->add_object( ).
    entry->put_string( name  = `uri`
                       value = answer->uri ).
    put_text( target = entry
              name   = `mimeType`
              value  = answer->mime_type ).
    IF answer->is_binary = abap_true.
      entry->put_string( name  = `blob`
                         value = zcl_xmcp_platform_text=>base64_encode( answer->bytes ) ).
    ELSE.
      entry->put_string( name  = `text`
                         value = answer->text ).
    ENDIF.
    add_cache_hints( result ).
  ENDMETHOD.

  METHOD complete.
    DATA answer TYPE REF TO zcl_xmcp_completion.
    DATA arguments TYPE REF TO zif_xmcp_json.

    DATA(argument) = params->get( `argument/name` )->as_string( ).
    IF argument IS INITIAL.
      invalid( `params.argument.name is required` ) ##NO_TEXT.
    ENDIF.
    DATA(prefix) = params->get( `argument/value` )->as_string( ).
    IF params->get( `context/arguments` )->kind( ) = zif_xmcp_json=>c_kind-object.
      arguments = params->get( `context/arguments` ).
    ELSE.
      arguments = zcl_xmcp_json=>new_object( ).
    ENDIF.

    DATA(reference) = params->get( `ref` ).
    CASE reference->get( `type` )->as_string( ).
      WHEN `ref/prompt`.
        IF reference->get( `name` )->as_string( ) IS INITIAL.
          invalid( `params.ref.name is required` ) ##NO_TEXT.
        ENDIF.
        answer = server->run_completion( prompt    = reference->get( `name` )->as_string( )
                                         argument  = argument
                                         prefix    = prefix
                                         arguments = arguments
                                         context   = context ).
      WHEN `ref/resource`.
        IF reference->get( `uri` )->as_string( ) IS INITIAL.
          invalid( `params.ref.uri is required` ) ##NO_TEXT.
        ENDIF.
        answer = server->run_completion( uri_template = reference->get( `uri` )->as_string( )
                                         argument     = argument
                                         prefix       = prefix
                                         arguments    = arguments
                                         context      = context ).
      WHEN OTHERS.
        invalid( `params.ref.type must be ref/prompt or ref/resource` ) ##NO_TEXT.
    ENDCASE.

    result = new_result( ).
    DATA(completion) = result->put_object( `completion` ).
    DATA(values) = completion->put_array( `values` ).
    LOOP AT answer->values INTO DATA(proposal) TO c_max_completions.
      values->add_string( proposal ).
    ENDLOOP.
    completion->put_number( name  = `total`
                            value = lines( answer->values ) ).
    completion->put_boolean( name  = `hasMore`
                             value = xsdbool( lines( answer->values ) > c_max_completions ) ).
  ENDMETHOD.

  METHOD block.
    result = zcl_xmcp_json=>new_object( ).
    CASE content-kind.
      WHEN zif_xmcp_content=>c_kind-image.
        result->put_string( name  = `type`
                            value = `image` ).
        result->put_string( name  = `data`
                            value = zcl_xmcp_platform_text=>base64_encode( content-bytes ) ).
        result->put_string( name  = `mimeType`
                            value = content-mime_type ).

      WHEN zif_xmcp_content=>c_kind-link.
        DATA(link_name) = content-name.
        IF link_name IS INITIAL.
          link_name = content-uri.
        ENDIF.
        result->put_string( name  = `type`
                            value = `resource_link` ).
        result->put_string( name  = `uri`
                            value = content-uri ).
        result->put_string( name  = `name`
                            value = link_name ).
        put_text( target = result
                  name   = `description`
                  value  = content-description ).
        put_text( target = result
                  name   = `mimeType`
                  value  = content-mime_type ).

      WHEN zif_xmcp_content=>c_kind-document OR zif_xmcp_content=>c_kind-binary.
        " An embedded document must have a URI; one without gets a URI of its position
        DATA(uri) = content-uri.
        IF uri IS INITIAL.
          uri = |xmcp://content/{ index }|.
        ENDIF.
        result->put_string( name  = `type`
                            value = `resource` ).
        DATA(resource) = result->put_object( `resource` ).
        resource->put_string( name  = `uri`
                              value = uri ).
        put_text( target = resource
                  name   = `mimeType`
                  value  = content-mime_type ).
        IF content-kind = zif_xmcp_content=>c_kind-binary.
          resource->put_string( name  = `blob`
                                value = zcl_xmcp_platform_text=>base64_encode( content-bytes ) ).
        ELSE.
          resource->put_string( name  = `text`
                                value = content-text ).
        ENDIF.

      WHEN OTHERS.
        result->put_string( name  = `type`
                            value = `text` ).
        result->put_string( name  = `text`
                            value = content-text ).
    ENDCASE.
  ENDMETHOD.

  METHOD new_result.
    result = zcl_xmcp_json=>new_object( ).
    result->put_string( name  = `resultType`
                        value = `complete` ).
  ENDMETHOD.

  METHOD add_cache_hints.
    " Private: what a server offers may depend on the user
    target->put_number( name  = `ttlMs`
                        value = definition->cache_seconds * 1000 ).
    target->put_string( name  = `cacheScope`
                        value = `private` ).
  ENDMETHOD.

  METHOD put_text.
    IF value IS NOT INITIAL.
      target->put_string( name  = name
                          value = value ).
    ENDIF.
  ENDMETHOD.

  METHOD put_hint.
    IF hint <> zcl_xmcp_tool=>c_hint-not_set.
      target->put_boolean( name  = name
                           value = xsdbool( hint = zcl_xmcp_tool=>c_hint-yes ) ).
    ENDIF.
  ENDMETHOD.

  METHOD refuse_cursor.
    DATA(cursor) = params->get( `cursor` ).
    IF cursor->exists( ) = abap_true AND cursor->kind( ) <> zif_xmcp_json=>c_kind-null.
      invalid( `Invalid cursor` ) ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD invalid.
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING text     = text
                category = zcx_xmcp_error=>c_category-invalid_input.
  ENDMETHOD.

  METHOD new_context.
    DATA values TYPE zcl_xmcp_context=>ty_values.

    values-user = session-user.
    values-language = session-language.
    values-client_name = meta->get( c_meta_path-client_name )->as_string( ).
    values-client_version = meta->get( c_meta_path-client_version )->as_string( ).
    values-protocol_revision = zif_xmcp_version=>c_revision-r_2026_07_28.
    values-server_area = session-server_area.
    values-server_name = session-server_name.
    values-headers = headers.
    result = NEW zcl_xmcp_context( values ).
  ENDMETHOD.

  METHOD header.
    CONSTANTS c_prefix TYPE string VALUE `=?base64?`.
    CONSTANTS c_suffix TYPE string VALUE `?=`.

    DATA(wanted) = to_upper( name ).
    LOOP AT headers ASSIGNING FIELD-SYMBOL(<header>).
      IF to_upper( <header>-name ) = wanted.
        result = <header>-value.
        EXIT.
      ENDIF.
    ENDLOOP.

    DATA(length) = strlen( result ).
    IF length < strlen( c_prefix ) + strlen( c_suffix ).
      RETURN.
    ENDIF.
    IF substring( val = result
                  len = strlen( c_prefix ) ) = c_prefix
       AND substring( val = result
                      off = length - strlen( c_suffix ) ) = c_suffix.
      DATA(encoded) = substring( val = result
                                 off = strlen( c_prefix )
                                 len = length - strlen( c_prefix ) - strlen( c_suffix ) ).
      result = zcl_xmcp_platform_text=>utf8_to_string( zcl_xmcp_platform_text=>base64_decode( encoded ) ).
    ENDIF.
  ENDMETHOD.

  METHOD success.
    result = reply( status = zif_xmcp_protocol=>c_status-ok
                    member = `result`
                    value  = answer ).
  ENDMETHOD.

  METHOD failure.
    DATA(error) = zcl_xmcp_json=>new_object( ).
    error->put_number( name  = `code`
                       value = code ).
    error->put_string( name  = `message`
                       value = text ).
    error->put_json( name  = `data`
                     value = details ).
    result = reply( status = status
                    member = `error`
                    value  = error ).
  ENDMETHOD.

  METHOD failure_for.
    CASE error->category.
      WHEN zcx_xmcp_error=>c_category-invalid_input.
        result = failure( code = c_code-invalid_params
                          text = error->text ).
      WHEN zcx_xmcp_error=>c_category-not_found.
        DATA(details) = zcl_xmcp_json=>new_object( ).
        details->put_string( name  = `uri`
                             value = asked_uri ).
        result = failure( code    = c_code-invalid_params
                          text    = `Resource not found`
                          details = details ) ##NO_TEXT.
      WHEN zcx_xmcp_error=>c_category-forbidden.
        " The protocol has no code for a refused user; the HTTP status tells it
        result = failure( code   = c_code-invalid_request
                          text   = error->text
                          status = zif_xmcp_protocol=>c_status-forbidden ).
      WHEN zcx_xmcp_error=>c_category-protocol.
        result = failure( code = c_code-invalid_request
                          text = error->text ).
      WHEN zcx_xmcp_error=>c_category-tool_failed.
        result = failure( code   = c_code-internal_error
                          text   = error->text
                          status = zif_xmcp_protocol=>c_status-internal_error ).
      WHEN OTHERS.
        result = failure( code   = c_code-internal_error
                          text   = `Internal error`
                          status = zif_xmcp_protocol=>c_status-internal_error ) ##NO_TEXT.
    ENDCASE.
  ENDMETHOD.

  METHOD unsupported_version.
    DATA(details) = zcl_xmcp_json=>new_object( ).
    DATA(list) = details->put_array( `supported` ).
    LOOP AT supported INTO DATA(revision).
      list->add_string( revision ).
    ENDLOOP.
    details->put_string( name  = `requested`
                         value = requested ).
    result = failure( code    = c_code-unsupported_version
                      text    = `Unsupported protocol version`
                      details = details ) ##NO_TEXT.
  ENDMETHOD.

  METHOD reply.
    CONSTANTS c_content_type TYPE string VALUE `Content-Type` ##NO_TEXT.

    DATA(envelope) = zcl_xmcp_json=>new_object( ).
    envelope->put_string( name  = `jsonrpc`
                          value = `2.0` ).
    IF request_id IS BOUND
       AND ( request_id->kind( ) = zif_xmcp_json=>c_kind-string OR request_id->kind( ) = zif_xmcp_json=>c_kind-number ).
      envelope->put_json( name  = `id`
                          value = request_id ).
    ELSE.
      envelope->put_null( `id` ).
    ENDIF.
    envelope->put_json( name  = member
                        value = value ).

    result-status = status.
    result-body = envelope->to_string( ).
    APPEND VALUE #( name  = c_content_type
                    value = `application/json` ) TO result-headers.
  ENDMETHOD.

ENDCLASS.
