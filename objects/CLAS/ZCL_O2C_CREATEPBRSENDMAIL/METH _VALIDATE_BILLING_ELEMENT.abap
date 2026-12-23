  METHOD _validate_billing_element.

    rv_valid = abap_true.

    IF is_element-wbs_internal_id IS INITIAL.
      rv_valid = abap_false.
      RETURN.
    ENDIF.

    IF is_element-project IS INITIAL.
      rv_valid = abap_false.
      RETURN.
    ENDIF.

  ENDMETHOD.