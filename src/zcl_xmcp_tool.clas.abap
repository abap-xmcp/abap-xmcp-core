"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a tool</p>
"! The object behind {@link zif_xmcp_tool}. The attributes are for the
"! protocol classes.
CLASS zcl_xmcp_tool DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_tool.

    TYPES ty_hint TYPE c LENGTH 1.

    CONSTANTS:
      "! State of a hint; a hint that is not set is not sent
      BEGIN OF c_hint,
        not_set TYPE ty_hint VALUE ' ',
        yes     TYPE ty_hint VALUE 'Y',
        no      TYPE ty_hint VALUE 'N',
      END OF c_hint.

    DATA name TYPE string READ-ONLY.
    DATA description TYPE string READ-ONLY.
    DATA title TYPE string READ-ONLY.
    DATA read_only_hint TYPE ty_hint READ-ONLY.
    DATA destructive_hint TYPE ty_hint READ-ONLY.
    DATA idempotent_hint TYPE ty_hint READ-ONLY.
    DATA open_world_hint TYPE ty_hint READ-ONLY.
    DATA validation_skipped TYPE abap_bool READ-ONLY.

    METHODS constructor
      IMPORTING name        TYPE string
                description TYPE string.

    "! Schema of the arguments; an empty object schema when none was declared
    METHODS input_schema
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

    "! Schema of the returned data; unbound when none was declared
    METHODS output_schema
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

  PRIVATE SECTION.
    DATA declared_input TYPE REF TO zif_xmcp_schema.
    DATA declared_output TYPE REF TO zif_xmcp_schema.

    CLASS-METHODS hint
      IMPORTING value         TYPE abap_bool
      RETURNING VALUE(result) TYPE ty_hint.

ENDCLASS.


CLASS zcl_xmcp_tool IMPLEMENTATION.

  METHOD constructor.
    me->name = name.
    me->description = description.
  ENDMETHOD.

  METHOD input_schema.
    result = zif_xmcp_tool~input( ).
  ENDMETHOD.

  METHOD output_schema.
    result = declared_output.
  ENDMETHOD.

  METHOD hint.
    IF value = abap_true.
      result = c_hint-yes.
    ELSE.
      result = c_hint-no.
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_tool~set_title.
    me->title = title.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_tool~read_only.
    read_only_hint = hint( value ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_tool~destructive.
    destructive_hint = hint( value ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_tool~idempotent.
    idempotent_hint = hint( value ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_tool~open_world.
    open_world_hint = hint( value ).
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_tool~input.
    IF declared_input IS NOT BOUND.
      declared_input = zcl_xmcp_schema=>new_object( ).
    ENDIF.
    result = declared_input.
  ENDMETHOD.

  METHOD zif_xmcp_tool~input_from.
    declared_input = zcl_xmcp_schema=>from_data( source  = source
                                                 options = options ).
    result = declared_input.
  ENDMETHOD.

  METHOD zif_xmcp_tool~output.
    IF declared_output IS NOT BOUND.
      declared_output = zcl_xmcp_schema=>new_object( ).
    ENDIF.
    result = declared_output.
  ENDMETHOD.

  METHOD zif_xmcp_tool~output_from.
    declared_output = zcl_xmcp_schema=>from_data( source  = source
                                                  options = options ).
    result = declared_output.
  ENDMETHOD.

  METHOD zif_xmcp_tool~skip_validation.
    validation_skipped = abap_true.
    result = me.
  ENDMETHOD.

ENDCLASS.
