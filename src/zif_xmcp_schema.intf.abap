"! <p class="shorttext synchronized" lang="en">XMCP: Schema of a JSON value</p>
"! Describes the members of a JSON object (JSON Schema) and checks a value
"! against that description. Create schemas with {@link zcl_xmcp_schema}.
"! The add methods return this schema, so calls can be chained. Wrong use
"! (unknown member name, member added to a non-object) raises
"! {@link zcx_xmcp_misuse}.
INTERFACE zif_xmcp_schema
  PUBLIC.

  CONSTANTS:
    "! Types of simple values, for the elements of an array
    BEGIN OF c_type,
      string  TYPE string VALUE `string`,
      integer TYPE string VALUE `integer`,
      number  TYPE string VALUE `number`,
      boolean TYPE string VALUE `boolean`,
    END OF c_type.

  "! Adds a text member
  METHODS add_string
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
              min_length    TYPE i OPTIONAL
              max_length    TYPE i OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a whole-number member
  METHODS add_integer
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
              minimum       TYPE i OPTIONAL
              maximum       TYPE i OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a number member (with decimals)
  METHODS add_number
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
              minimum       TYPE decfloat34 OPTIONAL
              maximum       TYPE decfloat34 OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a true/false member
  METHODS add_boolean
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a date member (text in the form YYYY-MM-DD)
  METHODS add_date
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a text member with a fixed list of values.
  "! @parameter values | Allowed values, separated by commas: <em>open,closed</em>
  METHODS add_enum
    IMPORTING name          TYPE string
              values        TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a list of simple values.
  "! @parameter item_type | Type of the elements, see c_type
  METHODS add_array
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
              item_type     TYPE string DEFAULT c_type-string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a nested object and returns the schema of that object
  METHODS add_object
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Adds a list of objects and returns the schema of one list element
  METHODS add_object_array
    IMPORTING name          TYPE string
              description   TYPE string OPTIONAL
              required      TYPE abap_bool DEFAULT abap_false
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Sets the description of an existing member
  METHODS describe
    IMPORTING name          TYPE string
              description   TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Marks existing members as required.
  "! @parameter names | One member name or several separated by commas
  METHODS require
    IMPORTING names         TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Schema of an existing member that is an object or a list of objects
  METHODS member
    IMPORTING name          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! Members that are not described become an error in {@link .METH:validate}
  METHODS closed
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  "! The schema as JSON Schema document. This is the document the schema
  "! works on, not a copy.
  METHODS to_json
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Checks a value against this schema: required members, types, value
  "! lists, limits. Values that the JSON getters convert (a number given as
  "! text, a text member given as number) are accepted. A missing or null
  "! value is checked like an empty object.
  "! @raising zcx_xmcp_error | Category invalid_input; the text lists the
  "! violations in a form a model can act on
  METHODS validate
    IMPORTING value TYPE REF TO zif_xmcp_json
    RAISING   zcx_xmcp_error.

ENDINTERFACE.
