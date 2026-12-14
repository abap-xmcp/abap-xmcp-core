"! <p class="shorttext synchronized" lang="en">XMCP: Platform-dependent text conversions</p>
"! Platform class: the only place in the core that calls conversion APIs which
"! differ between releases. A downport replaces the implementation of this class.
CLASS zcl_xmcp_platform_text DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    "! Character (or surrogate pair) for a Unicode code point
    CLASS-METHODS from_code_point
      IMPORTING code_point    TYPE i
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS utf8_to_string
      IMPORTING utf8          TYPE xstring
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS string_to_utf8
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE xstring.

    CLASS-METHODS base64_encode
      IMPORTING binary        TYPE xstring
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS base64_decode
      IMPORTING base64        TYPE string
      RETURNING VALUE(result) TYPE xstring.

ENDCLASS.


CLASS zcl_xmcp_platform_text IMPLEMENTATION.

  METHOD from_code_point.
    DATA byte1 TYPE x LENGTH 1.
    DATA byte2 TYPE x LENGTH 1.
    DATA byte3 TYPE x LENGTH 1.
    DATA byte4 TYPE x LENGTH 1.
    DATA utf8 TYPE xstring.

    IF code_point < 128.
      byte1 = code_point.
      utf8 = byte1.
    ELSEIF code_point < 2048.
      byte1 = 192 + code_point DIV 64.
      byte2 = 128 + code_point MOD 64.
      CONCATENATE byte1 byte2 INTO utf8 IN BYTE MODE.
    ELSEIF code_point < 65536.
      byte1 = 224 + code_point DIV 4096.
      byte2 = 128 + ( code_point DIV 64 ) MOD 64.
      byte3 = 128 + code_point MOD 64.
      CONCATENATE byte1 byte2 byte3 INTO utf8 IN BYTE MODE.
    ELSE.
      byte1 = 240 + code_point DIV 262144.
      byte2 = 128 + ( code_point DIV 4096 ) MOD 64.
      byte3 = 128 + ( code_point DIV 64 ) MOD 64.
      byte4 = 128 + code_point MOD 64.
      CONCATENATE byte1 byte2 byte3 byte4 INTO utf8 IN BYTE MODE.
    ENDIF.

    result = utf8_to_string( utf8 ).
  ENDMETHOD.

  METHOD utf8_to_string.
    TRY.
        result = cl_abap_conv_codepage=>create_in( )->convert( utf8 ).
      CATCH cx_sy_conversion_codepage.
        result = `?`.
    ENDTRY.
  ENDMETHOD.

  METHOD string_to_utf8.
    TRY.
        result = cl_abap_conv_codepage=>create_out( )->convert( text ).
      CATCH cx_sy_conversion_codepage.
        CLEAR result.
    ENDTRY.
  ENDMETHOD.

  METHOD base64_encode.
    result = cl_web_http_utility=>encode_x_base64( binary ).
  ENDMETHOD.

  METHOD base64_decode.
    result = cl_web_http_utility=>decode_x_base64( base64 ).
  ENDMETHOD.

ENDCLASS.

