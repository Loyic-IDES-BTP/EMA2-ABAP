  METHOD if_apj_rt_run~execute.

    DATA lt_created_pbr TYPE tt_created_pbr.

    CLEAR gt_message.

    TRY.
        " 1. Validate job parameters
        IF _validate_parameters( ) = abap_false.
          _save_application_log( ).
          RETURN.
        ENDIF.

        " 2. Select eligible projects
        DATA(lt_projects) = _select_projects( ).

        " 3. Select billing elements
        DATA(lt_elements) = _select_billing_elements( it_projects = lt_projects ).


        " 4. Apply business filters
        _filter_billing_elements( CHANGING ct_elements = lt_elements ).


        " 5. Group billing elements
        DATA(lt_groups) = _group_billing_elements( it_elements = lt_elements ).


        " 6. Process PBR creation
        DATA(lt_results) = _process_pbr_groups( EXPORTING it_groups = lt_groups
                                                IMPORTING et_created_pbr = lt_created_pbr ).

        " 7. Send notifications
***      _send_emails( it_results = lt_results  ).
        DATA(lt_project_managers) = _get_project_managers( it_created_pbr = lt_created_pbr ).
        DATA(lt_billing_mails) = _build_billing_mails( it_elements         = lt_elements
                                                       it_created_pbr      = lt_created_pbr
                                                       it_project_managers = lt_project_managers ).
        _send_billing_emails( it_billing_mails = lt_billing_mails ).

      CATCH cx_root INTO DATA(lx_error).
        _add_message( iv_type    = 'E'
                      iv_message = lx_error->get_text( ) ).
    ENDTRY.

    " 8. Save job log
    _save_application_log( ).

  ENDMETHOD.