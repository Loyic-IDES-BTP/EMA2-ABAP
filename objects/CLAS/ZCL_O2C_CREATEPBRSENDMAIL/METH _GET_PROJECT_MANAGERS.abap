  METHOD _get_project_managers.

    CLEAR rt_project_managers.

    IF it_created_pbr IS INITIAL.
      RETURN.
    ENDIF.

    "-------------------------------------------------------
    " 1. Obtain projects with confirmed PBR creation
    "-------------------------------------------------------
    DATA lt_projects TYPE SORTED TABLE OF ty_project_cust WITH UNIQUE KEY table_line.

    LOOP AT it_created_pbr INTO DATA(ls_created) WHERE success = abap_true.
      IF ls_created-project IS NOT INITIAL AND
         ls_created-pbr_uuid IS NOT INITIAL.
        INSERT ls_created-project INTO TABLE lt_projects.
      ENDIF.
    ENDLOOP.

    IF lt_projects IS INITIAL.
      RETURN.
    ENDIF.

    "-------------------------------------------------------
    " 2. Read Project Manager assignments
    "-------------------------------------------------------
***    SELECT
***      EngagementProject,
***      EmploymentInternalId
***      FROM I_EngagementProjectRoles
***      FOR ALL ENTRIES IN @lt_projects
***      WHERE EngagementProject = @lt_projects-table_line
***        AND EngagementProjectRole = 'P001'
***      INTO TABLE @DATA(lt_roles).

***    SORT lt_roles BY EngagementProject EmploymentInternalId.
***    DELETE ADJACENT DUPLICATES FROM lt_roles COMPARING EngagementProject EmploymentInternalId.

    "-------------------------------------------------------
    " 3. Resolve employee email
    "-------------------------------------------------------
***    LOOP AT lt_roles INTO DATA(ls_role).
***      IF ls_role-EmploymentInternalId IS INITIAL.
***        _add_message( iv_type    = 'W'
***                      iv_message = |Project { ls_role-EngagementProject }: PM employee ID missing.| ).
***        CONTINUE.
***      ENDIF.
***
***      " The CDS below must be created after validating
***      " the employee-to-email mapping in AM2.
***      SELECT SINGLE EmailAddress
***        FROM zi_ema2_pm_email
***        WHERE EmploymentInternalId =
***          @ls_role-EmploymentInternalId
***        INTO @DATA(lv_email).
***
***      IF sy-subrc <> 0 OR lv_email IS INITIAL.
***        _add_message( iv_type    = 'W'
***                      iv_message = |Project { ls_role-EngagementProject }: PM email not found.| ).
***        CONTINUE.
***      ENDIF.
***
***      APPEND VALUE ty_project_manager( project = ls_role-EngagementProject
***                                       email   = CONV string( lv_email ) ) TO rt_project_managers.
***    ENDLOOP.


    READ TABLE lt_projects INTO DATA(ls_proj) INDEX 1.
    APPEND VALUE ty_project_manager( project = ls_proj
                                     email   = CONV string( 'sandrarodriguez4@kpmg.es' ) ) TO rt_project_managers.

    "-------------------------------------------------------
    " 4. Remove duplicate recipients
    "-------------------------------------------------------
    SORT rt_project_managers BY project email.
    DELETE ADJACENT DUPLICATES FROM rt_project_managers COMPARING project email.
    _add_message( iv_type    = 'I'
                  iv_message = |Project Manager email assignments found: { lines( rt_project_managers ) }.| ).

  ENDMETHOD.