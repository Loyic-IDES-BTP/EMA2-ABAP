  METHOD _save_application_log.

    TRY.

        DATA(lo_log) = cl_bali_log=>create( ).

        lo_log->set_header(  header = cl_bali_header_setter=>create( object      = 'ZO2C_BAL_GENERAL'
                                                                     subobject   = 'LOG_JOB_CREATE_PBR'
                                                                     external_id = 'JOB_CREATE_PBR_SEND_MAIL' ) ).

        LOOP AT gt_message INTO DATA(ls_message).

          DATA(lv_severity) = SWITCH #( ls_message-type
                                          WHEN 'E'
                                            THEN if_bali_constants=>c_severity_error
                                          WHEN 'W'
                                            THEN if_bali_constants=>c_severity_warning
                                          ELSE
                                            if_bali_constants=>c_severity_information
                                       ).
          lo_log->add_item( item = cl_bali_free_text_setter=>create( severity = lv_severity
                                                                     text     = CONV #( ls_message-message ) ) ).
        ENDLOOP.


        cl_bali_log_db=>get_instance( )->save_log( log                        = lo_log
                                                   assign_to_current_appl_job = abap_true ).

      CATCH cx_bali_runtime INTO DATA(lx_bali).
        " TODO:
        " Handle application log persistence errors.

    ENDTRY.

  ENDMETHOD.