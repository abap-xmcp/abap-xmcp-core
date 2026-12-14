"! <p class="shorttext synchronized" lang="en">XMCP: Definition of a prompt</p>
"! The object behind {@link zif_xmcp_prompt}. The attributes are for the
"! base class of the servers and for the protocol classes.
CLASS zcl_xmcp_prompt DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_xmcp_prompt.

    TYPES:
      BEGIN OF ty_argument,
        name        TYPE string,
        description TYPE string,
        required    TYPE abap_bool,
        values      TYPE zif_xmcp_json=>ty_names,
      END OF ty_argument.
    TYPES ty_arguments TYPE STANDARD TABLE OF ty_argument WITH EMPTY KEY.

    DATA name TYPE string READ-ONLY.
    DATA description TYPE string READ-ONLY.
    DATA title TYPE string READ-ONLY.
    DATA arguments TYPE ty_arguments READ-ONLY.
    "! The declared texts with their placeholders; the role tells who speaks
    DATA messages TYPE zif_xmcp_content=>ty_contents READ-ONLY.

    METHODS constructor
      IMPORTING name        TYPE string
                description TYPE string OPTIONAL.

ENDCLASS.


CLASS zcl_xmcp_prompt IMPLEMENTATION.

  METHOD constructor.
    me->name = name.
    me->description = description.
  ENDMETHOD.

  METHOD zif_xmcp_prompt~set_title.
    me->title = title.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt~add_argument.
    IF name IS INITIAL.
      " English by design: the text is for the developer of the server
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING text = |An argument of prompt "{ me->name }" needs a name| ##NO_TEXT.
    ENDIF.
    READ TABLE arguments TRANSPORTING NO FIELDS WITH KEY name = name.
    IF sy-subrc = 0.
      RAISE EXCEPTION TYPE zcx_xmcp_misuse
        EXPORTING text = |Prompt "{ me->name }" already has an argument "{ name }"| ##NO_TEXT.
    ENDIF.

    DATA(argument) = VALUE ty_argument( name        = name
                                        description = description
                                        required    = required ).
    SPLIT values AT `,` INTO TABLE DATA(parts).
    LOOP AT parts INTO DATA(part).
      CONDENSE part.
      IF part IS NOT INITIAL.
        APPEND part TO argument-values.
      ENDIF.
    ENDLOOP.
    APPEND argument TO arguments.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt~user_text.
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    role = zif_xmcp_content=>c_role-user
                    text = text ) TO messages.
    result = me.
  ENDMETHOD.

  METHOD zif_xmcp_prompt~assistant_text.
    APPEND VALUE #( kind = zif_xmcp_content=>c_kind-text
                    role = zif_xmcp_content=>c_role-assistant
                    text = text ) TO messages.
    result = me.
  ENDMETHOD.

ENDCLASS.
