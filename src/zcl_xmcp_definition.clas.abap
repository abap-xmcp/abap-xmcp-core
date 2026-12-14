"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a server</p>
"! The object behind {@link zif_xmcp_definition}: everything a server
"! declared. The attributes and finders are for the base class of the
"! servers and for the protocol classes.
CLASS zcl_xmcp_definition DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_definition.

    TYPES ty_tools TYPE STANDARD TABLE OF REF TO zcl_xmcp_tool WITH EMPTY KEY.
    TYPES ty_prompts TYPE STANDARD TABLE OF REF TO zcl_xmcp_prompt WITH EMPTY KEY.
    TYPES ty_resources TYPE STANDARD TABLE OF REF TO zcl_xmcp_resource WITH EMPTY KEY.

    DATA title TYPE string READ-ONLY.
    DATA version TYPE string READ-ONLY.
    DATA instructions TYPE string READ-ONLY.
    DATA cache_seconds TYPE i READ-ONLY.
    DATA tools TYPE ty_tools READ-ONLY.
    DATA prompts TYPE ty_prompts READ-ONLY.
    "! Resources and resource templates in the order of their definition
    DATA resources TYPE ty_resources READ-ONLY.

    "! Unbound when there is no tool with that name
    METHODS tool
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_tool.

    "! Unbound when there is no prompt with that name
    METHODS prompt
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_prompt.

    "! The resource or resource template a URI belongs to; fixed resources
    "! win over templates. Unbound when there is none.
    METHODS resource_for
      IMPORTING uri           TYPE string
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_resource.

    "! The resource template with exactly that template text; unbound when
    "! there is none
    METHODS template
      IMPORTING uri_template  TYPE string
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_resource.

  PRIVATE SECTION.
    METHODS misuse
      IMPORTING text TYPE string.

    METHODS new_resource
      IMPORTING uri           TYPE string
                name          TYPE string
                mime_type     TYPE string
                description   TYPE string
                is_template   TYPE abap_bool
      RETURNING VALUE(result) TYPE REF TO zcl_xmcp_resource.

ENDCLASS.


CLASS zcl_xmcp_definition IMPLEMENTATION.

  METHOD tool.
    LOOP AT tools INTO DATA(candidate).
      IF candidate->name = name.
        result = candidate.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD prompt.
    LOOP AT prompts INTO DATA(candidate).
      IF candidate->name = name.
        result = candidate.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD resource_for.
    LOOP AT resources INTO DATA(candidate).
      IF candidate->is_template = abap_false AND candidate->uri = uri.
        result = candidate.
        RETURN.
      ENDIF.
    ENDLOOP.
    LOOP AT resources INTO candidate.
      IF candidate->is_template = abap_true AND candidate->match( uri ) IS BOUND.
        result = candidate.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD template.
    LOOP AT resources INTO DATA(candidate).
      IF candidate->is_template = abap_true AND candidate->uri = uri_template.
        result = candidate.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD misuse.
    " English by design: the text is for the developer of the server
    RAISE EXCEPTION TYPE zcx_xmcp_misuse
      EXPORTING text = text.
  ENDMETHOD.

  METHOD new_resource.
    IF uri IS INITIAL.
      misuse( `A resource needs a URI` ) ##NO_TEXT.
    ENDIF.
    IF name IS INITIAL.
      misuse( |Resource "{ uri }" needs a name| ) ##NO_TEXT.
    ENDIF.
    LOOP AT resources INTO DATA(existing).
      IF existing->uri = uri.
        misuse( |Resource "{ uri }" is defined twice| ) ##NO_TEXT.
      ENDIF.
    ENDLOOP.
    result = NEW #( uri         = uri
                    name        = name
                    mime_type   = mime_type
                    description = description
                    is_template = is_template ).
    APPEND result TO resources.
  ENDMETHOD.

  METHOD zif_xmcp_definition~set_title.
    me->title = title.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_definition~set_version.
    me->version = version.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_definition~set_instructions.
    me->instructions = instructions.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_definition~set_cache.
    cache_seconds = seconds.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_definition~add_tool.
    IF name IS INITIAL.
      misuse( `A tool needs a name` ) ##NO_TEXT.
    ENDIF.
    IF tool( name ) IS BOUND.
      misuse( |Tool "{ name }" is defined twice| ) ##NO_TEXT.
    ENDIF.
    DATA(new_tool) = NEW zcl_xmcp_tool( name        = name
                                        description = description ).
    APPEND new_tool TO tools.
    result = new_tool.
  ENDMETHOD.

  METHOD zif_xmcp_definition~add_prompt.
    IF name IS INITIAL.
      misuse( `A prompt needs a name` ) ##NO_TEXT.
    ENDIF.
    IF prompt( name ) IS BOUND.
      misuse( |Prompt "{ name }" is defined twice| ) ##NO_TEXT.
    ENDIF.
    DATA(new_prompt) = NEW zcl_xmcp_prompt( name        = name
                                            description = description ).
    APPEND new_prompt TO prompts.
    result = new_prompt.
  ENDMETHOD.

  METHOD zif_xmcp_definition~add_resource.
    result = new_resource( uri         = uri
                           name        = name
                           mime_type   = mime_type
                           description = description
                           is_template = abap_false ).
  ENDMETHOD.

  METHOD zif_xmcp_definition~add_resource_template.
    result = new_resource( uri         = uri_template
                           name        = name
                           mime_type   = mime_type
                           description = description
                           is_template = abap_true ).
  ENDMETHOD.

ENDCLASS.
