"! <p class="shorttext synchronized" lang="en">XMCP: Registry of the servers</p>
"! Tells which class serves which address. A server is addressed by an area
"! and a name, for example <em>sales/orders</em>; both are kept in lower case.
"! The methods that change the registry do not commit; the caller does
"! (see {@link zcl_xmcp_installer}).
CLASS zcl_xmcp_registry DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_entry,
        area        TYPE string,
        name        TYPE string,
        class_name  TYPE string,
        inactive    TYPE abap_bool,
        description TYPE string,
      END OF ty_entry.
    TYPES ty_entries TYPE STANDARD TABLE OF ty_entry WITH EMPTY KEY.

    "! Adds a server or changes its class and description. A server that was
    "! switched off stays switched off.
    "! @parameter area | Letters, digits, hyphen and underscore; at most 30 characters
    "! @parameter name | Same rules as the area
    "! @parameter class_name | A class that inherits from ZCL_XMCP_SERVER and
    "! can be created without parameters
    "! @raising zcx_xmcp_error | Category invalid_input: wrong area, name or class
    CLASS-METHODS register
      IMPORTING area        TYPE string
                name        TYPE string
                class_name  TYPE string
                description TYPE string OPTIONAL
      RAISING   zcx_xmcp_error.

    "! Removes a server; nothing happens when it is not registered
    CLASS-METHODS unregister
      IMPORTING area TYPE string
                name TYPE string.

    "! Switches a server on or off without removing it
    "! @raising zcx_xmcp_error | Category not_found: the server is not registered
    CLASS-METHODS set_active
      IMPORTING area   TYPE string
                name   TYPE string
                active TYPE abap_bool DEFAULT abap_true
      RAISING   zcx_xmcp_error.

    "! The registered servers, sorted by area and name
    "! @parameter area | Only this area; all areas when empty
    CLASS-METHODS entries
      IMPORTING area          TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE ty_entries.

    "! A new instance of the server behind an address
    "! @raising zcx_xmcp_error | Category not_found: not registered or
    "! switched off; category internal: the class cannot be used any more
    CLASS-METHODS server
      IMPORTING area          TYPE string
                name          TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_server
      RAISING   zcx_xmcp_error.
    "! Tells whether a server could be registered, without registering it.
    "! The rules are those of register.
    "! @raising zcx_xmcp_error | Category invalid_input: wrong area, name or class
    CLASS-METHODS check
      IMPORTING area       TYPE string
                name       TYPE string
                class_name TYPE string
      RAISING   zcx_xmcp_error.

  PRIVATE SECTION.
    CONSTANTS c_key_characters TYPE string VALUE `abcdefghijklmnopqrstuvwxyz0123456789_-`.
    CONSTANTS c_key_length TYPE i VALUE 30.

    "! Area or name in the form it is stored in
    CLASS-METHODS key_of
      IMPORTING value         TYPE string
                role          TYPE string
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_xmcp_error.

    CLASS-METHODS instance_of
      IMPORTING class_name    TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_server
      RAISING   zcx_xmcp_error.

    CLASS-METHODS unknown
      IMPORTING area TYPE string
                name TYPE string
      RAISING   zcx_xmcp_error.

ENDCLASS.


CLASS zcl_xmcp_registry IMPLEMENTATION.

  METHOD register.
    DATA row TYPE zxmcp_server.

    row-area = key_of( value = area
                       role  = `area` ).
    row-name = key_of( value = name
                       role  = `name` ).
    row-class_name = to_upper( condense( class_name ) ).
    row-description = description.
    instance_of( CONV #( row-class_name ) ).

    SELECT SINGLE inactive FROM zxmcp_server
      WHERE area = @row-area AND name = @row-name
      INTO @row-inactive.
    MODIFY zxmcp_server FROM @row.
  ENDMETHOD.

  METHOD unregister.
    DATA(stored_area) = to_lower( area ).
    DATA(stored_name) = to_lower( name ).
    DELETE FROM zxmcp_server WHERE area = @stored_area AND name = @stored_name.
  ENDMETHOD.

  METHOD set_active.
    DATA(stored_area) = to_lower( area ).
    DATA(stored_name) = to_lower( name ).
    DATA(inactive) = xsdbool( active = abap_false ).
    UPDATE zxmcp_server SET inactive = @inactive
      WHERE area = @stored_area AND name = @stored_name.
    IF sy-subrc <> 0.
      unknown( area = stored_area
               name = stored_name ).
    ENDIF.
  ENDMETHOD.

  METHOD entries.
    DATA areas TYPE RANGE OF zxmcp_server-area.

    " An empty selection means all areas
    IF area IS NOT INITIAL.
      APPEND VALUE #( sign   = 'I'
                      option = 'EQ'
                      low    = to_lower( area ) ) TO areas.
    ENDIF.
    SELECT area, name, class_name, inactive, description FROM zxmcp_server
      WHERE area IN @areas
      ORDER BY area, name
      INTO TABLE @DATA(rows).
    LOOP AT rows ASSIGNING FIELD-SYMBOL(<row>).
      APPEND VALUE #( area        = <row>-area
                      name        = <row>-name
                      class_name  = <row>-class_name
                      inactive    = <row>-inactive
                      description = <row>-description ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD server.
    DATA(stored_area) = to_lower( area ).
    DATA(stored_name) = to_lower( name ).
    SELECT SINGLE class_name, inactive FROM zxmcp_server
      WHERE area = @stored_area AND name = @stored_name
      INTO @DATA(row).
    IF sy-subrc <> 0 OR row-inactive = abap_true.
      unknown( area = stored_area
               name = stored_name ).
    ENDIF.

    TRY.
        result = instance_of( CONV #( row-class_name ) ).
      CATCH zcx_xmcp_error INTO DATA(broken).
        " Registered once, changed or deleted since: nothing the client can correct
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = broken->text
                    previous = broken.
    ENDTRY.
  ENDMETHOD.

  METHOD key_of.
    result = to_lower( condense( value ) ).
    IF result IS INITIAL OR strlen( result ) > c_key_length OR result CN c_key_characters.
      " English by design: the texts of this class go to developers and clients
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = |The { role } "{ value }" is not valid: use 1 to { c_key_length } letters, digits, hyphens or underscores|
                  category = zcx_xmcp_error=>c_category-invalid_input ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD instance_of.
    DATA instance TYPE REF TO object.

    TRY.
        CREATE OBJECT instance TYPE (class_name).
        result ?= instance.
      CATCH cx_sy_create_object_error cx_sy_move_cast_error INTO DATA(unusable).
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |Class { class_name } cannot serve: it must inherit from ZCL_XMCP_SERVER and be creatable without parameters|
                    category = zcx_xmcp_error=>c_category-invalid_input
                    previous = unusable ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

  METHOD unknown.
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING text     = |Unknown server: { area }/{ name }|
                category = zcx_xmcp_error=>c_category-not_found ##NO_TEXT.
  ENDMETHOD.

  METHOD check.
    key_of( value = area
            role  = `area` ).
    key_of( value = name
            role  = `name` ).
    instance_of( to_upper( condense( class_name ) ) ).
  ENDMETHOD.
ENDCLASS.
