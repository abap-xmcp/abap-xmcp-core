"! <p class="shorttext synchronized" lang="en">XMCP: Server as seen by the runtime</p>
"! How the endpoint and the test client drive a server. Implemented by
"! {@link zcl_xmcp_server}; a server class does not implement it itself.
INTERFACE zif_xmcp_server
  PUBLIC.

  "! What the server declared; built on the first call and kept
  METHODS definition
    RETURNING VALUE(result) TYPE REF TO zcl_xmcp_definition.

  "! Runs a tool: validation, exits, handler, error handling.
  "! @raising zcx_xmcp_error | Only for an unknown tool or a refused user;
  "! every other failure is part of the result
  METHODS run_tool
    IMPORTING name          TYPE string
              arguments     TYPE REF TO zif_xmcp_json OPTIONAL
              context       TYPE REF TO zif_xmcp_context OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zcl_xmcp_result
    RAISING   zcx_xmcp_error.

  METHODS run_prompt
    IMPORTING name          TYPE string
              arguments     TYPE REF TO zif_xmcp_json OPTIONAL
              context       TYPE REF TO zif_xmcp_context OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zcl_xmcp_prompt_result
    RAISING   zcx_xmcp_error.

  METHODS run_resource
    IMPORTING uri           TYPE string
              context       TYPE REF TO zif_xmcp_context OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zcl_xmcp_resource_result
    RAISING   zcx_xmcp_error.

  "! Value help for an argument of a prompt or a variable of a resource template.
  "! @parameter prompt | Name of the prompt, or
  "! @parameter uri_template | the resource template
  "! @parameter prefix | What the user typed so far
  "! @parameter arguments | Values of the other arguments, if the client sent them
  METHODS run_completion
    IMPORTING prompt        TYPE string OPTIONAL
              uri_template  TYPE string OPTIONAL
              argument      TYPE string
              prefix        TYPE string OPTIONAL
              arguments     TYPE REF TO zif_xmcp_json OPTIONAL
              context       TYPE REF TO zif_xmcp_context OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zcl_xmcp_completion
    RAISING   zcx_xmcp_error.

ENDINTERFACE.
