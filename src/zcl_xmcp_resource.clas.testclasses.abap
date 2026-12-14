*"* use this source file for your ABAP unit test classes
CLASS ltc_percent_decoding DEFINITION FINAL
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA resource TYPE REF TO zcl_xmcp_resource.

    METHODS setup.

    "! The value of the variable id for a URI of the template xmcp://docs/{id}
    METHODS value_of
      IMPORTING uri           TYPE string
      RETURNING VALUE(result) TYPE string.

    METHODS keeps_plain_value FOR TESTING.
    METHODS decodes_ascii_escape FOR TESTING.
    METHODS decodes_lower_case_digits FOR TESTING.
    METHODS decodes_multi_byte_character FOR TESTING.
    METHODS decodes_escaped_slash FOR TESTING.
    METHODS decodes_escaped_percent_once FOR TESTING.
    METHODS keeps_incomplete_escape FOR TESTING.
    METHODS keeps_escape_without_digits FOR TESTING.
    METHODS decodes_each_variable FOR TESTING.
    METHODS compares_fixed_text_literally FOR TESTING.
ENDCLASS.


CLASS ltc_percent_decoding IMPLEMENTATION.

  METHOD setup.
    resource = NEW #( uri         = `xmcp://docs/{id}`
                      name        = `Document`
                      is_template = abap_true ).
  ENDMETHOD.

  METHOD value_of.
    DATA(variables) = resource->match( uri ).
    cl_abap_unit_assert=>assert_bound( variables ).
    result = variables->get( `id` )->as_string( ).
  ENDMETHOD.

  METHOD keeps_plain_value.
    cl_abap_unit_assert=>assert_equals( exp = `4711`
                                        act = value_of( `xmcp://docs/4711` ) ).
  ENDMETHOD.

  METHOD decodes_ascii_escape.
    cl_abap_unit_assert=>assert_equals( exp = `annual report`
                                        act = value_of( `xmcp://docs/annual%20report` ) ).
  ENDMETHOD.

  METHOD decodes_lower_case_digits.
    cl_abap_unit_assert=>assert_equals( exp = `a:b`
                                        act = value_of( `xmcp://docs/a%3ab` ) ).
  ENDMETHOD.

  METHOD decodes_multi_byte_character.
    " C3 A4 is the letter a with diaeresis, E2 82 AC the euro sign
    DATA(expected) = zcl_xmcp_platform_text=>from_code_point( 228 ) && `-` &&
                     zcl_xmcp_platform_text=>from_code_point( 8364 ).

    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = value_of( `xmcp://docs/%C3%A4-%E2%82%AC` ) ).
  ENDMETHOD.

  METHOD decodes_escaped_slash.
    cl_abap_unit_assert=>assert_equals( exp = `2026/12`
                                        act = value_of( `xmcp://docs/2026%2F12` ) ).
  ENDMETHOD.

  METHOD decodes_escaped_percent_once.
    cl_abap_unit_assert=>assert_equals( exp = `%20`
                                        act = value_of( `xmcp://docs/%2520` ) ).
  ENDMETHOD.

  METHOD keeps_incomplete_escape.
    cl_abap_unit_assert=>assert_equals( exp = `50%`
                                        act = value_of( `xmcp://docs/50%` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `50%2`
                                        act = value_of( `xmcp://docs/50%2` ) ).
  ENDMETHOD.

  METHOD keeps_escape_without_digits.
    cl_abap_unit_assert=>assert_equals( exp = `100%zz`
                                        act = value_of( `xmcp://docs/100%zz` ) ).
  ENDMETHOD.

  METHOD decodes_each_variable.
    DATA(pair) = NEW zcl_xmcp_resource( uri         = `xmcp://docs/{folder}/{id}`
                                        name        = `Document in a folder`
                                        is_template = abap_true ).

    cl_abap_unit_assert=>assert_equals( exp = `{"folder":"my docs","id":"a b"}`
                                        act = pair->match( `xmcp://docs/my%20docs/a%20b` )->to_string( ) ).
  ENDMETHOD.

  METHOD compares_fixed_text_literally.
    " Only values are decoded: %64ocs is not the fixed text docs
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://%64ocs/4711` ) ).
  ENDMETHOD.

ENDCLASS.
