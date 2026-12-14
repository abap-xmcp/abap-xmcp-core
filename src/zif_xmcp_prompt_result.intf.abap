"! <p class="shorttext synchronized" lang="en">XMCP: Result of a prompt</p>
"! The messages of a prompt. Texts declared in the definition are already
"! in the result when the handler runs. All methods return this result.
INTERFACE zif_xmcp_prompt_result
  PUBLIC.

  METHODS set_description
    IMPORTING description   TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt_result.

  METHODS add_user_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt_result.

  METHODS add_assistant_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt_result.

  "! Adds ABAP data as JSON text in a user message
  METHODS add_user_data
    IMPORTING source        TYPE any
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt_result
    RAISING   zcx_xmcp_error.

  "! Adds a link to a resource of this server in a user message
  METHODS add_user_link
    IMPORTING uri           TYPE string
              name          TYPE string
              description   TYPE string OPTIONAL
              mime_type     TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt_result.

ENDINTERFACE.
