"! <p class="shorttext synchronized" lang="en">XMCP: Supported MCP protocol revisions</p>
INTERFACE zif_xmcp_version
  PUBLIC.

  TYPES ty_revision TYPE c LENGTH 10.

  CONSTANTS:
    "! Revisions of the Model Context Protocol known to XMCP
    BEGIN OF c_revision,
      r_2026_07_28 TYPE ty_revision VALUE '2026-07-28',
    END OF c_revision.

  "! Revision used when a client does not ask for a specific one
  CONSTANTS c_current TYPE ty_revision VALUE c_revision-r_2026_07_28.

ENDINTERFACE.
