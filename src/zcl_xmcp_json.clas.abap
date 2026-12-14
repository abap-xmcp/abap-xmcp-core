"! <p class="shorttext synchronized" lang="en">XMCP: JSON factory and document model</p>
"! Entry point for JSON in XMCP: parse a text, build a document or convert
"! ABAP data. All values are handled through {@link zif_xmcp_json}.
CLASS zcl_xmcp_json DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE
  GLOBAL FRIENDS zcl_xmcp_json_parser zcl_xmcp_json_binding.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_json.

    "! Parses a JSON text (RFC 8259, strict)
    CLASS-METHODS parse
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    CLASS-METHODS new_object
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS new_array
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS new_string
      IMPORTING value         TYPE csequence
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS new_number
      IMPORTING value         TYPE numeric
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS new_boolean
      IMPORTING value         TYPE abap_bool
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS new_null
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    "! The value that stands for "not there"
    CLASS-METHODS missing
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    "! Converts an ABAP structure, table or elementary value
    CLASS-METHODS from_data
      IMPORTING source        TYPE any
                options       TYPE zif_xmcp_json=>ty_options OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    CLASS-METHODS class_constructor.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_member,
        name  TYPE string,
        value TYPE REF TO zif_xmcp_json,
      END OF ty_member.
    TYPES ty_members TYPE STANDARD TABLE OF ty_member WITH EMPTY KEY
                     WITH NON-UNIQUE SORTED KEY by_name COMPONENTS name.

    CLASS-DATA missing_node TYPE REF TO zcl_xmcp_json.

    DATA node_kind TYPE zif_xmcp_json=>ty_kind.
    DATA text TYPE string.
    DATA flag TYPE abap_bool.
    DATA members TYPE ty_members.
    DATA elements TYPE zif_xmcp_json=>ty_items.

    "! Number from a literal that is already valid JSON
    CLASS-METHODS create_number
      IMPORTING literal       TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS constructor
      IMPORTING kind TYPE zif_xmcp_json=>ty_kind.

    METHODS put
      IMPORTING name  TYPE string
                value TYPE REF TO zif_xmcp_json.

    METHODS add
      IMPORTING value TYPE REF TO zif_xmcp_json.

    METHODS write
      IMPORTING indent    TYPE abap_bool
                level     TYPE i
      CHANGING  fragments TYPE zif_xmcp_json=>ty_names.

    METHODS line_break
      IMPORTING level         TYPE i
      RETURNING VALUE(result) TYPE string.

    METHODS quote
      IMPORTING value         TYPE string
      RETURNING VALUE(result) TYPE string.

    METHODS to_decfloat
      EXPORTING number        TYPE decfloat34
      RETURNING VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS zcl_xmcp_json IMPLEMENTATION.

  METHOD class_constructor.
    missing_node = NEW #( zif_xmcp_json=>c_kind-missing ).
  ENDMETHOD.

  METHOD constructor.
    node_kind = kind.
  ENDMETHOD.

  METHOD parse.
    result = zcl_xmcp_json_parser=>parse( text ).
  ENDMETHOD.

  METHOD new_object.
    result = NEW zcl_xmcp_json( zif_xmcp_json=>c_kind-object ).
  ENDMETHOD.

  METHOD new_array.
    result = NEW zcl_xmcp_json( zif_xmcp_json=>c_kind-array ).
  ENDMETHOD.

  METHOD new_string.
    DATA(node) = NEW zcl_xmcp_json( zif_xmcp_json=>c_kind-string ).
    node->text = value.
    result = node.
  ENDMETHOD.

  METHOD new_number.
    result = create_number( condense( |{ value }| ) ).
  ENDMETHOD.

  METHOD create_number.
    DATA(node) = NEW zcl_xmcp_json( zif_xmcp_json=>c_kind-number ).
    node->text = literal.
    result = node.
  ENDMETHOD.

  METHOD new_boolean.
    DATA(node) = NEW zcl_xmcp_json( zif_xmcp_json=>c_kind-boolean ).
    node->flag = xsdbool( value = abap_true ).
    result = node.
  ENDMETHOD.

  METHOD new_null.
    result = NEW zcl_xmcp_json( zif_xmcp_json=>c_kind-null ).
  ENDMETHOD.

  METHOD missing.
    result = missing_node.
  ENDMETHOD.

  METHOD from_data.
    result = zcl_xmcp_json_binding=>to_json( source  = source
                                             options = options ).
  ENDMETHOD.

  METHOD put.
    IF node_kind <> zif_xmcp_json=>c_kind-object.
      " texts of programming errors stay English
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING
          text = |JSON: member "{ name }" cannot be set, the value is not an object| ##NO_TEXT.
    ENDIF.
    IF value IS NOT BOUND.
      RETURN.
    ENDIF.
    IF value->exists( ) = abap_false.
      RETURN.
    ENDIF.

    READ TABLE members WITH KEY by_name COMPONENTS name = name ASSIGNING FIELD-SYMBOL(<member>).
    IF sy-subrc = 0.
      <member>-value = value.
    ELSE.
      APPEND VALUE #( name  = name
                      value = value ) TO members.
    ENDIF.
  ENDMETHOD.

  METHOD add.
    IF node_kind <> zif_xmcp_json=>c_kind-array.
      " texts of programming errors stay English
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING
          text = `JSON: an element cannot be added, the value is not an array` ##NO_TEXT.
    ENDIF.
    IF value IS NOT BOUND.
      RETURN.
    ENDIF.
    IF value->exists( ) = abap_false.
      RETURN.
    ENDIF.

    APPEND value TO elements.
  ENDMETHOD.

  METHOD line_break.
    result = |\n| && repeat( val = `  `
                             occ = level ).
  ENDMETHOD.

  METHOD quote.
    result = |"{ escape( val    = value
                         format = cl_abap_format=>e_json_string ) }"|.
  ENDMETHOD.

  METHOD write.
    DATA first TYPE abap_bool VALUE abap_true.

    CASE node_kind.
      WHEN zif_xmcp_json=>c_kind-object.
        IF members IS INITIAL.
          APPEND `{}` TO fragments.
          RETURN.
        ENDIF.
        APPEND `{` TO fragments.
        LOOP AT members ASSIGNING FIELD-SYMBOL(<member>).
          IF first = abap_false.
            APPEND `,` TO fragments.
          ENDIF.
          first = abap_false.
          IF indent = abap_true.
            APPEND line_break( level + 1 ) TO fragments.
            APPEND quote( <member>-name ) && `: ` TO fragments.
          ELSE.
            APPEND quote( <member>-name ) && `:` TO fragments.
          ENDIF.
          CAST zcl_xmcp_json( <member>-value )->write( EXPORTING indent    = indent
                                                                 level     = level + 1
                                                       CHANGING  fragments = fragments ).
        ENDLOOP.
        IF indent = abap_true.
          APPEND line_break( level ) TO fragments.
        ENDIF.
        APPEND `}` TO fragments.

      WHEN zif_xmcp_json=>c_kind-array.
        IF elements IS INITIAL.
          APPEND `[]` TO fragments.
          RETURN.
        ENDIF.
        APPEND `[` TO fragments.
        LOOP AT elements INTO DATA(element).
          IF first = abap_false.
            APPEND `,` TO fragments.
          ENDIF.
          first = abap_false.
          IF indent = abap_true.
            APPEND line_break( level + 1 ) TO fragments.
          ENDIF.
          CAST zcl_xmcp_json( element )->write( EXPORTING indent    = indent
                                                          level     = level + 1
                                                CHANGING  fragments = fragments ).
        ENDLOOP.
        IF indent = abap_true.
          APPEND line_break( level ) TO fragments.
        ENDIF.
        APPEND `]` TO fragments.

      WHEN zif_xmcp_json=>c_kind-string.
        APPEND quote( text ) TO fragments.

      WHEN zif_xmcp_json=>c_kind-number.
        APPEND text TO fragments.

      WHEN zif_xmcp_json=>c_kind-boolean.
        IF flag = abap_true.
          APPEND `true` TO fragments.
        ELSE.
          APPEND `false` TO fragments.
        ENDIF.

      WHEN OTHERS.
        APPEND `null` TO fragments.
    ENDCASE.
  ENDMETHOD.

  METHOD to_decfloat.
    CLEAR number.
    IF node_kind <> zif_xmcp_json=>c_kind-number AND node_kind <> zif_xmcp_json=>c_kind-string.
      RETURN.
    ENDIF.
    DATA(literal) = condense( to_upper( text ) ).
    IF literal IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        number = literal.
        result = abap_true.
      CATCH cx_sy_conversion_error.
        CLEAR number.
    ENDTRY.
  ENDMETHOD.

  METHOD zif_xmcp_json~kind.
    result = node_kind.
  ENDMETHOD.

  METHOD zif_xmcp_json~exists.
    result = xsdbool( node_kind <> zif_xmcp_json=>c_kind-missing ).
  ENDMETHOD.

  METHOD zif_xmcp_json~get.
    IF path IS INITIAL.
      result = me.
      RETURN.
    ENDIF.

    SPLIT path AT `/` INTO DATA(head) DATA(tail).
    head = replace( val  = head
                    sub  = `~1`
                    with = `/`
                    occ  = 0 ).
    head = replace( val  = head
                    sub  = `~0`
                    with = `~`
                    occ  = 0 ).

    result = missing_node.
    CASE node_kind.
      WHEN zif_xmcp_json=>c_kind-object.
        READ TABLE members WITH KEY by_name COMPONENTS name = head ASSIGNING FIELD-SYMBOL(<member>).
        IF sy-subrc = 0.
          result = <member>-value->get( tail ).
        ENDIF.
      WHEN zif_xmcp_json=>c_kind-array.
        IF head IS NOT INITIAL AND head CO `0123456789` AND strlen( head ) <= 9.
          DATA(index) = CONV i( head ) + 1.
          READ TABLE elements INDEX index INTO DATA(element).
          IF sy-subrc = 0.
            result = element->get( tail ).
          ENDIF.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD zif_xmcp_json~as_string.
    CASE node_kind.
      WHEN zif_xmcp_json=>c_kind-string OR zif_xmcp_json=>c_kind-number.
        result = text.
      WHEN zif_xmcp_json=>c_kind-boolean.
        IF flag = abap_true.
          result = `true`.
        ELSE.
          result = `false`.
        ENDIF.
      WHEN OTHERS.
        result = fallback.
    ENDCASE.
  ENDMETHOD.

  METHOD zif_xmcp_json~as_integer.
    result = fallback.
    to_decfloat( IMPORTING number = DATA(number)
                 RECEIVING result = DATA(is_number) ).
    IF is_number = abap_false.
      RETURN.
    ENDIF.
    TRY.
        result = EXACT #( number ).
      CATCH cx_sy_conversion_error.
        result = fallback.
    ENDTRY.
  ENDMETHOD.

  METHOD zif_xmcp_json~as_number.
    to_decfloat( IMPORTING number = DATA(number)
                 RECEIVING result = DATA(is_number) ).
    IF is_number = abap_true.
      result = number.
    ELSE.
      result = fallback.
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_json~as_boolean.
    result = fallback.
    CASE node_kind.
      WHEN zif_xmcp_json=>c_kind-boolean.
        result = flag.
      WHEN zif_xmcp_json=>c_kind-string.
        IF text = `true`.
          result = abap_true.
        ELSEIF text = `false`.
          result = abap_false.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD zif_xmcp_json~names.
    LOOP AT members ASSIGNING FIELD-SYMBOL(<member>).
      APPEND <member>-name TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD zif_xmcp_json~items.
    CASE node_kind.
      WHEN zif_xmcp_json=>c_kind-array.
        result = elements.
      WHEN zif_xmcp_json=>c_kind-object.
        LOOP AT members ASSIGNING FIELD-SYMBOL(<member>).
          APPEND <member>-value TO result.
        ENDLOOP.
    ENDCASE.
  ENDMETHOD.

  METHOD zif_xmcp_json~to_data.
    zcl_xmcp_json_binding=>to_data( EXPORTING json    = me
                                              options = options
                                    CHANGING  target  = target ).
  ENDMETHOD.

  METHOD zif_xmcp_json~put_string.
    put( name  = name
         value = new_string( value ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~put_number.
    put( name  = name
         value = new_number( value ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~put_boolean.
    put( name  = name
         value = new_boolean( value ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~put_null.
    put( name  = name
         value = new_null( ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~put_data.
    put( name  = name
         value = from_data( source  = source
                            options = options ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~put_json.
    put( name  = name
         value = value ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~put_object.
    result = new_object( ).
    put( name  = name
         value = result ).
  ENDMETHOD.

  METHOD zif_xmcp_json~put_array.
    result = new_array( ).
    put( name  = name
         value = result ).
  ENDMETHOD.

  METHOD zif_xmcp_json~remove.
    DELETE members WHERE name = name.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_string.
    add( new_string( value ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_number.
    add( new_number( value ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_boolean.
    add( new_boolean( value ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_null.
    add( new_null( ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_data.
    add( from_data( source  = source
                    options = options ) ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_json.
    add( value ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_json~add_object.
    result = new_object( ).
    add( result ).
  ENDMETHOD.

  METHOD zif_xmcp_json~add_array.
    result = new_array( ).
    add( result ).
  ENDMETHOD.

  METHOD zif_xmcp_json~to_string.
    DATA fragments TYPE zif_xmcp_json=>ty_names.

    write( EXPORTING indent    = indent
                     level     = 0
           CHANGING  fragments = fragments ).
    result = concat_lines_of( table = fragments ).
  ENDMETHOD.

ENDCLASS.

