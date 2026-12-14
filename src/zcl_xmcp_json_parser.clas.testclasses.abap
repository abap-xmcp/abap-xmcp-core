CLASS ltc_parser DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS parses_scalars FOR TESTING RAISING zcx_xmcp_error.
    METHODS parses_nested_with_whitespace FOR TESTING RAISING zcx_xmcp_error.
    METHODS parses_empty_containers FOR TESTING RAISING zcx_xmcp_error.
    METHODS keeps_number_text FOR TESTING RAISING zcx_xmcp_error.
    METHODS decodes_simple_escapes FOR TESTING RAISING zcx_xmcp_error.
    METHODS decodes_unicode_escapes FOR TESTING RAISING zcx_xmcp_error.
    METHODS decodes_surrogate_pair FOR TESTING RAISING zcx_xmcp_error.
    METHODS replaces_lone_surrogate FOR TESTING RAISING zcx_xmcp_error.
    METHODS round_trip_is_identical FOR TESTING RAISING zcx_xmcp_error.
    METHODS last_duplicate_wins FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_invalid_documents FOR TESTING.
    METHODS reports_offset FOR TESTING.
    METHODS limits_nesting_depth FOR TESTING RAISING zcx_xmcp_error.

    METHODS is_rejected
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS ltc_parser IMPLEMENTATION.

  METHOD is_rejected.
    TRY.
        zcl_xmcp_json=>parse( text ).
      CATCH zcx_xmcp_error.
        result = abap_true.
    ENDTRY.
  ENDMETHOD.

  METHOD parses_scalars.
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = zcl_xmcp_json=>parse( `true` )->as_boolean( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-boolean
                                        act = zcl_xmcp_json=>parse( `false` )->kind( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-null
                                        act = zcl_xmcp_json=>parse( `null` )->kind( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `x y`
                                        act = zcl_xmcp_json=>parse( `"x y"` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = zcl_xmcp_json=>parse( ` 12 ` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = ``
                                        act = zcl_xmcp_json=>parse( `""` )->as_string( fallback = `x` ) ).
  ENDMETHOD.

  METHOD parses_nested_with_whitespace.
    DATA(json) = zcl_xmcp_json=>parse( | \{ "a" :\t[ 1 ,\r\n \{ "b" : "c" \} ] \} | ).

    cl_abap_unit_assert=>assert_equals( exp = `c`
                                        act = json->get( `a/1/b` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"a":[1,{"b":"c"}]}`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD parses_empty_containers.
    cl_abap_unit_assert=>assert_equals( exp = `{}`
                                        act = zcl_xmcp_json=>parse( `{ }` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[]`
                                        act = zcl_xmcp_json=>parse( `[ ]` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `[[],{}]`
                                        act = zcl_xmcp_json=>parse( `[[],{}]` )->to_string( ) ).
  ENDMETHOD.

  METHOD keeps_number_text.
    DATA half TYPE decfloat34 VALUE '-0.5'.
    DATA small TYPE decfloat34 VALUE '0.0025'.
    DATA(text) = `[1e5,-0.5,2.5E-3,12345678901234567890,0,-0]`.

    DATA(json) = zcl_xmcp_json=>parse( text ).

    cl_abap_unit_assert=>assert_equals( exp = text
                                        act = json->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 100000
                                        act = json->get( `0` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = half
                                        act = json->get( `1` )->as_number( ) ).
    cl_abap_unit_assert=>assert_equals( exp = small
                                        act = json->get( `2` )->as_number( ) ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = json->get( `3` )->as_integer( fallback = -1 ) ).
  ENDMETHOD.

  METHOD decodes_simple_escapes.
    DATA(json) = zcl_xmcp_json=>parse( `"a\nb\tc\"d\\e\/f\rg"` ).

    cl_abap_unit_assert=>assert_equals( exp = |a\nb\tc"d\\e/f\rg|
                                        act = json->as_string( ) ).

    DATA(controls) = zcl_xmcp_json=>parse( `"\b\f"` )->as_string( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_platform_text=>from_code_point( 8 )
                                           && zcl_xmcp_platform_text=>from_code_point( 12 )
                                        act = controls ).
  ENDMETHOD.

  METHOD decodes_unicode_escapes.
    DATA(json) = zcl_xmcp_json=>parse( `"ä€A"` ).

    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_platform_text=>from_code_point( 228 )
                                           && zcl_xmcp_platform_text=>from_code_point( 8364 )
                                           && `A`
                                        act = json->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = strlen( json->as_string( ) ) ).
  ENDMETHOD.

  METHOD decodes_surrogate_pair.
    DATA(json) = zcl_xmcp_json=>parse( `"😀"` ).

    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_platform_text=>from_code_point( 128512 )
                                        act = json->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = strlen( json->as_string( ) ) ).
  ENDMETHOD.

  METHOD replaces_lone_surrogate.
    DATA(json) = zcl_xmcp_json=>parse( `"\ud83dx"` ).

    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_platform_text=>from_code_point( 65533 ) && `x`
                                        act = json->as_string( ) ).
  ENDMETHOD.

  METHOD round_trip_is_identical.
    DATA(text) = `{"a":[1,2,{"b":null}],"c":"x\ny \"z\"","d":false,"e":{"f":[]},"g":-1.5e+10}`.

    cl_abap_unit_assert=>assert_equals( exp = text
                                        act = zcl_xmcp_json=>parse( text )->to_string( ) ).
  ENDMETHOD.

  METHOD last_duplicate_wins.
    DATA(json) = zcl_xmcp_json=>parse( `{"a":1,"b":0,"a":2}` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = json->get( `a` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( json->names( ) ) ).
  ENDMETHOD.

  METHOD rejects_invalid_documents.
    DATA invalid TYPE zif_xmcp_json=>ty_names.

    APPEND `` TO invalid.
    APPEND `   ` TO invalid.
    APPEND `{` TO invalid.
    APPEND `[` TO invalid.
    APPEND `[1,]` TO invalid.
    APPEND `[1 2]` TO invalid.
    APPEND `{"a":1,}` TO invalid.
    APPEND `{"a" 1}` TO invalid.
    APPEND `{a:1}` TO invalid.
    APPEND `{'a':1}` TO invalid.
    APPEND `{"a":}` TO invalid.
    APPEND `01` TO invalid.
    APPEND `1.` TO invalid.
    APPEND `.5` TO invalid.
    APPEND `-` TO invalid.
    APPEND `+1` TO invalid.
    APPEND `1e` TO invalid.
    APPEND `1e+` TO invalid.
    APPEND `"abc` TO invalid.
    APPEND `"a\x"` TO invalid.
    APPEND `"a\` TO invalid.
    APPEND `"\u12G4"` TO invalid.
    APPEND `"\u12"` TO invalid.
    APPEND `tru` TO invalid.
    APPEND `nul` TO invalid.
    APPEND `True` TO invalid.
    APPEND `[1] x` TO invalid.
    APPEND `{} {}` TO invalid.
    APPEND `// comment` TO invalid.
    APPEND |"a\tb"| TO invalid.
    APPEND |"a\nb"| TO invalid.

    LOOP AT invalid INTO DATA(text).
      cl_abap_unit_assert=>assert_true( act = is_rejected( text )
                                        msg = |Accepted invalid JSON: { text }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD reports_offset.
    DATA message TYPE string.

    TRY.
        zcl_xmcp_json=>parse( `[1,]` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        message = error->get_text( ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-protocol
                                            act = error->category ).
    ENDTRY.

    cl_abap_unit_assert=>assert_equals( exp = `JSON parse error at offset 3: expected a value`
                                        act = message ).
  ENDMETHOD.

  METHOD limits_nesting_depth.
    DATA(allowed) = repeat( val = `[`
                            occ = 100 ) && repeat( val = `]`
                                                   occ = 100 ).
    DATA(too_deep) = repeat( val = `[`
                             occ = 101 ) && repeat( val = `]`
                                                    occ = 101 ).

    cl_abap_unit_assert=>assert_equals( exp = allowed
                                        act = zcl_xmcp_json=>parse( allowed )->to_string( ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( too_deep ) ).
  ENDMETHOD.

ENDCLASS.
