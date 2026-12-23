  METHOD _create_pbr.

    "===============================================================
    " EMA2 - CREATE PROJECT BILLING REQUEST
    "===============================================================
    "
    " Purpose:
    " Create a Project Billing Request using the standard
    " SAP OData V4 API.
    "
    " Service:
    " API_PROJECTBILLINGREQUEST
    "
    " Action:
    " CreateProjectBillingRequest
    "
    " Input:
    " IV_WBS_INTERNAL_ID - Internal WBS identifier (NUMC 8)
    " IV_INCLUDE_OA      - Include On Account items
    "
    " Output:
    " EV_SUCCESS        - Success indicator
    " EV_PBR_UUID       - Created PBR UUID
    " EV_PBR_NUMBER     - Created PBR number
    " EV_MESSAGE        - Processing message
    "
    " IMPORTANT:
    " This method creates a PBR, not a BDR.
    "
    "===============================================================


    "---------------------------------------------------------------
    " 1. COMMUNICATION CONFIGURATION
    "---------------------------------------------------------------

    CONSTANTS:
      lc_comm_scenario TYPE if_com_management=>ty_cscn_id
        VALUE 'ZCS_PROJECT_BILLING_REQ_OUT',
      lc_service_id    TYPE if_com_management=>ty_cscn_outb_srv_id
          VALUE 'ZOS_PROJECT_BILLING_REQUEST_REST',
      lc_action_path   TYPE string
          VALUE 'ProjectBillingRequest/SAP__self.CreateProjectBillingRequest'.


    "---------------------------------------------------------------
    " 2. TARGET SYSTEM
    "---------------------------------------------------------------
    "
    " Change only this constant to select the target:
    "
    " 080: ZCSYS_PROJECT_BILLING_080
    " 100: ZCSYS_PROJECT_BILLING_100
    "
    " The corresponding Communication Arrangement must be active.
    "
    "---------------------------------------------------------------

    CONSTANTS lc_comm_system TYPE if_com_management=>ty_cs_id
      VALUE 'ZCSYS_PROJECT_BILLING_080'.


    TYPES:
      BEGIN OF ty_pbr_response,
        project_billing_request_uuid TYPE string,
        project_billing_request      TYPE string,
      END OF ty_pbr_response.

    TYPES:
      BEGIN OF ty_api_error,
        code    TYPE string,
        message TYPE string,
      END OF ty_api_error,

      BEGIN OF ty_api_response,
        error TYPE ty_api_error,
      END OF ty_api_response.

    DATA: ls_api_response TYPE ty_api_response.

    DATA:

      lv_json         TYPE string,
      lv_response     TYPE string,
      lv_http_status  TYPE i,
      lv_token_status TYPE i,
      lv_csrf_token   TYPE string,
      lv_boolean      TYPE string,
      ls_pbr_response TYPE ty_pbr_response,
      lo_client       TYPE REF TO if_web_http_client,
      ls_message      TYPE ty_bapiret2.


    CLEAR:
      ev_success,
      ev_pbr_uuid,
      ev_pbr_number,
      et_message.

    ev_success = abap_false.


    IF iv_wbs_internal_id IS INITIAL.
      ls_message-type = 'E'.
      ls_message-message = 'Billing WBS Internal ID is empty or zero.'.
      APPEND ls_message TO et_message.
      RETURN.
    ENDIF.


    IF iv_include_oa <> abap_true AND iv_include_oa <> abap_false.
      ls_message-type = 'E'.
      ls_message-message = 'Invalid On Account indicator.'.
      APPEND ls_message TO et_message.
      RETURN.
    ENDIF.


    TRY.

        IF iv_include_oa = abap_true.
          lv_boolean = 'true'.
        ELSE.
          lv_boolean = 'false'.
        ENDIF.


        lv_json =
          '{' &&
          '"BillingWBSElementInternalID":"' &&
          CONV string( iv_wbs_internal_id ) &&
          '",' &&
          '"OnAccountItemsAreIncluded":' &&
          lv_boolean &&
          '}'.


        DATA(lo_destination) =
          cl_http_destination_provider=>create_by_comm_arrangement(
            comm_scenario  = lc_comm_scenario
            service_id     = lc_service_id
            comm_system_id = lc_comm_system
          ).


        lo_client =
          cl_web_http_client_manager=>create_by_http_destination(
            i_destination = lo_destination
          ).

        lo_client->enable_path_prefix( ).

        "-------------------------------------------------------
        " TEMPORARY TEST - READ ODATA METADATA
        "-------------------------------------------------------

        DATA(lo_metadata_request) =
          lo_client->get_http_request( ).

        lo_metadata_request->set_uri_path(
          i_uri_path = '$metadata'
        ).

        lo_metadata_request->set_header_field(
          i_name  = 'Accept'
          i_value = 'application/xml'
        ).

        DATA(lo_metadata_response) =
          lo_client->execute(
            i_method = if_web_http_client=>get
          ).

        DATA(lv_metadata_status) =
          lo_metadata_response->get_status( )-code.

        DATA(lv_metadata_xml) =
          lo_metadata_response->get_text( ).

        DATA lv_action_position TYPE i.

        FIND FIRST OCCURRENCE OF
          '<Action Name="CreateProjectBillingRequest"'
          IN lv_metadata_xml
          MATCH OFFSET lv_action_position.

        IF sy-subrc = 0.

          DATA(lv_action_xml) =
            substring(
              val = lv_metadata_xml
              off = lv_action_position
              len = nmin(
                val1 = 3000
                val2 = strlen( lv_metadata_xml ) - lv_action_position
              )
            ).

        ENDIF.

        DATA(lo_request) =
          lo_client->get_http_request( ).


        lo_request->set_header_field(
          i_name  = 'x-csrf-token'
          i_value = 'Fetch'
        ).


        lo_request->set_header_field(
          i_name  = 'Accept'
          i_value = 'application/json'
        ).

        DATA(lo_token_response) =
          lo_client->execute(
            i_method = if_web_http_client=>get
          ).

        lv_token_status =
          lo_token_response->get_status( )-code.


        IF lv_token_status < 200
           OR lv_token_status >= 300.

          ls_message-type = 'E'.
          ls_message-message = |CSRF request failed. HTTP { lv_token_status }: | &&
                lo_token_response->get_text( ).
          APPEND ls_message TO et_message.

          lo_client->close( ).

          RETURN.

        ENDIF.

        lv_csrf_token =
          lo_token_response->get_header_field(
            i_name = 'x-csrf-token'
          ).


        IF lv_csrf_token IS INITIAL.
          ls_message-type = 'E'.
          ls_message-message = 'CSRF token was not returned by the service.'.
          APPEND ls_message TO et_message.
          lo_client->close( ).
          RETURN.
        ENDIF.

        lo_request =
          lo_client->get_http_request( ).

        lo_request->set_uri_path(
          i_uri_path = lc_action_path
        ).

        lo_request->set_header_field(
          i_name  = 'Content-Type'
          i_value = 'application/json'
        ).

        lo_request->set_header_field(
          i_name  = 'Accept'
          i_value = 'application/json'
        ).

        lo_request->set_header_field(
          i_name  = 'x-csrf-token'
          i_value = lv_csrf_token
        ).

        lo_request->set_text(
          i_text = lv_json
        ).

        DATA(lo_response) =
          lo_client->execute(
            i_method = if_web_http_client=>post
          ).

        lv_http_status =
          lo_response->get_status( )-code.

        lv_response =
          lo_response->get_text( ).

        IF lv_http_status < 200
           OR lv_http_status >= 300.

          TRY.
              xco_cp_json=>data->from_string( lv_response )->apply(
                VALUE #(
                  ( xco_cp_json=>transformation->pascal_case_to_underscore )
                )
              )->write_to( REF #( ls_api_response  ) ).
              IF ls_api_response-error-message IS NOT INITIAL.
                ls_message-type = 'E'.
                ls_message-message = |PBR creation failed. HTTP { lv_http_status }: | &&  ls_api_response-error-message.
                APPEND ls_message TO et_message.
              ELSE.
                ls_message-type = 'E'.
                ls_message-message = |PBR creation failed.HTTP { lv_http_status }: Unknown API error|.
                APPEND ls_message TO et_message.
              ENDIF.

            CATCH cx_root.
              ls_message-type = 'E'.
              ls_message-message = |PBR creation failed.HTTP { lv_http_status }: Unable to parse API error|.
              APPEND ls_message TO et_message.
          ENDTRY.

          lo_client->close( ).
          RETURN.
        ENDIF.


        IF lv_response IS INITIAL.
          ls_message-type = 'E'.
          ls_message-message = 'PBR API returned an empty response.'.
          APPEND ls_message TO et_message.

          lo_client->close( ).
          RETURN.
        ENDIF.


        "-----------------------------------------------------------
        " 25. DESERIALIZE JSON RESPONSE
        "-----------------------------------------------------------
        "
        " Expected fields:
        "
        " ProjectBillingRequestUUID
        " ProjectBillingRequest
        "
        "-----------------------------------------------------------

        DATA(lo_json_data) =
          xco_cp_json=>data->from_string(
            lv_response
          ).


        DATA(lo_json_transformed) =
          lo_json_data->apply(
            VALUE #(
              (
                xco_cp_json=>transformation->pascal_case_to_underscore
              )
            )
          ).


        lo_json_transformed->write_to(
          REF #( ls_pbr_response )
        ).


        "-----------------------------------------------------------
        " 26. EXTRACT PBR IDENTIFIERS
        "-----------------------------------------------------------

        ev_pbr_uuid =
          ls_pbr_response-project_billing_request_uuid.


        ev_pbr_number =
          ls_pbr_response-project_billing_request.


        "-----------------------------------------------------------
        " 27. VALIDATE PBR IDENTIFIERS
        "-----------------------------------------------------------

        IF ev_pbr_uuid IS INITIAL
           AND ev_pbr_number IS INITIAL.

          ls_message-type = 'E'.
          ls_message-message =
            'HTTP successful but PBR identifiers were not returned.'.
          APPEND ls_message TO et_message.

          lo_client->close( ).

          RETURN.

        ENDIF.


        "-----------------------------------------------------------
        " 28. RETURN SUCCESS
        "-----------------------------------------------------------

        ev_success = abap_true.


***        ev_message =
***          |Project Billing Request { ev_pbr_number } created successfully.|.


        "-----------------------------------------------------------
        " 29. CLOSE HTTP CLIENT
        "-----------------------------------------------------------

        lo_client->close( ).


      CATCH cx_root INTO DATA(lx_error).


        "---------------------------------------------------------
        " 30. HANDLE TECHNICAL ERRORS
        "---------------------------------------------------------

        ev_success = abap_false.


        ls_message-type = 'E'.
        ls_message-message = lx_error->get_text( ).
        APPEND ls_message TO et_message.


        "---------------------------------------------------------
        " 31. CLOSE CLIENT IF INITIALIZED
        "---------------------------------------------------------

        IF lo_client IS BOUND.

          TRY.

              lo_client->close( ).

            CATCH cx_root.

              " Preserve the original processing error.

          ENDTRY.

        ENDIF.


    ENDTRY.


  ENDMETHOD.