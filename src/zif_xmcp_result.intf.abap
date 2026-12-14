"! <p class="shorttext synchronized" lang="en">XMCP: Result of a tool</p>
"! Filled by the tool handler. All methods return this result, so calls can
"! be chained. Text, data and documents can be combined.
INTERFACE zif_xmcp_result
  PUBLIC.

  "! Replaces the text of the result
  METHODS set_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  "! Adds a further text
  METHODS add_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  "! Returns an ABAP structure as structured data. The client also gets the
  "! same data as JSON text.
  METHODS set_data
    IMPORTING source        TYPE any
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result
    RAISING   zcx_xmcp_error.

  "! Returns an internal table as structured data: an object with one
  "! member that holds the rows. Initial rows and fields are written.
  "! @parameter name | Name of that member
  METHODS set_table
    IMPORTING rows          TYPE ANY TABLE
              name          TYPE string DEFAULT `items`
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result
    RAISING   zcx_xmcp_error.

  "! Returns a hand-built JSON object as structured data
  METHODS set_json
    IMPORTING json          TYPE REF TO zif_xmcp_json
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  "! Adds a text document (Markdown, CSV, XML ...)
  METHODS add_document
    IMPORTING text          TYPE string
              mime_type     TYPE string
              uri           TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  "! Adds a binary document (PDF ...)
  METHODS add_binary
    IMPORTING bytes         TYPE xstring
              mime_type     TYPE string
              uri           TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  METHODS add_image
    IMPORTING bytes         TYPE xstring
              mime_type     TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  "! Adds a link to a resource of this server
  METHODS add_link
    IMPORTING uri           TYPE string
              name          TYPE string
              description   TYPE string OPTIONAL
              mime_type     TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

  "! Business error: the result so far is dropped, the model gets the text
  "! and can correct itself
  METHODS fail
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_result.

ENDINTERFACE.
