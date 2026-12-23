  METHOD _filter_billing_elements.
    "=========================================================
    " EMA2 - FILTER PROJECT BILLING ELEMENTS
    "=========================================================
    "
    " Purpose:
    " Filter Billing Elements according to the business
    " rules available in the current data structure.
    "
    " Input / Output:
    " CT_ELEMENTS
    "
    " IMPORTANT:
    " Entry-level validations and special DP/OA processing
    " are not implemented in this method yet.
    "
    "=========================================================


    "---------------------------------------------------------
    " 1. INITIALIZE
    "---------------------------------------------------------
    DATA lt_filtered TYPE tt_billing_elements.

    DATA: lv_initial_count    TYPE i,
          lv_final_count      TYPE i,
          lv_removed_count    TYPE i,
          lv_method_selected  TYPE abap_bool,
          lv_regular_selected TYPE abap_bool.

    CLEAR: lt_filtered.

    lv_initial_count = lines( ct_elements ).


    "---------------------------------------------------------
    " 2. CHECK INPUT
    "---------------------------------------------------------
    IF ct_elements IS INITIAL.
      _add_message( iv_type    = 'I'
                    iv_message = 'No Billing Elements available for filtering.' ).
      RETURN.
    ENDIF.


    "---------------------------------------------------------
    " 3. DETERMINE REGULAR BILLING TYPE SELECTION
    "---------------------------------------------------------
    lv_regular_selected = abap_false.

    IF p_btfp = abap_true OR
       p_btte = abap_true OR
       p_btps = abap_true OR
       p_btub = abap_true.

      lv_regular_selected = abap_true.
    ENDIF.

    "---------------------------------------------------------
    " 4. CHECK SPECIAL-ONLY PROCESSING
    "---------------------------------------------------------
    "
    " Down Payment and On Account require BillingPlanItemUsage.
    " That field is not available in CT_ELEMENTS yet.
    "
    " Do not send these elements to regular PBR creation.
    "
    "---------------------------------------------------------
    IF lv_regular_selected = abap_false.

      IF p_btdp = abap_true OR
         p_btoa = abap_true.

        _add_message( iv_type    = 'W'
                      iv_message = 'DP/OA-only processing requires Billing Plan Item Usage data.' ).
      ELSE.
        _add_message( iv_type    = 'I'
                      iv_message = 'No regular billing method selected.' ).
      ENDIF.

      CLEAR ct_elements.
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 5. FILTER BILLING ELEMENTS
    "---------------------------------------------------------
    LOOP AT ct_elements INTO DATA(ls_element).
      "-------------------------------------------------------
      " 5.1 VALIDATE IDENTIFIERS
      "-------------------------------------------------------
      IF ls_element-project IS INITIAL OR
         ls_element-wbs_internal_id IS INITIAL OR
         ls_element-project_billing_element_uuid IS INITIAL.

        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.2 EXCLUDE ELEMENTS WITH EXISTING PBR
      "-------------------------------------------------------
      IF ls_element-project_billing_request IS NOT INITIAL OR
         ls_element-project_billing_request_uuid IS NOT INITIAL.

        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.3 EXCLUDE BLOCKED ELEMENTS
      "-------------------------------------------------------

      IF ls_element-billing_block_status = 'C' OR
         ls_element-overall_billing_block_status = 'C' OR
         ls_element-billing_block_reason IS NOT INITIAL OR
         ls_element-header_billing_block_reason IS NOT INITIAL.

        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.4 EXCLUDE REJECTED ELEMENTS
      "-------------------------------------------------------
      IF ls_element-sd_document_rejection_status = 'C' OR
         ls_element-sales_document_rjcn_reason IS NOT INITIAL.

        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.5 VALIDATE PROCESSING STATUS
      "-------------------------------------------------------
      IF ls_element-processing_status <> '10' AND
         ls_element-processing_status <> '40'.

        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.6 EXCLUDE INTERCOMPANY BILLING
      "-------------------------------------------------------
      IF ls_element-project_billing_category = gc_billing_profile-intercompany.
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.7 VALIDATE SELECTED BILLING METHODS
      "-------------------------------------------------------
      lv_method_selected = abap_false.

      CASE ls_element-billing_method.

        WHEN gc_contract_type-fixed_price.
          IF p_btfp = abap_true.
            lv_method_selected = abap_true.
          ENDIF.

        WHEN gc_contract_type-time_expenses.
          IF p_btte = abap_true.
            lv_method_selected = abap_true.
          ENDIF.

        WHEN gc_contract_type-periodic_services.
          IF p_btps = abap_true.
            lv_method_selected = abap_true.
          ENDIF.

        WHEN gc_contract_type-usage_based.
          IF p_btub = abap_true.
            lv_method_selected = abap_true.
          ENDIF.

      ENDCASE.

      IF lv_method_selected = abap_false.
        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 5.8 KEEP ELIGIBLE ELEMENT
      "-------------------------------------------------------
      APPEND ls_element TO lt_filtered.

    ENDLOOP.

    "---------------------------------------------------------
    " 6. REPLACE ORIGINAL TABLE
    "---------------------------------------------------------
    ct_elements = lt_filtered.

    "---------------------------------------------------------
    " 7. CALCULATE RESULTS
    "---------------------------------------------------------
    lv_final_count = lines( ct_elements ).
    lv_removed_count = lv_initial_count - lv_final_count.

    "---------------------------------------------------------
    " 8. LOG FILTERING RESULT
    "---------------------------------------------------------
    _add_message( iv_type    = 'I'
                  iv_message = |Billing Elements before filtering: { lv_initial_count }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Billing Elements excluded: { lv_removed_count }.| ).

    _add_message( iv_type    = 'I'
                  iv_message = |Billing Elements remaining: { lv_final_count }.| ).

    "---------------------------------------------------------
    " 9. CHECK FINAL RESULT
    "---------------------------------------------------------
    IF ct_elements IS INITIAL.
      _add_message( iv_type    = 'W'
                    iv_message = 'No Billing Elements eligible for regular PBR processing.' ).
    ENDIF.

  ENDMETHOD.