  METHOD _select_projects.
    "=========================================================
    " EMA2 - SELECT CUSTOMER PROJECTS
    "=========================================================
    "
    " Purpose:
    " Select customer projects eligible for billing processing.
    "
    " Selection parameters:
    " S_PROJ   - Customer Projects (mandatory)
    " S_SRVORG - Service Organizations (optional)
    " S_CUST   - Customers (optional)
    "
    " Project conditions:
    " - Processing status 10 or 40
    " - Project category 7
    " - Project profile P001
    " - Project billing enabled
    "
    " Output:
    " RT_PROJECTS
    "
    "=========================================================

    "---------------------------------------------------------
    " 1. INITIALIZE RESULT
    "---------------------------------------------------------
    CLEAR rt_projects.

    "---------------------------------------------------------
    " 2. SELECT ELIGIBLE CUSTOMER PROJECTS
    "---------------------------------------------------------
    "
    " Sources:
    "
    " I_EnterpriseProject
    " I_EngagementProject
    " I_CustomerToBusinessPartner
    "
    "---------------------------------------------------------

    SELECT
        proj~Project,
        proj~ProjectInternalID,
        proj~EnterpriseProjectServiceOrg,
        cust~Customer
      FROM I_EnterpriseProject AS proj
      INNER JOIN I_CustomerToBusinessPartner AS cust
              ON proj~CustomerUUID = cust~BusinessPartnerUUID
      WHERE proj~Project IN @s_proj AND
            proj~EnterpriseProjectServiceOrg IN @s_srvorg AND
            cust~Customer IN @s_cust AND
            (
             proj~ProcessingStatus = '10' OR
             proj~ProcessingStatus = '40'
            ) AND
            proj~ProjectCategory = '7' AND
            proj~ProjectProfileCode = 'P001'
      INTO TABLE @DATA(lt_projects).

    "---------------------------------------------------------
    " 4. CHECK SELECTION RESULT
    "---------------------------------------------------------
    IF lt_projects IS INITIAL.
      _add_message( iv_type    = 'I'
                    iv_message = 'No eligible Customer Projects found for the selection.' ).
      RETURN.
    ENDIF.

    "---------------------------------------------------------
    " 5. MAP RESULTS TO OUTPUT STRUCTURE
    "---------------------------------------------------------
    LOOP AT lt_projects ASSIGNING FIELD-SYMBOL(<ls_project>).
      APPEND VALUE ty_project_data( project = <ls_project>-Project
                                    project_internal_id = <ls_project>-ProjectInternalID
                                    service_organization = <ls_project>-EnterpriseProjectServiceOrg
                                    customer = <ls_project>-Customer ) TO rt_projects.
    ENDLOOP.

    "---------------------------------------------------------
    " 6. SORT RESULT
    "---------------------------------------------------------
    SORT rt_projects BY project project_internal_id.

    "---------------------------------------------------------
    " 7. REMOVE DUPLICATE PROJECTS
    "---------------------------------------------------------
    DELETE ADJACENT DUPLICATES FROM rt_projects COMPARING project project_internal_id.

    "---------------------------------------------------------
    " 8. ADD SUCCESS MESSAGE
    "---------------------------------------------------------
    DATA(lv_project_count) = lines( rt_projects ).
    _add_message( iv_type    = 'I'
                  iv_message = |Selected { lv_project_count } eligible Customer Projects.| ).

  ENDMETHOD.