"! <p class="shorttext synchronized" lang="en">XMCP: JSON parser</p>
"! Internal. Turns a JSON text into a document, strictly following RFC 8259.
"! Use {@link zcl_xmcp_json.METH:parse} instead of this class.
"! Error texts go to the MCP client and stay English, hence the NO_TEXT pragmas.
CLASS zcl_xmcp_json_parser DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    CONSTANTS c_max_depth TYPE i VALUE 100.

    CLASS-METHODS parse
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    CLASS-METHODS class_constructor.

  PRIVATE SECTION.
    CONSTANTS c_digits TYPE string VALUE `0123456789`.

    CLASS-DATA whitespace TYPE string.
    CLASS-DATA control_characters TYPE string.
    CLASS-DATA backspace TYPE string.
    CLASS-DATA form_feed TYPE string.

    DATA text TYPE string.
    DATA len TYPE i.
    DATA pos TYPE i.
    DATA depth TYPE i.

    METHODS constructor
      IMPORTING text TYPE string.

    METHODS parse_value
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS parse_object
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS parse_array
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json
      RAISING   zcx_xmcp_error.

    METHODS parse_string
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_xmcp_error.

    METHODS parse_escape
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_xmcp_error.

    METHODS parse_hex4
      RETURNING VALUE(result) TYPE i
      RAISING   zcx_xmcp_error.

    METHODS parse_number
      RETURNING VALUE(result) TYPE string
      RAISING   zcx_xmcp_error.

    METHODS parse_word
      IMPORTING word TYPE string
      RAISING   zcx_xmcp_error.

    METHODS enter_level
      RAISING zcx_xmcp_error.

    METHODS skip_whitespace.

    METHODS skip_digits
      RETURNING VALUE(result) TYPE i.

    METHODS peek
      RETURNING VALUE(result) TYPE string.

    METHODS fail
      IMPORTING expected TYPE string
      RAISING   zcx_xmcp_error.

ENDCLASS.


CLASS zcl_xmcp_json_parser IMPLEMENTATION.

  METHOD class_constructor.
    whitespace = | \t\n\r|.
    backspace = zcl_xmcp_platform_text=>from_code_point( 8 ).
    form_feed = zcl_xmcp_platform_text=>from_code_point( 12 ).
    DO 31 TIMES.
      control_characters = control_characters && zcl_xmcp_platform_text=>from_code_point( sy-index ).
    ENDDO.
  ENDMETHOD.

  METHOD constructor.
    me->text = text.
    len = strlen( text ).
  ENDMETHOD.

  METHOD parse.
    DATA(parser) = NEW zcl_xmcp_json_parser( text ).
    result = parser->parse_value( ).
    parser->skip_whitespace( ).
    IF parser->pos < parser->len.
      parser->fail( `end of text` ) ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD fail.
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING
        text     = |JSON parse error at offset { pos }: expected { expected }| ##NO_TEXT
        category = zcx_xmcp_error=>c_category-protocol.
  ENDMETHOD.

  METHOD peek.
    IF pos < len.
      result = text+pos(1).
    ENDIF.
  ENDMETHOD.

  METHOD skip_whitespace.
    IF pos >= len.
      RETURN.
    ENDIF.
    DATA(next) = find_any_not_of( val = text
                                  sub = whitespace
                                  off = pos ).
    IF next < 0.
      pos = len.
    ELSE.
      pos = next.
    ENDIF.
  ENDMETHOD.

  METHOD skip_digits.
    IF pos >= len.
      RETURN.
    ENDIF.
    DATA(next) = find_any_not_of( val = text
                                  sub = c_digits
                                  off = pos ).
    IF next < 0.
      next = len.
    ENDIF.
    result = next - pos.
    pos = next.
  ENDMETHOD.

  METHOD enter_level.
    depth = depth + 1.
    IF depth > c_max_depth.
      fail( |at most { c_max_depth } nesting levels| ) ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD parse_value.
    skip_whitespace( ).
    DATA(char) = peek( ).
    CASE char.
      WHEN `{`.
        result = parse_object( ).
      WHEN `[`.
        result = parse_array( ).
      WHEN `"`.
        result = zcl_xmcp_json=>new_string( parse_string( ) ).
      WHEN `t`.
        parse_word( `true` ).
        result = zcl_xmcp_json=>new_boolean( abap_true ).
      WHEN `f`.
        parse_word( `false` ).
        result = zcl_xmcp_json=>new_boolean( abap_false ).
      WHEN `n`.
        parse_word( `null` ).
        result = zcl_xmcp_json=>new_null( ).
      WHEN OTHERS.
        IF char IS NOT INITIAL AND ( char = `-` OR char CO c_digits ).
          result = zcl_xmcp_json=>create_number( parse_number( ) ).
        ELSE.
          fail( `a value` ) ##NO_TEXT.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD parse_word.
    DATA(length) = strlen( word ).
    IF pos + length > len.
      fail( word ).
    ENDIF.
    IF text+pos(length) <> word.
      fail( word ).
    ENDIF.
    pos = pos + length.
  ENDMETHOD.

  METHOD parse_object.
    enter_level( ).
    result = zcl_xmcp_json=>new_object( ).
    pos = pos + 1.
    skip_whitespace( ).
    IF peek( ) = `}`.
      pos = pos + 1.
      depth = depth - 1.
      RETURN.
    ENDIF.

    DO.
      skip_whitespace( ).
      IF peek( ) <> `"`.
        fail( `a member name in quotes` ) ##NO_TEXT.
      ENDIF.
      DATA(name) = parse_string( ).
      skip_whitespace( ).
      IF peek( ) <> `:`.
        fail( `a colon` ) ##NO_TEXT.
      ENDIF.
      pos = pos + 1.
      result->put_json( name  = name
                        value = parse_value( ) ).
      skip_whitespace( ).
      CASE peek( ).
        WHEN `,`.
          pos = pos + 1.
        WHEN `}`.
          pos = pos + 1.
          EXIT.
        WHEN OTHERS.
          fail( `a comma or a closing brace` ) ##NO_TEXT.
      ENDCASE.
    ENDDO.
    depth = depth - 1.
  ENDMETHOD.

  METHOD parse_array.
    enter_level( ).
    result = zcl_xmcp_json=>new_array( ).
    pos = pos + 1.
    skip_whitespace( ).
    IF peek( ) = `]`.
      pos = pos + 1.
      depth = depth - 1.
      RETURN.
    ENDIF.

    DO.
      result->add_json( parse_value( ) ).
      skip_whitespace( ).
      CASE peek( ).
        WHEN `,`.
          pos = pos + 1.
        WHEN `]`.
          pos = pos + 1.
          EXIT.
        WHEN OTHERS.
          fail( `a comma or a closing bracket` ) ##NO_TEXT.
      ENDCASE.
    ENDDO.
    depth = depth - 1.
  ENDMETHOD.

  METHOD parse_string.
    DATA parts TYPE zif_xmcp_json=>ty_names.
    DATA next TYPE i.
    DATA chunk TYPE string.

    pos = pos + 1.
    DO.
      IF pos >= len.
        fail( `a closing quote` ) ##NO_TEXT.
      ENDIF.
      next = find_any_of( val = text
                          sub = `"\`
                          off = pos ).
      IF next < 0.
        pos = len.
        fail( `a closing quote` ) ##NO_TEXT.
      ENDIF.
      IF next > pos.
        chunk = substring( val = text
                           off = pos
                           len = next - pos ).
        IF chunk CA control_characters.
          pos = pos + sy-fdpos.
          fail( `an escaped control character` ) ##NO_TEXT.
        ENDIF.
        APPEND chunk TO parts.
      ENDIF.
      pos = next + 1.
      IF text+next(1) = `"`.
        EXIT.
      ENDIF.
      APPEND parse_escape( ) TO parts.
    ENDDO.
    result = concat_lines_of( table = parts ).
  ENDMETHOD.

  METHOD parse_escape.
    DATA(char) = peek( ).
    pos = pos + 1.
    CASE char.
      WHEN `"`.
        result = `"`.
      WHEN `\`.
        result = `\`.
      WHEN `/`.
        result = `/`.
      WHEN `b`.
        result = backspace.
      WHEN `f`.
        result = form_feed.
      WHEN `n`.
        result = |\n|.
      WHEN `r`.
        result = |\r|.
      WHEN `t`.
        result = |\t|.
      WHEN `u`.
        DATA(code) = parse_hex4( ).
        IF code >= 55296 AND code <= 56319.
          " high surrogate: needs a low surrogate right behind it
          DATA(saved) = pos.
          DATA(low) = 0.
          IF pos + 6 <= len.
            IF text+pos(2) = `\u`.
              pos = pos + 2.
              low = parse_hex4( ).
            ENDIF.
          ENDIF.
          IF low >= 56320 AND low <= 57343.
            code = 65536 + ( code - 55296 ) * 1024 + ( low - 56320 ).
          ELSE.
            pos = saved.
            code = 65533.
          ENDIF.
        ELSEIF code >= 56320 AND code <= 57343.
          code = 65533.
        ENDIF.
        result = zcl_xmcp_platform_text=>from_code_point( code ).
      WHEN OTHERS.
        pos = pos - 1.
        fail( `a valid escape character` ) ##NO_TEXT.
    ENDCASE.
  ENDMETHOD.

  METHOD parse_hex4.
    DATA hex TYPE x LENGTH 2.

    IF pos + 4 > len.
      fail( `four hexadecimal digits` ) ##NO_TEXT.
    ENDIF.
    DATA(digits) = to_upper( text+pos(4) ).
    IF NOT digits CO `0123456789ABCDEF`.
      fail( `four hexadecimal digits` ) ##NO_TEXT.
    ENDIF.
    hex = digits.
    result = hex.
    pos = pos + 4.
  ENDMETHOD.

  METHOD parse_number.
    DATA(start) = pos.

    IF peek( ) = `-`.
      pos = pos + 1.
    ENDIF.
    IF peek( ) = `0`.
      pos = pos + 1.
    ELSEIF skip_digits( ) = 0.
      fail( `a digit` ) ##NO_TEXT.
    ENDIF.
    IF peek( ) = `.`.
      pos = pos + 1.
      IF skip_digits( ) = 0.
        fail( `a digit after the decimal point` ) ##NO_TEXT.
      ENDIF.
    ENDIF.
    DATA(char) = peek( ).
    IF char = `e` OR char = `E`.
      pos = pos + 1.
      char = peek( ).
      IF char = `+` OR char = `-`.
        pos = pos + 1.
      ENDIF.
      IF skip_digits( ) = 0.
        fail( `a digit in the exponent` ) ##NO_TEXT.
      ENDIF.
    ENDIF.

    result = substring( val = text
                        off = start
                        len = pos - start ).
  ENDMETHOD.

ENDCLASS.

