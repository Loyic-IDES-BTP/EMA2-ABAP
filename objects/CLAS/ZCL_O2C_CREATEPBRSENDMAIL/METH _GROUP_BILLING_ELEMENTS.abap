  METHOD _group_billing_elements.
    "=========================================================
    " EMA2 - GROUP PROJECT BILLING ELEMENTS
    "=========================================================
    "
    " Purpose:
    " Group eligible Billing Elements according to:
    "
    " P_PBDR - One group per Customer Project
    " P_MBDR - One group per Project and Billing Method
    "
    " Input:
    " IT_ELEMENTS
    "
    " Output:
    " RT_GROUPS
    "
    " IMPORTANT:
    " This method does not create PBRs.
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. INITIALIZE
    "---------------------------------------------------------
    CLEAR rt_groups.

    DATA: ls_group              TYPE ty_pbr_group,
          lv_group_method       TYPE c LENGTH 2,
          lv_include_on_account TYPE abap_bool,
          lv_group_index        TYPE sy-tabix.


    "---------------------------------------------------------
    " 2. DETERMINE ON ACCOUNT INCLUSION
    "---------------------------------------------------------
    "
    " On Account is included in project grouping when:
    "
    " - Grouping is by project.
    " - On Account is selected.
    " - At least one regular billing method is selected.
    "
    "---------------------------------------------------------
    lv_include_on_account = abap_false.
    IF p_pbdr = abap_true AND
       p_btoa = abap_true AND
        ( p_btfp = abap_true OR
          p_btte = abap_true OR
          p_btps = abap_true OR
          p_btub = abap_true
        ).
      lv_include_on_account = abap_true.
    ENDIF.

    "---------------------------------------------------------
    " 3. PROCESS BILLING ELEMENTS
    "---------------------------------------------------------
    LOOP AT it_elements INTO DATA(ls_element).
      "-------------------------------------------------------
      " 3.1 CHECK REQUIRED IDENTIFIERS
      "-------------------------------------------------------
      IF ls_element-project IS INITIAL OR
         ls_element-wbs_internal_id IS INITIAL.

        CONTINUE.
      ENDIF.

      "-------------------------------------------------------
      " 3.2 DETERMINE GROUPING KEY
      "-------------------------------------------------------
      "
      " Per project:
      " Billing Method is not part of the grouping key.
      "
      " Per billing method:
      " Billing Method is part of the grouping key.
      "
      "-------------------------------------------------------
      CLEAR lv_group_method.
      IF p_mbdr = abap_true.
        lv_group_method = ls_element-billing_method.
      ENDIF.

      "-------------------------------------------------------
      " 3.3 FIND EXISTING GROUP
      "-------------------------------------------------------
      CLEAR lv_group_index.
      LOOP AT rt_groups TRANSPORTING NO FIELDS
        WHERE project = ls_element-project AND
              billing_method = lv_group_method.
        lv_group_index = sy-tabix.
        EXIT.
      ENDLOOP.

      "-------------------------------------------------------
      " 3.4 CREATE GROUP IF IT DOES NOT EXIST
      "-------------------------------------------------------
      IF lv_group_index IS INITIAL.
        CLEAR ls_group.

        ls_group-project = ls_element-project.
        ls_group-billing_method = lv_group_method.
        ls_group-include_on_account =  lv_include_on_account.

        APPEND ls_group TO rt_groups.
        lv_group_index = lines( rt_groups ).
      ENDIF.

      "-------------------------------------------------------
      " 3.5 ADD WBS TO GROUP
      "-------------------------------------------------------
      READ TABLE rt_groups ASSIGNING FIELD-SYMBOL(<ls_group>) INDEX lv_group_index.
      IF sy-subrc = 0.
        APPEND ls_element-wbs_internal_id TO <ls_group>-wbs_ids.
      ENDIF.

    ENDLOOP.

    "---------------------------------------------------------
    " 4. REMOVE DUPLICATE WBS FROM EACH GROUP
    "---------------------------------------------------------
    LOOP AT rt_groups ASSIGNING FIELD-SYMBOL(<ls_result_group>).
      SORT <ls_result_group>-wbs_ids.
      DELETE ADJACENT DUPLICATES FROM <ls_result_group>-wbs_ids.
    ENDLOOP.

    "---------------------------------------------------------
    " 5. SORT GROUPS
    "---------------------------------------------------------
    SORT rt_groups ASCENDING BY project billing_method.

    "---------------------------------------------------------
    " 6. REGISTER GROUPING RESULT
    "---------------------------------------------------------
    DATA(lv_group_count) = lines( rt_groups ).
    _add_message( iv_type    = 'I'
                  iv_message = |Created { lv_group_count } Billing Element groups.| ).

    "---------------------------------------------------------
    " 7. REGISTER GROUP DETAILS
    "---------------------------------------------------------
    LOOP AT rt_groups INTO DATA(ls_result_group).
      DATA(lv_wbs_count) = lines( ls_result_group-wbs_ids ).

      IF p_pbdr = abap_true.
        _add_message( iv_type    = 'I'
                      iv_message = |Project { ls_result_group-project }: { lv_wbs_count } WBS grouped.| ).
      ELSE.
        _add_message( iv_type    = 'I'
                      iv_message = |Project { ls_result_group-project }, method { ls_result_group-billing_method }: { lv_wbs_count } WBS.| ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.