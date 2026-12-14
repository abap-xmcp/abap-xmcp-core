"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a resource</p>
"! The object behind {@link zif_xmcp_resource}: one resource or one family
"! of resources (URI template).
CLASS zcl_xmcp_resource DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_resource.

    "! The URI, or the URI template when is_template is set
    DATA uri TYPE string READ-ONLY.
    DATA name TYPE string READ-ONLY.
    DATA title TYPE string READ-ONLY.
    DATA description TYPE string READ-ONLY.
    DATA mime_type TYPE string READ-ONLY.
    DATA is_template TYPE abap_bool READ-ONLY.
    "! True when the definition carries the content
    DATA has_content TYPE abap_bool READ-ONLY.
    DATA text TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING uri         TYPE string
                name        TYPE string
                mime_type   TYPE string OPTIONAL
                description TYPE string OPTIONAL
                is_template TYPE abap_bool DEFAULT abap_false.

    "! Compares a URI with this resource. A variable of a template stands
    "! for one or more characters without a slash.
    "! @parameter result | The variables of the template as JSON object;
    "! unbound when the URI does not belong to this resource
    METHODS match
      IMPORTING uri           TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

  PRIVATE SECTION.
    METHODS no_content_for_template.
    "! Replaces the escapes %XX of a URI by the characters they stand for
    "! (UTF-8). A percent sign that starts no escape stays as it is.
    METHODS percent_decoded
      IMPORTING value         TYPE string
      RETURNING VALUE(result) TYPE string.

ENDCLASS.


CLASS zcl_xmcp_resource IMPLEMENTATION.

  METHOD constructor.
    me->uri = uri.
    me->name = name.
    me->mime_type = mime_type.
    me->description = description.
    me->is_template = is_template.
  ENDMETHOD.

  METHOD match.
    IF is_template = abap_false.
      IF uri = me->uri.
        result = zcl_xmcp_json=>new_object( ).
      ENDIF.
      RETURN.
    ENDIF.

    DATA(variables) = zcl_xmcp_json=>new_object( ).
    DATA(pattern) = me->uri.
    DATA(rest) = uri.
    DATA value TYPE string.

    WHILE pattern IS NOT INITIAL.
      DATA(open) = find( val = pattern sub = `{` ).
      IF open < 0.
        IF rest <> pattern.
          RETURN.
        ENDIF.
        CLEAR rest.
        EXIT.
      ENDIF.

      " The text in front of the variable must be the same
      IF strlen( rest ) < open OR substring( val = rest len = open ) <> substring( val = pattern len = open ).
        RETURN.
      ENDIF.
      rest = substring( val = rest off = open ).
      pattern = substring( val = pattern off = open + 1 ).

      DATA(close) = find( val = pattern sub = `}` ).
      IF close < 0.
        RETURN.
      ENDIF.
      DATA(variable) = substring( val = pattern len = close ).
      pattern = substring( val = pattern off = close + 1 ).

      " The value ends where the text behind the variable begins
      DATA(next) = find( val = pattern sub = `{` ).
      DATA(behind) = pattern.
      IF next >= 0.
        behind = substring( val = pattern len = next ).
      ENDIF.
      IF behind IS INITIAL.
        value = rest.
        CLEAR rest.
      ELSE.
        DATA(stop) = find( val = rest sub = behind ).
        IF stop < 0.
          RETURN.
        ENDIF.
        value = substring( val = rest len = stop ).
        rest = substring( val = rest off = stop ).
      ENDIF.
      IF value IS INITIAL OR value CS `/`.
        RETURN.
      ENDIF.
      " Decoded after the split: an escaped slash (%2F) belongs to the value
      variables->put_string( name  = variable
                             value = percent_decoded( value ) ).
    ENDWHILE.

    IF rest IS INITIAL.
      result = variables.
    ENDIF.
  ENDMETHOD.

  METHOD no_content_for_template.
    IF is_template = abap_true.
      " English by design: the text is for the developer of the server
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING text = |Resource template "{ uri }" cannot have fixed content| ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_resource~set_title.
    me->title = title.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_resource~set_text.
    no_content_for_template( ).
    me->text = text.
    has_content = abap_true.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_resource~set_data.
    no_content_for_template( ).
    TRY.
        text = zcl_xmcp_json=>from_data( source  = source
                                         options = options )->to_string( ).
      CATCH zcx_xmcp_error INTO DATA(error).
        RAISE EXCEPTION TYPE zcx_xmcp_misuse
          EXPORTING text     = |Content of resource "{ uri }": { error->text }|
                    previous = error ##NO_TEXT.
    ENDTRY.
    IF mime_type IS INITIAL.
      mime_type = `application/json`.
    ENDIF.
    has_content = abap_true.
    result = me.
  ENDMETHOD.

  METHOD percent_decoded.
    CONSTANTS c_hex_digits TYPE string VALUE `0123456789ABCDEFabcdef`.
    CONSTANTS c_escape_length TYPE i VALUE 3.

    DATA bytes TYPE xstring.
    DATA byte TYPE x LENGTH 1.
    DATA digits TYPE string.

    DATA(length) = strlen( value ).
    DATA(offset) = 0.
    WHILE offset < length.
      CLEAR digits.
      IF value+offset(1) = `%` AND offset + c_escape_length <= length.
        digits = substring( val = value
                            off = offset + 1
                            len = 2 ).
      ENDIF.
      IF digits IS NOT INITIAL AND digits CO c_hex_digits.
        " Escapes that follow each other can be the bytes of one character
        byte = to_upper( digits ).
        CONCATENATE bytes byte INTO bytes IN BYTE MODE.
        offset = offset + c_escape_length.
      ELSE.
        IF bytes IS NOT INITIAL.
          result = result && zcl_xmcp_platform_text=>utf8_to_string( bytes ).
          CLEAR bytes.
        ENDIF.
        result = result && value+offset(1).
        offset = offset + 1.
      ENDIF.
    ENDWHILE.
    IF bytes IS NOT INITIAL.
      result = result && zcl_xmcp_platform_text=>utf8_to_string( bytes ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
