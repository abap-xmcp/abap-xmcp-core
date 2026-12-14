"! <p class="shorttext synchronized" lang="en">XMCP: JSON value</p>
"! One JSON value: object, array, string, number, boolean or null.
"! Create values with {@link zcl_xmcp_json}. Reading never raises an exception:
"! a path that does not exist yields a value of kind <em>missing</em>.
INTERFACE zif_xmcp_json
  PUBLIC.

  TYPES ty_kind TYPE c LENGTH 1.

  CONSTANTS:
    BEGIN OF c_kind,
      object  TYPE ty_kind VALUE 'O',
      array   TYPE ty_kind VALUE 'A',
      string  TYPE ty_kind VALUE 'S',
      number  TYPE ty_kind VALUE 'N',
      boolean TYPE ty_kind VALUE 'B',
      null    TYPE ty_kind VALUE 'X',
      missing TYPE ty_kind VALUE ' ',
    END OF c_kind.

  TYPES ty_name_mapping TYPE c LENGTH 1.

  CONSTANTS:
    "! How ABAP component names become JSON member names
    BEGIN OF c_name_mapping,
      camel_case TYPE ty_name_mapping VALUE ' ',
      lower_case TYPE ty_name_mapping VALUE 'L',
      unchanged  TYPE ty_name_mapping VALUE 'U',
    END OF c_name_mapping.

  TYPES:
    "! Options of the data binding; the initial structure is the default
    BEGIN OF ty_options,
      name_mapping TYPE ty_name_mapping,
      omit_initial TYPE abap_bool,
    END OF ty_options.

  TYPES ty_names TYPE STANDARD TABLE OF string WITH EMPTY KEY.
  TYPES ty_items TYPE STANDARD TABLE OF REF TO zif_xmcp_json WITH EMPTY KEY.

  "! Kind of this value, see c_kind
  METHODS kind
    RETURNING VALUE(result) TYPE ty_kind.

  "! False for the value returned when a path does not exist
  METHODS exists
    RETURNING VALUE(result) TYPE abap_bool.

  "! Value at a path such as <em>params/items/0/id</em>; array index starts at 0.
  "! In a member name, ~1 stands for / and ~0 for ~. An empty path is this value.
  METHODS get
    IMPORTING path          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Text of a string, number or boolean; otherwise the fallback
  METHODS as_string
    IMPORTING fallback      TYPE string OPTIONAL
    RETURNING VALUE(result) TYPE string.

  "! Whole number of a number or numeric string; otherwise the fallback
  METHODS as_integer
    IMPORTING fallback      TYPE i OPTIONAL
    RETURNING VALUE(result) TYPE i.

  "! Number of a number or numeric string; otherwise the fallback
  METHODS as_number
    IMPORTING fallback      TYPE decfloat34 OPTIONAL
    RETURNING VALUE(result) TYPE decfloat34.

  "! Truth value of a boolean or of the strings true and false; otherwise the fallback
  METHODS as_boolean
    IMPORTING fallback      TYPE abap_bool OPTIONAL
    RETURNING VALUE(result) TYPE abap_bool.

  "! Member names of an object in insertion order
  METHODS names
    RETURNING VALUE(result) TYPE ty_names.

  "! Elements of an array, or member values of an object
  METHODS items
    RETURNING VALUE(result) TYPE ty_items.

  "! Moves this value into an ABAP variable (structure, table or elementary)
  METHODS to_data
    IMPORTING options TYPE ty_options OPTIONAL
    CHANGING  target  TYPE any
    RAISING   zcx_xmcp_error.

  "! Sets a string member; returns this object
  METHODS put_string
    IMPORTING name          TYPE string
              value         TYPE csequence
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Sets a number member; returns this object
  METHODS put_number
    IMPORTING name          TYPE string
              value         TYPE numeric
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Sets a boolean member; returns this object
  METHODS put_boolean
    IMPORTING name          TYPE string
              value         TYPE abap_bool
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Sets a null member; returns this object
  METHODS put_null
    IMPORTING name          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Sets a member from an ABAP variable; returns this object
  METHODS put_data
    IMPORTING name          TYPE string
              source        TYPE any
              options       TYPE ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
    RAISING   zcx_xmcp_error.

  "! Sets a member to an existing JSON value; an unbound or missing value is
  "! ignored. Returns this object
  METHODS put_json
    IMPORTING name          TYPE string
              value         TYPE REF TO zif_xmcp_json
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Adds an empty object as member and returns the new object
  METHODS put_object
    IMPORTING name          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Adds an empty array as member and returns the new array
  METHODS put_array
    IMPORTING name          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Removes a member; returns this object
  METHODS remove
    IMPORTING name          TYPE string
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends a string; returns this array
  METHODS add_string
    IMPORTING value         TYPE csequence
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends a number; returns this array
  METHODS add_number
    IMPORTING value         TYPE numeric
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends a boolean; returns this array
  METHODS add_boolean
    IMPORTING value         TYPE abap_bool
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends null; returns this array
  METHODS add_null
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends an ABAP variable; returns this array
  METHODS add_data
    IMPORTING source        TYPE any
              options       TYPE ty_options OPTIONAL
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
    RAISING   zcx_xmcp_error.

  "! Appends an existing JSON value; an unbound or missing value is ignored.
  "! Returns this array
  METHODS add_json
    IMPORTING value         TYPE REF TO zif_xmcp_json
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends an empty object and returns the new object
  METHODS add_object
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! Appends an empty array and returns the new array
  METHODS add_array
    RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  "! JSON text of this value; with indent, one member or element per line
  METHODS to_string
    IMPORTING indent        TYPE abap_bool DEFAULT abap_false
    RETURNING VALUE(result) TYPE string.

ENDINTERFACE.
