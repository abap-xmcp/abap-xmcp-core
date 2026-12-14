"! <p class="shorttext synchronized" lang="en">XMCP: Result of a value help</p>
"! The values proposed for an argument.
INTERFACE zif_xmcp_completion
  PUBLIC.

  "! Adds a value; a value that is already there is ignored. Returns this result.
  METHODS add
    IMPORTING value         TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_completion.

ENDINTERFACE.
