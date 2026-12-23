  METHOD _validate_parameters.

    "=========================================================
    " EMA2 - VALIDATE JOB PARAMETERS
    "=========================================================
    "
    " Rules:
    " - S_PROJ is mandatory.
    " - S_SRVORG is optional.
    " - S_CUST is optional.
    " - Billing type flags are not validated.
    " - Grouping radio buttons are not validated.
    "
    "=========================================================

    rv_valid = abap_true.

    "---------------------------------------------------------
    " 1. VALIDATE MANDATORY CUSTOMER PROJECT SELECTION
    "---------------------------------------------------------
    IF s_proj IS INITIAL.
      _add_message( iv_type    = 'E'
                    iv_message = 'Customer Project selection is mandatory.' ).
      rv_valid = abap_false.
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 2. VALIDATE CUSTOMER PROJECT RANGES
    "---------------------------------------------------------
    LOOP AT s_proj INTO DATA(ls_proj).
      " A range entry must contain a valid sign
      IF ls_proj-sign <> 'I' AND ls_proj-sign <> 'E'.
        _add_message( iv_type    = 'E'
                      iv_message = 'Invalid sign in Customer Project selection.' ).
        rv_valid = abap_false.
      ENDIF.

      " LOW must be informed
      IF ls_proj-low IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'Customer Project selection contains an empty value.' ).
        rv_valid = abap_false.
      ENDIF.

      " BETWEEN requires both limits
      IF ls_proj-option = 'BT' AND ls_proj-high IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'Customer Project interval requires a HIGH value.' ).
        rv_valid = abap_false.
      ENDIF.
      "fin del loop de validaciones de s_proj
    ENDLOOP.

    "---------------------------------------------------------
    " 3. VALIDATE SERVICE ORGANIZATION RANGES
    "---------------------------------------------------------
    LOOP AT s_srvorg INTO DATA(ls_srvorg).
      IF ls_srvorg-sign <> 'I' AND ls_srvorg-sign <> 'E'.
        _add_message( iv_type    = 'E'
          iv_message = 'Invalid sign in Service Organization selection.' ).
        rv_valid = abap_false.
      ENDIF.

      IF ls_srvorg-low IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'Service Organization selection contains an empty value.' ).
        rv_valid = abap_false.
      ENDIF.

      IF ls_srvorg-option = 'BT' AND ls_srvorg-high IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'Service Organization interval requires a HIGH value.' ).
        rv_valid = abap_false.
      ENDIF.
      "fin del loop de validaciones de s_srvorg
    ENDLOOP.

    "---------------------------------------------------------
    " 4. VALIDATE CUSTOMER RANGES
    "---------------------------------------------------------
    LOOP AT s_cust INTO DATA(ls_cust).
      IF ls_cust-sign <> 'I' AND ls_cust-sign <> 'E'.
        _add_message( iv_type    = 'E'
                      iv_message = 'Invalid sign in Customer selection.' ).
        rv_valid = abap_false.
      ENDIF.

      IF ls_cust-low IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'Customer selection contains an empty value.' ).
        rv_valid = abap_false.
      ENDIF.

      IF ls_cust-option = 'BT' AND ls_cust-high IS INITIAL.
        _add_message( iv_type    = 'E'
                      iv_message = 'Customer interval requires a HIGH value.' ).
        rv_valid = abap_false.
      ENDIF.
      "fin del loop de validaciones de s_srvorg
    ENDLOOP.

    "---------------------------------------------------------
    " 5. FINAL VALIDATION RESULT
    "---------------------------------------------------------
    IF rv_valid = abap_true.
      _add_message( iv_type    = 'I'
                    iv_message = 'Job parameters validated successfully.' ).
    ENDIF.

  ENDMETHOD.