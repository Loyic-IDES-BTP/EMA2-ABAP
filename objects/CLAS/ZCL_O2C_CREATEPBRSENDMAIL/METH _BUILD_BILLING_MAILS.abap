  METHOD _build_billing_mails.
    "=========================================================
    " EMA2 - BUILD BILLING EMAIL NOTIFICATIONS
    "=========================================================
    "
    " Purpose:
    " Prepare overdue Billing Element notifications
    " for Project Managers.
    "
    " Input:
    " IT_ELEMENTS
    " IT_CREATED_PBR
    " IT_PROJECT_MANAGERS
    "
    " Output:
    " RT_BILLING_MAILS
    "
    " This method does not send emails.
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. DECLARATIONS
    "---------------------------------------------------------
    DATA: ls_mail            TYPE ty_billing_mail,
          lv_total_elements  TYPE i,
          lv_created_mails   TYPE i,
          lv_skipped         TYPE i,
          lv_errors          TYPE i,
          lv_pbr_matches     TYPE i,
          lv_manager_matches TYPE i.


    "---------------------------------------------------------
    " 2. INITIALIZE
    "---------------------------------------------------------

    CLEAR: rt_billing_mails,
           lv_total_elements,
           lv_created_mails,
           lv_skipped,
           lv_errors.

    "---------------------------------------------------------
    " 3. VALIDATE INPUT
    "---------------------------------------------------------
    IF it_elements IS INITIAL.
      _add_message( iv_type    = 'I'
                    iv_message = 'No Billing Elements available for notification.' ).
      RETURN.
    ENDIF.

    IF it_created_pbr IS INITIAL.
      _add_message( iv_type    = 'W'
                    iv_message = 'No confirmed PBR results available for notification.' ).
      RETURN.
    ENDIF.

    IF it_project_managers IS INITIAL.
      _add_message( iv_type    = 'E'
                    iv_message = 'No Project Manager email information available.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 4. PROCESS BILLING ELEMENTS
    "---------------------------------------------------------
    LOOP AT it_elements INTO DATA(ls_element).
      ADD 1 TO lv_total_elements.
      CLEAR: ls_mail,
             lv_pbr_matches,
             lv_manager_matches.

      "-------------------------------------------------------
      " 4.1 CHECK BILLING DUE DATE
      "-------------------------------------------------------
      IF ls_element-billing_due_date IS INITIAL OR
         ls_element-billing_due_date >= sy-datum.
        ADD 1 TO lv_skipped.
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 4.2 VALIDATE BILLING ELEMENT
      "-------------------------------------------------------
      IF ls_element-project IS INITIAL OR
         ls_element-wbs_internal_id IS INITIAL OR
         ls_element-project_billing_element_uuid IS INITIAL.

        ADD 1 TO lv_errors.
        _add_message( iv_type    = 'E'
                      iv_message = 'Billing Element notification skipped: Invalid identifiers.' ).
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 4.3 FIND CONFIRMED CREATED PBR
      "-------------------------------------------------------
      LOOP AT it_created_pbr INTO DATA(ls_created_pbr) WHERE project = ls_element-project AND
                                                             wbs_internal_id = ls_element-wbs_internal_id AND
                                                             success = abap_true.
        IF ls_created_pbr-pbr_uuid IS NOT INITIAL.
          ADD 1 TO lv_pbr_matches.
          IF lv_pbr_matches = 1.
            ls_mail-pbr_uuid = ls_created_pbr-pbr_uuid.
          ENDIF.
        ENDIF.
      ENDLOOP.

      "-------------------------------------------------------
      " 4.4 VALIDATE PBR ASSOCIATION
      "-------------------------------------------------------
      IF lv_pbr_matches <> 1.
        ADD 1 TO lv_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_element-project }: PBR association missing or ambiguous for WBS { ls_element-wbs_internal_id }.| ).
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 4.5 FIND PROJECT MANAGER EMAIL
      "-------------------------------------------------------
      LOOP AT it_project_managers INTO DATA(ls_manager) WHERE project = ls_element-project.
        IF ls_manager-email IS NOT INITIAL.
          ADD 1 TO lv_manager_matches.
          IF lv_manager_matches = 1.
            ls_mail-recipient_email = ls_manager-email.
          ENDIF.
        ENDIF.
      ENDLOOP.

      "-------------------------------------------------------
      " 4.6 VALIDATE RECIPIENT
      "-------------------------------------------------------
      IF lv_manager_matches <> 1.
        ADD 1 TO lv_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_element-project }: Project Manager email missing or ambiguous.| ).
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 4.7 VALIDATE AMOUNT AND CURRENCY
      "-------------------------------------------------------
      IF ls_element-document_currency IS INITIAL.
        ADD 1 TO lv_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_element-project }: Document currency missing.| ).
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 4.8 BUILD NOTIFICATION
      "-------------------------------------------------------
      ls_mail-project = ls_element-project.
      ls_mail-billing_element = |{ ls_element-wbs_internal_id }|.
      ls_mail-billing_due_date = ls_element-billing_due_date.
      ls_mail-to_bill = ls_element-to_bill.
      ls_mail-document_currency = ls_element-document_currency.

      "-------------------------------------------------------
      " 4.9 APPEND NOTIFICATION
      "-------------------------------------------------------
      APPEND ls_mail TO rt_billing_mails.
      ADD 1 TO lv_created_mails.

    ENDLOOP.

    "---------------------------------------------------------
    " 5. REMOVE EXACT DUPLICATES
    "---------------------------------------------------------
    SORT rt_billing_mails BY
      project
      billing_element
      pbr_uuid
      recipient_email.

    DELETE ADJACENT DUPLICATES FROM rt_billing_mails
      COMPARING
        project
        billing_element
        pbr_uuid
        recipient_email.

    "---------------------------------------------------------
    " 6. REGISTER RESULTS
    "---------------------------------------------------------
    lv_created_mails = lines( rt_billing_mails ).
    _add_message( iv_type    = 'I'
                  iv_message = |Billing Elements evaluated for email: { lv_total_elements }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Email notifications prepared: { lv_created_mails }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Billing Elements skipped by due date: { lv_skipped }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Notification preparation errors: { lv_errors }.| ).

  ENDMETHOD.