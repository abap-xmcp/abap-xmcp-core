*"* use this source file for your ABAP unit test classes

"! A small server with every kind of tool, prompt and resource
CLASS ltd_orders DEFINITION INHERITING FROM zcl_xmcp_server FINAL FOR TESTING.

  PUBLIC SECTION.
    CONSTANTS:
      BEGIN OF c_tool,
        get_order   TYPE string VALUE `get_order`,
        list_orders TYPE string VALUE `list_orders`,
        find_typed  TYPE string VALUE `find_typed`,
        crash       TYPE string VALUE `crash`,
        refuse      TYPE string VALUE `refuse`,
        raw         TYPE string VALUE `raw`,
        bad_output  TYPE string VALUE `bad_output`,
        who_am_i    TYPE string VALUE `who_am_i`,
        report      TYPE string VALUE `report`,
      END OF c_tool.

    CONSTANTS:
      BEGIN OF c_prompt,
        summarize TYPE string VALUE `summarize_order`,
        review    TYPE string VALUE `review_order`,
        empty     TYPE string VALUE `empty`,
        broken    TYPE string VALUE `broken`,
      END OF c_prompt.

    CONSTANTS:
      BEGIN OF c_uri,
        guide     TYPE string VALUE `xmcp://orders/guide`,
        newest    TYPE string VALUE `xmcp://orders/newest`,
        nothing   TYPE string VALUE `xmcp://orders/nothing`,
        order     TYPE string VALUE `xmcp://orders/{orderId}`,
        order_pdf TYPE string VALUE `xmcp://customers/{customer}/orders/{orderId}/pdf`,
      END OF c_uri.

    TYPES:
      BEGIN OF ty_order,
        order_id TYPE string,
        customer TYPE string,
        is_open  TYPE abap_bool,
      END OF ty_order.
    TYPES ty_orders TYPE STANDARD TABLE OF ty_order WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_search,
        customer TYPE string,
        max_rows TYPE i,
      END OF ty_search.

    DATA log TYPE string READ-ONLY.
    DATA define_count TYPE i READ-ONLY.
    DATA refuse_user TYPE abap_bool.

  PROTECTED SECTION.
    METHODS define REDEFINITION.
    METHODS call_tool REDEFINITION.
    METHODS get_prompt REDEFINITION.
    METHODS read_resource REDEFINITION.
    METHODS complete REDEFINITION.
    METHODS check_authorization REDEFINITION.
    METHODS before_tool REDEFINITION.
    METHODS after_tool REDEFINITION.
    METHODS on_error REDEFINITION.

  PRIVATE SECTION.
    METHODS all_orders
      RETURNING VALUE(result) TYPE ty_orders.

    METHODS order
      IMPORTING order_id      TYPE string
      RETURNING VALUE(result) TYPE ty_order.

    METHODS orders_of
      IMPORTING customer      TYPE string
                max_rows      TYPE i
      RETURNING VALUE(result) TYPE ty_orders.

ENDCLASS.


CLASS ltd_orders IMPLEMENTATION.

  METHOD define.
    define_count = define_count + 1.
    server->set_title( `Sales orders` )->set_version( `1.0` )->set_instructions( `Use list_orders first.` )->set_cache( 60 ).

    DATA(tool) = server->add_tool( name        = c_tool-get_order
                                   description = `Reads one sales order.` ).
    tool->set_title( `Get order` )->read_only( )->open_world( abap_false ).
    tool->input( )->add_string( name        = `orderId`
                                description = `Order number`
                                required    = abap_true ).
    tool->output_from( VALUE ty_order( ) )->require( `orderId` ).

    tool = server->add_tool( name        = c_tool-list_orders
                             description = `Lists the orders of a customer.` ).
    tool->input( )->add_string( name = `customer` required = abap_true
               )->add_integer( name = `maxRows` minimum = 1 maximum = 200 ).

    server->add_tool( name        = c_tool-find_typed
                      description = `Lists orders; the arguments come from a structure.`
      )->input_from( VALUE ty_search( ) )->require( `customer` ).
    server->add_tool( name = c_tool-crash description = `Fails unexpectedly.` ).
    server->add_tool( name = c_tool-refuse description = `Fails with a message.` ).
    server->add_tool( name = c_tool-raw description = `Takes anything.`
      )->skip_validation( )->input( )->add_string( name = `text` required = abap_true ).
    server->add_tool( name = c_tool-bad_output description = `Returns data that breaks its output schema.`
      )->output( )->add_string( name = `orderId` required = abap_true ).
    server->add_tool( name = c_tool-who_am_i description = `Returns the user.` ).
    server->add_tool( name = c_tool-report description = `Returns text, documents and a link.` ).

    server->add_prompt( name        = c_prompt-summarize
                        description = `Summarizes an order.`
      )->add_argument( name = `orderId` description = `Order number` required = abap_true
      )->add_argument( name = `language` values = `English, German,French`
      )->user_text( `Summarize order {{orderId}} in {{language}}.` ).
    server->add_prompt( name = c_prompt-review
      )->add_argument( name = `orderId` required = abap_true
      )->assistant_text( `I review orders.` ).
    server->add_prompt( c_prompt-empty ).
    server->add_prompt( c_prompt-broken ).

    server->add_resource( uri = c_uri-guide name = `Guide` mime_type = `text/markdown` )->set_text( `# Guide` ).
    server->add_resource( uri = c_uri-newest name = `Newest order` ).
    server->add_resource( uri = c_uri-nothing name = `Nothing` ).
    server->add_resource_template( uri_template = c_uri-order
                                   name         = `Sales order`
                                   mime_type    = `application/json` ).
    server->add_resource_template( uri_template = c_uri-order_pdf
                                   name         = `Order as PDF`
                                   mime_type    = `application/pdf` ).
  ENDMETHOD.

  METHOD call_tool.
    DATA search TYPE ty_search.
    DATA zero TYPE i.

    log = log && `call;`.
    CASE call->name( ).
      WHEN c_tool-get_order.
        DATA(found) = order( call->get( `orderId` )->as_string( ) ).
        IF found IS INITIAL.
          result->fail( `Order not found` ).
        ELSE.
          result->set_data( found ).
        ENDIF.

      WHEN c_tool-list_orders.
        result->set_table( orders_of( customer = call->get( `customer` )->as_string( )
                                      max_rows = call->get( `maxRows` )->as_integer( fallback = 50 ) ) ).

      WHEN c_tool-find_typed.
        call->to_data( CHANGING target = search ).
        result->set_table( rows = orders_of( customer = search-customer
                                             max_rows = search-max_rows )
                           name = `orders` ).

      WHEN c_tool-crash.
        result->set_text( |{ 1 / zero }| ).

      WHEN c_tool-refuse.
        RAISE EXCEPTION TYPE zcx_xmcp_error
          EXPORTING text     = `Orders are locked today`
                    category = zcx_xmcp_error=>c_category-tool_failed.

      WHEN c_tool-raw.
        result->set_text( call->get( `anything` )->as_string( fallback = `none` ) ).

      WHEN c_tool-bad_output.
        result->set_data( VALUE ty_search( customer = `C1` ) ).

      WHEN c_tool-who_am_i.
        result->set_text( context( )->user( ) && `/` && context( )->header( `X-Trace` ) ).

      WHEN c_tool-report.
        result->set_text( `Report`
          )->add_text( `Second line`
          )->add_document( text = `a;b` mime_type = `text/csv`
          )->add_binary( bytes = CONV xstring( '255044' ) mime_type = `application/pdf` uri = `xmcp://orders/4711/pdf`
          )->add_image( bytes = CONV xstring( '89504E47' ) mime_type = `image/png`
          )->add_link( uri = c_uri-guide name = `Guide` ).
    ENDCASE.
  ENDMETHOD.

  METHOD get_prompt.
    DATA zero TYPE i.

    CASE request->name( ).
      WHEN c_prompt-review.
        result->add_user_text( `Review this order.`
          )->add_user_data( order( request->get( `orderId` )->as_string( ) )
          )->add_user_link( uri = c_uri-guide name = `Guide`
          )->set_description( `Review of an order` ).
      WHEN c_prompt-broken.
        result->add_user_text( |{ 1 / zero }| ).
    ENDCASE.
  ENDMETHOD.

  METHOD read_resource.
    CASE request->template( ).
      WHEN c_uri-order.
        DATA(found) = order( request->get( `orderId` )->as_string( ) ).
        IF found IS NOT INITIAL.
          result->set_data( found ).
        ENDIF.
      WHEN c_uri-newest.
        result->set_data( order( `4712` ) ).
      WHEN c_uri-order_pdf.
        result->set_binary( CONV xstring( '255044' ) ).
    ENDCASE.
  ENDMETHOD.

  METHOD complete.
    IF request->template( ) = c_uri-order AND request->argument( ) = `orderId`.
      DATA(pattern) = request->prefix( ) && `*`.
      LOOP AT all_orders( ) INTO DATA(candidate).
        IF candidate-order_id CP pattern.
          result->add( candidate-order_id ).
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.

  METHOD check_authorization.
    log = log && `auth;`.
    IF refuse_user = abap_true.
      RAISE EXCEPTION TYPE zcx_xmcp_error
        EXPORTING text     = `Not allowed`
                  category = zcx_xmcp_error=>c_category-forbidden.
    ENDIF.
  ENDMETHOD.

  METHOD before_tool.
    log = |{ log }before:{ call->name( ) };|.
  ENDMETHOD.

  METHOD after_tool.
    log = log && `after;`.
  ENDMETHOD.

  METHOD on_error.
    log = log && `error;`.
  ENDMETHOD.

  METHOD all_orders.
    result = VALUE #( ( order_id = `4711` customer = `C1` is_open = abap_true )
                      ( order_id = `4712` customer = `C1` )
                      ( order_id = `4800` customer = `C2` ) ).
  ENDMETHOD.

  METHOD order.
    LOOP AT all_orders( ) INTO DATA(candidate).
      IF candidate-order_id = order_id.
        result = candidate.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD orders_of.
    LOOP AT all_orders( ) INTO DATA(candidate).
      IF candidate-customer = customer AND ( max_rows <= 0 OR lines( result ) < max_rows ).
        APPEND candidate TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_server DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA server TYPE REF TO ltd_orders.
    DATA client TYPE REF TO zcl_xmcp_test_client.

    METHODS setup.

    METHODS declares_server FOR TESTING RAISING zcx_xmcp_error.
    METHODS returns_structure FOR TESTING RAISING zcx_xmcp_error.
    METHODS returns_table FOR TESTING RAISING zcx_xmcp_error.
    METHODS binds_arguments FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_business_error FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_invalid_arguments FOR TESTING RAISING zcx_xmcp_error.
    METHODS skips_validation FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_unknown_tool FOR TESTING.
    METHODS hides_unexpected_errors FOR TESTING RAISING zcx_xmcp_error.
    METHODS reports_tool_exception FOR TESTING RAISING zcx_xmcp_error.
    METHODS runs_exits_in_order FOR TESTING RAISING zcx_xmcp_error.
    METHODS refuses_user FOR TESTING.
    METHODS passes_context FOR TESTING RAISING zcx_xmcp_error.
    METHODS combines_content FOR TESTING RAISING zcx_xmcp_error.
    METHODS checks_output_schema FOR TESTING.
    METHODS fills_prompt_placeholders FOR TESTING RAISING zcx_xmcp_error.
    METHODS completes_prompt_in_code FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_wrong_prompt_requests FOR TESTING.
    METHODS reads_fixed_resource FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_resources_in_code FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_unknown_resources FOR TESTING.
    METHODS proposes_declared_values FOR TESTING RAISING zcx_xmcp_error.
    METHODS proposes_values_from_code FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_unknown_value_help FOR TESTING.

    METHODS tool_error
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE REF TO zcx_xmcp_error.

    METHODS prompt_error
      IMPORTING name          TYPE string
                arguments     TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE REF TO zcx_xmcp_error.

    METHODS resource_error
      IMPORTING uri           TYPE string
      RETURNING VALUE(result) TYPE REF TO zcx_xmcp_error.

ENDCLASS.


CLASS ltc_server IMPLEMENTATION.

  METHOD setup.
    server = NEW #( ).
    client = zcl_xmcp_test_client=>for_server( server ).
  ENDMETHOD.

  METHOD tool_error.
    TRY.
        client->call_tool( name ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO result ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD prompt_error.
    TRY.
        client->get_prompt( name      = name
                            arguments = arguments ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO result ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD resource_error.
    TRY.
        client->read_resource( uri ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO result ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD declares_server.
    DATA(definition) = client->definition( ).
    client->definition( ).

    cl_abap_unit_assert=>assert_equals( exp = 1 act = server->define_count ).
    cl_abap_unit_assert=>assert_equals( exp = `Sales orders` act = definition->title ).
    cl_abap_unit_assert=>assert_equals( exp = `1.0` act = definition->version ).
    cl_abap_unit_assert=>assert_equals( exp = `Use list_orders first.` act = definition->instructions ).
    cl_abap_unit_assert=>assert_equals( exp = 60 act = definition->cache_seconds ).
    cl_abap_unit_assert=>assert_equals( exp = 9 act = lines( definition->tools ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4 act = lines( definition->prompts ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5 act = lines( definition->resources ) ).

    DATA(tool) = definition->tool( ltd_orders=>c_tool-get_order ).
    cl_abap_unit_assert=>assert_equals( exp = `Get order` act = tool->title ).
    cl_abap_unit_assert=>assert_equals( exp = `Reads one sales order.` act = tool->description ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_tool=>c_hint-yes act = tool->read_only_hint ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_tool=>c_hint-no act = tool->open_world_hint ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_xmcp_tool=>c_hint-not_set act = tool->destructive_hint ).
    cl_abap_unit_assert=>assert_equals( exp = `string`
                                        act = tool->input_schema( )->to_json( )->get( `properties/orderId/type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `boolean`
                                        act = tool->output_schema( )->to_json( )->get( `properties/isOpen/type` )->as_string( ) ).

    tool = definition->tool( ltd_orders=>c_tool-crash ).
    cl_abap_unit_assert=>assert_equals( exp = `object`
                                        act = tool->input_schema( )->to_json( )->get( `type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_not_bound( tool->output_schema( ) ).
    cl_abap_unit_assert=>assert_not_bound( definition->tool( `nope` ) ).

    DATA(prompt) = definition->prompt( ltd_orders=>c_prompt-summarize ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( prompt->arguments ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = lines( prompt->arguments[ 2 ]-values ) ).
    cl_abap_unit_assert=>assert_equals( exp = `German` act = prompt->arguments[ 2 ]-values[ 2 ] ).
  ENDMETHOD.

  METHOD returns_structure.
    DATA(answer) = client->call_tool( name      = ltd_orders=>c_tool-get_order
                                      arguments = `{"orderId":"4711"}` ).

    cl_abap_unit_assert=>assert_false( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C1` act = answer->structured( )->get( `customer` )->as_string( ) ).
    DATA(content) = answer->content( ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( content ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"orderId":"4711","customer":"C1","isOpen":true}`
                                        act = content[ 1 ]-text ).
    cl_abap_unit_assert=>assert_initial( answer->text( ) ).
  ENDMETHOD.

  METHOD returns_table.
    DATA(answer) = client->call_tool( name      = ltd_orders=>c_tool-list_orders
                                      arguments = `{"customer":"C1"}` ).

    cl_abap_unit_assert=>assert_false( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( answer->structured( )->get( `items` )->items( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4712` act = answer->structured( )->get( `items/1/orderId` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_json=>c_kind-boolean
                                        act = answer->structured( )->get( `items/1/isOpen` )->kind( ) ).

    answer = client->call_tool( name      = ltd_orders=>c_tool-list_orders
                                arguments = `{"customer":"C1","maxRows":1}` ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( answer->structured( )->get( `items` )->items( ) ) ).

    answer = client->call_tool( name      = ltd_orders=>c_tool-list_orders
                                arguments = `{"customer":"nobody"}` ).
    cl_abap_unit_assert=>assert_equals( exp = `{"items":[]}` act = answer->structured( )->to_string( ) ).
  ENDMETHOD.

  METHOD binds_arguments.
    DATA(answer) = client->call_tool( name      = ltd_orders=>c_tool-find_typed
                                      arguments = `{"customer":"C1","maxRows":1}` ).

    cl_abap_unit_assert=>assert_false( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"orders":[{"orderId":"4711","customer":"C1","isOpen":true}]}`
                                        act = answer->structured( )->to_string( ) ).
  ENDMETHOD.

  METHOD reports_business_error.
    DATA(answer) = client->call_tool( name      = ltd_orders=>c_tool-get_order
                                      arguments = `{"orderId":"9999"}` ).

    cl_abap_unit_assert=>assert_true( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Order not found` act = answer->text( ) ).
    cl_abap_unit_assert=>assert_false( answer->structured( )->exists( ) ).
    cl_abap_unit_assert=>assert_not_bound( answer->internal_error ).
  ENDMETHOD.

  METHOD rejects_invalid_arguments.
    DATA(answer) = client->call_tool( name      = ltd_orders=>c_tool-list_orders
                                      arguments = `{"maxRows":500}` ).

    cl_abap_unit_assert=>assert_true( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `customer is required; maxRows must be at most 200`
                                        act = answer->text( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `auth;` act = server->log ).

    answer = client->call_tool( ltd_orders=>c_tool-list_orders ).
    cl_abap_unit_assert=>assert_equals( exp = `customer is required` act = answer->text( ) ).
  ENDMETHOD.

  METHOD skips_validation.
    DATA(answer) = client->call_tool( ltd_orders=>c_tool-raw ).

    cl_abap_unit_assert=>assert_false( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `none` act = answer->text( ) ).
  ENDMETHOD.

  METHOD rejects_unknown_tool.
    DATA(error) = tool_error( `nope` ).

    cl_abap_unit_assert=>assert_equals( exp = `Unknown tool: nope` act = error->text ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input act = error->category ).
    cl_abap_unit_assert=>assert_initial( server->log ).
  ENDMETHOD.

  METHOD hides_unexpected_errors.
    DATA(answer) = client->call_tool( ltd_orders=>c_tool-crash ).

    cl_abap_unit_assert=>assert_true( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `The tool failed because of an internal error` act = answer->text( ) ).
    cl_abap_unit_assert=>assert_bound( answer->internal_error ).
    cl_abap_unit_assert=>assert_equals( exp = `auth;before:crash;call;error;` act = server->log ).
  ENDMETHOD.

  METHOD reports_tool_exception.
    DATA(answer) = client->call_tool( ltd_orders=>c_tool-refuse ).

    cl_abap_unit_assert=>assert_true( answer->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Orders are locked today` act = answer->text( ) ).
    cl_abap_unit_assert=>assert_not_bound( answer->internal_error ).
  ENDMETHOD.

  METHOD runs_exits_in_order.
    client->call_tool( name      = ltd_orders=>c_tool-get_order
                       arguments = `{"orderId":"4711"}` ).

    cl_abap_unit_assert=>assert_equals( exp = `auth;before:get_order;call;after;` act = server->log ).
  ENDMETHOD.

  METHOD refuses_user.
    server->refuse_user = abap_true.

    DATA(error) = tool_error( ltd_orders=>c_tool-who_am_i ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-forbidden act = error->category ).
    cl_abap_unit_assert=>assert_equals( exp = `Not allowed` act = error->text ).

    error = prompt_error( name      = ltd_orders=>c_prompt-summarize
                          arguments = `{"orderId":"4711"}` ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-forbidden act = error->category ).

    error = resource_error( ltd_orders=>c_uri-guide ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-forbidden act = error->category ).
  ENDMETHOD.

  METHOD passes_context.
    DATA(answer) = client->call_tool( ltd_orders=>c_tool-who_am_i ).
    cl_abap_unit_assert=>assert_equals( exp = `/` act = answer->text( ) ).

    client->with_context( VALUE #( user    = `TESTER`
                                   headers = VALUE #( ( name = `x-trace` value = `42` ) ) ) ).
    answer = client->call_tool( ltd_orders=>c_tool-who_am_i ).
    cl_abap_unit_assert=>assert_equals( exp = `TESTER/42` act = answer->text( ) ).
  ENDMETHOD.

  METHOD combines_content.
    DATA(answer) = client->call_tool( ltd_orders=>c_tool-report ).

    cl_abap_unit_assert=>assert_equals( exp = |Report\nSecond line| act = answer->text( ) ).
    DATA(content) = answer->content( ).
    cl_abap_unit_assert=>assert_equals( exp = 6 act = lines( content ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Report` act = content[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_kind-document act = content[ 3 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `text/csv` act = content[ 3 ]-mime_type ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_kind-binary act = content[ 4 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '255044' ) act = content[ 4 ]-bytes ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_kind-image act = content[ 5 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_kind-link act = content[ 6 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = ltd_orders=>c_uri-guide act = content[ 6 ]-uri ).
  ENDMETHOD.

  METHOD checks_output_schema.
    DATA(error) = tool_error( ltd_orders=>c_tool-bad_output ).

    cl_abap_unit_assert=>assert_equals(
      exp = `Tool "bad_output" returned data that does not match its output schema: orderId is required`
      act = error->text ).
  ENDMETHOD.

  METHOD fills_prompt_placeholders.
    DATA(answer) = client->get_prompt( name      = ltd_orders=>c_prompt-summarize
                                       arguments = `{"orderId":"4711","language":"German"}` ).

    cl_abap_unit_assert=>assert_equals( exp = `Summarizes an order.` act = answer->description ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( answer->messages ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_role-user act = answer->messages[ 1 ]-role ).
    cl_abap_unit_assert=>assert_equals( exp = `Summarize order 4711 in German.` act = answer->messages[ 1 ]-text ).

    answer = client->get_prompt( name      = ltd_orders=>c_prompt-summarize
                                 arguments = `{"orderId":4711}` ).
    cl_abap_unit_assert=>assert_equals( exp = `Summarize order 4711 in .` act = answer->messages[ 1 ]-text ).
  ENDMETHOD.

  METHOD completes_prompt_in_code.
    DATA(answer) = client->get_prompt( name      = ltd_orders=>c_prompt-review
                                       arguments = `{"orderId":"4711"}` ).

    cl_abap_unit_assert=>assert_equals( exp = `Review of an order` act = answer->description ).
    cl_abap_unit_assert=>assert_equals( exp = 4 act = lines( answer->messages ) ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_role-assistant act = answer->messages[ 1 ]-role ).
    cl_abap_unit_assert=>assert_equals( exp = `Review this order.` act = answer->messages[ 2 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `{"orderId":"4711","customer":"C1","isOpen":true}`
                                        act = answer->messages[ 3 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_kind-link act = answer->messages[ 4 ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = zif_xmcp_content=>c_role-user act = answer->messages[ 4 ]-role ).
  ENDMETHOD.

  METHOD rejects_wrong_prompt_requests.
    DATA(error) = prompt_error( `nope` ).
    cl_abap_unit_assert=>assert_equals( exp = `Unknown prompt: nope` act = error->text ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input act = error->category ).

    error = prompt_error( ltd_orders=>c_prompt-summarize ).
    cl_abap_unit_assert=>assert_equals( exp = `Argument "orderId" of prompt "summarize_order" is required`
                                        act = error->text ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input act = error->category ).

    error = prompt_error( ltd_orders=>c_prompt-empty ).
    cl_abap_unit_assert=>assert_equals( exp = `Prompt "empty" has no text` act = error->text ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-internal act = error->category ).

    error = prompt_error( ltd_orders=>c_prompt-broken ).
    cl_abap_unit_assert=>assert_equals( exp = `Prompt "broken" failed because of an internal error` act = error->text ).
    cl_abap_unit_assert=>assert_bound( error->previous ).
  ENDMETHOD.

  METHOD reads_fixed_resource.
    DATA(answer) = client->read_resource( ltd_orders=>c_uri-guide ).

    cl_abap_unit_assert=>assert_equals( exp = `# Guide` act = answer->text ).
    cl_abap_unit_assert=>assert_equals( exp = `text/markdown` act = answer->mime_type ).
    cl_abap_unit_assert=>assert_equals( exp = ltd_orders=>c_uri-guide act = answer->uri ).
    cl_abap_unit_assert=>assert_false( answer->is_binary ).
  ENDMETHOD.

  METHOD reads_resources_in_code.
    DATA(answer) = client->read_resource( `xmcp://orders/4711` ).
    cl_abap_unit_assert=>assert_equals( exp = `{"orderId":"4711","customer":"C1","isOpen":true}` act = answer->text ).
    cl_abap_unit_assert=>assert_equals( exp = `application/json` act = answer->mime_type ).
    cl_abap_unit_assert=>assert_equals( exp = `xmcp://orders/4711` act = answer->uri ).

    answer = client->read_resource( ltd_orders=>c_uri-newest ).
    cl_abap_unit_assert=>assert_equals( exp = `{"orderId":"4712","customer":"C1","isOpen":false}` act = answer->text ).
    cl_abap_unit_assert=>assert_equals( exp = `application/json` act = answer->mime_type ).

    answer = client->read_resource( `xmcp://customers/C1/orders/4711/pdf` ).
    cl_abap_unit_assert=>assert_true( answer->is_binary ).
    cl_abap_unit_assert=>assert_equals( exp = CONV xstring( '255044' ) act = answer->bytes ).
    cl_abap_unit_assert=>assert_equals( exp = `application/pdf` act = answer->mime_type ).
  ENDMETHOD.

  METHOD rejects_unknown_resources.
    DATA(error) = resource_error( `xmcp://other/1` ).
    cl_abap_unit_assert=>assert_equals( exp = `Unknown resource: xmcp://other/1` act = error->text ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found act = error->category ).

    error = resource_error( `xmcp://orders/9999` ).
    cl_abap_unit_assert=>assert_equals( exp = `Resource not found: xmcp://orders/9999` act = error->text ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found act = error->category ).

    error = resource_error( ltd_orders=>c_uri-nothing ).
    cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-not_found act = error->category ).
  ENDMETHOD.

  METHOD proposes_declared_values.
    DATA(answer) = client->complete( prompt   = ltd_orders=>c_prompt-summarize
                                     argument = `language`
                                     prefix   = `g` ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zif_xmcp_json=>ty_names( ( `German` ) ) act = answer->values ).

    answer = client->complete( prompt   = ltd_orders=>c_prompt-summarize
                               argument = `language` ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zif_xmcp_json=>ty_names( ( `English` ) ( `German` ) ( `French` ) )
                                        act = answer->values ).

    answer = client->complete( prompt   = ltd_orders=>c_prompt-summarize
                               argument = `orderId` ).
    cl_abap_unit_assert=>assert_initial( answer->values ).
  ENDMETHOD.

  METHOD proposes_values_from_code.
    DATA(answer) = client->complete( uri_template = ltd_orders=>c_uri-order
                                     argument     = `orderId`
                                     prefix       = `47` ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE zif_xmcp_json=>ty_names( ( `4711` ) ( `4712` ) ) act = answer->values ).
  ENDMETHOD.

  METHOD rejects_unknown_value_help.
    TRY.
        client->complete( prompt = `nope` argument = `x` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `Unknown prompt: nope` act = error->text ).
    ENDTRY.
    TRY.
        client->complete( uri_template = `xmcp://nope/{id}` argument = `id` ).
        cl_abap_unit_assert=>fail( `An exception was expected` ).
      CATCH zcx_xmcp_error INTO error.
        cl_abap_unit_assert=>assert_equals( exp = `Unknown resource template: xmcp://nope/{id}` act = error->text ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input act = error->category ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_parts DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    METHODS matches_one_variable FOR TESTING.
    METHODS matches_several_variables FOR TESTING.
    METHODS matches_fixed_uri FOR TESTING.
    METHODS rejects_wrong_definitions FOR TESTING.
    METHODS rejects_wrong_results FOR TESTING RAISING zcx_xmcp_error.
    METHODS result_keeps_last_state FOR TESTING RAISING zcx_xmcp_error.

    METHODS misuse_text
      IMPORTING error         TYPE REF TO zcx_xmcp_misuse
      RETURNING VALUE(result) TYPE string.

ENDCLASS.


CLASS ltc_parts IMPLEMENTATION.

  METHOD misuse_text.
    cl_abap_unit_assert=>assert_bound( act = error msg = `A misuse exception was expected` ).
    result = error->text.
  ENDMETHOD.

  METHOD matches_one_variable.
    DATA(resource) = NEW zcl_xmcp_resource( uri         = `xmcp://orders/{orderId}`
                                            name        = `Order`
                                            is_template = abap_true ).

    cl_abap_unit_assert=>assert_equals( exp = `{"orderId":"4711"}`
                                        act = resource->match( `xmcp://orders/4711` )->to_string( ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://orders/` ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://orders/4711/items` ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://other/4711` ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp` ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `` ) ).
  ENDMETHOD.

  METHOD matches_several_variables.
    DATA(resource) = NEW zcl_xmcp_resource( uri         = `{area}://customers/{customer}/orders/{orderId}/pdf`
                                            name        = `Order as PDF`
                                            is_template = abap_true ).

    cl_abap_unit_assert=>assert_equals( exp = `{"area":"xmcp","customer":"C1","orderId":"4711"}`
                                        act = resource->match( `xmcp://customers/C1/orders/4711/pdf` )->to_string( ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://customers/C1/orders/4711` ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://customers/C1/orders/4711/pdf/more` ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://customers//orders/4711/pdf` ) ).

    resource = NEW zcl_xmcp_resource( uri         = `xmcp://orders/{orderId`
                                      name        = `Broken template`
                                      is_template = abap_true ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://orders/4711` ) ).
  ENDMETHOD.

  METHOD matches_fixed_uri.
    DATA(resource) = NEW zcl_xmcp_resource( uri  = `xmcp://orders/guide`
                                            name = `Guide` ).

    cl_abap_unit_assert=>assert_equals( exp = `{}` act = resource->match( `xmcp://orders/guide` )->to_string( ) ).
    cl_abap_unit_assert=>assert_not_bound( resource->match( `xmcp://orders/guide2` ) ).
  ENDMETHOD.

  METHOD rejects_wrong_definitions.
    DATA definition TYPE REF TO zif_xmcp_definition.
    DATA error TYPE REF TO zcx_xmcp_misuse.

    definition = NEW zcl_xmcp_definition( ).
    definition->add_tool( name = `a` description = `A` ).
    DATA(prompt) = definition->add_prompt( `p` )->add_argument( `x` ).
    definition->add_resource( uri = `xmcp://a` name = `A` ).
    DATA(template) = definition->add_resource_template( uri_template = `xmcp://a/{id}` name = `A` ).

    TRY.
        definition->add_tool( name = `a` description = `Again` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `Tool "a" is defined twice` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        definition->add_tool( name = `` description = `Nameless` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `A tool needs a name` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        definition->add_prompt( `p` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `Prompt "p" is defined twice` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        definition->add_prompt( `` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `A prompt needs a name` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        prompt->add_argument( `x` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `Prompt "p" already has an argument "x"` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        prompt->add_argument( `` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `An argument of prompt "p" needs a name` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        definition->add_resource( uri = `xmcp://a` name = `Again` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `Resource "xmcp://a" is defined twice` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        definition->add_resource( uri = `` name = `No URI` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `A resource needs a URI` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        definition->add_resource( uri = `xmcp://b` name = `` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `Resource "xmcp://b" needs a name` act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        template->set_text( `Fixed` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `Resource template "xmcp://a/{id}" cannot have fixed content`
                                        act = misuse_text( error ) ).
  ENDMETHOD.

  METHOD rejects_wrong_results.
    DATA result TYPE REF TO zif_xmcp_result.
    DATA error TYPE REF TO zcx_xmcp_misuse.
    DATA numbers TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    result = NEW zcl_xmcp_result( ).

    TRY.
        result->set_data( numbers ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `set_data needs a structure; use set_table for an internal table`
                                        act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        result->set_table( rows = numbers name = `` ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `set_table needs a name for the member that holds the rows`
                                        act = misuse_text( error ) ).

    CLEAR error.
    TRY.
        result->set_json( zcl_xmcp_json=>new_array( ) ).
      CATCH zcx_xmcp_misuse INTO error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = `set_json needs a JSON object` act = misuse_text( error ) ).
  ENDMETHOD.

  METHOD result_keeps_last_state.
    DATA(result) = NEW zcl_xmcp_result( ).
    DATA numbers TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    numbers = VALUE #( ( 1 ) ( 0 ) ).
    result->zif_xmcp_result~set_text( `First`
      )->set_text( `Second`
      )->set_table( rows = numbers name = `numbers` ).
    cl_abap_unit_assert=>assert_equals( exp = `Second` act = result->text( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"numbers":[1,0]}` act = result->structured( )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( result->content( ) ) ).

    result->zif_xmcp_result~set_json( zcl_xmcp_json=>new_object( )->put_string( name = `state` value = `ok` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"state":"ok"}` act = result->structured( )->to_string( ) ).

    result->zif_xmcp_result~fail( `Broken` ).
    cl_abap_unit_assert=>assert_true( result->is_error( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Broken` act = result->text( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( result->content( ) ) ).
    cl_abap_unit_assert=>assert_false( result->structured( )->exists( ) ).
  ENDMETHOD.

ENDCLASS.
