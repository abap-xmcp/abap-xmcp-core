"! <p class="shorttext synchronized" lang="en">XMCP: One revision of the protocol</p>
"! Turns one JSON-RPC message of a client into calls of a server and shapes
"! the answer. One class per protocol revision; servers do not depend on it.
"! The types are the contract between an adapter (ICF, HTTP service ...) and
"! {@link zcl_xmcp_endpoint}: plain values, no HTTP classes.
INTERFACE zif_xmcp_protocol
  PUBLIC.

  TYPES ty_headers TYPE zcl_xmcp_context=>ty_headers.

  TYPES:
    "! What an adapter hands over
    BEGIN OF ty_request,
      "! HTTP method, for example POST
      method  TYPE string,
      path    TYPE string,
      body    TYPE string,
      headers TYPE ty_headers,
    END OF ty_request.

  TYPES:
    "! What an adapter sends back; an empty body means no body
    BEGIN OF ty_response,
      status  TYPE i,
      body    TYPE string,
      headers TYPE ty_headers,
    END OF ty_response.

  TYPES:
    "! What the runtime knows about the caller and the server
    BEGIN OF ty_session,
      user        TYPE string,
      "! ISO code, for example en
      language    TYPE string,
      server_area TYPE string,
      server_name TYPE string,
    END OF ty_session.

  TYPES ty_revisions TYPE STANDARD TABLE OF zif_xmcp_version=>ty_revision WITH EMPTY KEY.

  CONSTANTS:
    BEGIN OF c_status,
      ok                 TYPE i VALUE 200,
      accepted           TYPE i VALUE 202,
      bad_request        TYPE i VALUE 400,
      forbidden          TYPE i VALUE 403,
      not_found          TYPE i VALUE 404,
      method_not_allowed TYPE i VALUE 405,
      internal_error     TYPE i VALUE 500,
    END OF c_status.

  METHODS revision
    RETURNING VALUE(result) TYPE zif_xmcp_version=>ty_revision.

  "! Answers one message. Never raises: every failure becomes a response.
  "! @parameter message | The parsed body of the request
  "! @parameter headers | Request headers as the adapter received them
  "! @parameter supported | All revisions the endpoint can speak, for the
  "! answer to a client that asks for another one
  METHODS handle
    IMPORTING message       TYPE REF TO zif_xmcp_json
              headers       TYPE ty_headers
              server        TYPE REF TO zif_xmcp_server
              session       TYPE ty_session
              supported     TYPE ty_revisions
    RETURNING VALUE(result) TYPE ty_response.

ENDINTERFACE.
