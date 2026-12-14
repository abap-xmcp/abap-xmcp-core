"! <p class="shorttext synchronized" lang="en">XMCP: Platform-dependent facts about the session</p>
"! Platform class: the only place in the core that asks the system who is
"! logged on. A downport replaces the implementation of this class.
CLASS zcl_xmcp_platform_session DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    "! Technical name of the logged-on user
    CLASS-METHODS user
      RETURNING VALUE(result) TYPE string.

    "! Logon language as ISO code in lower case, for example en
    CLASS-METHODS language
      RETURNING VALUE(result) TYPE string.

ENDCLASS.


CLASS zcl_xmcp_platform_session IMPLEMENTATION.

  METHOD user.
    result = cl_abap_context_info=>get_user_technical_name( ).
  ENDMETHOD.

  METHOD language.
    " The logon language of the session, not the default of the user master
    result = to_lower( xco_cp=>language( sy-langu )->as( xco_cp_language=>format->iso_639 ) ).
  ENDMETHOD.

ENDCLASS.
