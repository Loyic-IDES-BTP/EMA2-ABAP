  METHOD _select_billing_elements.
    "=========================================================
    " EMA2 - SELECT PROJECT BILLING ELEMENTS
    "=========================================================
    "
    " Purpose:
    " Retrieve Billing Elements belonging to eligible
    " Customer Projects selected by _SELECT_PROJECTS.
    "
    " Input:
    " IT_PROJECTS - Eligible Customer Projects
    "
    " Output:
    " RT_ELEMENTS - Billing Elements for further validation
    "
    " IMPORTANT:
    " This method retrieves candidate Billing Elements.
    " Detailed billing eligibility checks are performed
    " in _FILTER_BILLING_ELEMENTS.
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. INITIALIZE OUTPUT
    "---------------------------------------------------------
    CLEAR rt_elements.

    "---------------------------------------------------------
    " 2. SELECT BILLING ELEMENTS
    "---------------------------------------------------------
    "
    " Use FOR ALL ENTRIES to restrict the selection
    " to the projects returned by _SELECT_PROJECTS.
    "
    " Do not apply billing eligibility filters here.
    "
    "---------------------------------------------------------

    SELECT FROM zo2c_c_custom_proj_billing AS billing
      FIELDS
        billing~CustomerProject,
        billing~ProjectBillingElementUUID,
        billing~ProjBillElementInternalID,
        billing~ProjectBillingRequestUUID,
        billing~ProjectBillingRequest,
        billing~BillingMethod,
        billing~ProjectBillingCategory,
        billing~BillingDueDate,
        billing~DueBillingDate,
        billing~ProcessingStatus,
        billing~BillingBlockStatus,
        billing~OverallBillingBlockStatus,
        billing~SDDocumentRejectionStatus,
        billing~BillingBlockReason,
        billing~HeaderBillingBlockReason,
        billing~SalesDocumentRjcnReason,
        billing~ToBill,
        billing~DocumentCurrency
      FOR ALL ENTRIES IN @it_projects
      WHERE billing~CustomerProject = @it_projects-project
      INTO TABLE @DATA(lt_billing_raw).

    "---------------------------------------------------------
    " 4. CHECK SELECTION RESULT
    "---------------------------------------------------------
    IF lt_billing_raw IS INITIAL.
      _add_message( iv_type    = 'I'
                    iv_message = 'No Billing Elements found for the selected Customer Projects.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 5. MAP RESULTS TO INTERNAL STRUCTURE
    "---------------------------------------------------------
    LOOP AT lt_billing_raw ASSIGNING FIELD-SYMBOL(<ls_billing>).

      APPEND VALUE ty_billing_element( project = <ls_billing>-CustomerProject
                                       project_billing_element_uuid = <ls_billing>-ProjectBillingElementUUID
                                       wbs_internal_id = <ls_billing>-ProjBillElementInternalID
                                       project_billing_request_uuid = <ls_billing>-ProjectBillingRequestUUID
                                       project_billing_request = <ls_billing>-ProjectBillingRequest
                                       billing_method = <ls_billing>-BillingMethod
                                       project_billing_category = <ls_billing>-ProjectBillingCategory
                                       billing_due_date = <ls_billing>-BillingDueDate
                                       due_billing_date = <ls_billing>-DueBillingDate
                                       processing_status = <ls_billing>-ProcessingStatus
                                       billing_block_status = <ls_billing>-BillingBlockStatus
                                       overall_billing_block_status = <ls_billing>-OverallBillingBlockStatus
                                       sd_document_rejection_status = <ls_billing>-SDDocumentRejectionStatus
                                       billing_block_reason = <ls_billing>-BillingBlockReason
                                       header_billing_block_reason = <ls_billing>-HeaderBillingBlockReason
                                       sales_document_rjcn_reason = <ls_billing>-SalesDocumentRjcnReason
                                       to_bill = <ls_billing>-ToBill
                                       document_currency = <ls_billing>-DocumentCurrency
                                       include_on_account = abap_false ) TO rt_elements.
    ENDLOOP.

    "---------------------------------------------------------
    " 6. SORT BILLING ELEMENTS
    "---------------------------------------------------------
    SORT rt_elements BY project project_billing_element_uuid.

    "---------------------------------------------------------
    " 7. REMOVE DUPLICATES
    "---------------------------------------------------------
    DELETE ADJACENT DUPLICATES FROM rt_elements COMPARING project project_billing_element_uuid.

    "---------------------------------------------------------
    " 8. LOG SELECTION RESULT
    "---------------------------------------------------------
    DATA(lv_count) = lines( rt_elements ).
    _add_message( iv_type    = 'I'
                  iv_message = |Selected { lv_count } Billing Elements for processing.| ).
  ENDMETHOD.