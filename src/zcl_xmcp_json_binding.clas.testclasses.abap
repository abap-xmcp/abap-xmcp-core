CLASS ltc_binding DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_item,
        item_id TYPE i,
        text    TYPE string,
      END OF ty_item.
    TYPES ty_items TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_order,
        order_id   TYPE n LENGTH 6,
        is_open    TYPE abap_bool,
        flag       TYPE c LENGTH 1,
        created_on TYPE d,
        created_at TYPE t,
        changed    TYPE timestamp,
        amount     TYPE p LENGTH 8 DECIMALS 2,
        raw        TYPE xstring,
        items      TYPE ty_items,
        extra      TYPE REF TO zif_xmcp_json,
      END OF ty_order.

    METHODS writes_structure FOR TESTING RAISING zcx_xmcp_error.
    METHODS writes_initial_values FOR TESTING RAISING zcx_xmcp_error.
    METHODS omits_initial_on_request FOR TESTING RAISING zcx_xmcp_error.
    METHODS maps_names FOR TESTING RAISING zcx_xmcp_error.
    METHODS writes_elementary_values FOR TESTING RAISING zcx_xmcp_error.
    METHODS writes_long_timestamp FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_structure FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_table FOR TESTING RAISING zcx_xmcp_error.
    METHODS ignores_unknown_and_missing FOR TESTING RAISING zcx_xmcp_error.
    METHODS null_clears_component FOR TESTING RAISING zcx_xmcp_error.
    METHODS reads_long_timestamp FOR TESTING RAISING zcx_xmcp_error.
    METHODS rejects_wrong_kinds FOR TESTING.
    METHODS reports_path FOR TESTING.
    METHODS rejects_data_reference FOR TESTING.

    METHODS sample_order
      RETURNING VALUE(result) TYPE ty_order.

    METHODS is_rejected
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE abap_bool.

ENDCLASS.


CLASS ltc_binding IMPLEMENTATION.

  METHOD sample_order.
    result-order_id = '000042'.
    result-is_open = abap_true.
    result-flag = 'X'.
    result-created_on = '20261212'.
    result-created_at = '101500'.
    result-changed = '20261212101500'.
    result-amount = '-12.50'.
    result-raw = '48656C6C6F'.
    APPEND VALUE #( item_id = 1
                    text    = `a` ) TO result-items.
  ENDMETHOD.

  METHOD is_rejected.
    DATA order TYPE ty_order.

    TRY.
        zcl_xmcp_json=>parse( text )->to_data( CHANGING target = order ).
      CATCH zcx_xmcp_error.
        result = abap_true.
    ENDTRY.
  ENDMETHOD.

  METHOD writes_structure.
    DATA(order) = sample_order( ).
    order-extra = zcl_xmcp_json=>new_object( )->put_string( name  = `k`
                                                            value = `v` ).

    DATA(expected) = `{"orderId":"000042","isOpen":true,"flag":"X","createdOn":"2026-12-12",`
                  && `"createdAt":"10:15:00","changed":"2026-12-12T10:15:00Z","amount":-12.50,`
                  && `"raw":"SGVsbG8=","items":[{"itemId":1,"text":"a"}],"extra":{"k":"v"}}`.

    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = zcl_xmcp_json=>from_data( order )->to_string( ) ).
  ENDMETHOD.

  METHOD writes_initial_values.
    DATA order TYPE ty_order.

    DATA(expected) = `{"orderId":"000000","isOpen":false,"flag":"","createdOn":null,`
                  && `"createdAt":"00:00:00","changed":null,"amount":0.00,`
                  && `"raw":"","items":[],"extra":null}`.

    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = zcl_xmcp_json=>from_data( order )->to_string( ) ).
  ENDMETHOD.

  METHOD omits_initial_on_request.
    DATA order TYPE ty_order.
    DATA options TYPE zif_xmcp_json=>ty_options.

    options-omit_initial = abap_true.
    order-flag = 'X'.

    cl_abap_unit_assert=>assert_equals( exp = `{"flag":"X"}`
                                        act = zcl_xmcp_json=>from_data( source  = order
                                                                        options = options )->to_string( ) ).
  ENDMETHOD.

  METHOD maps_names.
    DATA options TYPE zif_xmcp_json=>ty_options.
    DATA(item) = VALUE ty_item( item_id = 1
                                text    = `a` ).

    options-name_mapping = zif_xmcp_json=>c_name_mapping-lower_case.
    cl_abap_unit_assert=>assert_equals( exp = `{"item_id":1,"text":"a"}`
                                        act = zcl_xmcp_json=>from_data( source  = item
                                                                        options = options )->to_string( ) ).

    options-name_mapping = zif_xmcp_json=>c_name_mapping-unchanged.
    cl_abap_unit_assert=>assert_equals( exp = `{"ITEM_ID":1,"TEXT":"a"}`
                                        act = zcl_xmcp_json=>from_data( source  = item
                                                                        options = options )->to_string( ) ).
  ENDMETHOD.

  METHOD writes_elementary_values.
    DATA names TYPE zif_xmcp_json=>ty_names.

    APPEND `a` TO names.
    APPEND `b` TO names.

    cl_abap_unit_assert=>assert_equals( exp = `5`
                                        act = zcl_xmcp_json=>from_data( 5 )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `"x"`
                                        act = zcl_xmcp_json=>from_data( `x` )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `["a","b"]`
                                        act = zcl_xmcp_json=>from_data( names )->to_string( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"list":["a","b"]}`
                                        act = zcl_xmcp_json=>new_object( )->put_data( name   = `list`
                                                                                      source = names )->to_string( ) ).
  ENDMETHOD.

  METHOD writes_long_timestamp.
    DATA stamp TYPE timestampl VALUE '20261212101500.5000000'.

    cl_abap_unit_assert=>assert_equals( exp = `"2026-12-12T10:15:00.5Z"`
                                        act = zcl_xmcp_json=>from_data( stamp )->to_string( ) ).
  ENDMETHOD.

  METHOD reads_structure.
    DATA actual TYPE ty_order.
    DATA(expected) = sample_order( ).
    DATA(text) = `{"orderId":"000042","isOpen":true,"flag":"X","createdOn":"2026-12-12",`
              && `"createdAt":"10:15:00","changed":"2026-12-12T10:15:00Z","amount":-12.50,`
              && `"raw":"SGVsbG8=","items":[{"itemId":1,"text":"a"}],"extra":{"k":"v"}}`.

    zcl_xmcp_json=>parse( text )->to_data( CHANGING target = actual ).

    cl_abap_unit_assert=>assert_bound( actual-extra ).
    cl_abap_unit_assert=>assert_equals( exp = `{"k":"v"}`
                                        act = actual-extra->to_string( ) ).
    CLEAR actual-extra.
    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = actual ).
  ENDMETHOD.

  METHOD reads_table.
    DATA items TYPE ty_items.

    APPEND VALUE #( item_id = 99 ) TO items.
    zcl_xmcp_json=>parse( `[{"itemId":1,"text":"a"},{"itemId":"2"}]` )->to_data( CHANGING target = items ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( items ) ).
    cl_abap_unit_assert=>assert_equals( exp = `a`
                                        act = items[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = items[ 2 ]-item_id ).
  ENDMETHOD.

  METHOD ignores_unknown_and_missing.
    DATA(item) = VALUE ty_item( text = `keep` ).

    zcl_xmcp_json=>parse( `{"itemId":5,"unknown":[1,2]}` )->to_data( CHANGING target = item ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = item-item_id ).
    cl_abap_unit_assert=>assert_equals( exp = `keep`
                                        act = item-text ).
  ENDMETHOD.

  METHOD null_clears_component.
    DATA(item) = VALUE ty_item( item_id = 7
                                text    = `x` ).

    zcl_xmcp_json=>parse( `{"itemId":null,"text":null}` )->to_data( CHANGING target = item ).

    cl_abap_unit_assert=>assert_initial( item ).
  ENDMETHOD.

  METHOD reads_long_timestamp.
    DATA stamp TYPE timestampl.
    DATA expected TYPE timestampl VALUE '20261212101500.5000000'.

    zcl_xmcp_json=>parse( `"2026-12-12T10:15:00.5Z"` )->to_data( CHANGING target = stamp ).

    cl_abap_unit_assert=>assert_equals( exp = expected
                                        act = stamp ).
  ENDMETHOD.

  METHOD rejects_wrong_kinds.
    cl_abap_unit_assert=>assert_true( is_rejected( `[]` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"items":{}}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"items":[1]}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"items":[{"itemId":"abc"}]}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"items":[{"itemId":1.5}]}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"items":[{"itemId":true}]}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"items":[{"itemId":99999999999}]}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"isOpen":"yes"}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"flag":{}}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"createdOn":"12.12.2026"}` ) ).
    cl_abap_unit_assert=>assert_true( is_rejected( `{"changed":"2026-12-12T10:15:00+01:00"}` ) ).
    cl_abap_unit_assert=>assert_false( is_rejected( `{}` ) ).
  ENDMETHOD.

  METHOD reports_path.
    DATA order TYPE ty_order.
    DATA message TYPE string.

    TRY.
        zcl_xmcp_json=>parse( `{"items":[{"itemId":1},{"itemId":"abc"}]}` )->to_data( CHANGING target = order ).
      CATCH zcx_xmcp_error INTO DATA(error).
        message = error->get_text( ).
        cl_abap_unit_assert=>assert_equals( exp = zcx_xmcp_error=>c_category-invalid_input
                                            act = error->category ).
    ENDTRY.

    cl_abap_unit_assert=>assert_equals( exp = `JSON value at "/items/1/itemId" is not a number`
                                        act = message ).
  ENDMETHOD.

  METHOD rejects_data_reference.
    DATA reference TYPE REF TO data.
    DATA(raised) = abap_false.

    TRY.
        zcl_xmcp_json=>from_data( reference ).
      CATCH zcx_xmcp_error.
        raised = abap_true.
    ENDTRY.

    cl_abap_unit_assert=>assert_true( raised ).
  ENDMETHOD.

ENDCLASS.
