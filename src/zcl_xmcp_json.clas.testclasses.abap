CLASS ltc_document DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS builds_object_in_order FOR TESTING.
    METHODS replaces_member_keeps_position FOR TESTING.
    METHODS removes_member FOR TESTING.
    METHODS writes_nested_values FOR TESTING.
    METHODS writes_indented FOR TESTING.
    METHODS writes_numbers FOR TESTING.
    METHODS escapes_strings FOR TESTING.
    METHODS escapes_control_characters FOR TESTING.
    METHODS get_follows_path FOR TESTING.
    METHODS get_missing_returns_fallback FOR TESTING.
    METHODS path_escapes_slash_and_tilde FOR TESTING.
    METHODS converts_between_kinds FOR TESTING.
    METHODS as_integer_rejects_fraction FOR TESTING.
    METHODS lists_names_and_items FOR TESTING.
    METHODS ignores_missing_value FOR TESTING.
    METHODS put_on_array_is_misuse FOR TESTING.
    METHODS add_on_object_is_misuse FOR TESTING.

ENDCLASS.


CLASS ltc_document IMPLEMENTATION.

  METHOD builds_object_in_order.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_number( name  = `b`
                      value = 1 )->put_string( name  = `a`
                                               value = `x` )->put_boolean( name  = `c`
                                                                           value = abap_true )->put_null( `d` ).

    cl_abap_unit_assert=>assert_equals( exp = `{"b":1,"a":"x","c":true,"d":null}`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD replaces_member_keeps_position.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_number( name  = `a`
                      value = 1 )->put_number( name  = `b`
                                               value = 2 )->put_string( name  = `a`
                                                                        value = `new` ).

    cl_abap_unit_assert=>assert_equals( exp = `{"a":"new","b":2}`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD removes_member.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_number( name  = `a`
                      value = 1 )->put_number( name  = `b`
                                               value = 2 )->remove( `a` ).

    cl_abap_unit_assert=>assert_equals( exp = `{"b":2}`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD writes_nested_values.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_object( `limits` )->put_number( name  = `maxRows`
                                              value = 100 ).
    DATA(list) = json->put_array( `list` ).
    list->add_string( `a` )->add_number( 2 )->add_boolean( abap_false )->add_null( ).
    list->add_object( )->put_string( name  = `k`
                                     value = `v` ).
    list->add_array( ).
    json->put_object( `empty` ).

    cl_abap_unit_assert=>assert_equals(
      exp = `{"limits":{"maxRows":100},"list":["a",2,false,null,{"k":"v"},[]],"empty":{}}`
      act = json->to_string( ) ).
  ENDMETHOD.

  METHOD writes_indented.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_number( name  = `a`
                      value = 1 ).
    json->put_array( `b` )->add_boolean( abap_true ).

    cl_abap_unit_assert=>assert_equals( exp = |\{\n  "a": 1,\n  "b": [\n    true\n  ]\n\}|
                                        act = json->to_string( indent = abap_true ) ).
  ENDMETHOD.

  METHOD writes_numbers.
    DATA amount TYPE p LENGTH 8 DECIMALS 2 VALUE '-12.50'.
    DATA ratio TYPE decfloat34 VALUE '0.125'.

    DATA(json) = zcl_xmcp_json=>new_array( ).
    json->add_number( -5 )->add_number( amount )->add_number( ratio )->add_number( 0 ).

    cl_abap_unit_assert=>assert_equals( exp = `[-5,-12.50,0.125,0]`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD escapes_strings.
    DATA(json) = zcl_xmcp_json=>new_string( |a"b\\c\nd\te\rf/g| ).

    cl_abap_unit_assert=>assert_equals( exp = `"a\"b\\c\nd\te\rf/g"`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD escapes_control_characters.
    DATA(json) = zcl_xmcp_json=>new_string( zcl_xmcp_platform_text=>from_code_point( 1 ) ).

    cl_abap_unit_assert=>assert_equals( exp = `"\u0001"`
                                        act = to_lower( json->to_string( ) ) ).
  ENDMETHOD.

  METHOD get_follows_path.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    DATA(items) = json->put_object( `params` )->put_array( `items` ).
    items->add_object( )->put_number( name  = `id`
                                      value = 7 ).
    items->add_object( )->put_number( name  = `id`
                                      value = 8 ).

    cl_abap_unit_assert=>assert_equals( exp = 8
                                        act = json->get( `params/items/1/id` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-array
                                        act = json->get( `params/items` )->kind( ) ).
    cl_abap_unit_assert=>assert_equals( exp = json
                                        act = json->get( `` ) ).
  ENDMETHOD.

  METHOD get_missing_returns_fallback.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_array( `list` )->add_number( 1 ).

    cl_abap_unit_assert=>assert_false( json->get( `nothing/here` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( json->get( `list/5` )->exists( ) ).
    cl_abap_unit_assert=>assert_false( json->get( `list/x` )->exists( ) ).
    cl_abap_unit_assert=>assert_true( json->get( `list/0` )->exists( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 50
                                        act = json->get( `maxRows` )->as_integer( fallback = 50 ) ).
    cl_abap_unit_assert=>assert_equals( exp = `none`
                                        act = json->get( `name` )->as_string( fallback = `none` ) ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = json->get( `flag` )->as_boolean( fallback = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( exp = `null`
                                        act = json->get( `name` )->to_string( ) ).
  ENDMETHOD.

  METHOD path_escapes_slash_and_tilde.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_string( name  = `a/b`
                      value = `slash` )->put_string( name  = `c~d`
                                                     value = `tilde` ).

    cl_abap_unit_assert=>assert_equals( exp = `slash`
                                        act = json->get( `a~1b` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `tilde`
                                        act = json->get( `c~0d` )->as_string( ) ).
  ENDMETHOD.

  METHOD converts_between_kinds.
    DATA expected TYPE decfloat34 VALUE '2.5'.

    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = zcl_xmcp_json=>new_string( `12` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `12`
                                        act = zcl_xmcp_json=>new_number( 12 )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `true`
                                        act = zcl_xmcp_json=>new_boolean( abap_true )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = zcl_xmcp_json=>new_string( `true` )->as_boolean( ) ).
    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = zcl_xmcp_json=>new_string( `2.5` )->as_number( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = zcl_xmcp_json=>new_string( `abc` )->as_integer( fallback = 3 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = zcl_xmcp_json=>new_string( `` )->as_integer( fallback = 4 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = zcl_xmcp_json=>new_null( )->as_integer( fallback = 5 ) ).
  ENDMETHOD.

  METHOD as_integer_rejects_fraction.
    DATA ratio TYPE decfloat34 VALUE '2.5'.

    cl_abap_unit_assert=>assert_equals( exp = 9
                                        act = zcl_xmcp_json=>new_number( ratio )->as_integer( fallback = 9 ) ).
  ENDMETHOD.

  METHOD lists_names_and_items.
    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_number( name  = `b`
                      value = 1 )->put_number( name  = `a`
                                               value = 2 ).
    DATA(names) = json->names( ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( names ) ).
    cl_abap_unit_assert=>assert_equals( exp = `b`
                                        act = names[ 1 ] ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( json->items( ) ) ).
    cl_abap_unit_assert=>assert_initial( zcl_xmcp_json=>new_string( `x` )->items( ) ).
  ENDMETHOD.

  METHOD ignores_missing_value.
    DATA unbound TYPE REF TO zif_xmcp_json.

    DATA(json) = zcl_xmcp_json=>new_object( ).
    json->put_json( name  = `a`
                    value = zcl_xmcp_json=>missing( ) )->put_json( name  = `b`
                                                                   value = unbound ).

    cl_abap_unit_assert=>assert_equals( exp = `{}`
                                        act = json->to_string( ) ).
  ENDMETHOD.

  METHOD put_on_array_is_misuse.
    DATA(raised) = abap_false.
    TRY.
        zcl_xmcp_json=>new_array( )->put_string( name  = `a`
                                                 value = `b` ).
      CATCH zcx_xmcp_misuse.
        raised = abap_true.
    ENDTRY.

    cl_abap_unit_assert=>assert_true( raised ).
  ENDMETHOD.

  METHOD add_on_object_is_misuse.
    DATA(raised) = abap_false.
    TRY.
        zcl_xmcp_json=>new_object( )->add_string( `a` ).
      CATCH zcx_xmcp_misuse.
        raised = abap_true.
    ENDTRY.

    cl_abap_unit_assert=>assert_true( raised ).
  ENDMETHOD.

ENDCLASS.
