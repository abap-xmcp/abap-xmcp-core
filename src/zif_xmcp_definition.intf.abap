"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a server</p>
"! Handed to the method define of a server class: declare what the server
"! offers. A name that is empty or used twice raises {@link zcx_xmcp_misuse}.
INTERFACE zif_xmcp_definition
  PUBLIC.

  "! Name of the server for people
  METHODS set_title
    IMPORTING title         TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_definition.

  METHODS set_version
    IMPORTING version       TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_definition.

  "! Text that tells the model how to work with this server
  METHODS set_instructions
    IMPORTING instructions  TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_definition.

  "! How long a client may keep the lists of tools, prompts and resources
  METHODS set_cache
    IMPORTING seconds       TYPE i
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_definition.

  METHODS add_tool
    IMPORTING name          TYPE string
              description   TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_tool.

  METHODS add_prompt
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt.

  METHODS add_resource
    IMPORTING uri           TYPE string
              name          TYPE string
              mime_type     TYPE string OPTIONAL
              description   TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource.

  "! Declares a family of resources. In the template, a variable is written
  "! in braces: <em>xmcp://orders/{orderId}</em>
  METHODS add_resource_template
    IMPORTING uri_template  TYPE string
              name          TYPE string
              mime_type     TYPE string OPTIONAL
              description   TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_resource.

ENDINTERFACE.
