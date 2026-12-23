PRIVATE SECTION.

  "=========================================================
  " 6. FUNCTIONAL CONSTANTS
  "=========================================================
  CONSTANTS:
    BEGIN OF gc_billing_status,
      not_relevant        TYPE c LENGTH 1 VALUE ' ',
      open                TYPE c LENGTH 1 VALUE 'A',
      partially_processed TYPE c LENGTH 1 VALUE 'B',
      invoiced            TYPE c LENGTH 1 VALUE 'C',
      rejected            TYPE c LENGTH 1 VALUE 'D',
      billing_requested   TYPE c LENGTH 1 VALUE 'E',
    END OF gc_billing_status.

  CONSTANTS:
    BEGIN OF gc_item_usage,
      standard          TYPE c LENGTH 1 VALUE ' ',
      on_account        TYPE c LENGTH 1 VALUE '1',
      periodic_services TYPE c LENGTH 1 VALUE '2',
      usage_based       TYPE c LENGTH 1 VALUE '3',
      down_payment      TYPE c LENGTH 1 VALUE '4',
    END OF gc_item_usage.

  CONSTANTS:
    BEGIN OF gc_contract_type,
      fixed_price       TYPE c LENGTH 1 VALUE '1',
      time_expenses     TYPE c LENGTH 1 VALUE '2',
      periodic_services TYPE c LENGTH 1 VALUE '3',
      usage_based       TYPE c LENGTH 1 VALUE '4',
    END OF gc_contract_type.

  CONSTANTS:
    BEGIN OF gc_billing_profile,
      professional_services TYPE c LENGTH 4 VALUE 'PSBL',
      intercompany          TYPE c LENGTH 4 VALUE 'ICBL',
    END OF gc_billing_profile.

  CONSTANTS:
    BEGIN OF gc_pbee_type,
      acdoca TYPE c LENGTH 1 VALUE 'A',
      source TYPE c LENGTH 1 VALUE 'B',
      manual TYPE c LENGTH 1 VALUE 'M',
    END OF gc_pbee_type.


  "=========================================================
  " 7. TECHNICAL TYPES
  "=========================================================
  TYPES ty_wbs_internal_id TYPE n LENGTH 8.
  TYPES ty_wbs_ids TYPE STANDARD TABLE OF ty_wbs_internal_id WITH EMPTY KEY.

  "=========================================================
  " 8. PROJECT DATA
  "=========================================================
  TYPES:
    BEGIN OF ty_project_data,
      project              TYPE ty_project_cust,
      project_internal_id  TYPE c LENGTH 8,
      service_organization TYPE ty_srvorg,
      customer             TYPE ty_cust,
    END OF ty_project_data.

  TYPES tt_project_data
    TYPE STANDARD TABLE OF ty_project_data
    WITH EMPTY KEY.

  "=========================================================
  " 9. BILLING ELEMENT DATA
  "=========================================================
  TYPES:
    BEGIN OF ty_billing_element,
      project                      TYPE ty_project_cust,
      project_billing_element_uuid TYPE sysuuid_x16,
      wbs_internal_id              TYPE ty_wbs_internal_id,
      project_billing_request_uuid TYPE sysuuid_x16,
      project_billing_request      TYPE c LENGTH 10,
      billing_method               TYPE c LENGTH 2,
      project_billing_category     TYPE c LENGTH 4,
      billing_due_date             TYPE d,
      due_billing_date             TYPE d,
      processing_status            TYPE c LENGTH 2,
      billing_block_status         TYPE c LENGTH 1,
      overall_billing_block_status TYPE c LENGTH 1,
      sd_document_rejection_status TYPE c LENGTH 1,
      billing_block_reason         TYPE c LENGTH 2,
      header_billing_block_reason  TYPE c LENGTH 2,
      sales_document_rjcn_reason   TYPE c LENGTH 2,
      to_bill                      TYPE decfloat34,
      document_currency            TYPE c LENGTH 5,
      include_on_account           TYPE abap_bool,
    END OF ty_billing_element.

  TYPES tt_billing_elements TYPE STANDARD TABLE OF ty_billing_element WITH EMPTY KEY.

  "=========================================================
  " 10. PBR GROUP
  "=========================================================
  TYPES:
    BEGIN OF ty_pbr_group,
      project            TYPE ty_project_cust,
      billing_method     TYPE c LENGTH 2,
      include_on_account TYPE abap_bool,
      wbs_ids            TYPE ty_wbs_ids,
    END OF ty_pbr_group.

  TYPES tt_pbr_groups TYPE STANDARD TABLE OF ty_pbr_group WITH EMPTY KEY.

  "=========================================================
  " 11. PBR RESULT
  "=========================================================
  TYPES:
    BEGIN OF ty_pbr_result,
      project    TYPE ty_project_cust,
      wbs_id     TYPE ty_wbs_internal_id,
      pbr_uuid   TYPE string,
      pbr_number TYPE string,
      success    TYPE abap_bool,
    END OF ty_pbr_result.

  TYPES tt_pbr_results TYPE STANDARD TABLE OF ty_pbr_result WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_pbr_fsd_result,
      project        TYPE ty_project_cust,
      billing_method TYPE c LENGTH 2,
      wbs_count      TYPE i,
      success        TYPE abap_bool,
      result_count   TYPE i,
    END OF ty_pbr_fsd_result.

  TYPES tt_pbr_fsd_results
    TYPE STANDARD TABLE OF ty_pbr_fsd_result
    WITH EMPTY KEY.

  "=========================================================
  " Extra. MAil
  "=========================================================
  TYPES:
    BEGIN OF ty_billing_mail,
      recipient_email   TYPE string,
      project           TYPE ty_project_cust,
      billing_element   TYPE string,
      billing_due_date  TYPE d,
      to_bill           TYPE decfloat34,
      document_currency TYPE c LENGTH 5,
      pbr_uuid          TYPE sysuuid_x16,
    END OF ty_billing_mail.

  TYPES tt_billing_mails
    TYPE STANDARD TABLE OF ty_billing_mail
    WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_created_pbr,
      project         TYPE ty_project_cust,
      wbs_internal_id TYPE ty_wbs_internal_id,
      pbr_uuid        TYPE sysuuid_x16,
      success         TYPE abap_bool,
    END OF ty_created_pbr.

  TYPES tt_created_pbr
    TYPE STANDARD TABLE OF ty_created_pbr
    WITH EMPTY KEY.

  TYPES tt_pbr_uuids
TYPE STANDARD TABLE OF sysuuid_x16
WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_project_manager,
      project TYPE ty_project_cust,
      email   TYPE string,
    END OF ty_project_manager.

  TYPES tt_project_managers
    TYPE STANDARD TABLE OF ty_project_manager
    WITH EMPTY KEY.

  "=========================================================
  " 12. PRIVATE GLOBAL DATA
  "=========================================================
  DATA gt_message TYPE tt_bapiret2.


  "=========================================================
  " 13. VALIDATE PARAMETERS
  "=========================================================
  METHODS _validate_parameters
    RETURNING VALUE(rv_valid) TYPE abap_bool.
  "=========================================================
  " 14. SELECT PROJECTS
  "=========================================================
  METHODS _select_projects
    RETURNING VALUE(rt_projects) TYPE tt_project_data.
  "=========================================================
  " 15. SELECT BILLING ELEMENTS
  "=========================================================
  METHODS _select_billing_elements
    IMPORTING
      it_projects        TYPE tt_project_data
    RETURNING
      VALUE(rt_elements) TYPE tt_billing_elements.
  "=========================================================
  " 16. FILTER BILLING ELEMENTS
  "=========================================================
  METHODS _filter_billing_elements
    CHANGING
      ct_elements TYPE tt_billing_elements.
  "=========================================================
  " 17. VALIDATE INDIVIDUAL BILLING ELEMENT
  "=========================================================
  METHODS _validate_billing_element
    IMPORTING
      is_element      TYPE ty_billing_element
    RETURNING
      VALUE(rv_valid) TYPE abap_bool.
  "=========================================================
  " 18. GROUP BILLING ELEMENTS
  "=========================================================
  METHODS _group_billing_elements
    IMPORTING
      it_elements      TYPE tt_billing_elements
    RETURNING
      VALUE(rt_groups) TYPE tt_pbr_groups.
  "=========================================================
  " 19. PROCESS PBR GROUPS
  "=========================================================
***  METHODS _process_pbr_groups
***    IMPORTING
***      it_groups         TYPE tt_pbr_groups
***    RETURNING
***      VALUE(rt_results) TYPE tt_pbr_results.
  METHODS _process_pbr_groups
    IMPORTING
      it_groups         TYPE tt_pbr_groups
    EXPORTING
      et_created_pbr    TYPE tt_created_pbr
    RETURNING
      VALUE(rt_results) TYPE tt_pbr_fsd_results.
  "=========================================================
  " 20. CREATE PBR
  "=========================================================
  METHODS _create_pbr
    IMPORTING
      iv_wbs_internal_id TYPE ty_wbs_internal_id
      iv_include_oa      TYPE abap_bool
    EXPORTING
      ev_success         TYPE abap_bool
      ev_pbr_uuid        TYPE string
      ev_pbr_number      TYPE string
      et_message         TYPE tt_bapiret2.

  METHODS _create_pbr_fsd
    IMPORTING
      it_wbs_ids            TYPE ty_wbs_ids
      iv_include_on_account TYPE abap_bool
    EXPORTING
      ev_success            TYPE abap_bool
      ev_result_count       TYPE i
      et_pbr_uuids          TYPE tt_pbr_uuids.
  "=========================================================
  " 21. SEND EMAILS
  "=========================================================
***  METHODS _send_emails
***    IMPORTING
***      it_results TYPE tt_pbr_results.
  METHODS _get_project_managers
    IMPORTING
      it_created_pbr             TYPE tt_created_pbr
    RETURNING
      VALUE(rt_project_managers) TYPE tt_project_managers.

  METHODS _build_billing_mails
    IMPORTING
      it_elements             TYPE tt_billing_elements
      it_created_pbr          TYPE tt_created_pbr
      it_project_managers     TYPE tt_project_managers
    RETURNING
      VALUE(rt_billing_mails) TYPE tt_billing_mails.

  METHODS _send_billing_emails
    IMPORTING
      it_billing_mails TYPE tt_billing_mails.
  "=========================================================
  " 22. ADD MESSAGE
  "=========================================================
  METHODS _add_message
    IMPORTING
      iv_type    TYPE c
      iv_message TYPE string.
  "=========================================================
  " 23. SAVE APPLICATION LOG
  "=========================================================
  METHODS _save_application_log.
