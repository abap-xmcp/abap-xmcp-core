"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a resource</p>
"! Returned by add_resource and add_resource_template. All methods return
"! this resource. A resource with content in its definition needs no handler.
INTERFACE zif_xmcp_resource
  PUBLIC.

  METHODS set_title
    IMPORTING title         TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource.

  "! Fixed text content; not for templates
  METHODS set_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource.

  "! Fixed content from ABAP data, as JSON text; not for templates
  METHODS set_data
    IMPORTING source        TYPE any
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource.

ENDINTERFACE.
