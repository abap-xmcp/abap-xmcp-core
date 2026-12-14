"! <p class="shorttext synchronized" lang="en">XMCP: Registers the self-test server</p>
"! Console app: run it once to make {@link zcl_xmcp_selftest_server}
"! reachable as <em>xmcp/selftest</em>. Also the example of an installer.
CLASS zcl_xmcp_selftest_install DEFINITION
  PUBLIC
  INHERITING FROM zcl_xmcp_installer
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS c_area TYPE string VALUE `xmcp`.
    CONSTANTS c_name TYPE string VALUE `selftest`.

  PROTECTED SECTION.
    METHODS install REDEFINITION.

ENDCLASS.


CLASS zcl_xmcp_selftest_install IMPLEMENTATION.

  METHOD install.
    register( area        = c_area
              name        = c_name
              class_name  = `ZCL_XMCP_SELFTEST_SERVER`
              description = `Self-test of the installation` ) ##NO_TEXT.
  ENDMETHOD.

ENDCLASS.
