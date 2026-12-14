"! <p class="shorttext synchronized" lang="en">XMCP: Entry point for adapters</p>
"! Plain request in, plain response out. An adapter (ICF handler, HTTP
"! service ...) copies method, path, body and headers of its request into
"! the request structure, calls handle_registered and copies status, body
"! and headers of the response back. The endpoint finds the server in the
"! registry and picks the protocol revision the client names.
CLASS zcl_xmcp_endpoint DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    "! Answers one request for the server the path names. Never raises.
    "! The last two parts of the path are area and name of the server:
    "! <em>.../sales/orders</em>. The path carries no query string.
    CLASS-METHODS handle_registered
      IMPORTING request       TYPE zif_xmcp_protocol=>ty_request
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    "! Answers one request for a server the caller created. Never raises.
    "! @parameter session | Area and name of the server. User and language
    "! are taken from the logon when they are left empty.
    CLASS-METHODS handle
      IMPORTING request       TYPE zif_xmcp_protocol=>ty_request
                server        TYPE REF TO zif_xmcp_server
                session       TYPE zif_xmcp_protocol=>ty_session OPTIONAL
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    "! The protocol revisions the endpoint speaks, newest first
    CLASS-METHODS supported_revisions
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_revisions.

  PRIVATE SECTION.
    CONSTANTS c_parse_error TYPE i VALUE -32700.
    CONSTANTS c_invalid_request TYPE i VALUE -32600.
    CONSTANTS c_internal_error TYPE i VALUE -32603.

    "! @parameter result | Unbound for a revision the endpoint does not speak
    CLASS-METHODS protocol_for
      IMPORTING revision      TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_protocol.

    CLASS-METHODS header
      IMPORTING headers       TYPE zif_xmcp_protocol=>ty_headers
                name          TYPE string
      RETURNING VALUE(result) TYPE string.

    "! Answer to a request that reaches no protocol class. The JSON-RPC
    "! error object is the same in every revision.
    CLASS-METHODS refusal
      IMPORTING status        TYPE i
                code          TYPE i
                text          TYPE string
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.
    "! False for a request a browser sends from a page of another host.
    "! A request without the header Origin does not come from a browser page.
    CLASS-METHODS origin_allowed
      IMPORTING headers       TYPE zif_xmcp_protocol=>ty_headers
      RETURNING VALUE(result) TYPE abap_bool.
    "! Tells a browser to take the body as what Content-Type says it is.
    "! The body is JSON that repeats texts of the client; read as HTML by
    "! a browser that guesses, such a text could run as script.
    CLASS-METHODS forbid_sniffing
      CHANGING response TYPE zif_xmcp_protocol=>ty_response.

ENDCLASS.


CLASS zcl_xmcp_endpoint IMPLEMENTATION.

  METHOD handle_registered.
    DATA server TYPE REF TO zif_xmcp_server.
    DATA session TYPE zif_xmcp_protocol=>ty_session.

    SPLIT request-path AT `/` INTO TABLE DATA(parts).
    DELETE parts WHERE table_line IS INITIAL.
    DATA(count) = lines( parts ).
    IF count < 2.
      " English by design: the texts of this class go to the client
      result = refusal( status = zif_xmcp_protocol=>c_status-not_found
                        code   = c_invalid_request
                        text   = `The path must end with the area and the name of a server` ) ##NO_TEXT.
      RETURN.
    ENDIF.
    session-server_area = to_lower( parts[ count - 1 ] ).
    session-server_name = to_lower( parts[ count ] ).

    TRY.
        server = zcl_xmcp_registry=>server( area = session-server_area
                                            name = session-server_name ).
      CATCH zcx_xmcp_error INTO DATA(error).
        IF error->category = zcx_xmcp_error=>c_category-not_found.
          result = refusal( status = zif_xmcp_protocol=>c_status-not_found
                            code   = c_invalid_request
                            text   = error->text ).
        ELSE.
          result = refusal( status = zif_xmcp_protocol=>c_status-internal_error
                            code   = c_internal_error
                            text   = `Internal error` ) ##NO_TEXT.
        ENDIF.
        RETURN.
    ENDTRY.

    result = handle( request = request
                     server  = server
                     session = session ).
  ENDMETHOD.

  METHOD handle.
    CONSTANTS c_allow TYPE string VALUE `Allow` ##NO_TEXT.
    CONSTANTS c_revision_header TYPE string VALUE `MCP-Protocol-Version` ##NO_TEXT.

    DATA message TYPE REF TO zif_xmcp_json.

    IF origin_allowed( request-headers ) = abap_false.
      " Protects a logged-on browser against pages of other hosts
      result = refusal( status = zif_xmcp_protocol=>c_status-forbidden
                        code   = c_invalid_request
                        text   = `The origin of the request is not allowed` ) ##NO_TEXT.
      RETURN.
    ENDIF.

    IF to_upper( request-method ) <> `POST`.
      " No event stream and no session: only POST has a meaning
      result-status = zif_xmcp_protocol=>c_status-method_not_allowed.
      APPEND VALUE #( name  = c_allow
                      value = `POST` ) TO result-headers.
      RETURN.
    ENDIF.

    TRY.
        message = zcl_xmcp_json=>parse( request-body ).
      CATCH zcx_xmcp_error INTO DATA(unreadable).
        result = refusal( status = zif_xmcp_protocol=>c_status-bad_request
                          code   = c_parse_error
                          text   = |Parse error: { unreadable->text }| ) ##NO_TEXT.
        RETURN.
    ENDTRY.

    DATA(caller) = session.
    IF caller-user IS INITIAL.
      caller-user = zcl_xmcp_platform_session=>user( ).
    ENDIF.
    IF caller-language IS INITIAL.
      caller-language = zcl_xmcp_platform_session=>language( ).
    ENDIF.

    " A client that names no revision, or one the endpoint does not speak,
    " is answered by the current revision, which tells what is supported
    DATA(protocol) = protocol_for( header( headers = request-headers
                                           name    = c_revision_header ) ).
    IF protocol IS NOT BOUND.
      protocol = protocol_for( CONV #( zif_xmcp_version=>c_current ) ).
    ENDIF.
    result = protocol->handle( message   = message
                               headers   = request-headers
                               server    = server
                               session   = caller
                               supported = supported_revisions( ) ).
    forbid_sniffing( CHANGING response = result ).
  ENDMETHOD.

  METHOD supported_revisions.
    APPEND zif_xmcp_version=>c_revision-r_2026_07_28 TO result.
  ENDMETHOD.

  METHOD protocol_for.
    CASE revision.
      WHEN zif_xmcp_version=>c_revision-r_2026_07_28.
        result = NEW zcl_xmcp_protocol_2026_07( ).
    ENDCASE.
  ENDMETHOD.

  METHOD header.
    DATA(wanted) = to_upper( name ).
    LOOP AT headers ASSIGNING FIELD-SYMBOL(<header>).
      IF to_upper( <header>-name ) = wanted.
        result = <header>-value.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD refusal.
    CONSTANTS c_content_type TYPE string VALUE `Content-Type` ##NO_TEXT.

    DATA(envelope) = zcl_xmcp_json=>new_object( ).
    envelope->put_string( name  = `jsonrpc`
                          value = `2.0` ).
    envelope->put_null( `id` ).
    DATA(error) = envelope->put_object( `error` ).
    error->put_number( name  = `code`
                       value = code ).
    error->put_string( name  = `message`
                       value = text ).

    result-status = status.
    result-body = envelope->to_string( ).
    APPEND VALUE #( name  = c_content_type
                    value = `application/json` ) TO result-headers.
    forbid_sniffing( CHANGING response = result ).
  ENDMETHOD.

  METHOD origin_allowed.
    CONSTANTS c_origin TYPE string VALUE `Origin` ##NO_TEXT.
    CONSTANTS c_host TYPE string VALUE `Host` ##NO_TEXT.
    CONSTANTS c_forwarded_host TYPE string VALUE `X-Forwarded-Host` ##NO_TEXT.

    DATA(origin) = to_lower( header( headers = headers
                                     name    = c_origin ) ).
    IF origin IS INITIAL.
      result = abap_true.
      RETURN.
    ENDIF.
    " The origin is scheme://host[:port]; the host must be the one the request was sent to
    IF origin CS `://`.
      origin = substring_after( val = origin
                                sub = `://` ).
    ENDIF.
    result = xsdbool( origin = to_lower( header( headers = headers
                                                 name    = c_host ) )
                      OR origin = to_lower( header( headers = headers
                                                    name    = c_forwarded_host ) ) ).
  ENDMETHOD.

  METHOD forbid_sniffing.
    CONSTANTS c_content_type_options TYPE string VALUE `X-Content-Type-Options` ##NO_TEXT.

    IF response-body IS INITIAL.
      RETURN.
    ENDIF.
    APPEND VALUE #( name  = c_content_type_options
                    value = `nosniff` ) TO response-headers.
  ENDMETHOD.
ENDCLASS.
