"! <p class="shorttext synchronized" lang="en">XMCP: Request for prompt, resource, value help</p>
"! What the handlers for prompts, resources and value help get.
INTERFACE zif_xmcp_request
  PUBLIC.

  "! Name of the prompt or of the resource
  METHODS name
    RETURNING VALUE(result) TYPE string.

  "! URI of the resource as the client sent it
  METHODS uri
    RETURNING VALUE(result) TYPE string.

  "! URI or URI template of the resource as written in the definition,
  "! for the CASE in the handler
  METHODS template
    RETURNING VALUE(result) TYPE string.

  "! Value help: name of the argument the client asks values for
  METHODS argument
    RETURNING VALUE(result) TYPE string.

  "! Value help: what the user typed so far
  METHODS prefix
    RETURNING VALUE(result) TYPE string.

  "! Argument of a prompt or variable of a URI template. Never unbound.
  METHODS get
    IMPORTING path          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! All arguments as JSON object
  METHODS arguments
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

ENDINTERFACE.
