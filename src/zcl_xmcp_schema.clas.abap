"! <p class="shorttext synchronized" lang="en">XMCP: Schema builder, derivation and validation</p>
"! Creates a {@link zif_xmcp_schema}: empty to be filled with the add methods,
"! derived from an ABAP structure, or from an existing JSON Schema document.
"! A derived schema uses the rules of the JSON data binding, so a value that
"! passes the check can be moved to the same ABAP type.
CLASS zcl_xmcp_schema DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_schema.

    "! Schema of an object without members
    CLASS-METHODS new_object
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

    "! Schema derived from the type of an ABAP variable, usually a structure.
    "! Only the type counts, the content is ignored.
    CLASS-METHODS from_data
      IMPORTING source        TYPE any
                options       TYPE zif_xmcp_json=>ty_options OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

    "! Schema from a JSON Schema document; the document is used, not copied
    CLASS-METHODS from_json
      IMPORTING json          TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  PRIVATE SECTION.
    CONSTANTS c_max_violations TYPE i VALUE 5.

    DATA schema TYPE REF TO zif_xmcp_json.

    METHODS constructor
      IMPORTING schema TYPE REF TO zif_xmcp_json.

    CLASS-METHODS empty_object
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS derive
      IMPORTING type          TYPE REF TO cl_abap_typedescr
                name_mapping  TYPE zif_xmcp_json=>ty_name_mapping
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS derive_elementary
      IMPORTING type          TYPE REF TO cl_abap_typedescr
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    CLASS-METHODS misuse
      IMPORTING text TYPE string.

    CLASS-METHODS segment
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS child_path
      IMPORTING path          TYPE string
                name          TYPE string
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS to_number
      IMPORTING value         TYPE REF TO zif_xmcp_json
      EXPORTING number        TYPE decfloat34
      RETURNING VALUE(result) TYPE abap_bool.

    CLASS-METHODS is_date
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE abap_bool.

    METHODS add_property
      IMPORTING name          TYPE string
                type          TYPE string
                description   TYPE string
                required      TYPE abap_bool
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS property
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    METHODS check_value
      IMPORTING rules      TYPE REF TO zif_xmcp_json
                value      TYPE REF TO zif_xmcp_json
                path       TYPE string
      CHANGING  violations TYPE zif_xmcp_json=>ty_names.

    METHODS check_object
      IMPORTING rules      TYPE REF TO zif_xmcp_json
                value      TYPE REF TO zif_xmcp_json
                path       TYPE string
      CHANGING  violations TYPE zif_xmcp_json=>ty_names.

    METHODS check_string
      IMPORTING rules      TYPE REF TO zif_xmcp_json
                value      TYPE REF TO zif_xmcp_json
                label      TYPE string
      CHANGING  violations TYPE zif_xmcp_json=>ty_names.

    METHODS check_number
      IMPORTING rules      TYPE REF TO zif_xmcp_json
                value      TYPE REF TO zif_xmcp_json
                label      TYPE string
                whole      TYPE abap_bool
      CHANGING  violations TYPE zif_xmcp_json=>ty_names.

    METHODS check_enum
      IMPORTING rules      TYPE REF TO zif_xmcp_json
                value      TYPE REF TO zif_xmcp_json
                label      TYPE string
      CHANGING  violations TYPE zif_xmcp_json=>ty_names.

ENDCLASS.


CLASS zcl_xmcp_schema IMPLEMENTATION.

  METHOD constructor.
    me->schema = schema.
  ENDMETHOD.

  METHOD new_object.
    result = NEW zcl_xmcp_schema( empty_object( ) ).
  ENDMETHOD.

  METHOD from_data.
    result = NEW zcl_xmcp_schema( derive( type         = cl_abap_typedescr=>describe_by_data( source )
                                          name_mapping = options-name_mapping ) ).
  ENDMETHOD.

  METHOD from_json.
    " texts of this class go to developers or to the MCP client and stay English, hence the NO_TEXT pragmas
    IF json IS NOT BOUND.
      misuse( `A schema needs a JSON object` ) ##NO_TEXT.
    ENDIF.
    IF json->kind( ) <> zif_xmcp_json=>c_kind-object.
      misuse( `A schema needs a JSON object` ) ##NO_TEXT.
    ENDIF.
    result = NEW zcl_xmcp_schema( json ).
  ENDMETHOD.

  METHOD empty_object.
    result = zcl_xmcp_json=>new_object( ).
    result->put_string( name  = `type`
                        value = `object` ).
    result->put_object( `properties` ).
  ENDMETHOD.

  METHOD misuse.
    RAISE EXCEPTION TYPE zcx_xmcp_misuse
      EXPORTING
        text = text.
  ENDMETHOD.

  METHOD segment.
    result = replace( val  = name
                      sub  = `~`
                      with = `~0`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `/`
                      with = `~1`
                      occ  = 0 ).
  ENDMETHOD.

  METHOD child_path.
    IF path IS INITIAL.
      result = name.
    ELSE.
      result = |{ path }/{ name }|.
    ENDIF.
  ENDMETHOD.

  METHOD to_number.
    CLEAR number.
    DATA(kind) = value->kind( ).
    IF kind <> zif_xmcp_json=>c_kind-number AND kind <> zif_xmcp_json=>c_kind-string.
      RETURN.
    ENDIF.
    DATA(text) = condense( to_upper( value->as_string( ) ) ).
    IF text IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        number = text.
        result = abap_true.
      CATCH cx_sy_conversion_error.
        result = abap_false.
    ENDTRY.
  ENDMETHOD.

  METHOD is_date.
    DATA digits TYPE string.

    IF strlen( text ) <> 10.
      RETURN.
    ENDIF.
    IF text+4(1) <> `-` OR text+7(1) <> `-`.
      RETURN.
    ENDIF.
    digits = text(4) && text+5(2) && text+8(2).
    result = xsdbool( digits CO `0123456789` ).
  ENDMETHOD.

  METHOD derive.
    CASE type->kind.
      WHEN cl_abap_typedescr=>kind_struct.
        result = empty_object( ).
        DATA(properties) = result->get( `properties` ).
        DATA(structure) = CAST cl_abap_structdescr( type ).
        LOOP AT structure->components ASSIGNING FIELD-SYMBOL(<component>).
          properties->put_json(
            name  = zcl_xmcp_json_binding=>member_name( abap_name    = <component>-name
                                                         name_mapping = name_mapping )
            value = derive( type         = structure->get_component_type( <component>-name )
                            name_mapping = name_mapping ) ).
        ENDLOOP.

      WHEN cl_abap_typedescr=>kind_table.
        result = zcl_xmcp_json=>new_object( ).
        result->put_string( name  = `type`
                            value = `array` ).
        result->put_json( name  = `items`
                          value = derive( type         = CAST cl_abap_tabledescr( type )->get_table_line_type( )
                                          name_mapping = name_mapping ) ).

      WHEN cl_abap_typedescr=>kind_elem.
        result = derive_elementary( type ).

      WHEN cl_abap_typedescr=>kind_ref.
        " a member typed as JSON value may hold anything
        result = zcl_xmcp_json=>new_object( ).
        IF type->type_kind = cl_abap_typedescr=>typekind_oref.
          IF CAST cl_abap_refdescr( type )->get_referenced_type( )->absolute_name = `\INTERFACE=ZIF_XMCP_JSON`.
            RETURN.
          ENDIF.
        ENDIF.
        misuse( |No schema can be derived from ABAP type { type->absolute_name }| ) ##NO_TEXT.

      WHEN OTHERS.
        misuse( |No schema can be derived from ABAP type { type->absolute_name }| ) ##NO_TEXT.
    ENDCASE.
  ENDMETHOD.

  METHOD derive_elementary.
    DATA(json_type) = zif_xmcp_schema=>c_type-string.
    DATA(max_length) = 0.
    DATA format TYPE string.
    DATA encoding TYPE string.

    CASE type->type_kind.
      WHEN cl_abap_typedescr=>typekind_char.
        IF zcl_xmcp_json_binding=>is_boolean( type ) = abap_true.
          json_type = zif_xmcp_schema=>c_type-boolean.
        ELSE.
          max_length = type->length / cl_abap_char_utilities=>charsize.
        ENDIF.
      WHEN cl_abap_typedescr=>typekind_num.
        max_length = type->length / cl_abap_char_utilities=>charsize.
      WHEN cl_abap_typedescr=>typekind_string.
        CLEAR max_length.
      WHEN cl_abap_typedescr=>typekind_date.
        format = `date`.
      WHEN cl_abap_typedescr=>typekind_time.
        format = `time`.
      WHEN cl_abap_typedescr=>typekind_hex OR cl_abap_typedescr=>typekind_xstring.
        encoding = `base64`.
      WHEN OTHERS.
        IF zcl_xmcp_json_binding=>is_numeric( type ) = abap_false.
          misuse( |No schema can be derived from ABAP type { type->absolute_name }| ) ##NO_TEXT.
        ENDIF.
        IF zcl_xmcp_json_binding=>is_timestamp( type ) = abap_true.
          format = `date-time`.
        ELSEIF type->type_kind = cl_abap_typedescr=>typekind_int
            OR type->type_kind = cl_abap_typedescr=>typekind_int1
            OR type->type_kind = cl_abap_typedescr=>typekind_int2
            OR type->type_kind = '8'. " int8; its constant does not exist on 7.40
          json_type = zif_xmcp_schema=>c_type-integer.
        ELSE.
          json_type = zif_xmcp_schema=>c_type-number.
        ENDIF.
    ENDCASE.

    result = zcl_xmcp_json=>new_object( ).
    result->put_string( name  = `type`
                        value = json_type ).
    IF max_length > 0.
      result->put_number( name  = `maxLength`
                          value = max_length ).
    ENDIF.
    IF format IS NOT INITIAL.
      result->put_string( name  = `format`
                          value = format ).
    ENDIF.
    IF encoding IS NOT INITIAL.
      result->put_string( name  = `contentEncoding`
                          value = encoding ).
    ENDIF.
  ENDMETHOD.

  METHOD add_property.
    IF name IS INITIAL.
      misuse( `A member needs a name` ) ##NO_TEXT.
    ENDIF.
    DATA(properties) = schema->get( `properties` ).
    IF properties->kind( ) <> zif_xmcp_json=>c_kind-object.
      misuse( |Member "{ name }" cannot be added: the schema does not describe an object| ) ##NO_TEXT.
    ENDIF.

    result = properties->put_object( name ).
    result->put_string( name  = `type`
                        value = type ).
    IF description IS NOT INITIAL.
      result->put_string( name  = `description`
                          value = description ).
    ENDIF.
    IF required = abap_true.
      zif_xmcp_schema~require( name ).
    ENDIF.
  ENDMETHOD.

  METHOD property.
    result = schema->get( `properties` )->get( segment( name ) ).
    IF result->exists( ) = abap_false.
      misuse( |The schema has no member "{ name }"| ) ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_string.
    DATA(property) = add_property( name        = name
                                   type        = zif_xmcp_schema=>c_type-string
                                   description = description
                                   required    = required ).
    IF min_length IS SUPPLIED.
      property->put_number( name  = `minLength`
                            value = min_length ).
    ENDIF.
    IF max_length IS SUPPLIED.
      property->put_number( name  = `maxLength`
                            value = max_length ).
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_integer.
    DATA(property) = add_property( name        = name
                                   type        = zif_xmcp_schema=>c_type-integer
                                   description = description
                                   required    = required ).
    IF minimum IS SUPPLIED.
      property->put_number( name  = `minimum`
                            value = minimum ).
    ENDIF.
    IF maximum IS SUPPLIED.
      property->put_number( name  = `maximum`
                            value = maximum ).
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_number.
    DATA(property) = add_property( name        = name
                                   type        = zif_xmcp_schema=>c_type-number
                                   description = description
                                   required    = required ).
    IF minimum IS SUPPLIED.
      property->put_number( name  = `minimum`
                            value = minimum ).
    ENDIF.
    IF maximum IS SUPPLIED.
      property->put_number( name  = `maximum`
                            value = maximum ).
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_boolean.
    add_property( name        = name
                  type        = zif_xmcp_schema=>c_type-boolean
                  description = description
                  required    = required ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_date.
    add_property( name        = name
                  type        = zif_xmcp_schema=>c_type-string
                  description = description
                  required    = required )->put_string( name  = `format`
                                                        value = `date` ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_enum.
    DATA entries TYPE zif_xmcp_json=>ty_names.

    DATA(list) = add_property( name        = name
                               type        = zif_xmcp_schema=>c_type-string
                               description = description
                               required    = required )->put_array( `enum` ).
    SPLIT values AT `,` INTO TABLE entries.
    LOOP AT entries INTO DATA(entry).
      entry = condense( entry ).
      IF entry IS NOT INITIAL.
        list->add_string( entry ).
      ENDIF.
    ENDLOOP.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_array.
    add_property( name        = name
                  type        = `array`
                  description = description
                  required    = required )->put_object( `items` )->put_string( name  = `type`
                                                                               value = item_type ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_object.
    DATA(property) = add_property( name        = name
                                   type        = `object`
                                   description = description
                                   required    = required ).
    property->put_object( `properties` ).
    result = NEW zcl_xmcp_schema( property ).
  ENDMETHOD.

  METHOD zif_xmcp_schema~add_object_array.
    DATA(property) = add_property( name        = name
                                   type        = `array`
                                   description = description
                                   required    = required ).
    DATA(items) = empty_object( ).
    property->put_json( name  = `items`
                        value = items ).
    result = NEW zcl_xmcp_schema( items ).
  ENDMETHOD.

  METHOD zif_xmcp_schema~describe.
    property( name )->put_string( name  = `description`
                                  value = description ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~require.
    DATA entries TYPE zif_xmcp_json=>ty_names.

    SPLIT names AT `,` INTO TABLE entries.
    LOOP AT entries INTO DATA(entry).
      entry = condense( entry ).
      IF entry IS INITIAL.
        CONTINUE.
      ENDIF.
      property( entry ).

      DATA(required) = schema->get( `required` ).
      IF required->kind( ) <> zif_xmcp_json=>c_kind-array.
        required = schema->put_array( `required` ).
      ENDIF.
      DATA(known) = abap_false.
      DATA(existing) = required->items( ).
      LOOP AT existing INTO DATA(item).
        IF item->as_string( ) = entry.
          known = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF known = abap_false.
        required->add_string( entry ).
      ENDIF.
    ENDLOOP.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~member.
    DATA(property) = property( name ).
    IF property->get( `type` )->as_string( ) = `array`.
      property = property->get( `items` ).
    ENDIF.
    IF property->get( `type` )->as_string( ) <> `object`.
      misuse( |Member "{ name }" is neither an object nor a list of objects| ) ##NO_TEXT.
    ENDIF.
    result = NEW zcl_xmcp_schema( property ).
  ENDMETHOD.

  METHOD zif_xmcp_schema~closed.
    schema->put_boolean( name  = `additionalProperties`
                         value = abap_false ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_schema~to_json.
    result = schema.
  ENDMETHOD.

  METHOD zif_xmcp_schema~validate.
    DATA violations TYPE zif_xmcp_json=>ty_names.

    DATA(subject) = value.
    IF subject IS NOT BOUND.
      subject = zcl_xmcp_json=>missing( ).
    ENDIF.
    IF subject->exists( ) = abap_false OR subject->kind( ) = zif_xmcp_json=>c_kind-null.
      subject = zcl_xmcp_json=>new_object( ).
    ENDIF.

    check_value( EXPORTING rules      = schema
                           value      = subject
                           path       = ``
                 CHANGING  violations = violations ).
    IF violations IS INITIAL.
      RETURN.
    ENDIF.

    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING
        text     = concat_lines_of( table = violations
                                    sep   = `; ` )
        category = zcx_xmcp_error=>c_category-invalid_input.
  ENDMETHOD.

  METHOD check_value.
    IF lines( violations ) >= c_max_violations.
      RETURN.
    ENDIF.

    DATA(label) = path.
    IF label IS INITIAL.
      label = `The input` ##NO_TEXT.
    ENDIF.
    DATA(before) = lines( violations ).
    DATA(kind) = value->kind( ).

    CASE rules->get( `type` )->as_string( ).
      WHEN `object`.
        IF kind <> zif_xmcp_json=>c_kind-object.
          APPEND |{ label } must be an object| TO violations ##NO_TEXT.
          RETURN.
        ENDIF.
        check_object( EXPORTING rules      = rules
                                value      = value
                                path       = path
                      CHANGING  violations = violations ).

      WHEN `array`.
        IF kind <> zif_xmcp_json=>c_kind-array.
          APPEND |{ label } must be a list (JSON array)| TO violations ##NO_TEXT.
          RETURN.
        ENDIF.
        DATA(item_rules) = rules->get( `items` ).
        IF item_rules->kind( ) = zif_xmcp_json=>c_kind-object.
          DATA(items) = value->items( ).
          LOOP AT items INTO DATA(item).
            DATA(index) = sy-tabix - 1.
            check_value( EXPORTING rules      = item_rules
                                   value      = item
                                   path       = child_path( path = path
                                                            name = |{ index }| )
                         CHANGING  violations = violations ).
          ENDLOOP.
        ENDIF.

      WHEN zif_xmcp_schema=>c_type-string.
        IF kind = zif_xmcp_json=>c_kind-object OR kind = zif_xmcp_json=>c_kind-array.
          APPEND |{ label } must be a text| TO violations ##NO_TEXT.
          RETURN.
        ENDIF.
        check_string( EXPORTING rules      = rules
                                value      = value
                                label      = label
                      CHANGING  violations = violations ).

      WHEN zif_xmcp_schema=>c_type-integer.
        check_number( EXPORTING rules      = rules
                                value      = value
                                label      = label
                                whole      = abap_true
                      CHANGING  violations = violations ).

      WHEN zif_xmcp_schema=>c_type-number.
        check_number( EXPORTING rules      = rules
                                value      = value
                                label      = label
                                whole      = abap_false
                      CHANGING  violations = violations ).

      WHEN zif_xmcp_schema=>c_type-boolean.
        IF kind <> zif_xmcp_json=>c_kind-boolean.
          DATA(word) = value->as_string( ).
          IF kind <> zif_xmcp_json=>c_kind-string OR ( word <> `true` AND word <> `false` ).
            APPEND |{ label } must be true or false| TO violations ##NO_TEXT.
          ENDIF.
        ENDIF.
    ENDCASE.

    IF lines( violations ) = before.
      check_enum( EXPORTING rules      = rules
                            value      = value
                            label      = label
                  CHANGING  violations = violations ).
    ENDIF.
  ENDMETHOD.

  METHOD check_object.
    DATA(properties) = rules->get( `properties` ).

    DATA(required) = rules->get( `required` )->items( ).
    LOOP AT required INTO DATA(entry).
      DATA(name) = entry->as_string( ).
      DATA(member) = value->get( segment( name ) ).
      IF member->exists( ) = abap_false OR member->kind( ) = zif_xmcp_json=>c_kind-null.
        APPEND |{ child_path( path = path
                              name = name ) } is required| TO violations ##NO_TEXT.
      ENDIF.
    ENDLOOP.

    DATA(names) = properties->names( ).
    LOOP AT names INTO name.
      member = value->get( segment( name ) ).
      IF member->exists( ) = abap_false OR member->kind( ) = zif_xmcp_json=>c_kind-null.
        CONTINUE.
      ENDIF.
      check_value( EXPORTING rules      = properties->get( segment( name ) )
                             value      = member
                             path       = child_path( path = path
                                                      name = name )
                   CHANGING  violations = violations ).
    ENDLOOP.

    DATA(additional) = rules->get( `additionalProperties` ).
    IF additional->kind( ) <> zif_xmcp_json=>c_kind-boolean OR additional->as_boolean( ) = abap_true.
      RETURN.
    ENDIF.
    DATA(known) = concat_lines_of( table = names
                                   sep   = `, ` ).
    names = value->names( ).
    LOOP AT names INTO name.
      IF properties->get( segment( name ) )->exists( ) = abap_false.
        APPEND |{ child_path( path = path
                              name = name ) } is not known; known members: { known }| TO violations ##NO_TEXT.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_string.
    DATA(text) = value->as_string( ).
    DATA(length) = strlen( text ).

    DATA(limit) = rules->get( `minLength` ).
    IF limit->exists( ) = abap_true.
      IF length < limit->as_integer( ).
        APPEND |{ label } must have at least { limit->as_string( ) } characters| TO violations ##NO_TEXT.
      ENDIF.
    ENDIF.

    limit = rules->get( `maxLength` ).
    IF limit->exists( ) = abap_true.
      IF length > limit->as_integer( ).
        APPEND |{ label } must have at most { limit->as_string( ) } characters| TO violations ##NO_TEXT.
      ENDIF.
    ENDIF.

    IF rules->get( `format` )->as_string( ) = `date`.
      IF is_date( text ) = abap_false.
        APPEND |{ label } must be a date (YYYY-MM-DD)| TO violations ##NO_TEXT.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD check_number.
    DATA number TYPE decfloat34.

    IF to_number( EXPORTING value  = value
                  IMPORTING number = number ) = abap_false.
      IF whole = abap_true.
        APPEND |{ label } must be a whole number| TO violations ##NO_TEXT.
      ELSE.
        APPEND |{ label } must be a number| TO violations ##NO_TEXT.
      ENDIF.
      RETURN.
    ENDIF.
    IF whole = abap_true AND number <> trunc( number ).
      APPEND |{ label } must be a whole number| TO violations ##NO_TEXT.
      RETURN.
    ENDIF.

    DATA(limit) = rules->get( `minimum` ).
    IF limit->exists( ) = abap_true.
      IF number < limit->as_number( ).
        APPEND |{ label } must be at least { limit->as_string( ) }| TO violations ##NO_TEXT.
      ENDIF.
    ENDIF.

    limit = rules->get( `maximum` ).
    IF limit->exists( ) = abap_true.
      IF number > limit->as_number( ).
        APPEND |{ label } must be at most { limit->as_string( ) }| TO violations ##NO_TEXT.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD check_enum.
    DATA list TYPE string.

    DATA(allowed) = rules->get( `enum` ).
    IF allowed->kind( ) <> zif_xmcp_json=>c_kind-array.
      RETURN.
    ENDIF.

    DATA(text) = value->as_string( ).
    DATA(entries) = allowed->items( ).
    LOOP AT entries INTO DATA(entry).
      DATA(candidate) = entry->as_string( ).
      IF candidate = text.
        RETURN.
      ENDIF.
      IF list IS INITIAL.
        list = candidate.
      ELSE.
        list = |{ list }, { candidate }|.
      ENDIF.
    ENDLOOP.
    APPEND |{ label } must be one of: { list }| TO violations ##NO_TEXT.
  ENDMETHOD.

ENDCLASS.
