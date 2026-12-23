CLASS zcl_o2c_createpbrsendmail DEFINITION

  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_apj_rt_run.
    INTERFACES if_oo_adt_classrun.

    "=========================================================
    " 1. PUBLIC TYPES - JOB SELECTION PARAMETERS
    "=========================================================
    TYPES ty_project_cust TYPE c LENGTH 24.
    TYPES ty_srvorg       TYPE c LENGTH 20.
    TYPES ty_cust         TYPE c LENGTH 20.

    "=========================================================
    " 2. PUBLIC TYPES - MESSAGES
    "=========================================================
    TYPES:
      BEGIN OF ty_bapiret2,
        type       TYPE c LENGTH 1,
        id         TYPE c LENGTH 20,
        number     TYPE n LENGTH 3,
        message    TYPE c LENGTH 200,
        message_v1 TYPE c LENGTH 50,
        message_v2 TYPE c LENGTH 50,
        message_v3 TYPE c LENGTH 50,
        message_v4 TYPE c LENGTH 50,
      END OF ty_bapiret2.

    TYPES tt_bapiret2
      TYPE STANDARD TABLE OF ty_bapiret2
      WITH EMPTY KEY.


    "=========================================================
    " 3. JOB PARAMETERS - RANGES
    "=========================================================
    DATA s_proj   TYPE RANGE OF ty_project_cust.
    DATA s_srvorg TYPE RANGE OF ty_srvorg.
    DATA s_cust   TYPE RANGE OF ty_cust.
    "=========================================================
    " 4. JOB PARAMETERS - BILLING TYPES
    "=========================================================
    DATA p_btfp TYPE abap_bool VALUE abap_true.
    DATA p_btte TYPE abap_bool VALUE abap_true.
    DATA p_btps TYPE abap_bool VALUE abap_true.
    DATA p_btub TYPE abap_bool VALUE abap_true.
    DATA p_btdp TYPE abap_bool VALUE abap_true.
    DATA p_btoa TYPE abap_bool VALUE abap_true.
    "=========================================================
    " 5. JOB PARAMETERS - GROUPING
    "=========================================================
    DATA p_mbdr TYPE abap_bool VALUE abap_true.
    DATA p_pbdr TYPE abap_bool VALUE abap_false.

