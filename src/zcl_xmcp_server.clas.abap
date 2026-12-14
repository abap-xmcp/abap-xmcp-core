"! <p class="shorttext synchronized" lang="en">XMCP: Base class of all servers</p>
"! A server inherits from this class, declares what it offers in define and
"! does the work in call_tool. The other methods are optional: handlers for
"! prompts, resources and value help, and exits for authorization, logging
"! and error texts. A handler needs no TRY: every exception is caught here.
CLASS zcl_xmcp_server DEFINITION
  PUBLIC
  ABSTRACT
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_server ALL METHODS FINAL.

  PROTECTED SECTION.
    "! Declares tools, prompts and resources. Called once per instance.
    METHODS define ABSTRACT
      IMPORTING server TYPE REF TO zif_xmcp_definition.

    "! Does the work of a tool. The arguments are already checked against
    "! the input schema. Use result->fail for a business error.
    METHODS call_tool
      IMPORTING call   TYPE REF TO zif_xmcp_call
                result TYPE REF TO zif_xmcp_result
      RAISING   cx_static_check.

    "! Completes a prompt in code. The declared texts are already in the
    "! result, with their placeholders filled.
    METHODS get_prompt
      IMPORTING request TYPE REF TO zif_xmcp_request
                result  TYPE REF TO zif_xmcp_prompt_result
      RAISING   cx_static_check.

    "! Reads a resource that has no content in its definition
    METHODS read_resource
      IMPORTING request TYPE REF TO zif_xmcp_request
                result  TYPE REF TO zif_xmcp_resource_result
      RAISING   cx_static_check.

    "! Value help in code. Values declared for a prompt argument are
    "! already in the result.
    METHODS complete
      IMPORTING request TYPE REF TO zif_xmcp_request
                result  TYPE REF TO zif_xmcp_completion
      RAISING   cx_static_check.

    "! Exit before every request. Raise the exception with category
    "! forbidden to refuse the user.
    METHODS check_authorization
      IMPORTING context TYPE REF TO zif_xmcp_context
      RAISING   zcx_xmcp_error.

    "! Exit before call_tool, after the validation
    METHODS before_tool
      IMPORTING call TYPE REF TO zif_xmcp_call
      RAISING   cx_static_check.

    "! Exit after call_tool; not called when the handler raised an exception
    METHODS after_tool
      IMPORTING call   TYPE REF TO zif_xmcp_call
                result TYPE REF TO zif_xmcp_result
      RAISING   cx_static_check.

    "! Exit for an unexpected exception in a tool. The result already holds
    "! a neutral error text; log the error or set another text.
    METHODS on_error
      IMPORTING error  TYPE REF TO cx_root
                result TYPE REF TO zif_xmcp_result.

    "! Context of the request that is being handled
    METHODS context FINAL
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_context.

  PRIVATE SECTION.
    DATA server_definition TYPE REF TO zcl_xmcp_definition.
    DATA current_context TYPE REF TO zif_xmcp_context.

    CLASS-METHODS arguments_or_none
      IMPORTING arguments     TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_json.

    "! Path of a member with that name, for the JSON getters
    CLASS-METHODS path_of
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS fill_placeholders
      IMPORTING text          TYPE string
                prompt        TYPE REF TO zcl_xmcp_prompt
                arguments     TYPE REF TO zif_xmcp_json
      RETURNING VALUE(result) TYPE string.

    CLASS-METHODS starts_with
      IMPORTING text          TYPE string
                prefix        TYPE string
      RETURNING VALUE(result) TYPE abap_bool.

    "! Keeps the context and runs the authorization exit
    METHODS enter
      IMPORTING context TYPE REF TO zif_xmcp_context
      RAISING   zcx_xmcp_error.

    METHODS fail_unexpectedly
      IMPORTING error  TYPE REF TO cx_root
                result TYPE REF TO zcl_xmcp_result.

ENDCLASS.


CLASS zcl_xmcp_server IMPLEMENTATION.

  METHOD zif_xmcp_server~definition.
    IF server_definition IS NOT BOUND.
      DATA(new_definition) = NEW zcl_xmcp_definition( ).
      define( new_definition ).
      server_definition = new_definition.
    ENDIF.
    result = server_definition.
  ENDMETHOD.

  METHOD zif_xmcp_server~run_tool.
    DATA(tool) = zif_xmcp_server~definition( )->tool( name ).
    IF tool IS NOT BOUND.
      " English by design: the texts of this class go to the model or the client
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = |Unknown tool: { name }|
                  category = zcx_xmcp_error=>c_category-invalid_input ##NO_TEXT.
    ENDIF.
    enter( context ).

    DATA(input) = arguments_or_none( arguments ).
    DATA(call) = NEW zcl_xmcp_request( name      = name
                                       arguments = input ).
    result = NEW #( ).
    TRY.
        IF tool->validation_skipped = abap_false.
          tool->input_schema( )->validate( input ).
        ENDIF.
        before_tool( call ).
        call_tool( call   = call
                   result = result ).
        after_tool( call   = call
                    result = result ).
      CATCH zcx_xmcp_error INTO DATA(known).
        IF known->category = zcx_xmcp_error=>c_category-internal OR known->category = zcx_xmcp_error=>c_category-protocol.
          fail_unexpectedly( error  = known
                             result = result ).
        ELSE.
          result->zif_xmcp_result~fail( known->text ).
        ENDIF.
      CATCH cx_root INTO DATA(unexpected) ##CATCH_ALL.
        fail_unexpectedly( error  = unexpected
                           result = result ).
    ENDTRY.
  ENDMETHOD.

  METHOD zif_xmcp_server~run_prompt.
    DATA(prompt) = zif_xmcp_server~definition( )->prompt( name ).
    IF prompt IS NOT BOUND.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = |Unknown prompt: { name }|
                  category = zcx_xmcp_error=>c_category-invalid_input ##NO_TEXT.
    ENDIF.
    enter( context ).

    DATA(input) = arguments_or_none( arguments ).
    LOOP AT prompt->arguments ASSIGNING FIELD-SYMBOL(<argument>) WHERE required = abap_true.
      IF input->get( path_of( <argument>-name ) )->as_string( ) IS INITIAL.
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |Argument "{ <argument>-name }" of prompt "{ name }" is required|
                    category = zcx_xmcp_error=>c_category-invalid_input ##NO_TEXT.
      ENDIF.
    ENDLOOP.

    result = NEW #( prompt->description ).
    LOOP AT prompt->messages ASSIGNING FIELD-SYMBOL(<message>).
      DATA(text) = fill_placeholders( text      = <message>-text
                                      prompt    = prompt
                                      arguments = input ).
      IF <message>-role = zif_xmcp_content=>c_role-assistant.
        result->zif_xmcp_prompt_result~add_assistant_text( text ).
      ELSE.
        result->zif_xmcp_prompt_result~add_user_text( text ).
      ENDIF.
    ENDLOOP.

    TRY.
        get_prompt( request = NEW zcl_xmcp_request( name      = name
                                                    arguments = input )
                    result  = result ).
      CATCH zcx_xmcp_error INTO DATA(known).
        RAISE EXCEPTION known.
      CATCH cx_root INTO DATA(unexpected) ##CATCH_ALL.
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |Prompt "{ name }" failed because of an internal error|
                    previous = unexpected ##NO_TEXT.
    ENDTRY.

    IF result->messages IS INITIAL.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text = |Prompt "{ name }" has no text| ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_server~run_resource.
    DATA(resource) = zif_xmcp_server~definition( )->resource_for( uri ).
    IF resource IS NOT BOUND.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = |Unknown resource: { uri }|
                  category = zcx_xmcp_error=>c_category-not_found ##NO_TEXT.
    ENDIF.
    enter( context ).

    result = NEW #( uri       = uri
                    mime_type = resource->mime_type ).
    IF resource->has_content = abap_true.
      result->zif_xmcp_resource_result~set_text( resource->text ).
      RETURN.
    ENDIF.

    TRY.
        read_resource( request = NEW zcl_xmcp_request( name      = resource->name
                                                       uri       = uri
                                                       template  = resource->uri
                                                       arguments = resource->match( uri ) )
                       result  = result ).
      CATCH zcx_xmcp_error INTO DATA(known).
        RAISE EXCEPTION known.
      CATCH cx_root INTO DATA(unexpected) ##CATCH_ALL.
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |Resource { uri } failed because of an internal error|
                    previous = unexpected ##NO_TEXT.
    ENDTRY.

    IF result->is_set = abap_false.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = |Resource not found: { uri }|
                  category = zcx_xmcp_error=>c_category-not_found ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD zif_xmcp_server~run_completion.
    DATA(definition) = zif_xmcp_server~definition( ).
    result = NEW #( ).

    IF prompt IS NOT INITIAL.
      DATA(asked_prompt) = definition->prompt( prompt ).
      IF asked_prompt IS NOT BOUND.
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |Unknown prompt: { prompt }|
                    category = zcx_xmcp_error=>c_category-invalid_input ##NO_TEXT.
      ENDIF.
      READ TABLE asked_prompt->arguments ASSIGNING FIELD-SYMBOL(<argument>) WITH KEY name = argument.
      IF sy-subrc = 0.
        LOOP AT <argument>-values INTO DATA(value).
          IF starts_with( text   = value
                          prefix = prefix ) = abap_true.
            result->zif_xmcp_completion~add( value ).
          ENDIF.
        ENDLOOP.
      ENDIF.
    ELSEIF definition->template( uri_template ) IS NOT BOUND.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = |Unknown resource template: { uri_template }|
                  category = zcx_xmcp_error=>c_category-invalid_input ##NO_TEXT.
    ENDIF.
    enter( context ).

    TRY.
        complete( request = NEW zcl_xmcp_request( name      = prompt
                                                  template  = uri_template
                                                  argument  = argument
                                                  prefix    = prefix
                                                  arguments = arguments )
                  result  = result ).
      CATCH zcx_xmcp_error INTO DATA(known).
        RAISE EXCEPTION known.
      CATCH cx_root INTO DATA(unexpected) ##CATCH_ALL.
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = |The value help for "{ argument }" failed because of an internal error|
                    previous = unexpected ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

  METHOD call_tool.
    " Redefined by a server that offers tools
    RETURN.
  ENDMETHOD.

  METHOD get_prompt.
    " Redefined by a server with prompts that need code
    RETURN.
  ENDMETHOD.

  METHOD read_resource.
    " Redefined by a server with resources that need code
    RETURN.
  ENDMETHOD.

  METHOD complete.
    " Redefined by a server with value help that needs code
    RETURN.
  ENDMETHOD.

  METHOD check_authorization.
    " Exit: everybody who reaches the server may use it
    RETURN.
  ENDMETHOD.

  METHOD before_tool.
    " Exit
    RETURN.
  ENDMETHOD.

  METHOD after_tool.
    " Exit
    RETURN.
  ENDMETHOD.

  METHOD on_error.
    " Exit: the neutral text stays
    RETURN.
  ENDMETHOD.

  METHOD context.
    IF current_context IS NOT BOUND.
      current_context = NEW zcl_xmcp_context( ).
    ENDIF.
    result = current_context.
  ENDMETHOD.

  METHOD arguments_or_none.
    IF arguments IS BOUND AND arguments->exists( ) = abap_true AND arguments->kind( ) <> zif_xmcp_json=>c_kind-null.
      result = arguments.
    ELSE.
      result = zcl_xmcp_json=>new_object( ).
    ENDIF.
  ENDMETHOD.

  METHOD path_of.
    result = replace( val = name sub = `~` with = `~0` occ = 0 ).
    result = replace( val = result sub = `/` with = `~1` occ = 0 ).
  ENDMETHOD.

  METHOD fill_placeholders.
    result = text.
    LOOP AT prompt->arguments ASSIGNING FIELD-SYMBOL(<argument>).
      DATA(placeholder) = `{{` && <argument>-name && `}}`.
      DATA(value) = arguments->get( path_of( <argument>-name ) )->as_string( ).
      REPLACE ALL OCCURRENCES OF placeholder IN result WITH value.
    ENDLOOP.
  ENDMETHOD.

  METHOD starts_with.
    DATA(length) = strlen( prefix ).
    IF length = 0.
      result = abap_true.
    ELSEIF strlen( text ) >= length.
      result = xsdbool( to_lower( substring( val = text len = length ) ) = to_lower( prefix ) ).
    ENDIF.
  ENDMETHOD.

  METHOD enter.
    IF context IS BOUND.
      current_context = context.
    ELSE.
      current_context = NEW zcl_xmcp_context( ).
    ENDIF.
    check_authorization( current_context ).
  ENDMETHOD.

  METHOD fail_unexpectedly.
    result->fail_internally( text  = `The tool failed because of an internal error` ##NO_TEXT
                             error = error ).
    on_error( error  = error
              result = result ).
  ENDMETHOD.

ENDCLASS.
