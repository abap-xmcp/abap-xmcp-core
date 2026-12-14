"! <p class="shorttext synchronized" lang="en">XMCP: Call of a tool</p>
"! What a tool handler gets: the name of the tool and its arguments.
INTERFACE zif_xmcp_call
  PUBLIC.

  "! Name of the called tool, for the CASE in the handler
  METHODS name
    RETURNING VALUE(result) TYPE string.

  "! Argument at a path such as <em>customer</em> or <em>items/0/id</em>.
  "! Never unbound; an argument that was not given yields the fallback of the getters.
  METHODS get
    IMPORTING path          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! All arguments as JSON object
  METHODS arguments
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Moves the arguments into an ABAP structure
  METHODS to_data
    IMPORTING options TYPE zif_xmcp_json=>ty_options OPTIONAL
    CHANGING  target  TYPE any
    RAISING   zcx_xmcp_error.

ENDINTERFACE.
