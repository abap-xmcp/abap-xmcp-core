CLASS ltc_platform_text DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS converts_code_points FOR TESTING.
    METHODS utf8_round_trip FOR TESTING.
    METHODS base64_round_trip FOR TESTING.

ENDCLASS.


CLASS ltc_platform_text IMPLEMENTATION.

  METHOD converts_code_points.
    cl_abap_unit_assert=>assert_equals( exp = `A`
                                        act = zcl_xmcp_platform_text=>from_code_point( 65 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = strlen( zcl_xmcp_platform_text=>from_code_point( 8364 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = strlen( zcl_xmcp_platform_text=>from_code_point( 128512 ) ) ).
  ENDMETHOD.

  METHOD utf8_round_trip.
    DATA expected TYPE xstring VALUE '41C3A4E282AC'.

    DATA(text) = `A` && zcl_xmcp_platform_text=>from_code_point( 228 )
                     && zcl_xmcp_platform_text=>from_code_point( 8364 ).

    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = zcl_xmcp_platform_text=>string_to_utf8( text ) ).
    cl_abap_unit_assert=>assert_equals( exp = text
                                        act = zcl_xmcp_platform_text=>utf8_to_string( expected ) ).
  ENDMETHOD.

  METHOD base64_round_trip.
    DATA binary TYPE xstring VALUE '48656C6C6F'.

    cl_abap_unit_assert=>assert_equals( exp = `SGVsbG8=`
                                        act = zcl_xmcp_platform_text=>base64_encode( binary ) ).
    cl_abap_unit_assert=>assert_equals( exp = binary
                                        act = zcl_xmcp_platform_text=>base64_decode( `SGVsbG8=` ) ).
  ENDMETHOD.

ENDCLASS.
