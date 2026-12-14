"! <p class="shorttext synchronized" lang="en">XMCP: JSON data binding</p>
"! Internal. Converts ABAP data to a JSON document and back. Use
"! {@link zcl_xmcp_json.METH:from_data} and {@link zif_xmcp_json.METH:to_data}.
CLASS zcl_xmcp_json_binding DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    CLASS-METHODS to_json
      IMPORTING source        TYPE any
                options       TYPE zif_xmcp_json=>ty_options OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    CLASS-METHODS to_data
      IMPORTING json    TYPE REF TO zif_xmcp_json
                options TYPE zif_xmcp_json=>ty_options OPTIONAL
      CHANGING  target  TYPE any
      RAISING   zcx_xmcp_error.
    "! JSON member name of an ABAP component name
    CLASS-METHODS member_name
      IMPORTING abap_name     TYPE csequence
                name_mapping  TYPE zif_xmcp_json=>ty_name_mapping OPTIONAL
      RETURNING VALUE(result) TYPE string.
    CLASS-METHODS is_boolean
      IMPORTING type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE abap_bool.
    CLASS-METHODS is_timestamp
      IMPORTING type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE abap_bool.
    CLASS-METHODS is_numeric
      IMPORTING type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE abap_bool.

  PRIVATE SECTION.
    DATA options TYPE zif_xmcp_json=>ty_options.

    METHODS constructor
      IMPORTING options TYPE zif_xmcp_json=>ty_options.

    METHODS read_value
      IMPORTING source        TYPE any
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS read_structure
      IMPORTING source        TYPE any
                type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS read_table
      IMPORTING source        TYPE ANY TABLE
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS read_elementary
      IMPORTING source        TYPE any
                type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS read_timestamp
      IMPORTING source        TYPE any
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS read_reference
      IMPORTING source        TYPE any
                type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS fill_value
      IMPORTING json   TYPE REF TO zif_xmcp_json
                path   TYPE string
      CHANGING  target TYPE any
      RAISING   zcx_xmcp_error.

    METHODS fill_structure
      IMPORTING json   TYPE REF TO zif_xmcp_json
                path   TYPE string
                type   TYPE REF TO cl_abap_typedescr
      CHANGING  target TYPE any
      RAISING   zcx_xmcp_error.

    METHODS fill_table
      IMPORTING json   TYPE REF TO zif_xmcp_json
                path   TYPE string
      CHANGING  target TYPE ANY TABLE
      RAISING   zcx_xmcp_error.

    METHODS fill_elementary
      IMPORTING json   TYPE REF TO zif_xmcp_json
                path   TYPE string
                type   TYPE REF TO cl_abap_typedescr
      CHANGING  target TYPE any
      RAISING   zcx_xmcp_error.

    METHODS fill_number
      IMPORTING json   TYPE REF TO zif_xmcp_json
                path   TYPE string
                type   TYPE REF TO cl_abap_typedescr
      CHANGING  target TYPE any
      RAISING   zcx_xmcp_error.

    METHODS fill_timestamp
      IMPORTING json   TYPE REF TO zif_xmcp_json
                path   TYPE string
      CHANGING  target TYPE any
      RAISING   zcx_xmcp_error.

    METHODS json_name
      IMPORTING abap_name     TYPE csequence
      RETURNING VALUE(result) TYPE string.

    METHODS path_segment
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE string.




    METHODS mismatch
      IMPORTING path     TYPE string
                expected TYPE string
      RAISING   zcx_xmcp_error.

    METHODS unsupported
      IMPORTING type TYPE REF TO cl_abap_typedescr
      RAISING   zcx_xmcp_error.

ENDCLASS.


CLASS zcl_xmcp_json_binding IMPLEMENTATION.

  METHOD constructor.
    me->options = options.
  ENDMETHOD.

  METHOD to_json.
    result = NEW zcl_xmcp_json_binding( options )->read_value( source ).
  ENDMETHOD.

  METHOD to_data.
    IF json IS NOT BOUND.
      RETURN.
    ENDIF.
    NEW zcl_xmcp_json_binding( options )->fill_value( EXPORTING json   = json
                                                                path   = ``
                                                      CHANGING  target = target ).
  ENDMETHOD.

  METHOD mismatch.
    " error texts go to the MCP client and stay English, hence the NO_TEXT pragmas in this class
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING
        text     = |JSON value at "{ path }" is not { expected }| ##NO_TEXT
        category = zcx_xmcp_error=>c_category-invalid_input.
  ENDMETHOD.

  METHOD unsupported.
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING
        text     = |ABAP type { type->absolute_name } cannot be converted to or from JSON| ##NO_TEXT
        category = zcx_xmcp_error=>c_category-internal.
  ENDMETHOD.

  METHOD is_boolean.
    DATA(name) = type->get_relative_name( ).
    result = xsdbool( name = `ABAP_BOOL` OR name = `ABAP_BOOLEAN` OR name = `XSDBOOLEAN` ).
  ENDMETHOD.

  METHOD is_timestamp.
    DATA(name) = type->get_relative_name( ).
    result = xsdbool( name = `TIMESTAMP` OR name = `TIMESTAMPL`
                   OR name = `TZNTSTMPS` OR name = `TZNTSTMPL` ).
  ENDMETHOD.

  METHOD is_numeric.
    CASE type->type_kind.
      WHEN cl_abap_typedescr=>typekind_int
        OR cl_abap_typedescr=>typekind_int1
        OR cl_abap_typedescr=>typekind_int2
        OR cl_abap_typedescr=>typekind_packed
        OR cl_abap_typedescr=>typekind_decfloat16
        OR cl_abap_typedescr=>typekind_decfloat34
        OR cl_abap_typedescr=>typekind_float
        OR '8'. " int8; its constant does not exist on 7.40
        result = abap_true.
    ENDCASE.
  ENDMETHOD.

  METHOD json_name.
    result = member_name( abap_name    = abap_name
                          name_mapping = options-name_mapping ).
  ENDMETHOD.

  METHOD path_segment.
    result = replace( val  = name
                      sub  = `~`
                      with = `~0`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `/`
                      with = `~1`
                      occ  = 0 ).
  ENDMETHOD.

  METHOD read_value.
    DATA(type) = cl_abap_typedescr=>describe_by_data( source ).
    CASE type->kind.
      WHEN cl_abap_typedescr=>kind_struct.
        result = read_structure( source = source
                                 type   = type ).
      WHEN cl_abap_typedescr=>kind_table.
        result = read_table( source ).
      WHEN cl_abap_typedescr=>kind_elem.
        result = read_elementary( source = source
                                  type   = type ).
      WHEN cl_abap_typedescr=>kind_ref.
        result = read_reference( source = source
                                 type   = type ).
      WHEN OTHERS.
        unsupported( type ).
    ENDCASE.
  ENDMETHOD.

  METHOD read_structure.
    result = zcl_xmcp_json=>new_object( ).
    DATA(structure) = CAST cl_abap_structdescr( type ).
    LOOP AT structure->components ASSIGNING FIELD-SYMBOL(<component>).
      ASSIGN COMPONENT <component>-name OF STRUCTURE source TO FIELD-SYMBOL(<value>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF options-omit_initial = abap_true AND <value> IS INITIAL.
        CONTINUE.
      ENDIF.
      result->put_json( name  = json_name( <component>-name )
                        value = read_value( <value> ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD read_table.
    result = zcl_xmcp_json=>new_array( ).
    LOOP AT source ASSIGNING FIELD-SYMBOL(<line>).
      result->add_json( read_value( <line> ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD read_elementary.
    DATA text TYPE string.
    DATA binary TYPE xstring.

    CASE type->type_kind.
      WHEN cl_abap_typedescr=>typekind_char.
        IF is_boolean( type ) = abap_true.
          result = zcl_xmcp_json=>new_boolean( xsdbool( source = abap_true ) ).
        ELSE.
          text = source.
          result = zcl_xmcp_json=>new_string( text ).
        ENDIF.

      WHEN cl_abap_typedescr=>typekind_string OR cl_abap_typedescr=>typekind_num.
        text = source.
        result = zcl_xmcp_json=>new_string( text ).

      WHEN cl_abap_typedescr=>typekind_date.
        IF source IS INITIAL.
          result = zcl_xmcp_json=>new_null( ).
        ELSE.
          text = source.
          result = zcl_xmcp_json=>new_string( |{ text(4) }-{ text+4(2) }-{ text+6(2) }| ).
        ENDIF.

      WHEN cl_abap_typedescr=>typekind_time.
        text = source.
        result = zcl_xmcp_json=>new_string( |{ text(2) }:{ text+2(2) }:{ text+4(2) }| ).

      WHEN cl_abap_typedescr=>typekind_hex OR cl_abap_typedescr=>typekind_xstring.
        binary = source.
        result = zcl_xmcp_json=>new_string( zcl_xmcp_platform_text=>base64_encode( binary ) ).

      WHEN OTHERS.
        IF is_numeric( type ) = abap_false.
          unsupported( type ).
        ENDIF.
        IF is_timestamp( type ) = abap_true.
          result = read_timestamp( source ).
        ELSE.
          result = zcl_xmcp_json=>create_number( condense( |{ source }| ) ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD read_timestamp.
    IF source IS INITIAL.
      result = zcl_xmcp_json=>new_null( ).
      RETURN.
    ENDIF.

    DATA(text) = condense( |{ source }| ).
    SPLIT text AT `.` INTO DATA(whole) DATA(fraction).
    whole = |{ whole WIDTH = 14 ALIGN = RIGHT PAD = '0' }|.
    fraction = shift_right( val = fraction
                            sub = `0` ).
    IF fraction IS NOT INITIAL.
      fraction = `.` && fraction.
    ENDIF.
    result = zcl_xmcp_json=>new_string(
      |{ whole(4) }-{ whole+4(2) }-{ whole+6(2) }T{ whole+8(2) }:{ whole+10(2) }:{ whole+12(2) }{ fraction }Z| ).
  ENDMETHOD.

  METHOD read_reference.
    DATA object TYPE REF TO object.
    DATA json TYPE REF TO zif_xmcp_json.

    IF type->type_kind <> cl_abap_typedescr=>typekind_oref.
      unsupported( type ).
    ENDIF.
    object ?= source.
    IF object IS NOT BOUND.
      result = zcl_xmcp_json=>new_null( ).
      RETURN.
    ENDIF.
    TRY.
        json ?= object.
        result = json.
      CATCH cx_sy_move_cast_error.
        unsupported( type ).
    ENDTRY.
  ENDMETHOD.

  METHOD fill_value.
    IF json->exists( ) = abap_false.
      RETURN.
    ENDIF.
    IF json->kind( ) = zif_xmcp_json=>c_kind-null.
      CLEAR target.
      RETURN.
    ENDIF.

    DATA(type) = cl_abap_typedescr=>describe_by_data( target ).
    CASE type->kind.
      WHEN cl_abap_typedescr=>kind_struct.
        fill_structure( EXPORTING json   = json
                                  path   = path
                                  type   = type
                        CHANGING  target = target ).
      WHEN cl_abap_typedescr=>kind_table.
        fill_table( EXPORTING json   = json
                              path   = path
                    CHANGING  target = target ).
      WHEN cl_abap_typedescr=>kind_elem.
        fill_elementary( EXPORTING json   = json
                                   path   = path
                                   type   = type
                         CHANGING  target = target ).
      WHEN cl_abap_typedescr=>kind_ref.
        IF type->type_kind = cl_abap_typedescr=>typekind_oref.
          IF CAST cl_abap_refdescr( type )->get_referenced_type( )->absolute_name = `\INTERFACE=ZIF_XMCP_JSON`.
            target = json.
            RETURN.
          ENDIF.
        ENDIF.
        unsupported( type ).
      WHEN OTHERS.
        unsupported( type ).
    ENDCASE.
  ENDMETHOD.

  METHOD fill_structure.
    IF json->kind( ) <> zif_xmcp_json=>c_kind-object.
      mismatch( path     = path
                expected = `an object` ) ##NO_TEXT.
    ENDIF.

    DATA(structure) = CAST cl_abap_structdescr( type ).
    LOOP AT structure->components ASSIGNING FIELD-SYMBOL(<component>).
      ASSIGN COMPONENT <component>-name OF STRUCTURE target TO FIELD-SYMBOL(<value>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(name) = json_name( <component>-name ).
      fill_value( EXPORTING json   = json->get( path_segment( name ) )
                            path   = |{ path }/{ name }|
                  CHANGING  target = <value> ).
    ENDLOOP.
  ENDMETHOD.

  METHOD fill_table.
    DATA line TYPE REF TO data.
    FIELD-SYMBOLS <line> TYPE any.

    IF json->kind( ) <> zif_xmcp_json=>c_kind-array.
      mismatch( path     = path
                expected = `an array` ) ##NO_TEXT.
    ENDIF.

    CLEAR target.
    DATA(items) = json->items( ).
    LOOP AT items INTO DATA(item).
      DATA(index) = sy-tabix - 1.
      CREATE DATA line LIKE LINE OF target.
      ASSIGN line->* TO <line>.
      fill_value( EXPORTING json   = item
                            path   = |{ path }/{ index }|
                  CHANGING  target = <line> ).
      INSERT <line> INTO TABLE target.
    ENDLOOP.
  ENDMETHOD.

  METHOD fill_elementary.
    DATA binary TYPE xstring.
    DATA digits TYPE string.

    DATA(kind) = json->kind( ).
    IF kind = zif_xmcp_json=>c_kind-object OR kind = zif_xmcp_json=>c_kind-array.
      mismatch( path     = path
                expected = `a simple value` ) ##NO_TEXT.
    ENDIF.
    DATA(text) = json->as_string( ).

    CASE type->type_kind.
      WHEN cl_abap_typedescr=>typekind_char.
        IF is_boolean( type ) = abap_true.
          IF kind <> zif_xmcp_json=>c_kind-boolean.
            mismatch( path     = path
                      expected = `a boolean` ) ##NO_TEXT.
          ENDIF.
          target = json->as_boolean( ).
        ELSE.
          target = text.
        ENDIF.

      WHEN cl_abap_typedescr=>typekind_string OR cl_abap_typedescr=>typekind_num.
        target = text.

      WHEN cl_abap_typedescr=>typekind_date.
        IF strlen( text ) = 10.
          IF text+4(1) = `-` AND text+7(1) = `-`.
            digits = text(4) && text+5(2) && text+8(2).
          ENDIF.
        ENDIF.
        IF digits IS INITIAL OR NOT digits CO `0123456789`.
          mismatch( path     = path
                    expected = `a date (YYYY-MM-DD)` ) ##NO_TEXT.
        ENDIF.
        target = digits.

      WHEN cl_abap_typedescr=>typekind_time.
        IF strlen( text ) = 8.
          IF text+2(1) = `:` AND text+5(1) = `:`.
            digits = text(2) && text+3(2) && text+6(2).
          ENDIF.
        ENDIF.
        IF digits IS INITIAL OR NOT digits CO `0123456789`.
          mismatch( path     = path
                    expected = `a time (HH:MM:SS)` ) ##NO_TEXT.
        ENDIF.
        target = digits.

      WHEN cl_abap_typedescr=>typekind_hex OR cl_abap_typedescr=>typekind_xstring.
        binary = zcl_xmcp_platform_text=>base64_decode( text ).
        target = binary.

      WHEN OTHERS.
        IF is_numeric( type ) = abap_false.
          unsupported( type ).
        ENDIF.
        IF is_timestamp( type ) = abap_true.
          fill_timestamp( EXPORTING json   = json
                                    path   = path
                          CHANGING  target = target ).
        ELSE.
          fill_number( EXPORTING json   = json
                                 path   = path
                                 type   = type
                       CHANGING  target = target ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD fill_number.
    DATA number TYPE decfloat34.

    DATA(kind) = json->kind( ).
    DATA(text) = condense( to_upper( json->as_string( ) ) ).
    IF ( kind <> zif_xmcp_json=>c_kind-number AND kind <> zif_xmcp_json=>c_kind-string ) OR text IS INITIAL.
      mismatch( path     = path
                expected = `a number` ) ##NO_TEXT.
    ENDIF.

    TRY.
        number = text.
      CATCH cx_sy_conversion_error.
        mismatch( path     = path
                  expected = `a number` ) ##NO_TEXT.
    ENDTRY.

    CASE type->type_kind.
      WHEN cl_abap_typedescr=>typekind_int
        OR cl_abap_typedescr=>typekind_int1
        OR cl_abap_typedescr=>typekind_int2
        OR '8'.
        IF number <> trunc( number ).
          mismatch( path     = path
                    expected = `a whole number` ) ##NO_TEXT.
        ENDIF.
    ENDCASE.

    TRY.
        target = number.
      CATCH cx_sy_conversion_error.
        mismatch( path     = path
                  expected = `a number that fits the target type` ) ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

  METHOD fill_timestamp.
    DATA number TYPE decfloat34.

    DATA(text) = json->as_string( ).
    IF strlen( text ) < 19.
      mismatch( path     = path
                expected = `a time stamp (YYYY-MM-DDTHH:MM:SSZ)` ) ##NO_TEXT.
    ENDIF.

    DATA(digits) = text(4) && text+5(2) && text+8(2) && text+11(2) && text+14(2) && text+17(2).
    DATA(rest) = to_upper( substring( val = text
                                      off = 19
                                      len = strlen( text ) - 19 ) ).
    IF rest IS NOT INITIAL.
      DATA(last) = strlen( rest ) - 1.
      IF rest+last(1) = `Z`.
        rest = rest(last).
      ENDIF.
    ENDIF.
    IF rest IS NOT INITIAL.
      IF rest(1) <> `.`.
        mismatch( path     = path
                  expected = `a time stamp in UTC (ending with Z)` ) ##NO_TEXT.
      ENDIF.
      digits = digits && rest.
    ENDIF.
    IF NOT digits CO `0123456789.`.
      mismatch( path     = path
                expected = `a time stamp (YYYY-MM-DDTHH:MM:SSZ)` ) ##NO_TEXT.
    ENDIF.

    TRY.
        number = digits.
        target = number.
      CATCH cx_sy_conversion_error.
        mismatch( path     = path
                  expected = `a time stamp (YYYY-MM-DDTHH:MM:SSZ)` ) ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

  METHOD member_name.
    DATA parts TYPE zif_xmcp_json=>ty_names.

    CASE name_mapping.
      WHEN zif_xmcp_json=>c_name_mapping-unchanged.
        result = abap_name.
      WHEN zif_xmcp_json=>c_name_mapping-lower_case.
        result = to_lower( abap_name ).
      WHEN OTHERS.
        DATA(lower) = to_lower( abap_name ).
        SPLIT lower AT `_` INTO TABLE parts.
        LOOP AT parts INTO DATA(part).
          IF part IS INITIAL.
            CONTINUE.
          ENDIF.
          IF result IS INITIAL.
            result = part.
          ELSEIF strlen( part ) = 1.
            result = result && to_upper( part ).
          ELSE.
            result = result && to_upper( part(1) ) && substring( val = part
                                                                 off = 1 ).
          ENDIF.
        ENDLOOP.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.

