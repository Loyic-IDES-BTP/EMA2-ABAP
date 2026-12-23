  METHOD _create_pbr_fsd.
    "=========================================================
    " EMA2 - CREATE PROJECT BILLING REQUEST USING EML
    "=========================================================
    "
    " Input:
    " IT_WBS_IDS
    " IV_INCLUDE_ON_ACCOUNT
    "
    " Output:
    " EV_SUCCESS
    " EV_RESULT_COUNT
    "
    " This method executes the standard RAP action:
    "
    " I_ProjectBillingRequestTP_2
    " CreateProjectBillingRequest
    "
    " One EML invocation is performed for the complete
    " WBS collection received from the caller.
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. DECLARATIONS
    "---------------------------------------------------------
    DATA: lv_wbs_count TYPE i,
          lt_action    TYPE TABLE FOR ACTION IMPORT i_projectbillingrequesttp_2~CreateProjectBillingRequest.

    "---------------------------------------------------------
    " 2. INITIALIZE OUTPUT
    "---------------------------------------------------------
    CLEAR: ev_success,
           ev_result_count,
           et_pbr_uuids.

    ev_success = abap_false.
    ev_success = abap_false.

    "---------------------------------------------------------
    " 3. BUILD ACTION INPUT
    "---------------------------------------------------------
    LOOP AT it_wbs_ids INTO DATA(lv_wbs_id).
      IF lv_wbs_id IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'PBR creation cancelled: Empty WBS identifier.' ).
        RETURN.
      ENDIF.

      APPEND VALUE #( %param-BillingWBSElementInternalID = lv_wbs_id
                      %param-OnAccountItemsAreIncluded   = iv_include_on_account ) TO lt_action.
    ENDLOOP.

    "---------------------------------------------------------
    " 4. CHECK ACTION INPUT
    "---------------------------------------------------------
    lv_wbs_count = lines( lt_action ).
    IF lv_wbs_count = 0.
      _add_message( iv_type    = 'E'
                    iv_message = 'PBR creation cancelled: Empty action input.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 5. EXECUTE STANDARD RAP ACTION
    "---------------------------------------------------------
    MODIFY ENTITY i_projectbillingrequesttp_2
      EXECUTE CreateProjectBillingRequest
      AUTO FILL CID
      WITH lt_action
      RESULT DATA(lt_result)
      FAILED DATA(ls_failed_data)
      REPORTED DATA(ls_reported_data).

    "---------------------------------------------------------
    " 6. CHECK MODIFY ERRORS
    "---------------------------------------------------------
    IF ls_failed_data IS NOT INITIAL.
      _add_message( iv_type    = 'E'
                    iv_message = 'CreateProjectBillingRequest returned FAILED.' ).
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 7. CHECK ACTION RESULT
    "---------------------------------------------------------
    ev_result_count = lines( lt_result ).
    IF lt_result IS INITIAL.
      _add_message( iv_type    = 'E'
                    iv_message = 'CreateProjectBillingRequest returned no results.' ).
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 7.1 COLLECT PROJECT BILLING REQUEST UUIDS
    "---------------------------------------------------------
    DATA lt_pbr_uuids_temp TYPE tt_pbr_uuids.
    LOOP AT lt_result ASSIGNING FIELD-SYMBOL(<ls_result>).
      IF <ls_result>-%param-ProjectBillingRequestUUID IS NOT INITIAL.
        APPEND <ls_result>-%param-ProjectBillingRequestUUID TO lt_pbr_uuids_temp.
      ENDIF.
    ENDLOOP.

    SORT lt_pbr_uuids_temp.
    DELETE ADJACENT DUPLICATES FROM lt_pbr_uuids_temp.

    IF lt_pbr_uuids_temp IS INITIAL.
      _add_message( iv_type    = 'E'
                    iv_message = 'PBR action returned no valid document UUIDs.' ).
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.


    "---------------------------------------------------------
    " 8. PERSIST RAP TRANSACTION
    "---------------------------------------------------------
    COMMIT ENTITIES
      RESPONSE OF i_projectbillingrequesttp_2
      FAILED DATA(ls_failed_commit)
      REPORTED DATA(ls_reported_commit).

    "---------------------------------------------------------
    " 9. CHECK COMMIT RESULT
    "---------------------------------------------------------
    IF sy-subrc <> 0 OR
       ls_failed_commit IS NOT INITIAL.

      _add_message( iv_type    = 'E'
                    iv_message = 'PBR creation failed during RAP commit.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 10. RETURN SUCCESS
    "---------------------------------------------------------
    et_pbr_uuids = lt_pbr_uuids_temp.
    ev_result_count = lines( et_pbr_uuids ).
    ev_success = abap_true.
    _add_message( iv_type    = 'S'
                  iv_message = |PBR action completed for { lv_wbs_count } WBS.| ).

  ENDMETHOD.