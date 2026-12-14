# Getting started

This guide takes you from an empty system to a first call of an MCP server written in
ABAP. It uses the self-test server that comes with this package, so every piece of code
shown here is in the repository and can be read in full.

XMCP is in early development. Names and interfaces can still change.

## 1. Install

Install the packages with [abapGit](https://abapgit.org), in this order:

1. `abap-xmcp-core` (package `ZXMCP_CORE`): always.
2. One way to reach the servers over HTTP:
   - `abap-xmcp-http` (package `ZXMCP_HTTP`): an HTTP service, the way for ABAP Cloud.
   - `abap-xmcp-icf` (package `ZXMCP_ICF`): a handler class for a node in transaction
     SICF, the way for on-premise systems.
3. Optional: `abap-xmcp-demo`, `abap-xmcp-admin`, `abap-xmcp-rap`, `abap-xmcp-mcp2`. Their
   READMEs say what they are for.

## 2. A server is one class

A server inherits from `ZCL_XMCP_SERVER`. It declares what it offers in `define` and does
the work in `call_tool`. This is the self-test server, `ZCL_XMCP_SELFTEST_SERVER`:

```abap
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
```

### Declare the tools

```abap
  METHOD define.
    server->set_title( `XMCP self-test` )->set_version( `1.0.0` ).
    server->set_instructions( `Use echo to check the connection and session to see what the system knows about the request.` ).

    DATA(tool) = server->add_tool( name        = c_tool-echo
                                   description = `Returns the text it was given.` ).
    tool->read_only( )->idempotent( )->open_world( abap_false ).
    tool->input( )->add_string( name        = `text`
                                description = `Any text`
                                required    = abap_true ).

    tool = server->add_tool( name        = c_tool-session
                             description = `Returns user, language, client and protocol revision of this request.` ).
    tool->read_only( )->idempotent( )->open_world( abap_false ).
    tool->output_from( VALUE ty_session( ) ).
  ENDMETHOD.
```

- `add_tool` returns the tool; `read_only`, `idempotent`, `destructive` and `open_world`
  set the annotations a client sees.
- `input( )` returns the schema of the arguments. Besides `add_string` there are
  `add_integer`, `add_number`, `add_boolean`, `add_date`, `add_enum`, `add_array`,
  `add_object` and `add_object_array`.
- `input_from` and `output_from` derive a schema from an ABAP structure, as the tool
  `session` does for its result.
- Titles, descriptions and instructions go to the language model. Write them for that
  reader.

### Do the work

```abap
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
```

- The arguments are already checked against the input schema when `call_tool` runs.
- `result->set_text` answers with text, `result->set_data` with a structure,
  `result->set_table` with a table. `result->fail` reports a business error.
- A handler needs no `TRY`: the base class catches every exception and answers with a
  neutral error text.

### Optional methods

`ZCL_XMCP_SERVER` has more methods to redefine: `get_prompt`, `read_resource` and
`complete` for prompts, resources and value help, and the exits `check_authorization`,
`before_tool`, `after_tool` and `on_error`. `check_authorization` runs before every
request; raise `ZCX_XMCP_ERROR` with the category forbidden to refuse the user. The
package `abap-xmcp-demo` shows a base class that checks the authorization once for all
servers of a company.

## 3. Register the server

A server is addressed by an area and a name, for example `xmcp/selftest`. Both consist
of letters, digits, hyphen and underscore, are at most 30 characters long and are kept
in lower case. The registry stores which class serves which address.

A package that brings servers brings one installer class. This is the one for the
self-test server, `ZCL_XMCP_SELFTEST_INSTALL`:

```abap
CLASS zcl_xmcp_selftest_install DEFINITION
  PUBLIC
  INHERITING FROM zcl_xmcp_installer
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS c_area TYPE string VALUE `xmcp`.
    CONSTANTS c_name TYPE string VALUE `selftest`.

  PROTECTED SECTION.
    METHODS install REDEFINITION.

ENDCLASS.


CLASS zcl_xmcp_selftest_install IMPLEMENTATION.

  METHOD install.
    register( area        = c_area
              name        = c_name
              class_name  = `ZCL_XMCP_SELFTEST_SERVER`
              description = `Self-test of the installation` ).
  ENDMETHOD.

ENDCLASS.
```

Run the class as a console application (F9 in the ABAP development tools). It registers
all its servers or, after an error, none.

## 4. Make it reachable

**With `abap-xmcp-http`:** the package contains the HTTP service `ZXMCP`. Its address is
`/sap/bc/http/sap/zxmcp`. On ABAP Cloud a service additionally has to be made available
to users or communication users; this package does not do that yet.

**With `abap-xmcp-icf`:** create a node in transaction SICF and enter
`ZCL_XMCP_ICF_HANDLER` as its handler. The package contains no node: where it sits and
who may call it is your decision.

In both cases the server is named by the path behind the address:
`<address>/<area>/<name>`, for example `/sap/bc/http/sap/zxmcp/xmcp/selftest`.

Requests are `POST` requests with a JSON-RPC body. The system asks for a logon before
XMCP is reached; XMCP itself refuses a request whose `Origin` header names another host.

## 5. Call it

Replace host, port and user. This is the call of the tool `echo`:

```
curl -u <user> \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -H "MCP-Protocol-Version: 2026-07-28" \
  -H "Mcp-Method: tools/call" \
  -H "Mcp-Name: echo" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"echo","arguments":{"text":"hello"},"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}' \
  https://<host>:<port>/sap/bc/http/sap/zxmcp/xmcp/selftest
```

The answer:

```json
{"jsonrpc":"2.0","id":1,"result":{"resultType":"complete","content":[{"type":"text","text":"hello"}],"isError":false}}
```

What else to expect:

| Request | Answer |
|---------|--------|
| A server that is not registered | HTTP status 404 with a JSON-RPC error |
| `GET` instead of `POST` | HTTP status 405 |
| An `Origin` header of another host | HTTP status 403 with a JSON-RPC error |
| No logon | HTTP status 401, from the system |

XMCP supports the MCP revision `2026-07-28` and no older one.
