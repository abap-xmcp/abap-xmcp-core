CLASS ltc_schema DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_item,
        item_no  TYPE n LENGTH 6,
        quantity TYPE p LENGTH 7 DECIMALS 2,
      END OF ty_item.
    TYPES ty_items TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_order,
        order_id   TYPE c LENGTH 10,
        max_rows   TYPE i,
        open_only  TYPE abap_bool,
        created_on TYPE d,
        changed_at TYPE timestamp,
        note       TYPE string,
        attachment TYPE xstring,
        extra      TYPE REF TO zif_xmcp_json,
        items      TYPE ty_items,
      END OF ty_order.

    METHODS orders
      RETURNING VALUE(result) TYPE REF TO zif_xmcp_schema.

    "! Text of the violation, empty when the value is valid
    METHODS violation
      IMPORTING schema        TYPE REF TO zif_xmcp_schema
                json          TYPE string
      RETURNING VALUE(result) TYPE string.

    METHODS misuse_text
      IMPORTING error         TYPE REF TO zcx_xmcp_misuse
      RETURNING VALUE(result) TYPE string.

    METHODS builds_json_schema FOR TESTING RAISING cx_static_check.
    METHODS builds_all_member_kinds FOR TESTING RAISING cx_static_check.
    METHODS describes_and_requires FOR TESTING RAISING cx_static_check.
    METHODS rejects_wrong_use FOR TESTING RAISING cx_static_check.
    METHODS derives_from_structure FOR TESTING RAISING cx_static_check.
    METHODS derives_with_name_mapping FOR TESTING RAISING cx_static_check.
    METHODS rejects_underivable_type FOR TESTING RAISING cx_static_check.
    METHODS wraps_json_schema FOR TESTING RAISING cx_static_check.
    METHODS accepts_valid_input FOR TESTING RAISING cx_static_check.
    METHODS accepts_missing_input FOR TESTING RAISING cx_static_check.
    METHODS reports_required FOR TESTING RAISING cx_static_check.
    METHODS reports_wrong_types FOR TESTING RAISING cx_static_check.
    METHODS reports_limits FOR TESTING RAISING cx_static_check.
    METHODS reports_enum_and_date FOR TESTING RAISING cx_static_check.
    METHODS reports_nested_paths FOR TESTING RAISING cx_static_check.
    METHODS reports_unknown_members FOR TESTING RAISING cx_static_check.
    METHODS accepts_convertible_values FOR TESTING RAISING cx_static_check.
    METHODS limits_number_of_violations FOR TESTING RAISING cx_static_check.
    METHODS validated_input_binds FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_schema IMPLEMENTATION.

  METHOD orders.
    result = zcl_xmcp_schema=>new_object( ).
    result->add_string( name       = `customer`
                        required   = abap_true
                        min_length = 1
                        max_length = 10
          )->add_integer( name    = `maxRows`
                          minimum = 1
                          maximum = 200
          )->add_number( name    = `minAmount`
                         minimum = '0.5'
          )->add_boolean( name = `openOnly`
          )->add_date( name = `from`
          )->add_enum( name   = `status`
                       values = `open, closed,blocked`
          )->add_array( name      = `plants`
                        item_type = zif_xmcp_schema=>c_type-integer ).
    result->add_object( name = `address` )->add_string( name     = `city`
                                                        required = abap_true ).
    result->add_object_array( name = `items` )->add_integer( name     = `itemNo`
                                                             required = abap_true ).
  ENDMETHOD.

  METHOD violation.
    TRY.
        schema->validate( zcl_xmcp_json=>parse( json ) ).
      CATCH zcx_xmcp_error INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                            act = error->category ).
        result = error->text.
    ENDTRY.
  ENDMETHOD.

  METHOD misuse_text.
    result = error->text.
  ENDMETHOD.

  METHOD builds_json_schema.
    DATA(schema) = zcl_xmcp_schema=>new_object( ).
    schema->add_string( name        = `customer`
                        description = `Customer number`
                        required    = abap_true
          )->add_integer( name    = `maxRows`
                          minimum = 1
                          maximum = 200 ).

    cl_abap_unit_assert=>assert_equals(
      exp = `{"type":"object","properties":{"customer":{"type":"string","description":"Customer number"},`
         && `"maxRows":{"type":"integer","minimum":1,"maximum":200}},"required":["customer"]}`
      act = schema->to_json( )->to_string( ) ).
  ENDMETHOD.

  METHOD builds_all_member_kinds.
    DATA(json) = orders( )->to_json( ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = json->get( `properties/customer/minLength` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 10
                                        act = json->get( `properties/customer/maxLength` )->as_integer( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0.5`
                                        act = json->get( `properties/minAmount/minimum` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `boolean`
                                        act = json->get( `properties/openOnly/type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `date`
                                        act = json->get( `properties/from/format` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `["open","closed","blocked"]`
                                        act = json->get( `properties/status/enum` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"array","items":{"type":"integer"}}`
                                        act = json->get( `properties/plants` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `["city"]`
                                        act = json->get( `properties/address/required` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `object`
                                        act = json->get( `properties/items/items/type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `integer`
                                        act = json->get( `properties/items/items/properties/itemNo/type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `["customer"]`
                                        act = json->get( `required` )->to_string( ) ).
  ENDMETHOD.

  METHOD describes_and_requires.
    DATA(schema) = orders( ).
    schema->describe( name        = `maxRows`
                      description = `Number of rows` )->require( `maxRows, customer,status` ).
    schema->member( `items` )->describe( name        = `itemNo`
                                         description = `Item number` ).
    schema->member( `address` )->add_string( `street` ).
    DATA(json) = schema->to_json( ).

    cl_abap_unit_assert=>assert_equals( exp = `Number of rows`
                                        act = json->get( `properties/maxRows/description` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `["customer","maxRows","status"]`
                                        act = json->get( `required` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Item number`
                                        act = json->get( `properties/items/items/properties/itemNo/description` )->as_string( ) ).
    cl_abap_unit_assert=>assert_true( json->get( `properties/address/properties/street` )->exists( ) ).
  ENDMETHOD.

  METHOD rejects_wrong_use.
    DATA(schema) = orders( ).

    TRY.
        schema->require( `unknown` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( exp = `The schema has no member "unknown"`
                                            act = misuse_text( error ) ).
    ENDTRY.
    TRY.
        schema->describe( name        = `unknown`
                          description = `x` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse ##NO_HANDLER.
    ENDTRY.
    TRY.
        schema->member( `customer` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse ##NO_HANDLER.
    ENDTRY.
    TRY.
        schema->add_string( `` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse ##NO_HANDLER.
    ENDTRY.
    TRY.
        zcl_xmcp_schema=>from_data( `text` )->add_string( `name` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse ##NO_HANDLER.
    ENDTRY.
    TRY.
        zcl_xmcp_schema=>from_json( zcl_xmcp_json=>new_array( ) ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD derives_from_structure.
    DATA(json) = zcl_xmcp_schema=>from_data( VALUE ty_order( ) )->to_json( ).

    cl_abap_unit_assert=>assert_equals( exp = `object`
                                        act = json->get( `type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"string","maxLength":10}`
                                        act = json->get( `properties/orderId` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"integer"}`
                                        act = json->get( `properties/maxRows` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"boolean"}`
                                        act = json->get( `properties/openOnly` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"string","format":"date"}`
                                        act = json->get( `properties/createdOn` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"string","format":"date-time"}`
                                        act = json->get( `properties/changedAt` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"string"}`
                                        act = json->get( `properties/note` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"string","contentEncoding":"base64"}`
                                        act = json->get( `properties/attachment` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{}`
                                        act = json->get( `properties/extra` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `array`
                                        act = json->get( `properties/items/type` )->as_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"string","maxLength":6}`
                                        act = json->get( `properties/items/items/properties/itemNo` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"type":"number"}`
                                        act = json->get( `properties/items/items/properties/quantity` )->to_string( ) ).
    cl_abap_unit_assert=>assert_false( json->get( `required` )->exists( ) ).
  ENDMETHOD.

  METHOD derives_with_name_mapping.
    DATA(json) = zcl_xmcp_schema=>from_data(
                   source  = VALUE ty_item( )
                   options = VALUE #( name_mapping = zif_xmcp_json=>c_name_mapping-unchanged ) )->to_json( ).

    cl_abap_unit_assert=>assert_true( json->get( `properties/ITEM_NO` )->exists( ) ).
  ENDMETHOD.

  METHOD rejects_underivable_type.
    DATA reference TYPE REF TO data.

    TRY.
        zcl_xmcp_schema=>from_data( reference ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_xmcp_misuse ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD wraps_json_schema.
    DATA(schema) = zcl_xmcp_schema=>from_json( zcl_xmcp_json=>parse(
      `{"type":"object","properties":{"id":{"type":"integer","minimum":1}},"required":["id"]}` ) ).

    cl_abap_unit_assert=>assert_initial( violation( schema = schema
                                                    json   = `{"id":5}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `id must be at least 1`
                                        act = violation( schema = schema
                                                         json   = `{"id":0}` ) ).
  ENDMETHOD.

  METHOD accepts_valid_input.
    cl_abap_unit_assert=>assert_initial( violation(
      schema = orders( )
      json   = `{"customer":"C1","maxRows":200,"minAmount":0.5,"openOnly":true,"from":"2026-12-12",`
            && `"status":"closed","plants":[1000,2000],"address":{"city":"Walldorf"},`
            && `"items":[{"itemNo":10},{"itemNo":20}],"other":null}` ) ).
  ENDMETHOD.

  METHOD accepts_missing_input.
    DATA(schema) = zcl_xmcp_schema=>new_object( )->add_string( `filter` ).
    DATA unbound TYPE REF TO zif_xmcp_json.

    schema->validate( unbound ).
    schema->validate( zcl_xmcp_json=>missing( ) ).
    schema->validate( zcl_xmcp_json=>new_null( ) ).
    cl_abap_unit_assert=>assert_initial( violation( schema = schema
                                                    json   = `{"filter":null}` ) ).
  ENDMETHOD.

  METHOD reports_required.
    cl_abap_unit_assert=>assert_equals( exp = `customer is required`
                                        act = violation( schema = orders( )
                                                         json   = `{}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `customer is required`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":null}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `customer is required`
                                        act = violation( schema = orders( )
                                                         json   = `null` ) ).
  ENDMETHOD.

  METHOD reports_wrong_types.
    cl_abap_unit_assert=>assert_equals( exp = `The input must be an object`
                                        act = violation( schema = orders( )
                                                         json   = `[1]` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `customer must be a text`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":{}}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `maxRows must be a whole number`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","maxRows":"many"}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `maxRows must be a whole number`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","maxRows":1.5}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `minAmount must be a number`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","minAmount":true}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `openOnly must be true or false`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","openOnly":"yes"}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `plants must be a list (JSON array)`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","plants":1000}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `address must be an object`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","address":"Walldorf"}` ) ).
  ENDMETHOD.

  METHOD reports_limits.
    cl_abap_unit_assert=>assert_equals( exp = `maxRows must be at most 200`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","maxRows":201}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `maxRows must be at least 1`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","maxRows":0}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `minAmount must be at least 0.5`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","minAmount":0.49}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `customer must have at least 1 characters`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":""}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `customer must have at most 10 characters`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"12345678901"}` ) ).
  ENDMETHOD.

  METHOD reports_enum_and_date.
    cl_abap_unit_assert=>assert_equals( exp = `status must be one of: open, closed, blocked`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","status":"new"}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `from must be a date (YYYY-MM-DD)`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","from":"12.12.2026"}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `from must be a date (YYYY-MM-DD)`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","from":"2026-12-1x"}` ) ).
  ENDMETHOD.

  METHOD reports_nested_paths.
    cl_abap_unit_assert=>assert_equals( exp = `address/city is required`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","address":{}}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `items/1/itemNo must be a whole number`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","items":[{"itemNo":1},{"itemNo":"x"}]}` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `plants/0 must be a whole number`
                                        act = violation( schema = orders( )
                                                         json   = `{"customer":"C1","plants":["north"]}` ) ).
  ENDMETHOD.

  METHOD reports_unknown_members.
    DATA(schema) = zcl_xmcp_schema=>new_object( )->add_string( `customer` )->add_integer( `maxRows` ).

    cl_abap_unit_assert=>assert_initial( violation( schema = schema
                                                    json   = `{"max_rows":5}` ) ).
    schema->closed( ).
    cl_abap_unit_assert=>assert_equals( exp = `max_rows is not known; known members: customer, maxRows`
                                        act = violation( schema = schema
                                                         json   = `{"max_rows":5}` ) ).
  ENDMETHOD.

  METHOD accepts_convertible_values.
    cl_abap_unit_assert=>assert_initial( violation(
      schema = orders( )
      json   = `{"customer":4711,"maxRows":"50","minAmount":"1e2","openOnly":"false"}` ) ).
  ENDMETHOD.

  METHOD limits_number_of_violations.
    DATA(text) = violation( schema = orders( )
                            json   = `{"maxRows":0,"minAmount":0,"openOnly":1,"from":"x","status":"y","plants":1}` ).

    cl_abap_unit_assert=>assert_equals(
      exp = `customer is required; maxRows must be at least 1; minAmount must be at least 0.5; `
         && `openOnly must be true or false; from must be a date (YYYY-MM-DD)`
      act = text ).
  ENDMETHOD.

  METHOD validated_input_binds.
    DATA order TYPE ty_order.

    DATA(schema) = zcl_xmcp_schema=>from_data( order ).
    DATA(json) = zcl_xmcp_json=>parse(
      `{"orderId":"4711","maxRows":5,"openOnly":true,"createdOn":"2026-12-12","items":[{"itemNo":"10","quantity":1.5}]}` ).

    schema->validate( json ).
    json->to_data( CHANGING target = order ).

    cl_abap_unit_assert=>assert_equals( exp = '20261212'
                                        act = order-created_on ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( order-items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `orderId must have at most 10 characters`
                                        act = violation( schema = schema
                                                         json   = `{"orderId":"12345678901"}` ) ).
  ENDMETHOD.

ENDCLASS.
