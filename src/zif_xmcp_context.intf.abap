"! <p class="shorttext synchronized" lang="en">XMCP: Context of a request</p>
"! What a handler may need to know about the request, free of HTTP types.
"! Values the adapter does not know are empty.
INTERFACE zif_xmcp_context
  PUBLIC.

  METHODS user
    RETURNING VALUE(result) TYPE string.

  "! Logon language as ISO code, for example <em>en</em>
  METHODS language
    RETURNING VALUE(result) TYPE string.

  METHODS client_name
    RETURNING VALUE(result) TYPE string.

  METHODS client_version
    RETURNING VALUE(result) TYPE string.

  "! Protocol revision the client speaks, for example <em>2026-07-28</em>
  METHODS protocol_revision
    RETURNING VALUE(result) TYPE string.

  "! Area of the server in the registry
  METHODS server_area
    RETURNING VALUE(result) TYPE string.

  "! Name of the server in the registry
  METHODS server_name
    RETURNING VALUE(result) TYPE string.

  "! Value of a request header the adapter passed on; the name is not case-sensitive
  METHODS header
    IMPORTING name          TYPE string
    RETURNING VALUE(result) TYPE string.

ENDINTERFACE.
