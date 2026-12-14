"! <p class="shorttext synchronized" lang="en">XMCP: Base class of a console app that registers</p>
"! A package that brings servers brings one class that inherits from this
"! one and redefines <em>install</em> with one call of <em>register</em> per
"! server. Running the class as console app (F9 in the ABAP Development
"! Tools) fills the registry: all servers or, after an error, none.
CLASS zcl_xmcp_installer DEFINITION
  PUBLIC
  ABSTRACT
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

    TYPES ty_log TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    "! Registers the servers without committing
    "! @parameter log | One line per server
    "! @parameter failed | True when at least one server was refused
    METHODS run
      EXPORTING log    TYPE ty_log
                failed TYPE abap_bool.

  PROTECTED SECTION.
    "! Redefine: one call of register per server
    METHODS install ABSTRACT.

    "! Adds a server to the registry or updates it; see {@link zcl_xmcp_registry}
    METHODS register FINAL
      IMPORTING area        TYPE string
                name        TYPE string
                class_name  TYPE string
                description TYPE string OPTIONAL.

  PRIVATE SECTION.
    DATA lines TYPE ty_log.
    DATA refused TYPE abap_bool.

ENDCLASS.


CLASS zcl_xmcp_installer IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    run( IMPORTING log    = DATA(log)
                   failed = DATA(failed) ).
    LOOP AT log INTO DATA(line).
      out->write( line ).
    ENDLOOP.
    " English by design: output of a developer tool
    IF failed = abap_true.
      ROLLBACK WORK.
      out->write( `Nothing was registered because of the errors above.` ) ##NO_TEXT.
    ELSE.
      COMMIT WORK.
      out->write( `Done.` ) ##NO_TEXT.
    ENDIF.
  ENDMETHOD.

  METHOD run.
    CLEAR lines.
    refused = abap_false.
    install( ).
    log = lines.
    failed = refused.
  ENDMETHOD.

  METHOD register.
    TRY.
        zcl_xmcp_registry=>register( area        = area
                                     name        = name
                                     class_name  = class_name
                                     description = description ).
        APPEND |Registered { to_lower( area ) }/{ to_lower( name ) }: { to_upper( class_name ) }| TO lines ##NO_TEXT.
      CATCH zcx_xmcp_error INTO DATA(error).
        refused = abap_true.
        APPEND |Error for { area }/{ name }: { error->text }| TO lines ##NO_TEXT.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
