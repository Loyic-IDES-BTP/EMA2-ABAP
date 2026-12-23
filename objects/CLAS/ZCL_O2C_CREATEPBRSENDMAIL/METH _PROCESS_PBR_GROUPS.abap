  METHOD _process_pbr_groups.
    "=========================================================
    " EMA2 - PROCESS PROJECT BILLING REQUEST GROUPS
    "=========================================================
    "
    " Input:
    " IT_GROUPS
    "
    " Output:
    " RT_RESULTS
    "
    " One call to CREATE_PBR_FSD per group.
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. DECLARATIONS
    "---------------------------------------------------------

    DATA: ls_result        TYPE ty_pbr_fsd_result,
          lv_success       TYPE abap_bool,
          lv_result_count  TYPE i,
          lv_total_groups  TYPE i,
          lv_total_success TYPE i,
          lv_total_errors  TYPE i,
          lt_pbr_uuids     TYPE tt_pbr_uuids,
          ls_created       TYPE ty_created_pbr.

    "---------------------------------------------------------
    " 2. INITIALIZE
    "---------------------------------------------------------
    CLEAR: rt_results,
           lv_total_groups,
           lv_total_success,
           lv_total_errors,
           et_created_pbr.

    "---------------------------------------------------------
    " 3. VALIDATE INPUT
    "---------------------------------------------------------
    IF it_groups IS INITIAL.
      _add_message( iv_type    = 'I'
                    iv_message = 'No Billing Element groups available.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 4. PROCESS GROUPS
    "---------------------------------------------------------
    LOOP AT it_groups INTO DATA(ls_group).
      ADD 1 TO lv_total_groups.

      CLEAR: ls_result,
             lv_success,
             lv_result_count.

      "-------------------------------------------------------
      " 4.1 INITIALIZE GROUP RESULT
      "-------------------------------------------------------
      ls_result-project = ls_group-project.
      ls_result-billing_method = ls_group-billing_method.
      ls_result-wbs_count = lines( ls_group-wbs_ids ).
      ls_result-success = abap_false.

      "-------------------------------------------------------
      " 4.2 VALIDATE GROUP
      "-------------------------------------------------------
      IF ls_group-wbs_ids IS INITIAL.
        ADD 1 TO lv_total_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_group-project }: Empty WBS group.| ).
        APPEND ls_result TO rt_results.
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 4.3 LOG GROUP START
      "-------------------------------------------------------
      _add_message( iv_type    = 'I'
                    iv_message = |Creating PBR for project { ls_group-project }.| ).

      "-------------------------------------------------------
      " 4.4 EXECUTE STANDARD EML ACTION
      "-------------------------------------------------------
      CLEAR lt_pbr_uuids.
      _create_pbr_fsd( EXPORTING it_wbs_ids            = ls_group-wbs_ids
                                 iv_include_on_account = ls_group-include_on_account
                       IMPORTING ev_success            = lv_success
                                 ev_result_count       = lv_result_count
                                 et_pbr_uuids          = lt_pbr_uuids ).

      "---------------------------------------------------------
      " RESOLVE CREATED PBR FOR EACH WBS
      "---------------------------------------------------------
      IF lv_success = abap_true AND
         lt_pbr_uuids IS NOT INITIAL.

        LOOP AT ls_group-wbs_ids INTO DATA(lv_wbs_id).
          CLEAR ls_created.

          IF lv_wbs_id IS INITIAL.
            CONTINUE.
          ENDIF.

          " Read persisted PBR association for this WBS.
          SELECT FROM zo2c_c_custom_proj_billing
            FIELDS
              ProjectBillingRequestUUID
            WHERE CustomerProject = @ls_group-project
              AND ProjBillElementInternalID = @lv_wbs_id
            INTO TABLE @DATA(lt_wbs_pbr_links).

          DATA lt_matching_uuids TYPE tt_pbr_uuids.

          CLEAR lt_matching_uuids.

          LOOP AT lt_wbs_pbr_links INTO DATA(ls_link).
            IF ls_link-ProjectBillingRequestUUID IS INITIAL.
              CONTINUE.
            ENDIF.

            READ TABLE lt_pbr_uuids TRANSPORTING NO FIELDS WITH KEY table_line = ls_link-ProjectBillingRequestUUID.
            IF sy-subrc = 0.
              APPEND ls_link-ProjectBillingRequestUUID TO lt_matching_uuids.
            ENDIF.
          ENDLOOP.

          SORT lt_matching_uuids.

          DELETE ADJACENT DUPLICATES FROM lt_matching_uuids.

          " Exactly one PBR must be associated with the WBS.
          IF lines( lt_matching_uuids ) <> 1.
            _add_message( iv_type    = 'W'
                          iv_message = |WBS { lv_wbs_id }: Created PBR association not uniquely determined.| ).
            CONTINUE.
          ENDIF.

          READ TABLE lt_matching_uuids INTO DATA(lv_pbr_uuid) INDEX 1.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.

          ls_created-project = ls_group-project.
          ls_created-wbs_internal_id = lv_wbs_id.
          ls_created-pbr_uuid = lv_pbr_uuid.
          ls_created-success = abap_true.

          APPEND ls_created TO et_created_pbr.
        ENDLOOP.
      ENDIF.

      "-------------------------------------------------------
      " 4.5 SAVE GROUP RESULT
      "-------------------------------------------------------
      ls_result-success = lv_success.
      ls_result-result_count = lv_result_count.
      APPEND ls_result TO rt_results.

      "-------------------------------------------------------
      " 4.6 LOG GROUP RESULT
      "-------------------------------------------------------
      IF lv_success = abap_true.
        ADD 1 TO lv_total_success.
        _add_message( iv_type    = 'S'
                      iv_message = |Project { ls_group-project }: PBR action successful.| ).
      ELSE.
        ADD 1 TO lv_total_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_group-project }: PBR creation failed.| ).
      ENDIF.

    ENDLOOP.

    "---------------------------------------------------------
    " 5. EXECUTION SUMMARY
    "---------------------------------------------------------
    _add_message( iv_type    = 'I'
                  iv_message = |PBR groups processed: { lv_total_groups }.| ).

    _add_message(  iv_type    = 'I'
                   iv_message = |Successful groups: { lv_total_success }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Failed groups: { lv_total_errors }.| ).


    SORT et_created_pbr BY project wbs_internal_id pbr_uuid.
    DELETE ADJACENT DUPLICATES FROM et_created_pbr COMPARING project wbs_internal_id pbr_uuid.

  ENDMETHOD.