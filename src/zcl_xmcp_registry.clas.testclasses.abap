*"* use this source file for your ABAP unit test classes

"! An installer with one good and one bad server
CLASS ltd_bad_install DEFINITION INHERITING FROM zcl_xmcp_installer FINAL FOR TESTING.

  PROTECTED SECTION.
    METHODS install REDEFINITION.

ENDCLASS.


CLASS ltd_bad_install IMPLEMENTATION.

  METHOD install.
    register( area       = `test`
              name       = `good`
              class_name = `ZCL_XMCP_SELFTEST_SERVER` ).
    register( area       = `test`
              name       = `bad`
              class_name = `ZCL_XMCP_CONTEXT` ).
  ENDMETHOD.

ENDCLASS.


"! The registry table is replaced by a test double; nothing is written to the database
CLASS ltc_registry DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS c_server_class TYPE string VALUE `ZCL_XMCP_SELFTEST_SERVER`.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    METHODS category_of_register
      IMPORTING area          TYPE string DEFAULT `test`
                name          TYPE string DEFAULT `one`
                class_name    TYPE string DEFAULT c_server_class
      RETURNING VALUE(result) TYPE zcx_xmcp_error=>ty_category.

    METHODS category_of_server
      IMPORTING area          TYPE string
                name          TYPE string
      RETURNING VALUE(result) TYPE zcx_xmcp_error=>ty_category.

    METHODS post
      IMPORTING path          TYPE string
                tool          TYPE string
                arguments     TYPE string DEFAULT `{}`
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_response.

    METHODS registers_and_finds FOR TESTING RAISING zcx_xmcp_error.
    METHODS updates_entry FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_wrong_address FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_unusable_class FOR TESTING RAISING zcx_xmcp_error.
    METHODS knows_no_other_server FOR TESTING RAISING zcx_xmcp_error.
    METHODS switches_off_and_on FOR TESTING RAISING zcx_xmcp_error.
    METHODS keeps_switched_off FOR TESTING RAISING zcx_xmcp_error.
    METHODS cannot_switch_unknown_server FOR TESTING RAISING zcx_xmcp_error.
    METHODS unregisters FOR TESTING RAISING zcx_xmcp_error.
    METHODS lists_one_area FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_class_that_vanished FOR TESTING RAISING zcx_xmcp_error.
    METHODS installs_selftest FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_failed_installation FOR TESTING RAISING zcx_xmcp_error.
    METHODS routes_request_to_server FOR TESTING RAISING zcx_xmcp_error.
    METHODS tells_server_its_address FOR TESTING RAISING zcx_xmcp_error.
    METHODS answers_unknown_address FOR TESTING RAISING zcx_xmcp_error.
    METHODS answers_vanished_class FOR TESTING RAISING zcx_xmcp_error.

ENDCLASS.


CLASS ltc_registry IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( VALUE #( ( 'ZXMCP_SERVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    environment->clear_doubles( ).
  ENDMETHOD.

  METHOD category_of_register.
    TRY.
        zcl_xmcp_registry=>register( area       = area
                                     name       = name
                                     class_name = class_name ).
      CATCH zcx_xmcp_error INTO DATA(error).
        result = error->category.
    ENDTRY.
  ENDMETHOD.

  METHOD category_of_server.
    TRY.
        zcl_xmcp_registry=>server( area = area
                                   name = name ).
      CATCH zcx_xmcp_error INTO DATA(error).
        result = error->category.
    ENDTRY.
  ENDMETHOD.

  METHOD post.
    DATA request TYPE zif_xmcp_protocol=>ty_request.

    request-method = `POST`.
    request-path = path.
    request-body = |\{"jsonrpc":"2.0","id":1,"method":"tools/call","params":\{"name":"{ tool }","arguments":{ arguments },| &&
                   |"_meta":\{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":\{\}\}\}\}|.
    request-headers = VALUE #( ( name = `MCP-Protocol-Version` value = `2026-07-28` )
                               ( name = `Mcp-Method` value = `tools/call` )
                               ( name = `Mcp-Name` value = tool ) ).
    result = zcl_xmcp_endpoint=>handle_registered( request ).
  ENDMETHOD.

  METHOD registers_and_finds.
    zcl_xmcp_registry=>register( area        = ` Sales `
                                 name        = `Orders-2`
                                 class_name  = `zcl_xmcp_selftest_server`
                                 description = `Sales orders` ).

    DATA(entries) = zcl_xmcp_registry=>entries( ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( entries ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcl_xmcp_registry=>ty_entry( area        = `sales`
                                                                               name        = `orders-2`
                                                                               class_name  = c_server_class
                                                                               description = `Sales orders` )
                                        act = entries[ 1 ] ).
    cl_abap_unit_assert=>assert_bound( zcl_xmcp_registry=>server( area = `SALES`
                                                                  name = `orders-2` ) ).
  ENDMETHOD.

  METHOD updates_entry.
    zcl_xmcp_registry=>register( area        = `test`
                                 name        = `one`
                                 class_name  = c_server_class
                                 description = `First` ).
    zcl_xmcp_registry=>register( area        = `test`
                                 name        = `one`
                                 class_name  = c_server_class
                                 description = `Second` ).
    DATA(entries) = zcl_xmcp_registry=>entries( ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( entries ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Second`
                                        act = entries[ 1 ]-description ).
  ENDMETHOD.

  METHOD refuses_wrong_address.
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( area = `my area` ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( name = `` ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( name = `a/b` ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( area = `a123456789b123456789c123456789d` ) ).
    cl_abap_unit_assert=>assert_initial( zcl_xmcp_registry=>entries( ) ).
  ENDMETHOD.

  METHOD refuses_unusable_class.
    " Not a server
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( class_name = `ZCL_XMCP_CONTEXT` ) ).
    " Cannot be created from outside
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( class_name = `ZCL_XMCP_JSON` ) ).
    " Abstract
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( class_name = `ZCL_XMCP_SERVER` ) ).
    " Does not exist
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                        act = category_of_register( class_name = `ZCL_XMCP_NO_SUCH_CLASS` ) ).
    cl_abap_unit_assert=>assert_initial( zcl_xmcp_registry=>entries( ) ).

    " The check without registering follows the same rules and writes nothing
    zcl_xmcp_registry=>check( area       = `Test`
                              name       = `one`
                              class_name = `zcl_xmcp_selftest_server` ).
    TRY.
        zcl_xmcp_registry=>check( area       = `test`
                                  name       = `one`
                                  class_name = `ZCL_XMCP_CONTEXT` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_error INTO DATA(unusable).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                            act = unusable->category ).
    ENDTRY.
    TRY.
        zcl_xmcp_registry=>check( area       = `my area`
                                  name       = `one`
                                  class_name = c_server_class ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_error INTO DATA(misplaced).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                            act = misplaced->category ).
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( zcl_xmcp_registry=>entries( ) ).
  ENDMETHOD.

  METHOD knows_no_other_server.
    zcl_xmcp_registry=>register( area       = `test`
                                 name       = `one`
                                 class_name = c_server_class ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found
                                        act = category_of_server( area = `test`
                                                                  name = `two` ) ).
  ENDMETHOD.

  METHOD switches_off_and_on.
    zcl_xmcp_registry=>register( area       = `test`
                                 name       = `one`
                                 class_name = c_server_class ).
    zcl_xmcp_registry=>set_active( area   = `Test`
                                   name   = `One`
                                   active = abap_false ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found
                                        act = category_of_server( area = `test`
                                                                  name = `one` ) ).
    DATA(entries) = zcl_xmcp_registry=>entries( ).
    cl_abap_unit_assert=>assert_true( entries[ 1 ]-inactive ).

    zcl_xmcp_registry=>set_active( area = `test`
                                   name = `one` ).
    cl_abap_unit_assert=>assert_bound( zcl_xmcp_registry=>server( area = `test`
                                                                  name = `one` ) ).
  ENDMETHOD.

  METHOD keeps_switched_off.
    zcl_xmcp_registry=>register( area       = `test`
                                 name       = `one`
                                 class_name = c_server_class ).
    zcl_xmcp_registry=>set_active( area   = `test`
                                   name   = `one`
                                   active = abap_false ).
    zcl_xmcp_registry=>register( area       = `test`
                                 name       = `one`
                                 class_name = c_server_class ).
    DATA(entries) = zcl_xmcp_registry=>entries( ).
    cl_abap_unit_assert=>assert_true( entries[ 1 ]-inactive ).
  ENDMETHOD.

  METHOD cannot_switch_unknown_server.
    TRY.
        zcl_xmcp_registry=>set_active( area = `test`
                                       name = `nobody` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found
                                            act = error->category ).
        cl_abap_unit_assert=>assert_equals( exp = `Unknown server: test/nobody`
                                            act = error->text ).
    ENDTRY.
  ENDMETHOD.

  METHOD unregisters.
    zcl_xmcp_registry=>register( area       = `test`
                                 name       = `one`
                                 class_name = c_server_class ).
    zcl_xmcp_registry=>unregister( area = `TEST`
                                   name = `one` ).
    zcl_xmcp_registry=>unregister( area = `test`
                                   name = `never-there` ).
    cl_abap_unit_assert=>assert_initial( zcl_xmcp_registry=>entries( ) ).
  ENDMETHOD.

  METHOD lists_one_area.
    zcl_xmcp_registry=>register( area       = `b`
                                 name       = `two`
                                 class_name = c_server_class ).
    zcl_xmcp_registry=>register( area       = `b`
                                 name       = `one`
                                 class_name = c_server_class ).
    zcl_xmcp_registry=>register( area       = `a`
                                 name       = `one`
                                 class_name = c_server_class ).

    DATA(all) = zcl_xmcp_registry=>entries( ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( all ) ).
    cl_abap_unit_assert=>assert_equals( exp = `a`
                                        act = all[ 1 ]-area ).
    cl_abap_unit_assert=>assert_equals( exp = `two`
                                        act = all[ 3 ]-name ).

    DATA(some) = zcl_xmcp_registry=>entries( `B` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( some ) ).
    cl_abap_unit_assert=>assert_equals( exp = `one`
                                        act = some[ 1 ]-name ).
  ENDMETHOD.

  METHOD reports_class_that_vanished.
    DATA rows TYPE STANDARD TABLE OF zxmcp_server WITH EMPTY KEY.
    rows = VALUE #( ( area = `test` name = `gone` class_name = `ZCL_XMCP_NO_SUCH_CLASS` ) ).
    environment->insert_test_data( rows ).

    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-internal
                                        act = category_of_server( area = `test`
                                                                  name = `gone` ) ).
  ENDMETHOD.

  METHOD installs_selftest.
    NEW zcl_xmcp_selftest_install( )->run( IMPORTING log    = DATA(log)
                                                     failed = DATA(failed) ).
    cl_abap_unit_assert=>assert_false( failed ).
    cl_abap_unit_assert=>assert_equals( exp = `Registered xmcp/selftest: ZCL_XMCP_SELFTEST_SERVER`
                                        act = log[ 1 ] ).
    cl_abap_unit_assert=>assert_bound( zcl_xmcp_registry=>server( area = zcl_xmcp_selftest_install=>c_area
                                                                  name = zcl_xmcp_selftest_install=>c_name ) ).
  ENDMETHOD.

  METHOD reports_failed_installation.
    NEW ltd_bad_install( )->run( IMPORTING log    = DATA(log)
                                           failed = DATA(failed) ).
    cl_abap_unit_assert=>assert_true( failed ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( log ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Error for test/bad: Class ZCL_XMCP_CONTEXT cannot serve*`
                                         act = log[ 2 ] ).
  ENDMETHOD.

  METHOD routes_request_to_server.
    NEW zcl_xmcp_selftest_install( )->run( ).
    DATA(response) = post( path      = `/sap/bc/xmcp/xmcp/selftest/`
                           tool      = `echo`
                           arguments = `{"text":"hello"}` ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = response-status ).
    cl_abap_unit_assert=>assert_equals( exp = `hello`
                                        act = zcl_xmcp_json=>parse( response-body )->get( `result/content/0/text` )->as_string( ) ).
  ENDMETHOD.

  METHOD tells_server_its_address.
    NEW zcl_xmcp_selftest_install( )->run( ).
    DATA(response) = post( path = `XMCP/SelfTest`
                           tool = `session` ).
    DATA(data) = zcl_xmcp_json=>parse( response-body )->get( `result/structuredContent` ).
    cl_abap_unit_assert=>assert_equals( exp = `xmcp`
                                        act = data->get( `serverArea` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `selftest`
                                        act = data->get( `serverName` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `2026-07-28`
                                        act = data->get( `protocolRevision` )->as_string( ) ).
    cl_abap_unit_assert=>assert_not_initial( data->get( `user` )->as_string( ) ).
  ENDMETHOD.

  METHOD answers_unknown_address.
    DATA(response) = post( path = `/xmcp/nobody`
                           tool = `echo` ).
    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = response-status ).
    DATA(answer) = zcl_xmcp_json=>parse( response-body ).
    cl_abap_unit_assert=>assert_equals( exp = `Unknown server: xmcp/nobody`
                                        act = answer->get( `error/message` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = -32600
                                        act = answer->get( `error/code` )->as_integer( ) ).

    response = post( path = `/selftest`
                     tool = `echo` ).
    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = response-status ).
  ENDMETHOD.

  METHOD answers_vanished_class.
    DATA rows TYPE STANDARD TABLE OF zxmcp_server WITH EMPTY KEY.
    rows = VALUE #( ( area = `test` name = `gone` class_name = `ZCL_XMCP_NO_SUCH_CLASS` ) ).
    environment->insert_test_data( rows ).

    DATA(response) = post( path = `/test/gone`
                           tool = `echo` ).
    cl_abap_unit_assert=>assert_equals( exp = 500
                                        act = response-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Internal error`
                                        act = zcl_xmcp_json=>parse( response-body )->get( `error/message` )->as_string( ) ).
  ENDMETHOD.

ENDCLASS.
