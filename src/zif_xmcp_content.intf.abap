"! <p class="shorttext synchronized" lang="en">XMCP: Content of a result</p>
"! Types for the pieces a result is made of: text, documents, images and
"! links. The form is independent of the protocol revision.
INTERFACE zif_xmcp_content
  PUBLIC.

  TYPES ty_kind TYPE c LENGTH 1.

  CONSTANTS:
    BEGIN OF c_kind,
      text     TYPE ty_kind VALUE 'T',
      "! Embedded text document (Markdown, CSV, XML ...)
      document TYPE ty_kind VALUE 'D',
      "! Embedded binary document (PDF ...)
      binary   TYPE ty_kind VALUE 'B',
      image    TYPE ty_kind VALUE 'I',
      "! Link to a resource of the server
      link     TYPE ty_kind VALUE 'L',
    END OF c_kind.

  TYPES ty_role TYPE c LENGTH 1.

  CONSTANTS:
    "! Who speaks in a prompt message
    BEGIN OF c_role,
      none      TYPE ty_role VALUE ' ',
      user      TYPE ty_role VALUE 'U',
      assistant TYPE ty_role VALUE 'A',
    END OF c_role.

  TYPES:
    BEGIN OF ty_content,
      kind        TYPE ty_kind,
      role        TYPE ty_role,
      text        TYPE string,
      bytes       TYPE xstring,
      mime_type   TYPE string,
      uri         TYPE string,
      name        TYPE string,
      description TYPE string,
    END OF ty_content.
  TYPES ty_contents TYPE STANDARD TABLE OF ty_content WITH EMPTY KEY.

ENDINTERFACE.
