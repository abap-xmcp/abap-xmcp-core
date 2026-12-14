"! <p class="shorttext synchronized" lang="en">XMCP: Result of reading a resource</p>
"! The content of a resource. Without a MIME type, the one of the
"! definition applies. All methods return this result.
INTERFACE zif_xmcp_resource_result
  PUBLIC.

  METHODS set_text
    IMPORTING text          TYPE string
              mime_type     TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource_result.

  "! Returns ABAP data as JSON text
  METHODS set_data
    IMPORTING source        TYPE any
              mime_type     TYPE string OPTIONAL
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource_result
    RAISING   zcx_xmcp_error.

  METHODS set_binary
    IMPORTING bytes         TYPE xstring
              mime_type     TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource_result.

ENDINTERFACE.
