"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a prompt</p>
"! Returned by add_prompt. All methods return this prompt. In the texts,
"! {{name}} is replaced by the value of the argument with that name.
INTERFACE zif_xmcp_prompt
  PUBLIC.

  METHODS set_title
    IMPORTING title         TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt.

  "! Declares an argument.
  "! @parameter values | Proposed values for the value help, separated by commas
  METHODS add_argument
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
              values        TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt.

  "! Adds a message of the user
  METHODS user_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt.

  "! Adds a message of the assistant
  METHODS assistant_text
    IMPORTING text          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_prompt.

ENDINTERFACE.
