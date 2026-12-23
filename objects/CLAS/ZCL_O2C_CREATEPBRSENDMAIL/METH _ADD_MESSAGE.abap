  METHOD _add_message.

    DATA ls_message TYPE ty_bapiret2.

    CLEAR ls_message.

    ls_message-type = iv_type.
    ls_message-message = iv_message.

    APPEND ls_message TO gt_message.

  ENDMETHOD.