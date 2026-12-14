"! <p class="shorttext synchronized" lang="en">XMCP: Server for a self-test of an installation</p>
"! Two harmless tools that show whether a client reaches the system and
"! what the system knows about the request. Registered by
"! {@link zcl_xmcp_selftest_install}; reads and changes no business data.
CLASS zcl_xmcp_selftest_server DEFINITION
  PUBLIC
  INHERITING FROM zcl_xmcp_server
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS:
      BEGIN OF c_tool,
        echo    TYPE string VALUE `echo`,
        session TYPE string VALUE `session`,
      END OF c_tool.

    TYPES:
      BEGIN OF ty_session,
        user              TYPE string,
        language          TYPE string,
        client_name       TYPE string,
        client_version    TYPE string,
        protocol_revision TYPE string,
        server_area       TYPE string,
        server_name       TYPE string,
      END OF ty_session.

  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS call_tool REDEFINITION.

ENDCLASS.


CLASS zcl_xmcp_selftest_server IMPLEMENTATION.

  METHOD define.
    " English by design: the texts of a server go to the model
    server->set_title( `XMCP self-test` )->set_version( `1.0.0` ) ##NO_TEXT.
    server->set_instructions( `Use echo to check the connection and session to see what the system knows about the request.` ) ##NO_TEXT.

    DATA(tool) = server->add_tool( name        = c_tool-echo
                                   description = `Returns the text it was given.` ) ##NO_TEXT.
    tool->read_only( )->idempotent( )->open_world( abap_false ).
    tool->input( )->add_string( name        = `text`
                                description = `Any text`
                                required    = abap_true ) ##NO_TEXT.

    tool = server->add_tool( name        = c_tool-session
                             description = `Returns user, language, client and protocol revision of this request.` ) ##NO_TEXT.
    tool->read_only( )->idempotent( )->open_world( abap_false ).
    tool->output_from( VALUE ty_session( ) ).
  ENDMETHOD.

  METHOD call_tool.
    CASE call->name( ).
      WHEN c_tool-echo.
        result->set_text( call->get( `text` )->as_string( ) ).
      WHEN c_tool-session.
        result->set_data( VALUE ty_session( user              = context( )->user( )
                                            language          = context( )->language( )
                                            client_name       = context( )->client_name( )
                                            client_version    = context( )->client_version( )
                                            protocol_revision = context( )->protocol_revision( )
                                            server_area       = context( )->server_area( )
                                            server_name       = context( )->server_name( ) ) ).
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
