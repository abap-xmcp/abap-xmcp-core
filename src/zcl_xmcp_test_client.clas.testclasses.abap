*"* use this source file for your ABAP unit test classes

"! A server that only declares: no handler, no exit
CLASS ltd_minimal DEFINITION INHERITING FROM zcl_xmcp_server FINAL FOR TESTING.

  PUBLIC SECTION.
    DATA user_in_define TYPE string READ-ONLY.

  PROTECTED SECTION.
    METHODS define REDEFINITION.

ENDCLASS.


CLASS ltd_minimal IMPLEMENTATION.

  METHOD define.
    user_in_define = context( )->user( ) && `-`.
    server->add_tool( name = `ping` description = `Does nothing.` ).
    server->add_prompt( `hello` )->user_text( `Say hello.` ).
    server->add_resource( uri = `xmcp://minimal/data` name = `Data`
      )->set_data( VALUE zcl_xmcp_context=>ty_header( name = `a` value = `b` ) ).
    server->add_resource_template( uri_template = `xmcp://minimal/{id}` name = `Item` ).
  ENDMETHOD.

ENDCLASS.


"! A server whose handlers fail in every way
CLASS ltd_failing DEFINITION INHERITING FROM zcl_xmcp_server FINAL FOR TESTING.

  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS call_tool REDEFINITION.
    METHODS get_prompt REDEFINITION.
    METHODS read_resource REDEFINITION.
    METHODS complete REDEFINITION.
    METHODS on_error REDEFINITION.

ENDCLASS.


CLASS ltd_failing IMPLEMENTATION.

  METHOD define.
    server->add_tool( name = `internal` description = `Raises an internal error.` ).
    server->add_prompt( `locked` )->add_argument( `a` )->user_text( `Text` ).
    server->add_resource( uri = `xmcp://failing/broken` name = `Broken` ).
    server->add_resource( uri = `xmcp://failing/locked` name = `Locked` ).
  ENDMETHOD.

  METHOD call_tool.
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING text = `Secret detail`.
  ENDMETHOD.

  METHOD get_prompt.
    RAISE EXCEPTION TYPE zcx_xmcp_error
      EXPORTING text     = `Prompt is locked`
                category = zcx_xmcp_error=>c_category-forbidden.
  ENDMETHOD.

  METHOD read_resource.
    DATA zero TYPE i.

    IF request->uri( ) = `xmcp://failing/broken`.
      result->set_text( |{ 1 / zero }| ).
    ELSE.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = `Resource is locked`
                  category = zcx_xmcp_error=>c_category-forbidden.
    ENDIF.
  ENDMETHOD.

  METHOD complete.
    DATA zero TYPE i.

    IF request->prefix( ) = `x`.
      result->add( |{ 1 / zero }| ).
    ELSE.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = `No value help`
                  category = zcx_xmcp_error=>c_category-invalid_input.
    ENDIF.
  ENDMETHOD.

  METHOD on_error.
    result->fail( `Please call the service desk` ).
  ENDMETHOD.

ENDCLASS.


CLASS ltc_minimal DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA server TYPE REF TO ltd_minimal.
    DATA client TYPE REF TO zcl_xmcp_test_client.

    METHODS setup.

    METHODS runs_tool_without_handler FOR TESTING RAISING zcx_xmcp_error.
    METHODS accepts_missing_arguments FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_broken_arguments FOR TESTING.
    METHODS returns_declared_prompt FOR TESTING RAISING zcx_xmcp_error.
    METHODS returns_declared_resource FOR TESTING RAISING zcx_xmcp_error.
    METHODS finds_no_unhandled_resource FOR TESTING.
    METHODS proposes_nothing FOR TESTING RAISING zcx_xmcp_error.
    METHODS offers_context_in_define FOR TESTING.

ENDCLASS.


CLASS ltc_minimal IMPLEMENTATION.

  METHOD setup.
    server = NEW #( ).
    client = zcl_xmcp_test_client=>for_server( server ).
  ENDMETHOD.

  METHOD runs_tool_without_handler.
    DATA(answer) = client->call_tool( `ping` ).

    cl_abap_unit_assert=>assert_false( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_initial( answer->content( ) ).
  ENDMETHOD.

  METHOD accepts_missing_arguments.
    DATA(answer) = client->call_tool( name = `ping` arguments = `null` ).
    cl_abap_unit_assert=>assert_false( answer->is_error( ) ).

    answer = client->call_tool( name = `ping` arguments = `[1]` ).
    cl_abap_unit_assert=>assert_true( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `The input must be an object` act = answer->text( ) ).
  ENDMETHOD.

  METHOD rejects_broken_arguments.
    TRY.
        client->call_tool( name = `ping` arguments = `{"a":` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-protocol act = error->category ).
    ENDTRY.
  ENDMETHOD.

  METHOD returns_declared_prompt.
    DATA(answer) = client->get_prompt( `hello` ).

    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( answer->messages ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Say hello.` act = answer->messages[ 1 ]-text ).
  ENDMETHOD.

  METHOD returns_declared_resource.
    DATA(answer) = client->read_resource( `xmcp://minimal/data` ).

    cl_abap_unit_assert=>assert_equals( exp = `{"name":"a","value":"b"}` act = answer->text ).
    cl_abap_unit_assert=>assert_equals( exp = `application/json` act = answer->mime_type ).
  ENDMETHOD.

  METHOD finds_no_unhandled_resource.
    TRY.
        client->read_resource( `xmcp://minimal/7` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `Resource not found: xmcp://minimal/7` act = error->text ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found act = error->category ).
    ENDTRY.
  ENDMETHOD.

  METHOD proposes_nothing.
    DATA(answer) = client->complete( uri_template = `xmcp://minimal/{id}`
                                     argument     = `id` ).

    cl_abap_unit_assert=>assert_initial( answer->values ).
  ENDMETHOD.

  METHOD offers_context_in_define.
    client->definition( ).

    cl_abap_unit_assert=>assert_equals( exp = `-` act = server->user_in_define ).
  ENDMETHOD.

ENDCLASS.


CLASS ltc_failing DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA client TYPE REF TO zcl_xmcp_test_client.

    METHODS setup.

    METHODS hides_internal_tool_error FOR TESTING RAISING zcx_xmcp_error.
    METHODS passes_prompt_refusal FOR TESTING.
    METHODS wraps_resource_failure FOR TESTING.
    METHODS passes_resource_refusal FOR TESTING.
    METHODS wraps_value_help_failure FOR TESTING.
    METHODS passes_value_help_message FOR TESTING.

ENDCLASS.


CLASS ltc_failing IMPLEMENTATION.

  METHOD setup.
    client = zcl_xmcp_test_client=>for_server( NEW ltd_failing( ) ).
  ENDMETHOD.

  METHOD hides_internal_tool_error.
    DATA(answer) = client->call_tool( `internal` ).

    cl_abap_unit_assert=>assert_true( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Please call the service desk` act = answer->text( ) ).
    cl_abap_unit_assert=>assert_bound( answer->internal_error ).
    cl_abap_unit_assert=>assert_equals( exp = `Secret detail` act = answer->internal_error->get_text( ) ).
  ENDMETHOD.

  METHOD passes_prompt_refusal.
    TRY.
        client->get_prompt( `locked` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `Prompt is locked` act = error->text ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-forbidden act = error->category ).
    ENDTRY.
  ENDMETHOD.

  METHOD wraps_resource_failure.
    TRY.
        client->read_resource( `xmcp://failing/broken` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `Resource xmcp://failing/broken failed because of an internal error`
                                            act = error->text ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-internal act = error->category ).
        cl_abap_unit_assert=>assert_bound( error->previous ).
    ENDTRY.
  ENDMETHOD.

  METHOD passes_resource_refusal.
    TRY.
        client->read_resource( `xmcp://failing/locked` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `Resource is locked` act = error->text ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-forbidden act = error->category ).
    ENDTRY.
  ENDMETHOD.

  METHOD wraps_value_help_failure.
    TRY.
        client->complete( prompt = `locked` argument = `a` prefix = `x` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `The value help for "a" failed because of an internal error`
                                            act = error->text ).
        cl_abap_unit_assert=>assert_bound( error->previous ).
    ENDTRY.
  ENDMETHOD.

  METHOD passes_value_help_message.
    TRY.
        client->complete( prompt = `locked` argument = `a` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `No value help` act = error->text ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input act = error->category ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
