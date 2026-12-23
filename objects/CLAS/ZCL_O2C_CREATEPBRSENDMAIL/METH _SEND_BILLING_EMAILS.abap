  METHOD _send_billing_emails.
    "=========================================================
    " EMA2 - SEND BILLING OVERDUE NOTIFICATIONS
    "=========================================================
    "
    " Recipient:
    " Project Manager
    "
    " Subject:
    " Billing Items Overdue
    "
    " One notification per overdue Billing Element.
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. CONSTANTS
    "---------------------------------------------------------
    CONSTANTS: lc_subject  TYPE string VALUE 'Billing Items Overdue',
               lc_sender   TYPE string VALUE 'jesusgomeza@kpmg.es',
               lc_base_url TYPE string VALUE
        'https://kpmg-asesores--s-l--coe-dev-6j4k9o96-dev-zmpb-approuter.cfapps.us10-001.hana.ondemand.com/zmpb/index.html#/overview/display/'.

    "---------------------------------------------------------
    " 2. DECLARATIONS
    "---------------------------------------------------------
    DATA: lv_body    TYPE string,
          lv_url     TYPE string,
          lv_uuid    TYPE string,
          lv_amount  TYPE string,
          lv_total   TYPE i,
          lv_sent    TYPE i,
          lv_errors  TYPE i,
          lv_skipped TYPE i.

    "---------------------------------------------------------
    " 3. INITIALIZE
    "---------------------------------------------------------
    CLEAR: lv_total,
           lv_sent,
           lv_errors,
           lv_skipped.

    "---------------------------------------------------------
    " 4. CHECK INPUT
    "---------------------------------------------------------
    IF it_billing_mails IS INITIAL.
      _add_message( iv_type    = 'I'
                    iv_message = 'No Billing Elements available for email notification.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 5. PROCESS NOTIFICATIONS
    "---------------------------------------------------------
    LOOP AT it_billing_mails INTO DATA(ls_mail).
      ADD 1 TO lv_total.
      "-------------------------------------------------------
      " 5.1 CHECK BILLING DUE DATE
      "-------------------------------------------------------
      IF ls_mail-billing_due_date IS INITIAL OR
         ls_mail-billing_due_date >= sy-datum.

        ADD 1 TO lv_skipped.
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.2 VALIDATE RECIPIENT
      "-------------------------------------------------------
      IF ls_mail-recipient_email IS INITIAL.
        ADD 1 TO lv_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_mail-project }: Project Manager email missing.| ).
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.3 VALIDATE BUSINESS DATA
      "-------------------------------------------------------
      IF ls_mail-project IS INITIAL OR
         ls_mail-billing_element IS INITIAL OR
         ls_mail-document_currency IS INITIAL OR
         ls_mail-pbr_uuid IS INITIAL.

        ADD 1 TO lv_errors.
        _add_message( iv_type    = 'E'
                      iv_message = |Project { ls_mail-project }: Incomplete email data.| ).
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.4 CONVERT PBR UUID
      "-------------------------------------------------------
      TRY.
          DATA lv_uuid_c32 TYPE sysuuid_c32.

          cl_system_uuid=>if_system_uuid_static~convert_uuid_x16( EXPORTING uuid     = ls_mail-pbr_uuid
                                                                  IMPORTING uuid_c32 = lv_uuid_c32 ).

          lv_uuid = |{ lv_uuid_c32(8) }-|
                 && |{ lv_uuid_c32+8(4) }-|
                 && |{ lv_uuid_c32+12(4) }-|
                 && |{ lv_uuid_c32+16(4) }-|
                 && |{ lv_uuid_c32+20(12) }|.

        CATCH cx_uuid_error INTO DATA(lx_uuid).
          ADD 1 TO lv_errors.
          _add_message( iv_type    = 'E'
                        iv_message = lx_uuid->get_text( ) ).
          CONTINUE.
      ENDTRY.

      "-------------------------------------------------------
      " 5.5 BUILD NAVIGATION URL
      "-------------------------------------------------------
      lv_url = lc_base_url && lv_uuid.

      "-------------------------------------------------------
      " 5.6 FORMAT AMOUNT
      "-------------------------------------------------------
      lv_amount = |{ ls_mail-to_bill }|.

      "-------------------------------------------------------
      " 5.7 BUILD EMAIL BODY
      "-------------------------------------------------------
      lv_body =
        |Billing element { ls_mail-billing_element } | &&
        |of Project { ls_mail-project } | &&
        |with amount to bill { lv_amount } | &&
        |{ ls_mail-document_currency } | &&
        |is overdue for billing.| &&
        cl_abap_char_utilities=>newline &&
        cl_abap_char_utilities=>newline &&
        |Start Billing preparation:| &&
        cl_abap_char_utilities=>newline &&
        lv_url &&
        cl_abap_char_utilities=>newline &&
        cl_abap_char_utilities=>newline &&
        |Regards,| &&
        cl_abap_char_utilities=>newline &&
        |Your SAP Fiori Notification Service|.

      "-------------------------------------------------------
      " 5.8 CREATE AND SEND EMAIL
      "-------------------------------------------------------
      TRY.
          DATA(lo_mail) = cl_bcs_mail_message=>create_instance( ).

          lo_mail->set_sender( iv_address = CONV #( lc_sender ) ).
          lo_mail->add_recipient( iv_address = CONV #( ls_mail-recipient_email ) ).
          lo_mail->set_subject( iv_subject = CONV #( lc_subject ) ).
          lo_mail->set_main( cl_bcs_mail_textpart=>create_text_plain( lv_body ) ).
          lo_mail->send( ).

          "---------------------------------------------------
          " 5.9 REGISTER SUCCESS
          "---------------------------------------------------
          ADD 1 TO lv_sent.
          _add_message( iv_type    = 'S'
                        iv_message = |Email submitted for project { ls_mail-project }, element { ls_mail-billing_element }.| ).

        CATCH cx_bcs_mail INTO DATA(lx_mail).
          ADD 1 TO lv_errors.
          _add_message( iv_type    = 'E'
                        iv_message = |Email error for project { ls_mail-project }: { lx_mail->get_text( ) }| ).
      ENDTRY.

    ENDLOOP.

    "---------------------------------------------------------
    " 6. REGISTER EXECUTION SUMMARY
    "---------------------------------------------------------
    _add_message( iv_type    = 'I'
                  iv_message = |Email candidates: { lv_total }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Emails submitted: { lv_sent }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Email errors: { lv_errors }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Notifications skipped: { lv_skipped }.| ).

  ENDMETHOD.