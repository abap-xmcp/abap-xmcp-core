"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a tool</p>
"! Returned by add_tool. The hint methods return this tool; a hint that is
"! never set is not sent to the client.
INTERFACE zif_xmcp_tool
  PUBLIC.

  "! Name for people, shown by clients instead of the technical name
  METHODS set_title
    IMPORTING title         TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

  "! The tool changes nothing
  METHODS read_only
    IMPORTING value         TYPE abap_bool DEFAULT abap_true
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

  "! The tool may delete or overwrite
  METHODS destructive
    IMPORTING value         TYPE abap_bool DEFAULT abap_true
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

  "! Calling the tool again with the same arguments changes nothing more
  METHODS idempotent
    IMPORTING value         TYPE abap_bool DEFAULT abap_true
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

  "! The tool reaches beyond this system
  METHODS open_world
    IMPORTING value         TYPE abap_bool DEFAULT abap_true
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

  "! Schema of the arguments, to be filled with the add methods
  METHODS input
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Derives the schema of the arguments from an ABAP structure
  METHODS input_from
    IMPORTING source        TYPE any
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Schema of the structured data the tool returns
  METHODS output
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Derives the schema of the returned data from an ABAP structure
  METHODS output_from
    IMPORTING source        TYPE any
              options       TYPE zif_xmcp_json=>ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! The arguments are not checked against the schema before the handler runs
  METHODS skip_validation
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

ENDINTERFACE.
