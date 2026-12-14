"! <p class="shorttext synchronized" lang="en">XMCP: Result of a prompt</p>
"! The object behind {@link zif_xmcp_prompt_result}.
CLASS zcl_xmcp_prompt_result DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_prompt_result.

    DATA description TYPE string READ-ONLY.
    "! The messages in order; the role tells who speaks
    DATA messages TYPE zif_xmcp_content=>ty_contents READ-ONLY.

    METHODS constructor
      IMPORTING description TYPE string OPTIONAL.

ENDCLASS.


CLASS zcl_xmcp_prompt_result IMPLEMENTATION.

  METHOD constructor.
    me->description = description.
  ENDMETHOD.

  METHOD zif_xmcp_prompt_result~set_description.
    me->description = description.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt_result~add_user_text.
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    role = zif_xmcp_content=>c_role-user
                    text = text ) TO messages.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt_result~add_assistant_text.
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    role = zif_xmcp_content=>c_role-assistant
                    text = text ) TO messages.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt_result~add_user_data.
    DATA(json) = zcl_xmcp_json=>from_data( source  = source
                                           options = options ).
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    role = zif_xmcp_content=>c_role-user
                    text = json->to_string( ) ) TO messages.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt_result~add_user_link.
    APPEND VALUE #( kind        = zif_xmcp_content=>c_kind-link
                    role        = zif_xmcp_content=>c_role-user
                    uri         = uri
                    name        = name
                    description = description
                    mime_type   = mime_type ) TO messages.
    result = me.
  ENDMETHOD.

ENDCLASS.
