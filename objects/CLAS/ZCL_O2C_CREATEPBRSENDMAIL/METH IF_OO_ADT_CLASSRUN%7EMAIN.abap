  METHOD if_oo_adt_classrun~main.

    " Ejecutar directamente la lógica del Application Job
    me->if_apj_rt_run~execute( ).

    out->write( 'Ejecución finalizada' ).

  ENDMETHOD.