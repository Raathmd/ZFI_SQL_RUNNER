REPORT zfi_sql_runner LINE-SIZE 255 NO STANDARD PAGE HEADING.

CLASS lcx_error DEFINITION INHERITING FROM cx_static_check FINAL.
  PUBLIC SECTION.
    METHODS constructor IMPORTING iv_text TYPE string.
    METHODS if_message~get_text REDEFINITION.
  PRIVATE SECTION.
    DATA mv_text TYPE string.
ENDCLASS.

CLASS lcx_error IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    mv_text = iv_text.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = mv_text.
  ENDMETHOD.
ENDCLASS.

CLASS lcl_runner DEFINITION FINAL.
  PUBLIC SECTION.
    CONSTANTS: c_ok      TYPE string VALUE `OK`,
               c_error   TYPE string VALUE `ERROR`,
               c_refused TYPE string VALUE `REFUSED`,
               c_skipped TYPE string VALUE `NOT RUN`.
    CONSTANTS: c_tag_id      TYPE string VALUE `ID`,
               c_tag_title   TYPE string VALUE `TITLE`,
               c_tag_from    TYPE string VALUE `FROM`,
               c_tag_fields  TYPE string VALUE `FIELDS`,
               c_tag_where   TYPE string VALUE `WHERE`,
               c_tag_groupby TYPE string VALUE `GROUPBY`,
               c_tag_having  TYPE string VALUE `HAVING`,
               c_tag_orderby TYPE string VALUE `ORDERBY`,
               c_tag_maxrows TYPE string VALUE `MAXROWS`,
               c_tag_end     TYPE string VALUE `END`.
    CONSTANTS: c_tag_question TYPE string VALUE `QUESTION`,
               c_tag_ask      TYPE string VALUE `ASK`,
               c_tag_uses     TYPE string VALUE `USES`,
               c_tag_expect   TYPE string VALUE `EXPECT`,
               c_tag_check    TYPE string VALUE `CHECK`,
               c_tag_answer   TYPE string VALUE `ANSWER`,
               c_tag_conclude TYPE string VALUE `CONCLUDE`.
    CONSTANTS: c_max_values TYPE i VALUE 100,
               c_max_ph     TYPE i VALUE 10,
               c_letters    TYPE string VALUE `ABCDEF`.
    CONSTANTS: c_status  TYPE string VALUE `ZDRILL`,
               c_fc_next TYPE string VALUE `ZDD_NEXT`,
               c_fc_prev TYPE string VALUE `ZDD_PREV`,
               c_fc_sql  TYPE string VALUE `ZDD_SQL`,
               c_fc_list TYPE string VALUE `ZDD_LIST`,
               c_fc_save TYPE string VALUE `ZDD_SAVE`.
    CONSTANTS c_default_rows TYPE i VALUE 500.
    TYPES:
      BEGIN OF ty_query,
        id          TYPE string,
        title       TYPE string,
        from_clause TYPE string,
        field_list  TYPE string,
        where_cond  TYPE string,
        group_by    TYPE string,
        having_cond TYPE string,
        order_by    TYPE string,
        max_rows    TYPE string,
        ask         TYPE string,
        uses        TYPE string,
        expect      TYPE string,
        check       TYPE string,
        answers     TYPE string_table,
        concludes   TYPE string_table,
      END OF ty_query,
      tt_query TYPE STANDARD TABLE OF ty_query WITH EMPTY KEY,
      BEGIN OF ty_result,
        id         TYPE string,
        title      TYPE string,
        sql        TYPE string,
        status     TYPE string,
        message    TYPE string,
        rows       TYPE i,
        ms         TYPE i,
        columns    TYPE string_table,
        result_ref TYPE REF TO data,
      END OF ty_result,
      tt_result TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY.

    DATA mt_results TYPE tt_result READ-ONLY.
    DATA mv_refused TYPE abap_bool READ-ONLY.
    DATA mv_drill    TYPE abap_bool READ-ONLY.
    DATA mv_question TYPE string READ-ONLY.

    METHODS run
      IMPORTING it_lines TYPE string_table
                iv_cap   TYPE i.
    METHODS show_result
      IMPORTING iv_index TYPE i.
    METHODS drill
      IMPORTING iv_input TYPE string
                iv_file  TYPE string.
    METHODS download
      IMPORTING iv_file           TYPE string
                iv_input          TYPE string
      RETURNING VALUE(rv_message) TYPE string.
    CLASS-METHODS upload
      IMPORTING iv_file         TYPE string
      RETURNING VALUE(rt_lines) TYPE string_table.
    CLASS-METHODS f4_open
      RETURNING VALUE(rv_file) TYPE string.
    CLASS-METHODS f4_save
      IMPORTING iv_name        TYPE string OPTIONAL
      RETURNING VALUE(rv_file) TYPE string.
    CLASS-METHODS write_file
      IMPORTING iv_file      TYPE string
                it_lines     TYPE string_table
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS check_auth
      IMPORTING iv_name           TYPE string
      RETURNING VALUE(rv_message) TYPE string.
    CLASS-METHODS dml_words
      RETURNING VALUE(rt_words) TYPE string_table.
    CLASS-METHODS other_words
      RETURNING VALUE(rt_words) TYPE string_table.
    CLASS-METHODS native_words
      RETURNING VALUE(rt_words) TYPE string_table.
    CLASS-METHODS native_chars
      RETURNING VALUE(rt_chars) TYPE string_table.
    CLASS-METHODS agg_functions
      RETURNING VALUE(rt_words) TYPE string_table.
    CLASS-METHODS chunks
      IMPORTING iv_text          TYPE string
                iv_width         TYPE i
      RETURNING VALUE(rt_chunks) TYPE string_table.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_source,
        alias TYPE string,
        name  TYPE string,
      END OF ty_source,
      tt_source TYPE STANDARD TABLE OF ty_source WITH EMPTY KEY,
      BEGIN OF ty_col,
        name   TYPE string,
        expr   TYPE string,
        type   TYPE REF TO cl_abap_datadescr,
        is_agg TYPE abap_bool,
      END OF ty_col,
      tt_col TYPE STANDARD TABLE OF ty_col WITH EMPTY KEY,
      BEGIN OF ty_comp,
        entity TYPE string,
        name   TYPE string,
        type   TYPE REF TO cl_abap_datadescr,
      END OF ty_comp,
      tt_comp TYPE STANDARD TABLE OF ty_comp WITH EMPTY KEY,
      BEGIN OF ty_entity,
        name   TYPE string,
        struct TYPE REF TO cl_abap_structdescr,
      END OF ty_entity,
      tt_entity TYPE STANDARD TABLE OF ty_entity WITH EMPTY KEY,
      BEGIN OF ty_issue,
        qidx TYPE i,
        text TYPE string,
      END OF ty_issue,
      tt_issue TYPE STANDARD TABLE OF ty_issue WITH EMPTY KEY,
      BEGIN OF ty_prep,
        from_clause TYPE string,
        field_list  TYPE string,
        where_cond  TYPE string,
        group_by    TYPE string,
        having_cond TYPE string,
        order_by    TYPE string,
        max_rows    TYPE i,
        sql         TYPE string,
        columns     TYPE string_table,
        struct      TYPE REF TO cl_abap_structdescr,
        coltypes    TYPE tt_comp,
      END OF ty_prep,
      tt_prep TYPE STANDARD TABLE OF ty_prep WITH EMPTY KEY,
      BEGIN OF ty_ph,
        nr     TYPE i,
        step   TYPE string,
        column TYPE string,
        host   TYPE string,
        type   TYPE REF TO cl_abap_datadescr,
      END OF ty_ph,
      tt_ph TYPE STANDARD TABLE OF ty_ph WITH EMPTY KEY,
      BEGIN OF ty_expect,
        text   TYPE string,
        op     TYPE string,
        num    TYPE i,
        target TYPE string,
        error  TYPE string,
      END OF ty_expect,
      BEGIN OF ty_answer,
        letter   TYPE string,
        text     TYPE string,
        target   TYPE string,
        conclude TYPE string,
      END OF ty_answer,
      tt_answer TYPE STANDARD TABLE OF ty_answer WITH EMPTY KEY,
      BEGIN OF ty_dinfo,
        id      TYPE string,
        uses    TYPE string_table,
        expect  TYPE ty_expect,
        answers TYPE tt_answer,
        phs     TYPE tt_ph,
      END OF ty_dinfo,
      tt_dinfo TYPE STANDARD TABLE OF ty_dinfo WITH EMPTY KEY,
      BEGIN OF ty_step,
        idx        TYPE i,
        id         TYPE string,
        title      TYPE string,
        ask        TYPE string,
        check      TYPE string,
        file_sql   TYPE string,
        uses       TYPE string_table,
        expect     TYPE ty_expect,
        answers    TYPE tt_answer,
        phs        TYPE tt_ph,
        ran        TYPE abap_bool,
        status     TYPE string,
        message    TYPE string,
        rows       TYPE i,
        result_ref TYPE REF TO data,
        sel_rows   TYPE salv_t_row,
        ph_info    TYPE string_table,
      END OF ty_step,
      tt_step TYPE STANDARD TABLE OF ty_step WITH EMPTY KEY,
      BEGIN OF ty_visit,
        nr       TYPE i,
        id       TYPE string,
        via      TYPE string,
        rows     TYPE i,
        selected TYPE i,
        status   TYPE string,
        message  TYPE string,
        expect   TYPE string,
        met      TYPE string,
        route    TYPE string,
        letter   TYPE string,
        answer   TYPE string,
        target   TYPE string,
        note     TYPE string,
      END OF ty_visit,
      tt_visit TYPE STANDARD TABLE OF ty_visit WITH EMPTY KEY,
      BEGIN OF ty_edge,
        src_id TYPE string,
        dst_id TYPE string,
      END OF ty_edge,
      tt_edge TYPE STANDARD TABLE OF ty_edge WITH EMPTY KEY,
      tt_dref TYPE STANDARD TABLE OF REF TO data WITH EMPTY KEY,
      tt_seen TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    DATA mt_comp   TYPE tt_comp.
    DATA mt_entity TYPE tt_entity.
    DATA mt_issue  TYPE tt_issue.
    DATA mt_dinfo        TYPE tt_dinfo.
    DATA mt_edge         TYPE tt_edge.
    DATA mt_queries      TYPE tt_query.
    DATA mt_prep         TYPE tt_prep.
    DATA mt_steps        TYPE tt_step.
    DATA mt_visit        TYPE tt_visit.
    DATA mt_stack        TYPE string_table.
    DATA mv_concl_step   TYPE string.
    DATA mv_concl_letter TYPE string.
    DATA mv_concl_text   TYPE string.
    DATA mv_saved        TYPE abap_bool.
    DATA mv_input        TYPE string.
    DATA mv_file         TYPE string.
    DATA mo_salv         TYPE REF TO cl_salv_table.
    DATA mr_cur          TYPE REF TO data.
    DATA mv_cur_id       TYPE string.
    DATA mv_action       TYPE string.

    METHODS parse
      IMPORTING it_lines          TYPE string_table
      RETURNING VALUE(rt_queries) TYPE tt_query.
    METHODS add_text
      IMPORTING iv_old         TYPE string
                iv_new         TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS run_query
      IMPORTING is_query         TYPE ty_query
                is_prep          TYPE ty_prep
                it_ranges        TYPE tt_dref OPTIONAL
      RETURNING VALUE(rs_result) TYPE ty_result.
    METHODS prepare
      IMPORTING is_query TYPE ty_query
                iv_cap   TYPE i
      CHANGING  cs_prep  TYPE ty_prep
      RAISING   lcx_error.
    METHODS validate
      IMPORTING it_queries TYPE tt_query
                iv_cap     TYPE i
      EXPORTING et_prep    TYPE tt_prep.
    METHODS scan
      IMPORTING iv_index TYPE i
                iv_where TYPE string
                iv_text  TYPE string.
    METHODS add_issue
      IMPORTING iv_index TYPE i
                iv_text  TYPE string.
    METHODS check_syntax
      IMPORTING is_prep           TYPE ty_prep
                it_ph             TYPE tt_ph OPTIONAL
      RETURNING VALUE(rv_message) TYPE string.
    METHODS split_source
      IMPORTING iv_text         TYPE string
      RETURNING VALUE(rt_lines) TYPE string_table.
    METHODS refuse
      IMPORTING it_queries TYPE tt_query.
    METHODS build_sql
      IMPORTING iv_fields     TYPE string
                iv_from       TYPE string
                iv_where      TYPE string
                iv_group      TYPE string
                iv_having     TYPE string
                iv_order      TYPE string
                iv_max        TYPE i
      RETURNING VALUE(rv_sql) TYPE string.
    METHODS normalize
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS mask_literals
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS split_list
      IMPORTING iv_text         TYPE string
      RETURNING VALUE(rt_items) TYPE string_table.
    METHODS parse_sources
      IMPORTING iv_text           TYPE string
      RETURNING VALUE(rt_sources) TYPE tt_source.
    METHODS strip_lead
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS get_entity
      IMPORTING iv_name          TYPE string
      RETURNING VALUE(ro_struct) TYPE REF TO cl_abap_structdescr
      RAISING   lcx_error.
    METHODS add_components
      IMPORTING io_struct TYPE REF TO cl_abap_structdescr
                iv_entity TYPE string
                iv_suffix TYPE string.
    METHODS field_type
      IMPORTING iv_entity      TYPE string
                iv_field       TYPE string
      RETURNING VALUE(ro_type) TYPE REF TO cl_abap_datadescr
      RAISING   lcx_error.
    METHODS resolve_field
      IMPORTING iv_src     TYPE string
                iv_field   TYPE string
                it_sources TYPE tt_source
      EXPORTING ev_expr    TYPE string
                eo_type    TYPE REF TO cl_abap_datadescr
      RAISING   lcx_error.
    METHODS parse_item
      IMPORTING iv_item    TYPE string
                it_sources TYPE tt_source
      CHANGING  ct_cols    TYPE tt_col
      RAISING   lcx_error.
    METHODS unique_name
      IMPORTING iv_wanted      TYPE string
                it_cols        TYPE tt_col
      RETURNING VALUE(rv_name) TYPE string.
    METHODS format_value
      IMPORTING iv_value       TYPE any
      RETURNING VALUE(rv_text) TYPE string.
    METHODS clean
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS build_file
      IMPORTING iv_input        TYPE string
      RETURNING VALUE(rt_lines) TYPE string_table.
    METHODS err_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
    METHODS add_line
      IMPORTING iv_new  TYPE string
      CHANGING  ct_list TYPE string_table.
    METHODS extract_ph
      IMPORTING iv_index TYPE i
                iv_where TYPE string
                iv_text  TYPE string
      EXPORTING ev_scan  TYPE string
                ev_sql   TYPE string
      CHANGING  ct_ph    TYPE tt_ph.
    METHODS split_target
      IMPORTING iv_text   TYPE string
      EXPORTING ev_head   TYPE string
                ev_target TYPE string
                ev_arrow  TYPE abap_bool.
    METHODS parse_expect
      IMPORTING iv_text          TYPE string
      RETURNING VALUE(rs_expect) TYPE ty_expect.
    METHODS expect_met
      IMPORTING is_expect     TYPE ty_expect
                iv_rows       TYPE i
      RETURNING VALUE(rv_met) TYPE abap_bool.
    METHODS is_name
      IMPORTING iv_text      TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS id_list
      IMPORTING iv_text       TYPE string
      RETURNING VALUE(rt_ids) TYPE string_table.
    METHODS check_drill
      IMPORTING iv_index TYPE i
                is_query TYPE ty_query
      CHANGING  cs_info  TYPE ty_dinfo.
    METHODS check_graph.
    METHODS add_edge
      IMPORTING iv_index TYPE i
                iv_from  TYPE string
                iv_to    TYPE string
                iv_tag   TYPE string.
    METHODS reaches
      IMPORTING iv_from       TYPE string
                iv_to         TYPE string
      RETURNING VALUE(rv_yes) TYPE abap_bool.
    METHODS type_text
      IMPORTING io_type        TYPE REF TO cl_abap_datadescr
      RETURNING VALUE(rv_text) TYPE string.
    METHODS file_sql
      IMPORTING is_query      TYPE ty_query
                iv_max        TYPE i
      RETURNING VALUE(rv_sql) TYPE string.
    METHODS build_steps.
    METHODS run_step
      IMPORTING iv_id        TYPE string
                iv_via       TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS add_visit
      IMPORTING iv_id  TYPE string
                iv_via TYPE string.
    METHODS clear_after
      IMPORTING iv_id TYPE string.
    METHODS build_ranges
      IMPORTING is_step   TYPE ty_step
      EXPORTING et_ranges TYPE tt_dref
                et_info   TYPE string_table
                ev_error  TYPE string.
    METHODS next_step
      IMPORTING iv_id   TYPE string
      EXPORTING ev_go   TYPE string
                ev_via  TYPE string
                ev_stop TYPE abap_bool.
    METHODS end_path
      IMPORTING iv_id          TYPE string
                iv_letter      TYPE string
                iv_text        TYPE string
      RETURNING VALUE(rv_stop) TYPE abap_bool.
    METHODS go_back
      EXPORTING ev_go  TYPE string
                ev_via TYPE string.
    METHODS pick_step
      RETURNING VALUE(rv_id) TYPE string.
    METHODS decide
      IMPORTING iv_title       TYPE string
                iv_text        TYPE string
                it_options     TYPE string_table
      RETURNING VALUE(rv_pick) TYPE i.
    METHODS ask_yes_no
      IMPORTING iv_title      TYPE string
                iv_text       TYPE string
                iv_yes        TYPE string
                iv_no         TYPE string
      RETURNING VALUE(rv_yes) TYPE abap_bool.
    METHODS wrap
      IMPORTING iv_text         TYPE string
                iv_width        TYPE i
      RETURNING VALUE(rt_lines) TYPE string_table.
    METHODS show_step
      IMPORTING iv_id TYPE string.
    METHODS step_header
      IMPORTING is_step        TYPE ty_step
      RETURNING VALUE(ro_grid) TYPE REF TO cl_salv_form_layout_grid.
    METHODS add_head
      IMPORTING io_grid  TYPE REF TO cl_salv_form_layout_grid
                iv_label TYPE string
                iv_text  TYPE string
      CHANGING  cv_row   TYPE i.
    METHODS save_trail
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS build_trail
      RETURNING VALUE(rt_lines) TYPE string_table.
    METHODS next_preview
      IMPORTING is_step        TYPE ty_step
      RETURNING VALUE(rv_text) TYPE string.
    METHODS feeds_later
      IMPORTING iv_id         TYPE string
      RETURNING VALUE(rv_yes) TYPE abap_bool.
    METHODS sql_lines
      IMPORTING is_step         TYPE ty_step
      RETURNING VALUE(rt_lines) TYPE string_table.
    METHODS show_sql.
    METHODS on_user_command FOR EVENT added_function OF cl_salv_events_table
      IMPORTING e_salv_function.
ENDCLASS.

CLASS lcl_guide DEFINITION FINAL.
  PUBLIC SECTION.
    METHODS build
      IMPORTING iv_cap          TYPE i
                it_names        TYPE string_table
      RETURNING VALUE(rt_lines) TYPE string_table.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_field,
        name   TYPE string,
        type   TYPE string,
        keyfld TYPE string,
        text   TYPE string,
      END OF ty_field,
      tt_field TYPE STANDARD TABLE OF ty_field WITH EMPTY KEY.

    DATA mt_out TYPE string_table.

    METHODS add
      IMPORTING iv_line TYPE string.
    METHODS add_words
      IMPORTING iv_label TYPE string
                it_words TYPE string_table.
    METHODS add_entity
      IMPORTING iv_name TYPE string.
    METHODS kind_text
      IMPORTING iv_name        TYPE string
      RETURNING VALUE(rv_kind) TYPE string.
    METHODS ddic_fields
      IMPORTING iv_name          TYPE string
      RETURNING VALUE(rt_fields) TYPE tt_field.
    METHODS rtti_fields
      IMPORTING io_struct TYPE REF TO cl_abap_structdescr
      CHANGING  ct_fields TYPE tt_field.
ENDCLASS.

DATA go_runner TYPE REF TO lcl_runner.
DATA gs_res    TYPE lcl_runner=>ty_result.
DATA gt_input  TYPE string_table.
DATA gt_chunks TYPE string_table.
DATA gv_idx    TYPE i.
DATA gv_line   TYPE string.
DATA gv_file   TYPE string.
DATA gv_msg    TYPE string.
DATA gv_nam    TYPE tabname.

SELECTION-SCREEN BEGIN OF BLOCK b03 WITH FRAME TITLE TEXT-b03.
  PARAMETERS p_run RADIOBUTTON GROUP md USER-COMMAND mdc DEFAULT 'X'.
  PARAMETERS p_exp RADIOBUTTON GROUP md.
SELECTION-SCREEN END OF BLOCK b03.
SELECTION-SCREEN BEGIN OF BLOCK b01 WITH FRAME TITLE TEXT-b01.
  PARAMETERS p_in  TYPE localfile LOWER CASE MODIF ID run.
  PARAMETERS p_cap TYPE i DEFAULT 5000 OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b01.
SELECTION-SCREEN BEGIN OF BLOCK b02 WITH FRAME TITLE TEXT-b02.
  PARAMETERS p_down AS CHECKBOX DEFAULT 'X' MODIF ID run.
  PARAMETERS p_out  TYPE localfile LOWER CASE MODIF ID run.
SELECTION-SCREEN END OF BLOCK b02.
SELECTION-SCREEN BEGIN OF BLOCK b04 WITH FRAME TITLE TEXT-b04.
  SELECT-OPTIONS s_nam FOR gv_nam NO INTERVALS MODIF ID exp.
  PARAMETERS p_gout TYPE localfile LOWER CASE MODIF ID exp.
SELECTION-SCREEN END OF BLOCK b04.

CLASS lcl_runner IMPLEMENTATION.

  METHOD run.
    DATA lt_prep TYPE tt_prep.

    CLEAR: mt_results, mt_issue, mv_refused, mv_drill, mv_question.
    DATA(lt_queries) = parse( it_lines ).
    " nothing is executed before the whole file has passed validate
    validate( EXPORTING it_queries = lt_queries
                        iv_cap     = iv_cap
              IMPORTING et_prep    = lt_prep ).
    IF mt_issue IS NOT INITIAL.
      mv_refused = abap_true.
      refuse( lt_queries ).
      RETURN.
    ENDIF.
    IF mv_drill = abap_true.
      " a drill-down file is not run here: drill( ) runs it one step at a time
      mt_queries = lt_queries.
      mt_prep    = lt_prep.
      build_steps( ).
      RETURN.
    ENDIF.
    LOOP AT lt_queries INTO DATA(ls_query).
      DATA(lv_idx) = sy-tabix.
      DATA(ls_result) = run_query( is_query = ls_query is_prep = lt_prep[ lv_idx ] ).
      APPEND ls_result TO mt_results.
    ENDLOOP.
  ENDMETHOD.

  METHOD parse.
    DATA ls_query TYPE ty_query.
    DATA lv_tag   TYPE string.
    DATA lv_raw   TYPE string.
    DATA lv_value TYPE string.
    DATA lv_open  TYPE abap_bool.
    DATA lv_first TYPE abap_bool VALUE abap_true.
    DATA lv_block TYPE i.
    DATA lv_second TYPE string.
    DATA lv_up TYPE string.

    DATA(lv_cr) = substring( val = cl_abap_char_utilities=>cr_lf len = 1 ).

    LOOP AT it_lines INTO DATA(lv_line).
      DATA(lv_no) = sy-tabix.
      IF lv_first = abap_true.
        " strip a byte order mark or other leading noise
        lv_line = strip_lead( lv_line ).
        lv_first = abap_false.
      ENDIF.
      lv_line = replace( val = lv_line sub = lv_cr with = `` occ = 0 ).
      lv_line = replace( val = lv_line sub = cl_abap_char_utilities=>horizontal_tab with = ` ` occ = 0 ).
      lv_line = shift_left( val = shift_right( val = lv_line ) ).
      IF lv_line IS INITIAL.
        CONTINUE.
      ENDIF.

      IF lv_line(1) = '#'.
        CLEAR: lv_raw, lv_value, lv_second.
        " tag and value are split at the first blank; # followed by a blank is a comment
        DATA(lv_rest) = substring( val = lv_line off = 1 ).
        IF lv_rest IS NOT INITIAL.
          lv_second = substring( val = lv_rest len = 1 ).
          IF lv_second <> ` `.
            SPLIT lv_rest AT space INTO lv_raw lv_value.
            lv_value = shift_left( val = lv_value ).
          ENDIF.
        ENDIF.
        lv_tag = to_upper( lv_raw ).
        CASE lv_tag.
          WHEN c_tag_id.
            IF lv_open = abap_true.
              APPEND ls_query TO rt_queries.
            ENDIF.
            CLEAR ls_query.
            ls_query-id = lv_value.
            lv_open = abap_true.
          WHEN c_tag_end.
            IF lv_open = abap_true.
              APPEND ls_query TO rt_queries.
            ENDIF.
            CLEAR: ls_query, lv_open, lv_tag.
          WHEN c_tag_title OR c_tag_from OR c_tag_fields OR c_tag_where OR c_tag_groupby OR c_tag_having OR c_tag_orderby OR c_tag_maxrows
            OR c_tag_ask OR c_tag_uses OR c_tag_expect OR c_tag_check OR c_tag_answer OR c_tag_conclude.
            IF lv_open = abap_false.
              CLEAR ls_query.
              lv_open = abap_true.
            ENDIF.
            CASE lv_tag.
              WHEN c_tag_title.   ls_query-title       = add_text( iv_old = ls_query-title       iv_new = lv_value ).
              WHEN c_tag_from.    ls_query-from_clause = add_text( iv_old = ls_query-from_clause iv_new = lv_value ).
              WHEN c_tag_fields.  ls_query-field_list  = add_text( iv_old = ls_query-field_list  iv_new = lv_value ).
              WHEN c_tag_where.   ls_query-where_cond  = add_text( iv_old = ls_query-where_cond  iv_new = lv_value ).
              WHEN c_tag_groupby. ls_query-group_by    = add_text( iv_old = ls_query-group_by    iv_new = lv_value ).
              WHEN c_tag_having.  ls_query-having_cond = add_text( iv_old = ls_query-having_cond iv_new = lv_value ).
              WHEN c_tag_orderby. ls_query-order_by    = add_text( iv_old = ls_query-order_by    iv_new = lv_value ).
              WHEN c_tag_maxrows. ls_query-max_rows    = add_text( iv_old = ls_query-max_rows    iv_new = lv_value ).
              WHEN c_tag_ask.      ls_query-ask    = add_text( iv_old = ls_query-ask    iv_new = lv_value ).
              WHEN c_tag_uses.     ls_query-uses   = add_text( iv_old = ls_query-uses   iv_new = lv_value ).
              WHEN c_tag_expect.   ls_query-expect = add_text( iv_old = ls_query-expect iv_new = lv_value ).
              WHEN c_tag_check.    ls_query-check  = add_text( iv_old = ls_query-check  iv_new = lv_value ).
              WHEN c_tag_answer.   APPEND lv_value TO ls_query-answers.
              WHEN c_tag_conclude. APPEND lv_value TO ls_query-concludes.
            ENDCASE.
            " any drill-down tag makes the file an interactive drill-down file
            IF lv_tag = c_tag_ask OR lv_tag = c_tag_uses OR lv_tag = c_tag_expect
            OR lv_tag = c_tag_check OR lv_tag = c_tag_answer OR lv_tag = c_tag_conclude.
              mv_drill = abap_true.
            ENDIF.
          WHEN c_tag_question.
            mv_drill = abap_true.
            IF lv_open = abap_true OR rt_queries IS NOT INITIAL OR mv_question IS NOT INITIAL.
              add_issue( iv_index = 0 iv_text = |#{ c_tag_question } [{ TEXT-e19 }]| ).
            ENDIF.
            mv_question = add_text( iv_old = mv_question iv_new = lv_value ).
          WHEN OTHERS.
            " comment line such as #* or #-- ; an unknown word tag is refused
            lv_up = to_upper( lv_second ).
            IF lv_up CA sy-abcde.
              lv_block = COND i( WHEN lv_open = abap_true THEN lines( rt_queries ) + 1 ELSE 0 ).
              add_issue( iv_index = lv_block iv_text = |#{ lv_rest } [{ TEXT-e08 }]| ).
            ENDIF.
            CLEAR lv_tag.
        ENDCASE.
      ELSEIF lv_tag = c_tag_question.
        mv_question = add_text( iv_old = mv_question iv_new = lv_line ).
      ELSEIF lv_open = abap_true AND lv_tag IS NOT INITIAL.
        " continuation line
        CASE lv_tag.
          WHEN c_tag_title.   ls_query-title       = add_text( iv_old = ls_query-title       iv_new = lv_line ).
          WHEN c_tag_from.    ls_query-from_clause = add_text( iv_old = ls_query-from_clause iv_new = lv_line ).
          WHEN c_tag_fields.  ls_query-field_list  = add_text( iv_old = ls_query-field_list  iv_new = lv_line ).
          WHEN c_tag_where.   ls_query-where_cond  = add_text( iv_old = ls_query-where_cond  iv_new = lv_line ).
          WHEN c_tag_groupby. ls_query-group_by    = add_text( iv_old = ls_query-group_by    iv_new = lv_line ).
          WHEN c_tag_having.  ls_query-having_cond = add_text( iv_old = ls_query-having_cond iv_new = lv_line ).
          WHEN c_tag_orderby. ls_query-order_by    = add_text( iv_old = ls_query-order_by    iv_new = lv_line ).
          WHEN c_tag_maxrows. ls_query-max_rows    = add_text( iv_old = ls_query-max_rows    iv_new = lv_line ).
          WHEN c_tag_ask.      ls_query-ask    = add_text( iv_old = ls_query-ask    iv_new = lv_line ).
          WHEN c_tag_uses.     ls_query-uses   = add_text( iv_old = ls_query-uses   iv_new = lv_line ).
          WHEN c_tag_expect.   ls_query-expect = add_text( iv_old = ls_query-expect iv_new = lv_line ).
          WHEN c_tag_check.    ls_query-check  = add_text( iv_old = ls_query-check  iv_new = lv_line ).
          WHEN c_tag_answer.   add_line( EXPORTING iv_new = lv_line CHANGING ct_list = ls_query-answers ).
          WHEN c_tag_conclude. add_line( EXPORTING iv_new = lv_line CHANGING ct_list = ls_query-concludes ).
          WHEN OTHERS.
            " a line after #ID has no tag to continue
            lv_block = lines( rt_queries ) + 1.
            add_issue( iv_index = lv_block iv_text = |{ TEXT-e09 } [{ TEXT-e12 } { lv_no }]| ).
            scan( iv_index = lv_block iv_where = |{ TEXT-e12 } { lv_no }| iv_text = lv_line ).
        ENDCASE.
      ELSE.
        " text that belongs to no tag is never run and never ignored
        lv_block = COND i( WHEN lv_open = abap_true THEN lines( rt_queries ) + 1 ELSE 0 ).
        add_issue( iv_index = lv_block iv_text = |{ TEXT-e09 } [{ TEXT-e12 } { lv_no }]| ).
        scan( iv_index = lv_block iv_where = |{ TEXT-e12 } { lv_no }| iv_text = lv_line ).
      ENDIF.
    ENDLOOP.
    IF lv_open = abap_true.
      APPEND ls_query TO rt_queries.
    ENDIF.

    LOOP AT rt_queries ASSIGNING FIELD-SYMBOL(<ls_query>) WHERE id IS INITIAL.
      <ls_query>-id = |Q{ sy-tabix }|.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_text.
    IF iv_old IS INITIAL.
      rv_text = iv_new.
    ELSEIF iv_new IS INITIAL.
      rv_text = iv_old.
    ELSE.
      rv_text = |{ iv_old } { iv_new }|.
    ENDIF.
  ENDMETHOD.

  METHOD run_query.
    DATA lx_any TYPE REF TO cx_root.
    DATA lv_t0  TYPE i.
    DATA lv_t1  TYPE i.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    " value lists of the placeholders: the WHERE / HAVING text names them @<LT_R01> ... @<LT_R10>
    FIELD-SYMBOLS <lt_r01> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r02> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r03> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r04> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r05> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r06> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r07> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r08> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r09> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_r10> TYPE STANDARD TABLE.

    rs_result-id      = is_query-id.
    rs_result-title   = clean( is_query-title ).
    rs_result-sql     = is_prep-sql.
    rs_result-columns = is_prep-columns.
    rs_result-status  = c_error.

    LOOP AT it_ranges INTO DATA(lr_range).
      DATA(lv_nr) = sy-tabix.
      CASE lv_nr.
        WHEN 1.  ASSIGN lr_range->* TO <lt_r01>.
        WHEN 2.  ASSIGN lr_range->* TO <lt_r02>.
        WHEN 3.  ASSIGN lr_range->* TO <lt_r03>.
        WHEN 4.  ASSIGN lr_range->* TO <lt_r04>.
        WHEN 5.  ASSIGN lr_range->* TO <lt_r05>.
        WHEN 6.  ASSIGN lr_range->* TO <lt_r06>.
        WHEN 7.  ASSIGN lr_range->* TO <lt_r07>.
        WHEN 8.  ASSIGN lr_range->* TO <lt_r08>.
        WHEN 9.  ASSIGN lr_range->* TO <lt_r09>.
        WHEN 10. ASSIGN lr_range->* TO <lt_r10>.
      ENDCASE.
    ENDLOOP.

    DATA(lv_from)   = is_prep-from_clause.
    DATA(lv_fields) = is_prep-field_list.
    DATA(lv_where)  = is_prep-where_cond.
    DATA(lv_group)  = is_prep-group_by.
    DATA(lv_having) = is_prep-having_cond.
    DATA(lv_order)  = is_prep-order_by.
    DATA(lv_max)    = is_prep-max_rows.

    TRY.
        DATA(lo_table) = cl_abap_tabledescr=>get( p_line_type = is_prep-struct ).
        CREATE DATA rs_result-result_ref TYPE HANDLE lo_table.
        ASSIGN rs_result-result_ref->* TO <lt_data>.

        GET RUN TIME FIELD lv_t0.
        SELECT FROM (lv_from)
          FIELDS (lv_fields)
          WHERE (lv_where)
          GROUP BY (lv_group)
          HAVING (lv_having)
          ORDER BY (lv_order)
          INTO CORRESPONDING FIELDS OF TABLE @<lt_data>
          UP TO @lv_max ROWS.
        GET RUN TIME FIELD lv_t1.

        rs_result-ms     = ( lv_t1 - lv_t0 ) / 1000.
        rs_result-rows   = lines( <lt_data> ).
        rs_result-status = c_ok.
        IF rs_result-rows >= lv_max.
          rs_result-message = |Row limit { lv_max } reached, result may be incomplete|.
        ENDIF.

      CATCH lcx_error cx_sy_dynamic_osql_error cx_sy_open_sql_db
            cx_sy_struct_creation cx_sy_table_creation cx_sy_create_data_error INTO lx_any.
        rs_result-status  = c_error.
        rs_result-message = err_text( lx_any ).
      CATCH cx_root INTO lx_any.
        rs_result-status  = c_error.
        rs_result-message = err_text( lx_any ).
    ENDTRY.

    IF rs_result-status = c_error.
      CLEAR: rs_result-result_ref, rs_result-rows.
    ENDIF.
  ENDMETHOD.

  METHOD prepare.
    DATA lt_cols       TYPE tt_col.
    DATA lo_struct     TYPE REF TO cl_abap_structdescr.
    DATA lv_sql_fields TYPE string.

    DATA(lv_from)   = normalize( is_query-from_clause ).
    DATA(lv_fields) = normalize( is_query-field_list ).
    DATA(lv_where)  = normalize( is_query-where_cond ).
    DATA(lv_group)  = normalize( is_query-group_by ).
    DATA(lv_having) = normalize( is_query-having_cond ).
    DATA(lv_order)  = normalize( is_query-order_by ).
    IF lv_fields IS INITIAL.
      lv_fields = `*`.
    ENDIF.

    DATA(lv_max) = c_default_rows.
    DATA(lv_max_txt) = condense( val = is_query-max_rows ).
    IF lv_max_txt IS NOT INITIAL.
      IF lv_max_txt CO '0123456789'.
        lv_max = lv_max_txt.
      ELSE.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |#MAXROWS "{ lv_max_txt }" is not a whole number|.
      ENDIF.
    ENDIF.
    IF lv_max < 1 OR lv_max > iv_cap.
      lv_max = iv_cap.
    ENDIF.

    cs_prep-sql = build_sql( iv_fields = lv_fields iv_from = lv_from iv_where = lv_where
                             iv_group = lv_group iv_having = lv_having iv_order = lv_order iv_max = lv_max ).

    IF lv_from IS INITIAL.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = `#FROM is empty`.
    ENDIF.

    " sources and authority (FROM plus any subqueries in WHERE / HAVING)
    DATA(lt_sources) = parse_sources( |FROM { lv_from }| ).
    IF lt_sources IS INITIAL.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = `No table or CDS entity found in #FROM`.
    ENDIF.
    DATA(lt_check) = lt_sources.
    DATA(lt_sub) = parse_sources( |{ lv_where } { lv_having }| ).
    APPEND LINES OF lt_sub TO lt_check.
    LOOP AT lt_check INTO DATA(ls_check).
      IF ls_check-name CS `~`.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ TEXT-e15 } { ls_check-name }|.
      ENDIF.
      DATA(lv_auth) = check_auth( ls_check-name ).
      IF lv_auth IS NOT INITIAL.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = lv_auth.
      ENDIF.
    ENDLOOP.

    " result row type
    DATA(lt_items) = split_list( lv_fields ).
    IF lines( lt_items ) = 1 AND VALUE string( lt_items[ 1 ] OPTIONAL ) = `*`.
      IF lines( lt_sources ) <> 1.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = `* is only supported for a single table or entity; list the fields for joins`.
      ENDIF.
      DATA(lv_entity) = lt_sources[ 1 ]-name.
      lo_struct = get_entity( lv_entity ).
      cs_prep-columns = VALUE #( FOR comp IN mt_comp WHERE ( entity = lv_entity ) ( comp-name ) ).
      cs_prep-coltypes = VALUE #( FOR comp5 IN mt_comp WHERE ( entity = lv_entity ) ( name = comp5-name type = comp5-type ) ).
      lv_sql_fields = `*`.
    ELSE.
      LOOP AT lt_items INTO DATA(lv_item).
        parse_item( EXPORTING iv_item = lv_item it_sources = lt_sources CHANGING ct_cols = lt_cols ).
      ENDLOOP.
      DATA(lt_components) = VALUE abap_component_tab( FOR col1 IN lt_cols ( name = col1-name type = col1-type ) ).
      lo_struct = cl_abap_structdescr=>get( lt_components ).
      cs_prep-columns = VALUE #( FOR col2 IN lt_cols ( col2-name ) ).
      cs_prep-coltypes = VALUE #( FOR col5 IN lt_cols ( name = col5-name type = col5-type ) ).
      DATA(lt_select) = VALUE string_table( FOR col3 IN lt_cols ( |{ col3-expr } AS { col3-name }| ) ).
      lv_sql_fields = concat_lines_of( table = lt_select sep = `, ` ).
      " aggregates mixed with plain fields need GROUP BY
      IF lv_group IS INITIAL
         AND line_exists( lt_cols[ is_agg = abap_true ] )
         AND line_exists( lt_cols[ is_agg = abap_false ] ).
        DATA(lt_group) = VALUE string_table( FOR col4 IN lt_cols WHERE ( is_agg = abap_false ) ( col4-expr ) ).
        lv_group = concat_lines_of( table = lt_group sep = `, ` ).
      ENDIF.
    ENDIF.

    cs_prep-sql = build_sql( iv_fields = lv_sql_fields iv_from = lv_from iv_where = lv_where
                             iv_group = lv_group iv_having = lv_having iv_order = lv_order iv_max = lv_max ).
    cs_prep-from_clause = lv_from.
    cs_prep-field_list  = lv_sql_fields.
    cs_prep-where_cond  = lv_where.
    cs_prep-group_by    = lv_group.
    cs_prep-having_cond = lv_having.
    cs_prep-order_by    = lv_order.
    cs_prep-max_rows    = lv_max.
    cs_prep-struct      = lo_struct.
  ENDMETHOD.

  METHOD validate.
    DATA ls_prep TYPE ty_prep.
    DATA ls_info TYPE ty_dinfo.
    DATA ls_run  TYPE ty_query.
    DATA lv_scan TYPE string.
    DATA lv_sql  TYPE string.
    DATA lx_any  TYPE REF TO cx_root.

    CLEAR: et_prep, mt_dinfo, mt_edge.
    LOOP AT it_queries INTO DATA(ls_query).
      DATA(lv_idx) = sy-tabix.
      CLEAR: ls_prep, ls_info.
      ls_run = ls_query.
      ls_info-id = to_upper( condense( ls_query-id ) ).
      " step 1: keyword and native SQL guard on every clause that reaches the SELECT;
      " a placeholder {Qnn.COLUMN} in WHERE / HAVING is taken out first and becomes @<LT_Rnn>
      scan( iv_index = lv_idx iv_where = `FROM`    iv_text = ls_query-from_clause ).
      scan( iv_index = lv_idx iv_where = `FIELDS`  iv_text = ls_query-field_list ).
      extract_ph( EXPORTING iv_index = lv_idx iv_where = `WHERE` iv_text = ls_query-where_cond
                  IMPORTING ev_scan  = lv_scan  ev_sql   = lv_sql
                  CHANGING  ct_ph    = ls_info-phs ).
      ls_run-where_cond = lv_sql.
      scan( iv_index = lv_idx iv_where = `WHERE`   iv_text = lv_scan ).
      scan( iv_index = lv_idx iv_where = `GROUPBY` iv_text = ls_query-group_by ).
      extract_ph( EXPORTING iv_index = lv_idx iv_where = `HAVING` iv_text = ls_query-having_cond
                  IMPORTING ev_scan  = lv_scan  ev_sql   = lv_sql
                  CHANGING  ct_ph    = ls_info-phs ).
      ls_run-having_cond = lv_sql.
      scan( iv_index = lv_idx iv_where = `HAVING`  iv_text = lv_scan ).
      scan( iv_index = lv_idx iv_where = `ORDERBY` iv_text = ls_query-order_by ).
      scan( iv_index = lv_idx iv_where = `MAXROWS` iv_text = ls_query-max_rows ).
      " step 2: only a query that passed step 1 is resolved (sources, fields, authority)
      DATA(lv_clean) = xsdbool( NOT line_exists( mt_issue[ qidx = lv_idx ] ) ).
      IF lv_clean = abap_true.
        TRY.
            prepare( EXPORTING is_query = ls_run iv_cap = iv_cap CHANGING cs_prep = ls_prep ).
          CATCH cx_root INTO lx_any.
            add_issue( iv_index = lv_idx iv_text = |{ TEXT-e14 } { err_text( lx_any ) }| ).
            CLEAR ls_prep-struct.
        ENDTRY.
      ENDIF.
      " drill-down tags of this step
      IF mv_drill = abap_true OR ls_info-phs IS NOT INITIAL.
        check_drill( EXPORTING iv_index = lv_idx is_query = ls_query CHANGING cs_info = ls_info ).
      ENDIF.
      APPEND ls_prep TO et_prep.
      APPEND ls_info TO mt_dinfo.
    ENDLOOP.

    IF mv_drill = abap_true.
      check_graph( ).
    ENDIF.

    " step 3: this system's ABAP compiler checks each statement; every placeholder is declared
    " as a range table typed like the column it names in the earlier step
    LOOP AT et_prep INTO ls_prep.
      lv_idx = sy-tabix.
      IF ls_prep-struct IS NOT BOUND.
        CONTINUE.
      ENDIF.
      READ TABLE mt_dinfo ASSIGNING FIELD-SYMBOL(<ls_info>) INDEX lv_idx.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_typed) = abap_true.
      LOOP AT <ls_info>-phs ASSIGNING FIELD-SYMBOL(<ls_ph>).
        READ TABLE mt_dinfo TRANSPORTING NO FIELDS WITH KEY id = <ls_ph>-step.
        IF sy-subrc <> 0.
          " reported by check_graph / check_drill
          lv_typed = abap_false.
          CONTINUE.
        ENDIF.
        DATA(lv_src) = sy-tabix.
        READ TABLE et_prep INTO DATA(ls_src) INDEX lv_src.
        IF ls_src-struct IS NOT BOUND.
          add_issue( iv_index = lv_idx iv_text = |\{{ <ls_ph>-step }.{ <ls_ph>-column }\}: { TEXT-e41 } { <ls_ph>-step }| ).
          lv_typed = abap_false.
          CONTINUE.
        ENDIF.
        READ TABLE ls_src-coltypes INTO DATA(ls_coltype) WITH KEY name = <ls_ph>-column.
        IF sy-subrc <> 0.
          add_issue( iv_index = lv_idx iv_text = |\{{ <ls_ph>-step }.{ <ls_ph>-column }\}: { TEXT-e42 } { <ls_ph>-step }| ).
          lv_typed = abap_false.
          CONTINUE.
        ENDIF.
        DATA(lv_type) = type_text( ls_coltype-type ).
        IF lv_type IS INITIAL.
          add_issue( iv_index = lv_idx iv_text = |\{{ <ls_ph>-step }.{ <ls_ph>-column }\}: { TEXT-e43 }| ).
          lv_typed = abap_false.
          CONTINUE.
        ENDIF.
        <ls_ph>-type = ls_coltype-type.
      ENDLOOP.
      IF lv_typed = abap_true.
        TRY.
            DATA(lv_msg) = check_syntax( is_prep = ls_prep it_ph = <ls_info>-phs ).
            IF lv_msg IS NOT INITIAL.
              add_issue( iv_index = lv_idx iv_text = |{ TEXT-e11 } { lv_msg }| ).
            ENDIF.
          CATCH cx_root INTO lx_any.
            add_issue( iv_index = lv_idx iv_text = |{ TEXT-e14 } { err_text( lx_any ) }| ).
        ENDTRY.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD scan.
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA lv_mask  TYPE string.
    DATA lv_word  TYPE string.
    DATA lt_tok   TYPE string_table.
    CONSTANTS lc_word TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/`.

    IF iv_text IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_bad) = dml_words( ).
    APPEND LINES OF other_words( ) TO lt_bad.
    APPEND LINES OF native_words( ) TO lt_bad.

    IF iv_text CS `;`.
      add_issue( iv_index = iv_index iv_text = |; [{ iv_where }]| ).
    ENDIF.

    " literals are blanked out, the rest is scanned
    DATA(lv_norm) = normalize( iv_text ).
    DATA(lv_len) = strlen( lv_norm ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = lv_norm off = lv_i len = 1 ).
      lv_i += 1.
      IF lv_quote IS NOT INITIAL.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ENDIF.
        lv_c = ` `.
      ELSEIF lv_c = `'` OR lv_c = '`'.
        lv_quote = lv_c.
        lv_c = ` `.
      ENDIF.
      lv_mask = lv_mask && lv_c.
    ENDWHILE.
    IF lv_quote IS NOT INITIAL.
      add_issue( iv_index = iv_index iv_text = |{ TEXT-e10 } [{ iv_where }]| ).
    ENDIF.

    " characters that are native SQL, or that could end or hide an ABAP statement
    LOOP AT native_chars( ) INTO DATA(lv_char).
      IF lv_mask CS lv_char.
        add_issue( iv_index = iv_index iv_text = |{ lv_char } [{ iv_where }]| ).
      ENDIF.
    ENDLOOP.
    IF lv_mask CS `@`.
      add_issue( iv_index = iv_index iv_text = |@ [{ iv_where }: { TEXT-e20 }]| ).
    ENDIF.
    IF lv_mask CA `{}`.
      add_issue( iv_index = iv_index iv_text = |\{ \} [{ iv_where }: { TEXT-e21 }]| ).
    ENDIF.

    " whole words only, so UPDKZ or CREATED_BY are not hit
    lv_mask = to_upper( lv_mask ).
    DATA(lv_wlen) = strlen( lv_mask ).
    lv_i = 0.
    WHILE lv_i < lv_wlen.
      lv_c = substring( val = lv_mask off = lv_i len = 1 ).
      lv_i += 1.
      IF lv_c CA lc_word.
        lv_word = lv_word && lv_c.
      ELSE.
        lv_word = lv_word && ` `.
      ENDIF.
    ENDWHILE.
    lv_mask = lv_word.
    SPLIT lv_mask AT space INTO TABLE lt_tok.
    LOOP AT lt_tok INTO DATA(lv_tok) WHERE table_line IS NOT INITIAL.
      IF line_exists( lt_bad[ table_line = lv_tok ] ).
        add_issue( iv_index = iv_index iv_text = |{ lv_tok } [{ iv_where }]| ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_issue.
    IF NOT line_exists( mt_issue[ qidx = iv_index text = iv_text ] ).
      APPEND VALUE ty_issue( qidx = iv_index text = iv_text ) TO mt_issue.
    ENDIF.
  ENDMETHOD.

  METHOD check_syntax.
    " the compiler of this release checks a copy of the statement in memory
    " the copy is never generated, stored or submitted, and nothing is read from the database
    DATA lt_source TYPE string_table.
    DATA lv_msg    TYPE c LENGTH 240.
    DATA lv_word   TYPE c LENGTH 240.
    DATA lv_line   TYPE i.
    DATA lv_prog   TYPE trdir-name.
    DATA ls_dir    TYPE trdir.
    DATA lt_assign TYPE string_table.

    DATA(lv_stmt) = |SELECT FROM { is_prep-from_clause } FIELDS { is_prep-field_list }|.
    IF is_prep-where_cond IS NOT INITIAL.
      lv_stmt = |{ lv_stmt } WHERE { is_prep-where_cond }|.
    ENDIF.
    IF is_prep-group_by IS NOT INITIAL.
      lv_stmt = |{ lv_stmt } GROUP BY { is_prep-group_by }|.
    ENDIF.
    IF is_prep-having_cond IS NOT INITIAL.
      lv_stmt = |{ lv_stmt } HAVING { is_prep-having_cond }|.
    ENDIF.
    IF is_prep-order_by IS NOT INITIAL.
      lv_stmt = |{ lv_stmt } ORDER BY { is_prep-order_by }|.
    ENDIF.
    lv_stmt = lv_stmt && ` INTO TABLE @DATA(lt_chk) UP TO 1 ROWS.`.

    lt_source = VALUE #( ( `REPORT zfi_sql_check.` ) ).
    " each placeholder is declared as a range table typed like the column it names
    LOOP AT it_ph INTO DATA(ls_ph).
      DATA(lv_nr)   = |{ ls_ph-nr WIDTH = 2 ALIGN = RIGHT PAD = '0' }|.
      DATA(lv_type) = type_text( ls_ph-type ).
      APPEND |TYPES ty_l{ lv_nr } TYPE { lv_type }.| TO lt_source.
      APPEND |TYPES ty_r{ lv_nr } TYPE RANGE OF ty_l{ lv_nr }.| TO lt_source.
      APPEND |DATA gt_r{ lv_nr } TYPE ty_r{ lv_nr }.| TO lt_source.
      APPEND |FIELD-SYMBOLS <lt_r{ lv_nr }> TYPE ty_r{ lv_nr }.| TO lt_source.
      APPEND |  ASSIGN gt_r{ lv_nr } TO <lt_r{ lv_nr }>.| TO lt_assign.
    ENDLOOP.
    APPEND `START-OF-SELECTION.` TO lt_source.
    APPEND LINES OF lt_assign TO lt_source.
    APPEND LINES OF split_source( lv_stmt ) TO lt_source.

    lv_prog = `ZFI_SQL_CHECK`.
    ls_dir  = VALUE #( name = lv_prog subc = `1` uccheck = `X` fixpt = `X` ).

    SYNTAX-CHECK FOR lt_source MESSAGE lv_msg LINE lv_line WORD lv_word
                 PROGRAM lv_prog DIRECTORY ENTRY ls_dir.
    IF sy-subrc <> 0.
      DATA(lv_text) = condense( CONV string( lv_msg ) ).
      DATA(lv_bad)  = condense( CONV string( lv_word ) ).
      IF lv_text IS INITIAL.
        lv_text = TEXT-e16.
      ENDIF.
      rv_message = lv_text.
      IF lv_bad IS NOT INITIAL.
        rv_message = |{ lv_text } [{ TEXT-e13 } { lv_bad }]|.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD split_source.
    " source lines stay short; a line is only broken at a blank outside a literal
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA lv_cur   TYPE string.

    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = iv_text off = lv_i len = 1 ).
      lv_i += 1.
      IF lv_quote IS NOT INITIAL.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ENDIF.
      ELSEIF lv_c = `'` OR lv_c = '`'.
        lv_quote = lv_c.
      ENDIF.
      lv_cur = lv_cur && lv_c.
      DATA(lv_cur_len) = strlen( lv_cur ).
      IF lv_quote IS INITIAL AND lv_c = ` ` AND lv_cur_len > 100.
        APPEND |  { lv_cur }| TO rt_lines.
        CLEAR lv_cur.
      ENDIF.
    ENDWHILE.
    IF lv_cur IS NOT INITIAL.
      APPEND |  { lv_cur }| TO rt_lines.
    ENDIF.
  ENDMETHOD.

  METHOD refuse.
    DATA ls_result TYPE ty_result.

    DATA(lt_file) = VALUE string_table( FOR ls_iss1 IN mt_issue WHERE ( qidx = 0 ) ( ls_iss1-text ) ).
    IF lt_file IS NOT INITIAL.
      ls_result-id      = `(file)`.
      ls_result-status  = c_refused.
      ls_result-message = |{ TEXT-e06 } { concat_lines_of( table = lt_file sep = ` / ` ) }|.
      APPEND ls_result TO mt_results.
    ENDIF.

    LOOP AT it_queries INTO DATA(ls_query).
      DATA(lv_idx) = sy-tabix.
      DATA(lt_hit) = VALUE string_table( FOR ls_iss2 IN mt_issue WHERE ( qidx = lv_idx ) ( ls_iss2-text ) ).
      CLEAR ls_result.
      ls_result-id    = ls_query-id.
      ls_result-title = clean( ls_query-title ).
      IF lt_hit IS INITIAL.
        ls_result-status  = c_skipped.
        ls_result-message = TEXT-e07.
      ELSE.
        ls_result-status  = c_refused.
        ls_result-message = |{ TEXT-e06 } { concat_lines_of( table = lt_hit sep = ` / ` ) }|.
      ENDIF.
      APPEND ls_result TO mt_results.
    ENDLOOP.
  ENDMETHOD.

  METHOD dml_words.
    rt_words = VALUE #(
      ( `INSERT` ) ( `UPDATE` ) ( `DELETE` ) ( `MODIFY` ) ( `MERGE` ) ( `UPSERT` ) ( `REPLACE` )
      ( `TRUNCATE` ) ( `DROP` ) ( `CREATE` ) ( `ALTER` ) ( `RENAME` ) ( `GRANT` ) ( `REVOKE` )
      ( `COMMIT` ) ( `ROLLBACK` ) ( `CALL` ) ( `EXEC` ) ( `EXECUTE` ) ( `LOCK` ) ).
  ENDMETHOD.

  METHOD other_words.
    rt_words = VALUE #( ( `INTO` ) ( `WITH` ) ).
  ENDMETHOD.

  METHOD native_words.
    rt_words = VALUE #( ( `LIMIT` ) ( `TOP` ) ).
  ENDMETHOD.

  METHOD native_chars.
    rt_chars = VALUE #( ( `"` ) ( `|` ) ( `:` ) ( `.` ) ).
  ENDMETHOD.

  METHOD agg_functions.
    rt_words = VALUE #( ( `COUNT` ) ( `MAX` ) ( `MIN` ) ( `SUM` ) ( `AVG` ) ).
  ENDMETHOD.

  METHOD strip_lead.
    " leading characters other than # or a letter (byte order mark, blanks) are dropped
    rv_text = iv_text.
    WHILE rv_text IS NOT INITIAL.
      DATA(lv_c) = to_upper( substring( val = rv_text len = 1 ) ).
      IF lv_c = `#` OR lv_c CA sy-abcde.
        EXIT.
      ENDIF.
      rv_text = substring( val = rv_text off = 1 ).
    ENDWHILE.
  ENDMETHOD.

  METHOD build_sql.
    rv_sql = |SELECT { iv_fields } FROM { iv_from }|.
    IF iv_where IS NOT INITIAL.
      rv_sql = |{ rv_sql } WHERE { iv_where }|.
    ENDIF.
    IF iv_group IS NOT INITIAL.
      rv_sql = |{ rv_sql } GROUP BY { iv_group }|.
    ENDIF.
    IF iv_having IS NOT INITIAL.
      rv_sql = |{ rv_sql } HAVING { iv_having }|.
    ENDIF.
    IF iv_order IS NOT INITIAL.
      rv_sql = |{ rv_sql } ORDER BY { iv_order }|.
    ENDIF.
    rv_sql = |{ rv_sql } UP TO { iv_max } ROWS|.
  ENDMETHOD.

  METHOD normalize.
    " src.field -> src~field outside literals
    CONSTANTS lc_word  TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_/`.
    CONSTANTS lc_alpha TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_/`.
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA lv_prev  TYPE string.
    DATA lv_next  TYPE string.

    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = iv_text off = lv_i len = 1 ).
      IF lv_quote IS NOT INITIAL.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ENDIF.
      ELSEIF lv_c = `'` OR lv_c = '`'.
        lv_quote = lv_c.
      ELSEIF lv_c = `.` AND lv_i > 0 AND lv_i < lv_len - 1.
        lv_prev = substring( val = iv_text off = lv_i - 1 len = 1 ).
        lv_next = substring( val = iv_text off = lv_i + 1 len = 1 ).
        IF lv_prev CA lc_word AND lv_next CA lc_alpha.
          lv_c = `~`.
        ENDIF.
      ENDIF.
      rv_text = rv_text && lv_c.
      lv_i += 1.
    ENDWHILE.
    rv_text = shift_left( val = shift_right( val = rv_text ) ).
  ENDMETHOD.

  METHOD mask_literals.
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.

    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = iv_text off = lv_i len = 1 ).
      IF lv_quote IS NOT INITIAL.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ELSE.
          lv_c = `x`.
        ENDIF.
      ELSEIF lv_c = `'` OR lv_c = '`'.
        lv_quote = lv_c.
      ENDIF.
      rv_text = rv_text && lv_c.
      lv_i += 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD split_list.
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA lv_cur   TYPE string.
    DATA lv_item  TYPE string.

    DATA(lv_depth) = 0.
    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = iv_text off = lv_i len = 1 ).
      lv_i += 1.
      IF lv_quote IS NOT INITIAL.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ENDIF.
      ELSEIF lv_c = `'` OR lv_c = '`'.
        lv_quote = lv_c.
      ELSEIF lv_c = `(`.
        lv_depth += 1.
      ELSEIF lv_c = `)`.
        lv_depth -= 1.
      ELSEIF lv_c = `,` AND lv_depth = 0.
        lv_item = shift_left( val = shift_right( val = lv_cur ) ).
        IF lv_item IS NOT INITIAL.
          APPEND lv_item TO rt_items.
        ENDIF.
        CLEAR lv_cur.
        CONTINUE.
      ENDIF.
      lv_cur = lv_cur && lv_c.
    ENDWHILE.
    lv_item = shift_left( val = shift_right( val = lv_cur ) ).
    IF lv_item IS NOT INITIAL.
      APPEND lv_item TO rt_items.
    ENDIF.
  ENDMETHOD.

  METHOD parse_sources.
    " names after FROM / JOIN, optional parameter list, optional AS alias
    DATA lt_raw TYPE string_table.
    DATA lt_tok TYPE string_table.

    DATA(lv_text) = to_upper( mask_literals( iv_text ) ).
    lv_text = replace( val = lv_text sub = `(` with = ` ( ` occ = 0 ).
    lv_text = replace( val = lv_text sub = `)` with = ` ) ` occ = 0 ).
    lv_text = replace( val = lv_text sub = `,` with = ` , ` occ = 0 ).
    SPLIT lv_text AT space INTO TABLE lt_raw.
    LOOP AT lt_raw INTO DATA(lv_raw) WHERE table_line IS NOT INITIAL.
      APPEND lv_raw TO lt_tok.
    ENDLOOP.

    DATA(lv_n) = lines( lt_tok ).
    DATA(lv_i) = 1.
    WHILE lv_i <= lv_n.
      DATA(lv_tok) = lt_tok[ lv_i ].
      lv_i += 1.
      IF lv_tok <> `FROM` AND lv_tok <> `JOIN`.
        CONTINUE.
      ENDIF.
      WHILE VALUE string( lt_tok[ lv_i ] OPTIONAL ) = `(`.
        lv_i += 1.
      ENDWHILE.
      DATA(lv_name) = VALUE string( lt_tok[ lv_i ] OPTIONAL ).
      IF lv_name IS INITIAL OR lv_name = `SELECT`.
        CONTINUE.
      ENDIF.
      lv_i += 1.
      IF VALUE string( lt_tok[ lv_i ] OPTIONAL ) = `(`.
        " CDS parameter list
        DATA(lv_depth) = 0.
        WHILE lv_i <= lv_n.
          CASE lt_tok[ lv_i ].
            WHEN `(`.
              lv_depth += 1.
            WHEN `)`.
              lv_depth -= 1.
          ENDCASE.
          lv_i += 1.
          IF lv_depth = 0.
            EXIT.
          ENDIF.
        ENDWHILE.
      ENDIF.
      DATA(lv_alias) = lv_name.
      IF VALUE string( lt_tok[ lv_i ] OPTIONAL ) = `AS`.
        lv_alias = VALUE string( lt_tok[ lv_i + 1 ] OPTIONAL ).
        lv_i += 2.
      ENDIF.
      APPEND VALUE #( alias = lv_alias name = lv_name ) TO rt_sources.
    ENDWHILE.
  ENDMETHOD.

  METHOD check_auth.
    DATA lv_tab TYPE tabname.
    lv_tab = iv_name.

    SELECT SINGLE tabclass FROM dd02l
      WHERE tabname = @lv_tab AND as4local = 'A'
      INTO @DATA(lv_class).
    IF sy-subrc <> 0.
      " not a DDIC table or view: CDS entity, its DCL applies
      RETURN.
    ENDIF.
    IF lv_class <> 'TRANSP' AND lv_class <> 'CLUSTER' AND lv_class <> 'POOL' AND lv_class <> 'VIEW'.
      RETURN.
    ENDIF.

    AUTHORITY-CHECK OBJECT 'S_TABU_NAM'
      ID 'ACTVT' FIELD '03'
      ID 'TABLE' FIELD lv_tab.
    IF sy-subrc = 0.
      RETURN.
    ENDIF.

    " same fallback as SE16: authorization group via S_TABU_DIS
    SELECT SINGLE cclass FROM tddat WHERE tabname = @lv_tab INTO @DATA(lv_group).
    IF sy-subrc <> 0 OR lv_group IS INITIAL.
      lv_group = '&NC&'.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'S_TABU_DIS'
      ID 'ACTVT'     FIELD '03'
      ID 'DICBERCLS' FIELD lv_group.
    IF sy-subrc <> 0.
      rv_message = |No display authorization for table { lv_tab } (S_TABU_NAM / S_TABU_DIS)|.
    ENDIF.
  ENDMETHOD.

  METHOD get_entity.
    DATA lo_type TYPE REF TO cl_abap_typedescr.

    READ TABLE mt_entity INTO DATA(ls_entity) WITH KEY name = iv_name.
    IF sy-subrc = 0.
      ro_struct = ls_entity-struct.
      RETURN.
    ENDIF.

    cl_abap_typedescr=>describe_by_name(
      EXPORTING  p_name         = iv_name
      RECEIVING  p_descr_ref    = lo_type
      EXCEPTIONS type_not_found = 1
                 OTHERS         = 2 ).
    IF sy-subrc <> 0 OR lo_type IS NOT INSTANCE OF cl_abap_structdescr.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ iv_name } is not a known table, view or CDS entity|.
    ENDIF.
    ro_struct = CAST #( lo_type ).
    APPEND VALUE #( name = iv_name struct = ro_struct ) TO mt_entity.
    add_components( io_struct = ro_struct iv_entity = iv_name iv_suffix = `` ).
  ENDMETHOD.

  METHOD add_components.
    LOOP AT io_struct->get_components( ) INTO DATA(ls_comp).
      IF ls_comp-as_include = abap_true.
        IF ls_comp-type IS INSTANCE OF cl_abap_structdescr.
          add_components( io_struct = CAST #( ls_comp-type )
                          iv_entity = iv_entity
                          iv_suffix = iv_suffix && ls_comp-suffix ).
        ENDIF.
      ELSE.
        DATA(lv_name) = ls_comp-name && iv_suffix.
        IF NOT line_exists( mt_comp[ entity = iv_entity name = lv_name ] ).
          APPEND VALUE #( entity = iv_entity name = lv_name type = ls_comp-type ) TO mt_comp.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD field_type.
    DATA lo_type TYPE REF TO cl_abap_typedescr.

    get_entity( iv_entity ).
    READ TABLE mt_comp INTO DATA(ls_comp) WITH KEY entity = iv_entity name = iv_field.
    IF sy-subrc = 0.
      ro_type = ls_comp-type.
      RETURN.
    ENDIF.

    " fallback: DDIC field TABLE-FIELD
    DATA(lv_name) = |{ iv_entity }-{ iv_field }|.
    cl_abap_typedescr=>describe_by_name(
      EXPORTING  p_name         = lv_name
      RECEIVING  p_descr_ref    = lo_type
      EXCEPTIONS type_not_found = 1
                 OTHERS         = 2 ).
    IF sy-subrc = 0 AND lo_type IS INSTANCE OF cl_abap_datadescr.
      ro_type = CAST #( lo_type ).
    ENDIF.
  ENDMETHOD.

  METHOD resolve_field.
    DATA lv_alias TYPE string.
    DATA lv_hits  TYPE i.
    DATA ls_src   TYPE ty_source.

    CLEAR: ev_expr, eo_type.
    IF iv_src IS NOT INITIAL.
      READ TABLE it_sources INTO ls_src WITH KEY alias = iv_src.
      IF sy-subrc <> 0.
        READ TABLE it_sources INTO ls_src WITH KEY name = iv_src.
      ENDIF.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |Unknown source "{ iv_src }" in #FIELDS|.
      ENDIF.
      eo_type = field_type( iv_entity = ls_src-name iv_field = iv_field ).
      IF eo_type IS NOT BOUND.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |Field { iv_field } not found in { ls_src-name }|.
      ENDIF.
      ev_expr = |{ ls_src-alias }~{ iv_field }|.
    ELSE.
      LOOP AT it_sources INTO ls_src.
        DATA(lo_type) = field_type( iv_entity = ls_src-name iv_field = iv_field ).
        IF lo_type IS BOUND.
          lv_hits += 1.
          eo_type  = lo_type.
          lv_alias = ls_src-alias.
        ENDIF.
      ENDLOOP.
      CASE lv_hits.
        WHEN 0.
          RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |Field { iv_field } not found in any source|.
        WHEN 1.
          IF lines( it_sources ) > 1.
            ev_expr = |{ lv_alias }~{ iv_field }|.
          ELSE.
            ev_expr = iv_field.
          ENDIF.
        WHEN OTHERS.
          RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |Field { iv_field } is ambiguous, prefix it with src~|.
      ENDCASE.
    ENDIF.
  ENDMETHOD.

  METHOD parse_item.
    DATA lv_fn    TYPE string.
    DATA lv_dist  TYPE string.
    DATA lv_arg   TYPE string.
    DATA lv_alias TYPE string.
    DATA lv_src   TYPE string.
    DATA lv_fld   TYPE string.
    DATA lv_expr  TYPE string.
    DATA lo_type  TYPE REF TO cl_abap_datadescr.
    DATA ls_col   TYPE ty_col.

    DATA(lv_item) = condense( val = to_upper( iv_item ) ).

    DATA(lv_funcs) = concat_lines_of( table = agg_functions( ) sep = `|` ).
    DATA(lv_pattern) = `^(` && lv_funcs && `)\s*\(\s*(DISTINCT\s+)?(.*?)\s*\)(?:\s+AS\s+(\S+))?$`.
    FIND PCRE lv_pattern IN lv_item SUBMATCHES lv_fn lv_dist lv_arg lv_alias.
    IF sy-subrc = 0.
      IF lv_alias IS INITIAL.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |Aggregate "{ iv_item }" needs an alias (... AS name)|.
      ENDIF.
      ls_col-is_agg = abap_true.
      IF lv_arg = `*`.
        IF lv_fn <> `COUNT`.
          RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ lv_fn }( * ) is not valid|.
        ENDIF.
        ls_col-expr = `COUNT(*)`.
        ls_col-type = cl_abap_elemdescr=>get_int8( ).
      ELSE.
        IF lv_arg CS `~`.
          SPLIT lv_arg AT `~` INTO lv_src lv_fld.
        ELSE.
          lv_fld = lv_arg.
        ENDIF.
        resolve_field( EXPORTING iv_src     = lv_src
                                 iv_field   = lv_fld
                                 it_sources = it_sources
                       IMPORTING ev_expr    = lv_expr
                                 eo_type    = lo_type ).
        ls_col-expr = |{ lv_fn }( { lv_dist }{ lv_expr } )|.
        CASE lv_fn.
          WHEN `COUNT`.
            ls_col-type = cl_abap_elemdescr=>get_int8( ).
          WHEN `SUM`.
            IF lo_type->type_kind = cl_abap_typedescr=>typekind_int1
            OR lo_type->type_kind = cl_abap_typedescr=>typekind_int2.
              ls_col-type = cl_abap_elemdescr=>get_i( ).
            ELSE.
              ls_col-type = lo_type.
            ENDIF.
          WHEN `AVG`.
            ls_col-type = cl_abap_elemdescr=>get_f( ).
          WHEN OTHERS.
            ls_col-type = lo_type.
        ENDCASE.
      ENDIF.
    ELSE.
      FIND PCRE `^(?:([A-Z0-9_/]+)~)?([A-Z0-9_/]+)(?:\s+AS\s+([A-Z0-9_/]+))?$`
           IN lv_item SUBMATCHES lv_src lv_fld lv_alias.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE lcx_error
          EXPORTING iv_text = |Unsupported select item "{ iv_item }": use src~field [AS alias] or COUNT/MAX/MIN/SUM/AVG( ... ) AS alias|.
      ENDIF.
      resolve_field( EXPORTING iv_src     = lv_src
                               iv_field   = lv_fld
                               it_sources = it_sources
                     IMPORTING ev_expr    = lv_expr
                               eo_type    = lo_type ).
      ls_col-expr = lv_expr.
      ls_col-type = lo_type.
      IF lv_alias IS INITIAL.
        lv_alias = lv_fld.
      ENDIF.
    ENDIF.

    ls_col-name = unique_name( iv_wanted = lv_alias it_cols = ct_cols ).
    APPEND ls_col TO ct_cols.
  ENDMETHOD.

  METHOD unique_name.
    rv_name = replace( val = to_upper( iv_wanted ) sub = `/` with = `` occ = 0 ).
    IF strlen( rv_name ) > 27.
      rv_name = substring( val = rv_name len = 27 ).
    ENDIF.
    DATA(lv_base) = rv_name.
    DATA(lv_n) = 1.
    WHILE line_exists( it_cols[ name = rv_name ] ).
      lv_n += 1.
      rv_name = |{ lv_base }_{ lv_n }|.
    ENDWHILE.
  ENDMETHOD.

  METHOD format_value.
    DATA lv_date TYPE d.
    DATA lv_time TYPE t.
    DATA lv_utc  TYPE utclong.

    DATA(lo_type) = cl_abap_typedescr=>describe_by_data( iv_value ).
    CASE lo_type->type_kind.
      WHEN cl_abap_typedescr=>typekind_date.
        lv_date = iv_value.
        IF lv_date IS INITIAL.
          rv_text = ``.
        ELSE.
          rv_text = |{ lv_date DATE = ISO }|.
        ENDIF.
      WHEN cl_abap_typedescr=>typekind_time.
        lv_time = iv_value.
        rv_text = |{ lv_time TIME = ISO }|.
      WHEN cl_abap_typedescr=>typekind_utclong.
        lv_utc = iv_value.
        rv_text = |{ lv_utc TIMESTAMP = ISO }|.
      WHEN OTHERS.
        rv_text = |{ iv_value }|.
    ENDCASE.
    rv_text = clean( rv_text ).
  ENDMETHOD.

  METHOD clean.
    DATA(lv_cr) = substring( val = cl_abap_char_utilities=>cr_lf len = 1 ).
    rv_text = replace( val = iv_text sub = cl_abap_char_utilities=>horizontal_tab with = ` ` occ = 0 ).
    rv_text = replace( val = rv_text sub = cl_abap_char_utilities=>newline with = ` ` occ = 0 ).
    rv_text = replace( val = rv_text sub = lv_cr with = ` ` occ = 0 ).
  ENDMETHOD.

  METHOD err_text.
    DATA(lx_prev) = ix_error->previous.
    rv_text = ix_error->get_text( ).
    IF ix_error IS NOT INSTANCE OF lcx_error.
      DATA(lv_class) = replace( val = cl_abap_classdescr=>get_class_name( ix_error ) sub = `\CLASS=` with = `` ).
      rv_text = |{ lv_class }: { rv_text }|.
    ENDIF.
    WHILE lx_prev IS BOUND.
      rv_text = |{ rv_text } / { lx_prev->get_text( ) }|.
      lx_prev = lx_prev->previous.
    ENDWHILE.
    rv_text = clean( rv_text ).
  ENDMETHOD.

  METHOD build_file.
    DATA lt_vals TYPE string_table.
    DATA lv_out  TYPE string.
    DATA lv_val  TYPE string.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row>  TYPE any.
    FIELD-SYMBOLS <lv_val>  TYPE any.

    DATA(lv_tab) = cl_abap_char_utilities=>horizontal_tab.

    lv_out = |#ZFI_SQL_RUNNER{ lv_tab }SYSTEM={ sy-sysid }{ lv_tab }CLIENT={ sy-mandt }{ lv_tab }USER={ sy-uname }| &&
             |{ lv_tab }RUN={ sy-datum DATE = ISO }T{ sy-uzeit TIME = ISO }{ lv_tab }INPUT={ iv_input }| &&
             |{ lv_tab }QUERIES={ lines( mt_results ) }|.
    APPEND lv_out TO rt_lines.
    APPEND INITIAL LINE TO rt_lines.

    LOOP AT mt_results INTO DATA(ls_result).
      lv_out = |#QUERY{ lv_tab }{ ls_result-id }{ lv_tab }{ ls_result-title }{ lv_tab }STATUS={ ls_result-status }| &&
               |{ lv_tab }ROWS={ ls_result-rows }{ lv_tab }MS={ ls_result-ms }{ lv_tab }MSG={ ls_result-message }| &&
               |{ lv_tab }SQL={ ls_result-sql }|.
      APPEND lv_out TO rt_lines.

      IF ls_result-status = c_ok AND ls_result-result_ref IS BOUND.
        lv_out = concat_lines_of( table = ls_result-columns sep = lv_tab ).
        APPEND lv_out TO rt_lines.
        ASSIGN ls_result-result_ref->* TO <lt_data>.
        LOOP AT <lt_data> ASSIGNING <ls_row>.
          CLEAR lt_vals.
          LOOP AT ls_result-columns INTO DATA(lv_col).
            ASSIGN COMPONENT lv_col OF STRUCTURE <ls_row> TO <lv_val>.
            IF sy-subrc = 0.
              lv_val = format_value( <lv_val> ).
            ELSE.
              CLEAR lv_val.
            ENDIF.
            APPEND lv_val TO lt_vals.
          ENDLOOP.
          lv_out = concat_lines_of( table = lt_vals sep = lv_tab ).
          APPEND lv_out TO rt_lines.
        ENDLOOP.
      ENDIF.
      lv_out = |#END{ lv_tab }{ ls_result-id }|.
      APPEND lv_out TO rt_lines.
      APPEND INITIAL LINE TO rt_lines.
    ENDLOOP.
  ENDMETHOD.

  METHOD download.
    DATA(lv_ok) = write_file( iv_file = iv_file it_lines = build_file( iv_input ) ).
    IF lv_ok = abap_true.
      rv_message = |{ TEXT-m01 } { iv_file }|.
    ELSE.
      rv_message = |{ TEXT-e02 } { iv_file }|.
    ENDIF.
  ENDMETHOD.

  METHOD write_file.
    DATA(lt_lines) = it_lines.
    cl_gui_frontend_services=>gui_download(
      EXPORTING  filename = iv_file
                 filetype = `ASC`
                 codepage = `4110`
      CHANGING   data_tab = lt_lines
      EXCEPTIONS OTHERS   = 1 ).
    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD upload.
    cl_gui_frontend_services=>gui_upload(
      EXPORTING  filename = iv_file
                 filetype = 'ASC'
                 codepage = '4110'
      CHANGING   data_tab = rt_lines
      EXCEPTIONS OTHERS   = 1 ).
    IF sy-subrc <> 0.
      CLEAR rt_lines.
    ENDIF.
  ENDMETHOD.

  METHOD f4_open.
    DATA lt_files  TYPE filetable.
    DATA lv_rc     TYPE i.
    DATA lv_action TYPE i.

    cl_gui_frontend_services=>file_open_dialog(
      EXPORTING  window_title      = 'ZFI_SQL_RUNNER'
                 default_extension = 'txt'
                 file_filter       = 'Text files (*.txt)|*.txt|All files (*.*)|*.*'
                 multiselection    = abap_false
      CHANGING   file_table        = lt_files
                 rc                = lv_rc
                 user_action       = lv_action
      EXCEPTIONS OTHERS            = 1 ).
    IF sy-subrc = 0 AND lv_action = cl_gui_frontend_services=>action_ok AND lt_files IS NOT INITIAL.
      rv_file = lt_files[ 1 ]-filename.
    ENDIF.
  ENDMETHOD.

  METHOD f4_save.
    DATA lv_name   TYPE string.
    DATA lv_path   TYPE string.
    DATA lv_action TYPE i.

    DATA(lv_default) = COND string( WHEN iv_name IS NOT INITIAL THEN iv_name
                                    ELSE |zfi_sql_runner_{ sy-sysid }_{ sy-datum }.txt| ).
    cl_gui_frontend_services=>file_save_dialog(
      EXPORTING  window_title      = 'ZFI_SQL_RUNNER'
                 default_extension = 'txt'
                 default_file_name = lv_default
                 file_filter       = 'Text files (*.txt)|*.txt|All files (*.*)|*.*'
      CHANGING   filename          = lv_name
                 path              = lv_path
                 fullpath          = rv_file
                 user_action       = lv_action
      EXCEPTIONS OTHERS            = 1 ).
    IF sy-subrc <> 0 OR lv_action <> cl_gui_frontend_services=>action_ok.
      CLEAR rv_file.
    ENDIF.
  ENDMETHOD.

  METHOD chunks.
    DATA lv_part TYPE string.
    DATA(lv_rest) = iv_text.
    WHILE lv_rest IS NOT INITIAL.
      DATA(lv_len) = nmin( val1 = iv_width val2 = strlen( lv_rest ) ).
      lv_part = substring( val = lv_rest len = lv_len ).
      APPEND lv_part TO rt_chunks.
      lv_rest = substring( val = lv_rest off = lv_len ).
    ENDWHILE.
  ENDMETHOD.

  METHOD show_result.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.

    READ TABLE mt_results INTO DATA(ls_result) INDEX iv_index.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF ls_result-status <> c_ok OR ls_result-result_ref IS NOT BOUND.
      MESSAGE |{ ls_result-id }: { ls_result-message }| TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    ASSIGN ls_result-result_ref->* TO <lt_data>.

    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_salv)
                                CHANGING  t_table      = <lt_data> ).
        lo_salv->get_functions( )->set_all( abap_true ).
        lo_salv->get_display_settings( )->set_list_header( CONV #( |{ ls_result-id } { ls_result-title }| ) ).
        DATA(lo_columns) = lo_salv->get_columns( ).
        lo_columns->set_optimize( abap_true ).
        LOOP AT ls_result-columns INTO DATA(lv_col).
          TRY.
              DATA(lo_col) = lo_columns->get_column( CONV #( lv_col ) ).
              IF lo_col->get_long_text( ) IS INITIAL.
                lo_col->set_long_text( CONV #( lv_col ) ).
                lo_col->set_medium_text( CONV #( lv_col ) ).
                lo_col->set_short_text( CONV #( lv_col ) ).
              ENDIF.
            CATCH cx_salv_not_found.
              CONTINUE.
          ENDTRY.
        ENDLOOP.
        lo_salv->display( ).
      CATCH cx_salv_msg INTO DATA(lx_salv).
        MESSAGE lx_salv TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.


  METHOD add_line.
    DATA(lv_n) = lines( ct_list ).
    IF lv_n = 0.
      APPEND iv_new TO ct_list.
    ELSE.
      READ TABLE ct_list ASSIGNING FIELD-SYMBOL(<lv_last>) INDEX lv_n.
      <lv_last> = add_text( iv_old = <lv_last> iv_new = iv_new ).
    ENDIF.
  ENDMETHOD.

  METHOD extract_ph.
    " {Qnn.COLUMN} is only accepted as <field> IN {Qnn.COLUMN}, outside literals;
    " the SQL text gets @<LT_Rnn> (a range table filled at run time), the scan text a blank
    CONSTANTS lc_name TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_`.
    CONSTANTS lc_end  TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/`.
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA lv_inner TYPE string.
    DATA lv_step  TYPE string.
    DATA lv_col   TYPE string.
    DATA lv_extra TYPE string.
    DATA lv_ok    TYPE abap_bool.
    DATA lt_tok   TYPE string_table.

    CLEAR: ev_scan, ev_sql.
    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = iv_text off = lv_i len = 1 ).
      IF lv_quote IS NOT INITIAL.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ENDIF.
      ELSEIF lv_c = `'` OR lv_c = '`'.
        lv_quote = lv_c.
      ELSEIF lv_c = `}`.
        add_issue( iv_index = iv_index iv_text = |\} [{ iv_where }: { TEXT-e21 }]| ).
        lv_c = ` `.
      ELSEIF lv_c = `{`.
        DATA(lv_close) = find( val = iv_text sub = `}` off = lv_i ).
        IF lv_close < 0.
          add_issue( iv_index = iv_index iv_text = |\{ [{ iv_where }: { TEXT-e21 }]| ).
          ev_scan = ev_scan && ` `.
          ev_sql  = ev_sql && ` `.
          lv_i += 1.
          CONTINUE.
        ENDIF.
        DATA(lv_ilen) = lv_close - lv_i - 1.
        lv_inner = substring( val = iv_text off = lv_i + 1 len = lv_ilen ).
        lv_i = lv_close + 1.
        lv_inner = to_upper( condense( val = lv_inner from = ` ` to = `` ) ).
        CLEAR: lv_step, lv_col, lv_extra.
        SPLIT lv_inner AT `.` INTO lv_step lv_col lv_extra.
        lv_ok = xsdbool( lv_step IS NOT INITIAL AND lv_col IS NOT INITIAL AND lv_extra IS INITIAL
                         AND lv_step CO lc_name AND lv_col CO lc_name ).
        " the placeholder must follow <field> IN
        DATA(lv_before) = to_upper( shift_right( val = ev_sql ) ).
        DATA(lv_blen) = strlen( lv_before ).
        IF lv_ok = abap_true AND lv_blen > 3.
          DATA(lv_in) = substring( val = lv_before off = lv_blen - 3 ).
          IF lv_in <> ` IN`.
            lv_ok = abap_false.
          ELSE.
            DATA(lv_field) = substring( val = lv_before len = lv_blen - 3 ).
            CLEAR lt_tok.
            SPLIT lv_field AT space INTO TABLE lt_tok.
            DELETE lt_tok WHERE table_line IS INITIAL.
            DATA(lv_ntok) = lines( lt_tok ).
            DATA(lv_last) = VALUE string( lt_tok[ lv_ntok ] OPTIONAL ).
            DATA(lv_llen) = strlen( lv_last ).
            IF lv_llen = 0 OR lv_last = `NOT` OR lv_last = `WHERE` OR lv_last = `AND` OR lv_last = `OR`.
              lv_ok = abap_false.
            ELSE.
              DATA(lv_lastc) = substring( val = lv_last off = lv_llen - 1 len = 1 ).
              IF lv_lastc NA lc_end.
                lv_ok = abap_false.
              ENDIF.
            ENDIF.
          ENDIF.
        ELSE.
          lv_ok = abap_false.
        ENDIF.
        IF lv_ok = abap_true.
          DATA(lv_nr) = lines( ct_ph ) + 1.
          IF lv_nr > c_max_ph.
            add_issue( iv_index = iv_index iv_text = |{ TEXT-e22 } { c_max_ph } [{ iv_where }]| ).
          ENDIF.
          DATA(lv_host) = |<LT_R{ lv_nr WIDTH = 2 ALIGN = RIGHT PAD = '0' }>|.
          APPEND VALUE ty_ph( nr = lv_nr step = lv_step column = lv_col host = lv_host ) TO ct_ph.
          ev_sql  = |{ ev_sql }@{ lv_host }|.
          ev_scan = ev_scan && ` `.
        ELSE.
          add_issue( iv_index = iv_index iv_text = |\{{ lv_inner }\} [{ iv_where }: { TEXT-e21 }]| ).
          ev_sql  = ev_sql && ` `.
          ev_scan = ev_scan && ` `.
        ENDIF.
        CONTINUE.
      ENDIF.
      ev_scan = ev_scan && lv_c.
      ev_sql  = ev_sql && lv_c.
      lv_i += 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD split_target.
    " "<text> -> <id>": the last -> starts the target
    DATA lv_off TYPE i.

    CLEAR: ev_head, ev_target, ev_arrow.
    FIND ALL OCCURRENCES OF `->` IN iv_text MATCH OFFSET lv_off.
    IF sy-subrc = 0.
      ev_arrow  = abap_true.
      ev_head   = substring( val = iv_text len = lv_off ).
      ev_target = substring( val = iv_text off = lv_off + 2 ).
      ev_target = to_upper( condense( ev_target ) ).
    ELSE.
      ev_head = iv_text.
    ENDIF.
    ev_head = condense( ev_head ).
  ENDMETHOD.

  METHOD parse_expect.
    " ROWS <op> <n> [-> <id>], op is = <> > >= < <=
    DATA lv_head  TYPE string.
    DATA lv_arrow TYPE abap_bool.
    DATA lv_num   TYPE string.

    rs_expect-text = condense( iv_text ).
    split_target( EXPORTING iv_text   = iv_text
                  IMPORTING ev_head   = lv_head
                            ev_target = rs_expect-target
                            ev_arrow  = lv_arrow ).
    DATA(lv_rule) = to_upper( condense( val = lv_head from = ` ` to = `` ) ).
    DATA(lv_len) = strlen( lv_rule ).
    IF lv_len > 5.
      DATA(lv_word) = substring( val = lv_rule len = 4 ).
      DATA(lv_two)  = substring( val = lv_rule off = 4 len = 2 ).
      DATA(lv_one)  = substring( val = lv_rule off = 4 len = 1 ).
      IF lv_word = `ROWS`.
        IF lv_two = `>=` OR lv_two = `<=` OR lv_two = `<>`.
          rs_expect-op = lv_two.
          lv_num = substring( val = lv_rule off = 6 ).
        ELSEIF lv_one = `=` OR lv_one = `>` OR lv_one = `<`.
          rs_expect-op = lv_one.
          lv_num = substring( val = lv_rule off = 5 ).
        ENDIF.
      ENDIF.
    ENDIF.
    DATA(lv_nlen) = strlen( lv_num ).
    IF rs_expect-op IS INITIAL OR lv_nlen = 0 OR lv_nlen > 9 OR lv_num CN `0123456789`.
      rs_expect-error = |#{ c_tag_expect } "{ rs_expect-text }": { TEXT-e23 }|.
      RETURN.
    ENDIF.
    rs_expect-num = lv_num.
    IF lv_arrow = abap_true.
      DATA(lv_named) = is_name( rs_expect-target ).
      IF lv_named = abap_false.
        rs_expect-error = |#{ c_tag_expect } "{ rs_expect-text }": { TEXT-e24 }|.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD expect_met.
    CASE is_expect-op.
      WHEN `=`.
        rv_met = xsdbool( iv_rows = is_expect-num ).
      WHEN `<>`.
        rv_met = xsdbool( iv_rows <> is_expect-num ).
      WHEN `>`.
        rv_met = xsdbool( iv_rows > is_expect-num ).
      WHEN `>=`.
        rv_met = xsdbool( iv_rows >= is_expect-num ).
      WHEN `<`.
        rv_met = xsdbool( iv_rows < is_expect-num ).
      WHEN `<=`.
        rv_met = xsdbool( iv_rows <= is_expect-num ).
    ENDCASE.
  ENDMETHOD.

  METHOD is_name.
    CONSTANTS lc_name TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_`.
    rv_ok = xsdbool( iv_text IS NOT INITIAL AND iv_text CO lc_name ).
  ENDMETHOD.

  METHOD id_list.
    DATA lt_raw TYPE string_table.

    DATA(lv_text) = to_upper( replace( val = iv_text sub = `,` with = ` ` occ = 0 ) ).
    SPLIT lv_text AT space INTO TABLE lt_raw.
    LOOP AT lt_raw INTO DATA(lv_id) WHERE table_line IS NOT INITIAL.
      IF NOT line_exists( rt_ids[ table_line = lv_id ] ).
        APPEND lv_id TO rt_ids.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_drill.
    DATA lv_head   TYPE string.
    DATA lv_target TYPE string.
    DATA lv_arrow  TYPE abap_bool.
    DATA lv_gap    TYPE string.
    DATA ls_answer TYPE ty_answer.

    DATA(lv_id_ok) = is_name( cs_info-id ).
    IF lv_id_ok = abap_false.
      add_issue( iv_index = iv_index iv_text = |#{ c_tag_id } "{ is_query-id }": { TEXT-e25 }| ).
    ENDIF.

    " #USES and the placeholders must match one to one
    cs_info-uses = id_list( is_query-uses ).
    LOOP AT cs_info-uses INTO DATA(lv_use).
      DATA(lv_use_ok) = is_name( lv_use ).
      IF lv_use_ok = abap_false.
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_uses } "{ lv_use }": { TEXT-e25 }| ).
      ELSEIF NOT line_exists( cs_info-phs[ step = lv_use ] ).
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_uses } { lv_use }: { TEXT-e26 }| ).
      ENDIF.
    ENDLOOP.
    LOOP AT cs_info-phs INTO DATA(ls_ph).
      IF NOT line_exists( cs_info-uses[ table_line = ls_ph-step ] ).
        add_issue( iv_index = iv_index iv_text = |\{{ ls_ph-step }.{ ls_ph-column }\}: { TEXT-e27 } #{ c_tag_uses }| ).
      ENDIF.
    ENDLOOP.

    IF is_query-expect IS NOT INITIAL.
      cs_info-expect = parse_expect( is_query-expect ).
      IF cs_info-expect-error IS NOT INITIAL.
        add_issue( iv_index = iv_index iv_text = cs_info-expect-error ).
      ENDIF.
    ENDIF.

    " #ANSWER <letter> <text> [-> <id>]
    LOOP AT is_query-answers INTO DATA(lv_raw).
      CLEAR: ls_answer, lv_head, lv_target, lv_arrow, lv_gap.
      DATA(lv_text) = condense( lv_raw ).
      DATA(lv_tlen) = strlen( lv_text ).
      IF lv_tlen > 2.
        ls_answer-letter = to_upper( substring( val = lv_text len = 1 ) ).
        lv_gap = substring( val = lv_text off = 1 len = 1 ).
        DATA(lv_rest) = substring( val = lv_text off = 2 ).
        split_target( EXPORTING iv_text   = lv_rest
                      IMPORTING ev_head   = lv_head
                                ev_target = lv_target
                                ev_arrow  = lv_arrow ).
      ENDIF.
      IF lv_tlen < 3 OR ls_answer-letter CN c_letters OR lv_gap <> ` ` OR lv_head IS INITIAL.
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_answer } "{ lv_text }": { TEXT-e28 }| ).
        CONTINUE.
      ENDIF.
      IF lv_arrow = abap_true.
        DATA(lv_target_ok) = is_name( lv_target ).
        IF lv_target_ok = abap_false.
          add_issue( iv_index = iv_index iv_text = |#{ c_tag_answer } { ls_answer-letter }: { TEXT-e24 }| ).
          CONTINUE.
        ENDIF.
      ENDIF.
      IF line_exists( cs_info-answers[ letter = ls_answer-letter ] ).
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_answer } { ls_answer-letter }: { TEXT-e29 }| ).
        CONTINUE.
      ENDIF.
      ls_answer-text   = lv_head.
      ls_answer-target = lv_target.
      APPEND ls_answer TO cs_info-answers.
    ENDLOOP.

    " #CHECK is guidance shown on the grid; #ANSWER lines are the branches that Next offers,
    " so either may stand without the other

    " #CONCLUDE <letter> <text>, only for an answer that ends the path
    LOOP AT is_query-concludes INTO lv_raw.
      lv_text = condense( lv_raw ).
      lv_tlen = strlen( lv_text ).
      DATA(lv_letter) = COND string( WHEN lv_tlen > 2 THEN to_upper( substring( val = lv_text len = 1 ) ) ).
      lv_gap = COND string( WHEN lv_tlen > 2 THEN substring( val = lv_text off = 1 len = 1 ) ).
      READ TABLE cs_info-answers ASSIGNING FIELD-SYMBOL(<ls_answer>) WITH KEY letter = lv_letter.
      IF sy-subrc <> 0 OR lv_tlen < 3 OR lv_gap <> ` `.
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_conclude } "{ lv_text }": { TEXT-e32 }| ).
        CONTINUE.
      ENDIF.
      IF <ls_answer>-target IS NOT INITIAL.
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_conclude } { lv_letter }: { TEXT-e33 }| ).
      ELSEIF <ls_answer>-conclude IS NOT INITIAL.
        add_issue( iv_index = iv_index iv_text = |#{ c_tag_conclude } { lv_letter }: { TEXT-e34 }| ).
      ELSE.
        <ls_answer>-conclude = condense( substring( val = lv_text off = 2 ) ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_graph.
    " edges come from #ANSWER and #EXPECT targets
    CLEAR mt_edge.
    LOOP AT mt_dinfo INTO DATA(ls_info).
      DATA(lv_idx) = sy-tabix.
      DATA(lv_same) = REDUCE i( INIT n = 0 FOR ls_other IN mt_dinfo WHERE ( id = ls_info-id ) NEXT n = n + 1 ).
      IF lv_same > 1.
        add_issue( iv_index = lv_idx iv_text = |#{ c_tag_id } { ls_info-id }: { TEXT-e35 }| ).
      ENDIF.
      LOOP AT ls_info-answers INTO DATA(ls_answer) WHERE target IS NOT INITIAL.
        add_edge( iv_index = lv_idx iv_from = ls_info-id iv_to = ls_answer-target
                  iv_tag = |#{ c_tag_answer } { ls_answer-letter }| ).
      ENDLOOP.
      IF ls_info-expect-target IS NOT INITIAL AND ls_info-expect-error IS INITIAL.
        add_edge( iv_index = lv_idx iv_from = ls_info-id iv_to = ls_info-expect-target
                  iv_tag = |#{ c_tag_expect }| ).
      ENDIF.
    ENDLOOP.
    " a step without #ANSWER goes on to the next step in the file when Next is pressed
    " (unless its #EXPECT target applies), so that is an edge as well
    DATA(lv_steps) = lines( mt_dinfo ).
    LOOP AT mt_dinfo INTO ls_info.
      lv_idx = sy-tabix.
      IF ls_info-answers IS NOT INITIAL OR lv_idx >= lv_steps.
        CONTINUE.
      ENDIF.
      DATA(lv_follow) = lv_idx + 1.
      READ TABLE mt_dinfo INTO DATA(ls_follow) INDEX lv_follow.
      IF sy-subrc = 0 AND ls_follow-id IS NOT INITIAL AND ls_follow-id <> ls_info-id.
        APPEND VALUE ty_edge( src_id = ls_info-id dst_id = ls_follow-id ) TO mt_edge.
      ENDIF.
    ENDLOOP.

    LOOP AT mt_dinfo INTO ls_info.
      lv_idx = sy-tabix.
      DATA(lv_loop) = reaches( iv_from = ls_info-id iv_to = ls_info-id ).
      IF lv_loop = abap_true.
        add_issue( iv_index = lv_idx iv_text = |{ ls_info-id }: { TEXT-e38 }| ).
      ENDIF.
      LOOP AT ls_info-uses INTO DATA(lv_use).
        IF NOT line_exists( mt_dinfo[ id = lv_use ] ).
          add_issue( iv_index = lv_idx iv_text = |#{ c_tag_uses } { lv_use }: { TEXT-e36 }| ).
        ELSEIF lv_use = ls_info-id.
          add_issue( iv_index = lv_idx iv_text = |#{ c_tag_uses } { lv_use }: { TEXT-e39 }| ).
        ELSE.
          DATA(lv_anc) = reaches( iv_from = lv_use iv_to = ls_info-id ).
          IF lv_anc = abap_false.
            add_issue( iv_index = lv_idx iv_text = |#{ c_tag_uses } { lv_use }: { TEXT-e40 } { ls_info-id }| ).
          ENDIF.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_edge.
    IF NOT line_exists( mt_dinfo[ id = iv_to ] ).
      add_issue( iv_index = iv_index iv_text = |{ iv_tag } -> { iv_to }: { TEXT-e36 }| ).
    ELSEIF iv_to = iv_from.
      add_issue( iv_index = iv_index iv_text = |{ iv_tag } -> { iv_to }: { TEXT-e37 }| ).
    ELSE.
      APPEND VALUE ty_edge( src_id = iv_from dst_id = iv_to ) TO mt_edge.
    ENDIF.
  ENDMETHOD.

  METHOD reaches.
    " breadth-first walk along the edges from iv_from
    DATA lt_queue TYPE string_table.
    DATA lt_seen  TYPE tt_seen.

    APPEND iv_from TO lt_queue.
    DATA(lv_pos) = 1.
    DATA(lv_n) = 1.
    WHILE lv_pos <= lv_n.
      READ TABLE lt_queue INTO DATA(lv_cur) INDEX lv_pos.
      lv_pos += 1.
      LOOP AT mt_edge INTO DATA(ls_edge) WHERE src_id = lv_cur.
        IF ls_edge-dst_id = iv_to.
          rv_yes = abap_true.
          RETURN.
        ENDIF.
        INSERT ls_edge-dst_id INTO TABLE lt_seen.
        IF sy-subrc = 0.
          APPEND ls_edge-dst_id TO lt_queue.
        ENDIF.
      ENDLOOP.
      lv_n = lines( lt_queue ).
    ENDWHILE.
  ENDMETHOD.

  METHOD type_text.
    " ABAP type text for a generated declaration; empty if the type cannot be used
    DATA lo_elem TYPE REF TO cl_abap_elemdescr.

    IF io_type IS NOT INSTANCE OF cl_abap_elemdescr.
      RETURN.
    ENDIF.
    lo_elem = CAST #( io_type ).
    DATA(lv_ddic) = lo_elem->is_ddic_type( ).
    DATA(lv_name) = lo_elem->get_relative_name( ).
    IF lv_ddic = abap_true AND lv_name IS NOT INITIAL.
      rv_text = lv_name.
      RETURN.
    ENDIF.
    DATA(lv_len)   = lo_elem->length.
    DATA(lv_dec)   = lo_elem->decimals.
    DATA(lv_chars) = lv_len / cl_abap_char_utilities=>charsize.
    CASE lo_elem->type_kind.
      WHEN cl_abap_typedescr=>typekind_char.
        rv_text = |c LENGTH { lv_chars }|.
      WHEN cl_abap_typedescr=>typekind_num.
        rv_text = |n LENGTH { lv_chars }|.
      WHEN cl_abap_typedescr=>typekind_date.
        rv_text = `d`.
      WHEN cl_abap_typedescr=>typekind_time.
        rv_text = `t`.
      WHEN cl_abap_typedescr=>typekind_int.
        rv_text = `i`.
      WHEN cl_abap_typedescr=>typekind_int1.
        rv_text = `int1`.
      WHEN cl_abap_typedescr=>typekind_int2.
        rv_text = `int2`.
      WHEN cl_abap_typedescr=>typekind_int8.
        rv_text = `int8`.
      WHEN cl_abap_typedescr=>typekind_float.
        rv_text = `f`.
      WHEN cl_abap_typedescr=>typekind_packed.
        rv_text = |p LENGTH { lv_len } DECIMALS { lv_dec }|.
      WHEN cl_abap_typedescr=>typekind_hex.
        rv_text = |x LENGTH { lv_len }|.
      WHEN cl_abap_typedescr=>typekind_string.
        rv_text = `string`.
      WHEN cl_abap_typedescr=>typekind_decfloat16.
        rv_text = `decfloat16`.
      WHEN cl_abap_typedescr=>typekind_decfloat34.
        rv_text = `decfloat34`.
      WHEN cl_abap_typedescr=>typekind_utclong.
        rv_text = `utclong`.
    ENDCASE.
  ENDMETHOD.

  METHOD file_sql.
    " the statement as written in the file; placeholders stay as {Qnn.COLUMN}
    DATA(lv_fields) = clean( is_query-field_list ).
    IF lv_fields IS INITIAL.
      lv_fields = `*`.
    ENDIF.
    rv_sql = build_sql( iv_fields = lv_fields
                        iv_from   = clean( is_query-from_clause )
                        iv_where  = clean( is_query-where_cond )
                        iv_group  = clean( is_query-group_by )
                        iv_having = clean( is_query-having_cond )
                        iv_order  = clean( is_query-order_by )
                        iv_max    = iv_max ).
  ENDMETHOD.

  METHOD build_steps.
    CLEAR: mt_steps, mt_visit, mt_stack, mv_concl_step, mv_concl_letter, mv_concl_text, mv_saved.
    LOOP AT mt_queries INTO DATA(ls_query).
      DATA(lv_idx) = sy-tabix.
      READ TABLE mt_dinfo INTO DATA(ls_info) INDEX lv_idx.
      READ TABLE mt_prep INTO DATA(ls_prep) INDEX lv_idx.
      APPEND VALUE ty_step( idx      = lv_idx
                            id       = ls_info-id
                            title    = clean( ls_query-title )
                            ask      = clean( ls_query-ask )
                            check    = clean( ls_query-check )
                            file_sql = file_sql( is_query = ls_query iv_max = ls_prep-max_rows )
                            uses     = ls_info-uses
                            expect   = ls_info-expect
                            answers  = ls_info-answers
                            phs      = ls_info-phs ) TO mt_steps.
    ENDLOOP.
  ENDMETHOD.

  METHOD drill.
    DATA lv_go    TYPE string.
    DATA lv_via   TYPE string.
    DATA lv_stop  TYPE abap_bool.
    DATA lt_start TYPE string_table.

    mv_input = iv_input.
    mv_file  = iv_file.
    IF mt_steps IS INITIAL.
      MESSAGE TEXT-e04 TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.

    " start with the one step that no other step leads to, otherwise with the step list
    LOOP AT mt_steps INTO DATA(ls_first).
      IF NOT line_exists( mt_edge[ dst_id = ls_first-id ] ).
        APPEND ls_first-id TO lt_start.
      ENDIF.
    ENDLOOP.
    DATA(lv_starts) = lines( lt_start ).
    IF lv_starts = 1.
      lv_go  = lt_start[ 1 ].
      lv_via = `START`.
    ELSE.
      lv_go  = pick_step( ).
      lv_via = `LIST`.
      IF lv_go IS INITIAL.
        RETURN.
      ENDIF.
    ENDIF.

    DO.
      IF lv_go IS NOT INITIAL.
        DATA(lv_ran) = run_step( iv_id = lv_go iv_via = lv_via ).
        IF lv_ran = abap_false.
          " the step could not start (no rows selected for it): the user stays on the current step
          DATA(lv_last) = lines( mt_visit ).
          READ TABLE mt_visit ASSIGNING FIELD-SYMBOL(<ls_undo>) INDEX lv_last.
          IF sy-subrc = 0.
            CLEAR: <ls_undo>-route, <ls_undo>-letter, <ls_undo>-answer, <ls_undo>-target.
          ENDIF.
        ENDIF.
        CLEAR lv_go.
      ENDIF.
      DATA(lv_top) = lines( mt_stack ).
      IF lv_top = 0.
        lv_go  = pick_step( ).
        lv_via = `LIST`.
        IF lv_go IS INITIAL.
          EXIT.
        ENDIF.
        CONTINUE.
      ENDIF.
      READ TABLE mt_stack INTO DATA(lv_id) INDEX lv_top.
      READ TABLE mt_steps INTO DATA(ls_step) WITH KEY id = lv_id.
      IF ls_step-status <> c_ok OR ls_step-result_ref IS NOT BOUND.
        " a step whose SELECT failed has no grid: show the error and return to the step before it
        MESSAGE |{ ls_step-id }: { ls_step-message }| TYPE 'I' DISPLAY LIKE 'E'.
        DELETE mt_stack INDEX lv_top.
        CONTINUE.
      ENDIF.

      CLEAR mv_action.
      show_step( lv_id ).

      " the visit records how many rows were selected when the step was left
      READ TABLE mt_steps INTO ls_step WITH KEY id = lv_id.
      DATA(lv_vis) = lines( mt_visit ).
      READ TABLE mt_visit ASSIGNING FIELD-SYMBOL(<ls_visit>) INDEX lv_vis.
      IF sy-subrc = 0.
        IF <ls_visit>-id = lv_id.
          <ls_visit>-selected = lines( ls_step-sel_rows ).
        ENDIF.
      ENDIF.

      CASE mv_action.
        WHEN c_fc_next.
          next_step( EXPORTING iv_id   = lv_id
                     IMPORTING ev_go   = lv_go
                               ev_via  = lv_via
                               ev_stop = lv_stop ).
        WHEN c_fc_prev.
          go_back( IMPORTING ev_go = lv_go ev_via = lv_via ).
        WHEN c_fc_list.
          lv_go  = pick_step( ).
          lv_via = `LIST`.
        WHEN OTHERS.
          " Back, Exit or Cancel of the grid end the run
          IF mv_saved = abap_false.
            DATA(lv_save) = ask_yes_no( iv_title = CONV #( TEXT-d07 ) iv_text = CONV #( TEXT-d21 )
                                        iv_yes   = CONV #( TEXT-d23 ) iv_no   = CONV #( TEXT-d24 ) ).
            IF lv_save = abap_true.
              save_trail( ).
            ENDIF.
          ENDIF.
          lv_stop = abap_true.
      ENDCASE.
      IF lv_stop = abap_true.
        EXIT.
      ENDIF.
    ENDDO.
  ENDMETHOD.

  METHOD run_step.
    DATA lt_ranges TYPE tt_dref.
    DATA lt_info   TYPE string_table.
    DATA lv_error  TYPE string.

    READ TABLE mt_steps ASSIGNING FIELD-SYMBOL(<ls_step>) WITH KEY id = iv_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    build_ranges( EXPORTING is_step   = <ls_step>
                  IMPORTING et_ranges = lt_ranges
                            et_info   = lt_info
                            ev_error  = lv_error ).
    IF lv_error IS NOT INITIAL.
      MESSAGE lv_error TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    " results that were built on an older selection in this step are dropped
    clear_after( iv_id ).
    READ TABLE mt_queries INTO DATA(ls_query) INDEX <ls_step>-idx.
    READ TABLE mt_prep INTO DATA(ls_prep) INDEX <ls_step>-idx.
    DATA(ls_result) = run_query( is_query  = ls_query
                                 is_prep   = ls_prep
                                 it_ranges = lt_ranges ).
    <ls_step>-ran        = abap_true.
    <ls_step>-status     = ls_result-status.
    <ls_step>-message    = ls_result-message.
    <ls_step>-rows       = ls_result-rows.
    <ls_step>-result_ref = ls_result-result_ref.
    <ls_step>-ph_info    = lt_info.
    CLEAR <ls_step>-sel_rows.
    APPEND iv_id TO mt_stack.
    add_visit( iv_id = iv_id iv_via = iv_via ).
    rv_ok = abap_true.
  ENDMETHOD.

  METHOD add_visit.
    READ TABLE mt_steps INTO DATA(ls_step) WITH KEY id = iv_id.
    DATA(lv_nr) = lines( mt_visit ) + 1.
    DATA(ls_visit) = VALUE ty_visit( nr      = lv_nr
                                     id      = iv_id
                                     via     = iv_via
                                     rows    = ls_step-rows
                                     status  = ls_step-status
                                     message = ls_step-message
                                     expect  = ls_step-expect-text ).
    ls_visit-selected = lines( ls_step-sel_rows ).
    IF ls_step-expect-text IS NOT INITIAL AND ls_step-status = c_ok.
      DATA(lv_met) = expect_met( is_expect = ls_step-expect iv_rows = ls_step-rows ).
      ls_visit-met = COND #( WHEN lv_met = abap_true THEN `MET` ELSE `NOT MET` ).
    ENDIF.
    APPEND ls_visit TO mt_visit.
    mv_saved = abap_false.
  ENDMETHOD.

  METHOD clear_after.
    LOOP AT mt_steps ASSIGNING FIELD-SYMBOL(<ls_step>) WHERE ran = abap_true.
      IF line_exists( <ls_step>-uses[ table_line = iv_id ] ).
        CLEAR: <ls_step>-ran, <ls_step>-result_ref, <ls_step>-rows, <ls_step>-sel_rows, <ls_step>-ph_info.
        clear_after( <ls_step>-id ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD build_ranges.
    " one range table per placeholder: the distinct values of the column in the rows selected in that step
    DATA lt_seen  TYPE tt_seen.
    DATA lt_show  TYPE string_table.
    DATA lr_range TYPE REF TO data.
    DATA lx_any   TYPE REF TO cx_root.
    FIELD-SYMBOLS <lt_src>   TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_val>   TYPE any.
    FIELD-SYMBOLS <lt_range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_range> TYPE any.
    FIELD-SYMBOLS <lv_comp>  TYPE any.

    CLEAR: et_ranges, et_info, ev_error.
    LOOP AT is_step-phs INTO DATA(ls_ph).
      READ TABLE mt_steps INTO DATA(ls_src) WITH KEY id = ls_ph-step.
      IF sy-subrc <> 0 OR ls_src-ran = abap_false OR ls_src-result_ref IS NOT BOUND.
        ev_error = |{ is_step-id }: { TEXT-d30 } { ls_ph-step }|.
        RETURN.
      ENDIF.
      IF ls_src-sel_rows IS INITIAL.
        ev_error = |{ is_step-id }: { TEXT-d28 } { ls_ph-step }|.
        RETURN.
      ENDIF.
      TRY.
          DATA(lo_elem) = CAST cl_abap_elemdescr( ls_ph-type ).
          DATA(lo_line) = cl_abap_structdescr=>get( VALUE abap_component_tab(
                            ( name = `SIGN`   type = cl_abap_elemdescr=>get_c( 1 ) )
                            ( name = `OPTION` type = cl_abap_elemdescr=>get_c( 2 ) )
                            ( name = `LOW`    type = lo_elem )
                            ( name = `HIGH`   type = lo_elem ) ) ).
          DATA(lo_tab) = cl_abap_tabledescr=>get( p_line_type = lo_line ).
          CREATE DATA lr_range TYPE HANDLE lo_tab.
        CATCH cx_root INTO lx_any.
          ev_error = |\{{ ls_ph-step }.{ ls_ph-column }\}: { err_text( lx_any ) }|.
          RETURN.
      ENDTRY.
      ASSIGN lr_range->* TO <lt_range>.
      CLEAR: lt_seen, lt_show.
      ASSIGN ls_src-result_ref->* TO <lt_src>.
      LOOP AT ls_src-sel_rows INTO DATA(lv_row).
        READ TABLE <lt_src> ASSIGNING <ls_row> INDEX lv_row.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        ASSIGN COMPONENT ls_ph-column OF STRUCTURE <ls_row> TO <lv_val>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        DATA(lv_key) = |{ <lv_val> }|.
        INSERT lv_key INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        DATA(lv_count) = lines( lt_seen ).
        IF lv_count > c_max_values.
          ev_error = |\{{ ls_ph-step }.{ ls_ph-column }\}: { TEXT-d29 } { c_max_values }|.
          RETURN.
        ENDIF.
        IF lv_count <= 5.
          APPEND lv_key TO lt_show.
        ENDIF.
        APPEND INITIAL LINE TO <lt_range> ASSIGNING <ls_range>.
        ASSIGN COMPONENT `SIGN` OF STRUCTURE <ls_range> TO <lv_comp>.
        <lv_comp> = 'I'.
        ASSIGN COMPONENT `OPTION` OF STRUCTURE <ls_range> TO <lv_comp>.
        <lv_comp> = 'EQ'.
        ASSIGN COMPONENT `LOW` OF STRUCTURE <ls_range> TO <lv_comp>.
        <lv_comp> = <lv_val>.
      ENDLOOP.
      IF <lt_range> IS INITIAL.
        " never run with an empty value list: an empty range would select everything
        ev_error = |{ is_step-id }: { TEXT-d28 } { ls_ph-step }|.
        RETURN.
      ENDIF.
      APPEND lr_range TO et_ranges.
      " screen only: what the value list holds (never written to the trail file)
      DATA(lv_total) = lines( lt_seen ).
      DATA(lv_shown) = lines( lt_show ).
      DATA(lv_list) = concat_lines_of( table = lt_show sep = `, ` ).
      IF lv_total > lv_shown.
        lv_list = |{ lv_list }, ... (+{ lv_total - lv_shown })|.
      ENDIF.
      APPEND |@{ ls_ph-host } = \{{ ls_ph-step }.{ ls_ph-column }\}: { lv_total } { TEXT-d20 }: { lv_list }| TO et_info.
    ENDLOOP.
  ENDMETHOD.

  METHOD next_step.
    " Next: a met #EXPECT target, else the #ANSWER branches, else the next step in the file
    DATA lt_opts   TYPE string_table.
    DATA ls_answer TYPE ty_answer.

    CLEAR: ev_go, ev_via, ev_stop.
    READ TABLE mt_steps INTO DATA(ls_step) WITH KEY id = iv_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_vis) = lines( mt_visit ).
    READ TABLE mt_visit ASSIGNING FIELD-SYMBOL(<ls_visit>) INDEX lv_vis.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    mv_saved = abap_false.
    CLEAR: <ls_visit>-route, <ls_visit>-letter, <ls_visit>-answer, <ls_visit>-target.

    IF ls_step-expect-target IS NOT INITIAL.
      DATA(lv_met) = expect_met( is_expect = ls_step-expect iv_rows = ls_step-rows ).
      IF lv_met = abap_true.
        <ls_visit>-route  = `EXPECT`.
        <ls_visit>-target = ls_step-expect-target.
        ev_go  = ls_step-expect-target.
        ev_via = `EXPECT`.
        RETURN.
      ENDIF.
    ENDIF.

    DATA(lv_answers) = lines( ls_step-answers ).
    IF lv_answers > 0.
      " one target (or one answer) is taken at once; different targets are offered in one list
      READ TABLE ls_step-answers INTO ls_answer INDEX 1.
      DATA(lv_same) = abap_true.
      LOOP AT ls_step-answers INTO DATA(ls_other) FROM 2.
        IF ls_other-target <> ls_answer-target OR ls_other-target IS INITIAL.
          lv_same = abap_false.
        ENDIF.
      ENDLOOP.
      IF lv_same = abap_false.
        LOOP AT ls_step-answers INTO ls_other.
          IF ls_other-target IS NOT INITIAL.
            READ TABLE mt_steps INTO DATA(ls_dest) WITH KEY id = ls_other-target.
            APPEND |{ ls_other-letter }  { ls_other-text }  -> { ls_other-target } { ls_dest-title }| TO lt_opts.
          ELSE.
            APPEND |{ ls_other-letter }  { ls_other-text }  { TEXT-d15 }| TO lt_opts.
          ENDIF.
        ENDLOOP.
        APPEND CONV string( TEXT-d17 ) TO lt_opts.
        DATA(lv_text) = ls_step-check.
        IF lv_text IS INITIAL.
          lv_text = TEXT-d03.
        ENDIF.
        DATA(lv_pick) = decide( iv_title = CONV #( TEXT-d02 ) iv_text = lv_text it_options = lt_opts ).
        IF lv_pick = 0 OR lv_pick > lv_answers.
          " cancelled: stay on this step
          RETURN.
        ENDIF.
        READ TABLE ls_step-answers INTO ls_answer INDEX lv_pick.
      ELSEIF lv_answers > 1.
        " several answers with the same target: nothing was chosen
        CLEAR: ls_answer-letter, ls_answer-text.
      ENDIF.
      <ls_visit>-letter = ls_answer-letter.
      <ls_visit>-answer = ls_answer-text.
      IF ls_answer-target IS NOT INITIAL.
        <ls_visit>-route  = `ANSWER`.
        <ls_visit>-target = ls_answer-target.
        ev_go  = ls_answer-target.
        ev_via = `ANSWER`.
        RETURN.
      ENDIF.
      DATA(lv_concl) = ls_answer-conclude.
      IF lv_concl IS INITIAL.
        lv_concl = TEXT-d11.
      ENDIF.
      <ls_visit>-route = `END`.
      ev_stop = end_path( iv_id = ls_step-id iv_letter = ls_answer-letter iv_text = lv_concl ).
      RETURN.
    ENDIF.

    DATA(lv_next) = ls_step-idx + 1.
    READ TABLE mt_steps INTO DATA(ls_follow) INDEX lv_next.
    IF sy-subrc = 0.
      <ls_visit>-route  = `NEXT`.
      <ls_visit>-target = ls_follow-id.
      ev_go  = ls_follow-id.
      ev_via = `NEXT`.
      RETURN.
    ENDIF.
    <ls_visit>-route = `END`.
    ev_stop = end_path( iv_id = ls_step-id iv_letter = `` iv_text = CONV #( TEXT-d10 ) ).
  ENDMETHOD.

  METHOD end_path.
    " end of the question: show the conclusion and offer to save the trail file
    mv_concl_step   = iv_id.
    mv_concl_letter = COND #( WHEN iv_letter IS INITIAL THEN `END` ELSE iv_letter ).
    mv_concl_text   = iv_text.
    mv_saved        = abap_false.
    DATA(lv_text) = COND string( WHEN iv_letter IS INITIAL THEN |{ iv_id }: { iv_text }|
                                 ELSE |{ iv_id } { iv_letter }: { iv_text }| ).
    lv_text = |{ lv_text }  { TEXT-d16 }|.
    DATA(lv_exit) = ask_yes_no( iv_title = CONV #( TEXT-d12 )
                                iv_text  = lv_text
                                iv_yes   = CONV #( TEXT-d13 )
                                iv_no    = CONV #( TEXT-d14 ) ).
    IF lv_exit = abap_true.
      rv_stop = save_trail( ).
    ENDIF.
  ENDMETHOD.

  METHOD go_back.
    CLEAR: ev_go, ev_via.
    DATA(lv_n) = lines( mt_stack ).
    IF lv_n < 2.
      MESSAGE TEXT-d19 TYPE 'S'.
      RETURN.
    ENDIF.
    DELETE mt_stack INDEX lv_n.
    lv_n -= 1.
    READ TABLE mt_stack INTO DATA(lv_prev) INDEX lv_n.
    READ TABLE mt_steps INTO DATA(ls_prev) WITH KEY id = lv_prev.
    IF ls_prev-ran = abap_true.
      " its result and the selected rows are kept
      add_visit( iv_id = lv_prev iv_via = `BACK` ).
    ELSE.
      " its result was dropped because a selection before it changed: run it again
      DELETE mt_stack INDEX lv_n.
      ev_go  = lv_prev.
      ev_via = `BACK`.
    ENDIF.
  ENDMETHOD.

  METHOD pick_step.
    " every step whose #USES steps have selected rows (or that has no #USES)
    DATA lt_opts TYPE string_table.
    DATA lt_ids  TYPE string_table.

    LOOP AT mt_steps INTO DATA(ls_step).
      DATA(lv_ready) = abap_true.
      LOOP AT ls_step-uses INTO DATA(lv_use).
        READ TABLE mt_steps INTO DATA(ls_used) WITH KEY id = lv_use.
        IF sy-subrc <> 0.
          lv_ready = abap_false.
          CONTINUE.
        ENDIF.
        DATA(lv_ticked) = lines( ls_used-sel_rows ).
        IF ls_used-ran = abap_false OR lv_ticked = 0.
          lv_ready = abap_false.
        ENDIF.
      ENDLOOP.
      DATA(lv_count) = lines( lt_ids ).
      IF lv_ready = abap_true AND lv_count < 14.
        APPEND ls_step-id TO lt_ids.
        APPEND |{ ls_step-id }  { ls_step-title }| TO lt_opts.
      ENDIF.
    ENDLOOP.
    APPEND CONV string( TEXT-d17 ) TO lt_opts.
    DATA(lv_pick) = decide( iv_title = CONV #( TEXT-d04 ) iv_text = CONV #( TEXT-d18 ) it_options = lt_opts ).
    IF lv_pick > 0.
      READ TABLE lt_ids INTO rv_id INDEX lv_pick.
      IF sy-subrc <> 0.
        CLEAR rv_id.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD decide.
    " standard list popup; returns the line picked, 0 when cancelled
    DATA lt_spopli TYPE STANDARD TABLE OF spopli WITH DEFAULT KEY.
    DATA lv_answer TYPE c LENGTH 1.
    DATA lv_title  TYPE c LENGTH 70.
    DATA lv_t1     TYPE c LENGTH 70.
    DATA lv_t2     TYPE c LENGTH 70.
    DATA lv_t3     TYPE c LENGTH 70.

    lv_title = iv_title.
    DATA(lt_text) = wrap( iv_text = iv_text iv_width = 70 ).
    lv_t1 = VALUE string( lt_text[ 1 ] OPTIONAL ).
    lv_t2 = VALUE string( lt_text[ 2 ] OPTIONAL ).
    lv_t3 = VALUE string( lt_text[ 3 ] OPTIONAL ).
    LOOP AT it_options INTO DATA(lv_option).
      APPEND VALUE #( varoption = lv_option ) TO lt_spopli.
    ENDLOOP.
    IF lt_spopli IS NOT INITIAL.
      lt_spopli[ 1 ]-selflag = abap_true.
    ENDIF.
    CALL FUNCTION 'POPUP_TO_DECIDE_LIST'
      EXPORTING
        textline1          = lv_t1
        textline2          = lv_t2
        textline3          = lv_t3
        titel              = lv_title
      IMPORTING
        answer             = lv_answer
      TABLES
        t_spopli           = lt_spopli
      EXCEPTIONS
        not_enough_answers = 1
        too_much_answers   = 2
        too_much_marks     = 3
        OTHERS             = 4.
    IF sy-subrc <> 0 OR lv_answer = 'A'.
      RETURN.
    ENDIF.
    READ TABLE lt_spopli TRANSPORTING NO FIELDS WITH KEY selflag = abap_true.
    IF sy-subrc = 0.
      rv_pick = sy-tabix.
    ENDIF.
  ENDMETHOD.

  METHOD ask_yes_no.
    DATA lv_answer TYPE c LENGTH 1.
    DATA lv_title  TYPE c LENGTH 70.
    DATA lv_text   TYPE c LENGTH 400.
    DATA lv_yes    TYPE c LENGTH 12.
    DATA lv_no     TYPE c LENGTH 12.

    lv_title = iv_title.
    lv_text  = iv_text.
    lv_yes   = iv_yes.
    lv_no    = iv_no.
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar              = lv_title
        text_question         = lv_text
        text_button_1         = lv_yes
        text_button_2         = lv_no
        display_cancel_button = abap_false
      IMPORTING
        answer                = lv_answer
      EXCEPTIONS
        text_not_found        = 1
        OTHERS                = 2.
    rv_yes = xsdbool( sy-subrc = 0 AND lv_answer = '1' ).
  ENDMETHOD.

  METHOD wrap.
    DATA lt_words TYPE string_table.
    DATA lv_line  TYPE string.
    DATA lv_new   TYPE string.

    SPLIT iv_text AT space INTO TABLE lt_words.
    LOOP AT lt_words INTO DATA(lv_word) WHERE table_line IS NOT INITIAL.
      IF lv_line IS INITIAL.
        lv_new = lv_word.
      ELSE.
        lv_new = |{ lv_line } { lv_word }|.
      ENDIF.
      DATA(lv_nlen) = strlen( lv_new ).
      IF lv_nlen > iv_width AND lv_line IS NOT INITIAL.
        APPEND lv_line TO rt_lines.
        lv_line = lv_word.
      ELSE.
        lv_line = lv_new.
      ENDIF.
    ENDLOOP.
    IF lv_line IS NOT INITIAL.
      APPEND lv_line TO rt_lines.
    ENDIF.
  ENDMETHOD.

  METHOD show_step.
    DATA lo_head TYPE REF TO cl_salv_form_element.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.

    READ TABLE mt_steps INTO DATA(ls_step) WITH KEY id = iv_id.
    IF sy-subrc <> 0 OR ls_step-result_ref IS NOT BOUND.
      RETURN.
    ENDIF.
    READ TABLE mt_prep INTO DATA(ls_prep) INDEX ls_step-idx.
    mv_cur_id = iv_id.
    mr_cur    = ls_step-result_ref.
    ASSIGN mr_cur->* TO <lt_data>.
    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = mo_salv
                                CHANGING  t_table      = <lt_data> ).
        " own GUI status ZDRILL: the standard ALV functions plus Previous, Next, Show SQL, Step list, Save trail
        mo_salv->set_screen_status( pfstatus      = CONV #( c_status )
                                    report        = sy-repid
                                    set_functions = cl_salv_table=>c_functions_all ).
        DATA(lo_selections) = mo_salv->get_selections( ).
        lo_selections->set_selection_mode( if_salv_c_selection_mode=>row_column ).
        mo_salv->get_display_settings( )->set_list_header( CONV #( |{ ls_step-id } { ls_step-title }| ) ).
        DATA(lo_columns) = mo_salv->get_columns( ).
        lo_columns->set_optimize( abap_true ).
        LOOP AT ls_prep-columns INTO DATA(lv_col).
          TRY.
              DATA(lo_col) = lo_columns->get_column( CONV #( lv_col ) ).
              DATA(lv_long) = lo_col->get_long_text( ).
              IF lv_long IS INITIAL.
                lo_col->set_long_text( CONV #( lv_col ) ).
                lo_col->set_medium_text( CONV #( lv_col ) ).
                lo_col->set_short_text( CONV #( lv_col ) ).
              ENDIF.
            CATCH cx_salv_not_found.
              CONTINUE.
          ENDTRY.
        ENDLOOP.
        " coming back to a step shows the rows that were selected before
        IF ls_step-sel_rows IS NOT INITIAL.
          lo_selections->set_selected_rows( ls_step-sel_rows ).
        ENDIF.
        lo_head = step_header( ls_step ).
        mo_salv->set_top_of_list( lo_head ).
        DATA(lo_events) = mo_salv->get_event( ).
        SET HANDLER on_user_command FOR lo_events.
        mo_salv->display( ).
      CATCH cx_salv_msg INTO DATA(lx_salv).
        MESSAGE lx_salv TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD step_header.
    " short header; what to do comes first because the header area may be cut off
    DATA lv_row TYPE i.

    ro_grid = NEW #( ).
    DATA(lv_feeds) = feeds_later( is_step-id ).
    DATA(lv_how) = COND string( WHEN lv_feeds = abap_true THEN TEXT-d05 ELSE TEXT-d06 ).
    add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h09 ) iv_text = lv_how CHANGING cv_row = lv_row ).
    IF mv_question IS NOT INITIAL.
      add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h03 ) iv_text = mv_question CHANGING cv_row = lv_row ).
    ENDIF.
    add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h04 ) iv_text = |{ is_step-id }  { is_step-title }|
              CHANGING cv_row = lv_row ).
    IF is_step-ask IS NOT INITIAL.
      add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h05 ) iv_text = is_step-ask CHANGING cv_row = lv_row ).
    ENDIF.
    IF is_step-check IS NOT INITIAL.
      add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h08 ) iv_text = is_step-check CHANGING cv_row = lv_row ).
    ENDIF.
    DATA(lv_rows) = |{ is_step-rows }|.
    IF is_step-message IS NOT INITIAL.
      lv_rows = |{ lv_rows }  ({ is_step-message })|.
    ENDIF.
    IF is_step-expect-text IS NOT INITIAL.
      DATA(lv_met) = expect_met( is_expect = is_step-expect iv_rows = is_step-rows ).
      DATA(lv_result) = COND string( WHEN lv_met = abap_true THEN `MET` ELSE `NOT MET` ).
      lv_rows = |{ lv_rows }   { TEXT-h07 }: { is_step-expect-text } { lv_result }|.
    ENDIF.
    add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h06 ) iv_text = lv_rows CHANGING cv_row = lv_row ).
    DATA(lv_next) = next_preview( is_step ).
    add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h12 ) iv_text = lv_next CHANGING cv_row = lv_row ).
    " the executed statement, cut after four lines; Show SQL has all of it
    DATA(lt_sql) = sql_lines( is_step ).
    DATA(lv_sql) = concat_lines_of( table = lt_sql sep = ` ` ).
    DATA(lt_wrap) = wrap( iv_text = lv_sql iv_width = 110 ).
    DATA(lv_sql_lines) = lines( lt_wrap ).
    IF lv_sql_lines > 4.
      DELETE lt_wrap FROM 5.
      APPEND CONV string( TEXT-d26 ) TO lt_wrap.
    ENDIF.
    DATA(lv_first) = abap_true.
    LOOP AT lt_wrap INTO DATA(lv_line).
      lv_row += 1.
      IF lv_first = abap_true.
        ro_grid->create_label( row = lv_row column = 1 text = CONV #( TEXT-h10 ) ).
      ENDIF.
      lv_first = abap_false.
      ro_grid->create_text( row = lv_row column = 2 text = lv_line ).
    ENDLOOP.
    LOOP AT is_step-ph_info INTO DATA(lv_info).
      add_head( EXPORTING io_grid = ro_grid iv_label = CONV #( TEXT-h11 ) iv_text = lv_info CHANGING cv_row = lv_row ).
    ENDLOOP.
  ENDMETHOD.

  METHOD next_preview.
    " where Next goes from this step, for the header
    DATA lt_parts TYPE string_table.

    IF is_step-expect-target IS NOT INITIAL.
      DATA(lv_met) = expect_met( is_expect = is_step-expect iv_rows = is_step-rows ).
      IF lv_met = abap_true.
        READ TABLE mt_steps INTO DATA(ls_dest) WITH KEY id = is_step-expect-target.
        rv_text = |{ is_step-expect-target }  { ls_dest-title }  ({ is_step-expect-text })|.
        RETURN.
      ENDIF.
    ENDIF.
    DATA(lv_answers) = lines( is_step-answers ).
    IF lv_answers > 0.
      LOOP AT is_step-answers INTO DATA(ls_answer).
        IF ls_answer-target IS NOT INITIAL.
          APPEND |{ ls_answer-letter } -> { ls_answer-target }| TO lt_parts.
        ELSE.
          APPEND |{ ls_answer-letter } { TEXT-d15 }| TO lt_parts.
        ENDIF.
      ENDLOOP.
      rv_text = |{ TEXT-d27 } { concat_lines_of( table = lt_parts sep = `, ` ) }|.
      RETURN.
    ENDIF.
    DATA(lv_next) = is_step-idx + 1.
    READ TABLE mt_steps INTO DATA(ls_follow) INDEX lv_next.
    IF sy-subrc = 0.
      rv_text = |{ ls_follow-id }  { ls_follow-title }|.
    ELSE.
      rv_text = TEXT-d08.
    ENDIF.
  ENDMETHOD.

  METHOD feeds_later.
    " true when a placeholder of some step takes its values from this step's selected rows
    LOOP AT mt_steps INTO DATA(ls_step).
      IF line_exists( ls_step-phs[ step = iv_id ] ).
        rv_yes = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD sql_lines.
    " the statement as this program runs it; @<LT_Rnn> are the value lists of the placeholders
    READ TABLE mt_prep INTO DATA(ls_prep) INDEX is_step-idx.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    APPEND |SELECT FROM { ls_prep-from_clause }| TO rt_lines.
    APPEND |FIELDS { ls_prep-field_list }| TO rt_lines.
    IF ls_prep-where_cond IS NOT INITIAL.
      APPEND |WHERE { ls_prep-where_cond }| TO rt_lines.
    ENDIF.
    IF ls_prep-group_by IS NOT INITIAL.
      APPEND |GROUP BY { ls_prep-group_by }| TO rt_lines.
    ENDIF.
    IF ls_prep-having_cond IS NOT INITIAL.
      APPEND |HAVING { ls_prep-having_cond }| TO rt_lines.
    ENDIF.
    IF ls_prep-order_by IS NOT INITIAL.
      APPEND |ORDER BY { ls_prep-order_by }| TO rt_lines.
    ENDIF.
    APPEND |INTO TABLE @<result> UP TO { ls_prep-max_rows } ROWS| TO rt_lines.
  ENDMETHOD.

  METHOD show_sql.
    " popup with the whole statement of the step on the screen; nothing of it is written anywhere
    TYPES: BEGIN OF ty_line,
             text TYPE c LENGTH 250,
           END OF ty_line,
           tt_line TYPE STANDARD TABLE OF ty_line WITH EMPTY KEY.
    DATA lt_text TYPE tt_line.
    DATA lt_out  TYPE string_table.
    DATA lo_pop  TYPE REF TO cl_salv_table.

    READ TABLE mt_steps INTO DATA(ls_step) WITH KEY id = mv_cur_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    APPEND |{ TEXT-h04 }: { ls_step-id }  { ls_step-title }| TO lt_out.
    IF ls_step-ask IS NOT INITIAL.
      DATA(lt_wrap) = wrap( iv_text = |{ TEXT-h05 }: { ls_step-ask }| iv_width = 200 ).
      APPEND LINES OF lt_wrap TO lt_out.
    ENDIF.
    IF ls_step-check IS NOT INITIAL.
      lt_wrap = wrap( iv_text = |{ TEXT-h08 }: { ls_step-check }| iv_width = 200 ).
      APPEND LINES OF lt_wrap TO lt_out.
    ENDIF.
    APPEND INITIAL LINE TO lt_out.
    APPEND CONV string( TEXT-d22 ) TO lt_out.
    DATA(lt_sql) = sql_lines( ls_step ).
    LOOP AT lt_sql INTO DATA(lv_sql).
      lt_wrap = wrap( iv_text = lv_sql iv_width = 200 ).
      LOOP AT lt_wrap INTO DATA(lv_part).
        APPEND |  { lv_part }| TO lt_out.
      ENDLOOP.
    ENDLOOP.
    IF ls_step-ph_info IS NOT INITIAL.
      APPEND INITIAL LINE TO lt_out.
      APPEND CONV string( TEXT-d31 ) TO lt_out.
      LOOP AT ls_step-ph_info INTO DATA(lv_info).
        lt_wrap = wrap( iv_text = lv_info iv_width = 200 ).
        LOOP AT lt_wrap INTO lv_part.
          APPEND |  { lv_part }| TO lt_out.
        ENDLOOP.
      ENDLOOP.
    ENDIF.
    APPEND INITIAL LINE TO lt_out.
    APPEND CONV string( TEXT-d32 ) TO lt_out.
    lt_wrap = wrap( iv_text = ls_step-file_sql iv_width = 200 ).
    LOOP AT lt_wrap INTO lv_part.
      APPEND |  { lv_part }| TO lt_out.
    ENDLOOP.
    LOOP AT lt_out INTO DATA(lv_out).
      APPEND VALUE #( text = lv_out ) TO lt_text.
    ENDLOOP.
    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = lo_pop
                                CHANGING  t_table      = lt_text ).
        lo_pop->set_screen_popup( start_column = 2
                                  end_column   = 170
                                  start_line   = 2
                                  end_line     = 28 ).
        lo_pop->get_display_settings( )->set_list_header( CONV #( |{ TEXT-d25 } { ls_step-id }| ) ).
        DATA(lo_col) = lo_pop->get_columns( )->get_column( 'TEXT' ).
        lo_col->set_long_text( CONV #( TEXT-d22 ) ).
        lo_col->set_medium_text( CONV #( TEXT-h10 ) ).
        lo_col->set_short_text( CONV #( TEXT-h10 ) ).
        lo_col->set_output_length( 200 ).
        lo_pop->display( ).
      CATCH cx_salv_msg cx_salv_not_found INTO DATA(lx_salv).
        MESSAGE lx_salv TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD on_user_command.
    " toolbar buttons of status ZDRILL; Next, Previous and Step list leave the grid, drill( ) goes on from there
    DATA(lv_fcode) = CONV string( e_salv_function ).
    CASE lv_fcode.
      WHEN c_fc_sql.
        show_sql( ).
      WHEN c_fc_save.
        save_trail( ).
      WHEN c_fc_next OR c_fc_prev OR c_fc_list.
        " the rows selected now stay with the step and feed every later step that names it
        READ TABLE mt_steps ASSIGNING FIELD-SYMBOL(<ls_step>) WITH KEY id = mv_cur_id.
        IF sy-subrc = 0.
          <ls_step>-sel_rows = mo_salv->get_selections( )->get_selected_rows( ).
        ENDIF.
        mv_action = lv_fcode.
        LEAVE TO SCREEN 0.
    ENDCASE.
  ENDMETHOD.

  METHOD add_head.
    DATA(lt_lines) = wrap( iv_text = iv_text iv_width = 110 ).
    DATA(lv_first) = abap_true.
    LOOP AT lt_lines INTO DATA(lv_line).
      cv_row += 1.
      IF lv_first = abap_true AND iv_label IS NOT INITIAL.
        io_grid->create_label( row = cv_row column = 1 text = iv_label ).
      ENDIF.
      lv_first = abap_false.
      io_grid->create_text( row = cv_row column = 2 text = lv_line ).
    ENDLOOP.
  ENDMETHOD.

  METHOD save_trail.
    DATA(lv_file) = mv_file.
    IF lv_file IS INITIAL.
      lv_file = f4_save( iv_name = |zfi_sql_runner_trail_{ sy-sysid }_{ sy-datum }.txt| ).
    ENDIF.
    IF lv_file IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_ok) = write_file( iv_file = lv_file it_lines = build_trail( ) ).
    IF lv_ok = abap_true.
      mv_file  = lv_file.
      mv_saved = abap_true.
      rv_ok    = abap_true.
      MESSAGE |{ TEXT-m03 } { lv_file }| TYPE 'S'.
    ELSE.
      MESSAGE |{ TEXT-e02 } { lv_file }| TYPE 'S' DISPLAY LIKE 'E'.
    ENDIF.
  ENDMETHOD.

  METHOD build_trail.
    " the trail holds no data values from SAP: counts, rule results, answers and the user's own note
    DATA lt_path TYPE string_table.
    DATA lv_out  TYPE string.
    DATA lv_to   TYPE string.

    DATA(lv_tab) = cl_abap_char_utilities=>horizontal_tab.
    lv_out = |#ZFI_SQL_RUNNER_TRAIL{ lv_tab }SYSTEM={ sy-sysid }{ lv_tab }CLIENT={ sy-mandt }| &&
             |{ lv_tab }RUN={ sy-datum DATE = ISO }T{ sy-uzeit TIME = ISO }{ lv_tab }INPUT={ mv_input }|.
    APPEND lv_out TO rt_lines.
    APPEND |#INFO{ lv_tab }{ TEXT-t01 }| TO rt_lines.
    APPEND |#QUESTION{ lv_tab }{ clean( mv_question ) }| TO rt_lines.
    LOOP AT mt_visit INTO DATA(ls_visit).
      APPEND ls_visit-id TO lt_path.
    ENDLOOP.
    lv_out = concat_lines_of( table = lt_path sep = ` > ` ).
    APPEND |#PATH{ lv_tab }{ lv_out }| TO rt_lines.
    APPEND INITIAL LINE TO rt_lines.

    LOOP AT mt_visit INTO ls_visit.
      READ TABLE mt_steps INTO DATA(ls_step) WITH KEY id = ls_visit-id.
      APPEND |#STEP{ lv_tab }{ ls_visit-nr }{ lv_tab }{ ls_visit-id }{ lv_tab }{ ls_step-title }{ lv_tab }VIA={ ls_visit-via }| TO rt_lines.
      APPEND |SQL{ lv_tab }{ ls_step-file_sql }| TO rt_lines.
      APPEND |STATUS{ lv_tab }{ ls_visit-status }{ lv_tab }{ ls_visit-message }| TO rt_lines.
      APPEND |ROWS{ lv_tab }{ ls_visit-rows }| TO rt_lines.
      APPEND |SELECTED{ lv_tab }{ ls_visit-selected }| TO rt_lines.
      IF ls_visit-expect IS NOT INITIAL.
        APPEND |EXPECT{ lv_tab }{ ls_visit-expect }{ lv_tab }{ ls_visit-met }| TO rt_lines.
      ENDIF.
      IF ls_step-check IS NOT INITIAL.
        APPEND |CHECK{ lv_tab }{ ls_step-check }| TO rt_lines.
      ENDIF.
      IF ls_visit-letter IS NOT INITIAL.
        APPEND |ANSWER{ lv_tab }{ ls_visit-letter }{ lv_tab }{ ls_visit-answer }| TO rt_lines.
      ENDIF.
      IF ls_visit-route IS NOT INITIAL.
        lv_to = COND #( WHEN ls_visit-target IS NOT INITIAL THEN |-> { ls_visit-target }| ELSE `END` ).
        APPEND |NEXT{ lv_tab }{ ls_visit-route }{ lv_tab }{ lv_to }| TO rt_lines.
      ENDIF.
      APPEND |#END{ lv_tab }{ ls_visit-nr }| TO rt_lines.
      APPEND INITIAL LINE TO rt_lines.
    ENDLOOP.

    IF mv_concl_step IS INITIAL.
      APPEND |#CONCLUSION{ lv_tab }NONE{ lv_tab }{ TEXT-t02 }| TO rt_lines.
    ELSE.
      APPEND |#CONCLUSION{ lv_tab }{ mv_concl_step }{ lv_tab }{ mv_concl_letter }{ lv_tab }{ clean( mv_concl_text ) }| TO rt_lines.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

CLASS lcl_guide IMPLEMENTATION.

  METHOD build.
    CLEAR mt_out.
    DATA(lv_time) = |{ sy-datum DATE = ISO }T{ sy-uzeit TIME = ISO }|.

    add( `ZFI_SQL_RUNNER - QUERY FILE FORMAT GUIDE (written for an AI assistant)` ).
    add( |Program: ZFI_SQL_RUNNER   System: { sy-sysid }   Client: { sy-mandt }   SAP release: { sy-saprl }| ).
    add( |Exported: { lv_time } (system time)| ).
    add( `` ).
    add( `INSTRUCTION` ).
    add( `Write ONLY a query file in the format below. No prose, no explanations, no markdown code fences,` ).
    add( `nothing before or after the file. There are two kinds of file:` ).
    add( `- A plain query file: the user describes the data they want; turn each request into one query block.` ).
    add( `  All blocks run at once and the user sends back the result rows.` ).
    add( `- A guided investigation (drill-down) file, see GUIDED INVESTIGATION below: use it when the user wants` ).
    add( `  a question answered or a cause found. The user runs it once and sends back only a trail file with` ).
    add( `  row counts, rule results and answers, never the data itself.` ).
    add( `Use only tables and CDS entities that exist; the FIELD LISTS section at the end gives the exact field` ).
    add( `names for the ones the user asked about. The runner only reads data: it runs nothing but a SELECT,` ).
    add( `and it refuses the WHOLE file if any rule below is broken.` ).
    add( `` ).
    add( `FORMAT` ).
    add( `A file holds one or more query blocks. A tag starts with # in column 1 (leading blanks are allowed).` ).
    add( `Tags are not case sensitive.` ).
    add( |  #{ lcl_runner=>c_tag_id } <id>        starts a block (Q01, Q02, ...); if missing the runner numbers the blocks Q1, Q2, ...| ).
    add( |  #{ lcl_runner=>c_tag_title } <text>   free text, shown in the result| ).
    add( |  #{ lcl_runner=>c_tag_from } <source>  table, CDS entity or join in ABAP SQL syntax (required)| ).
    add( |  #{ lcl_runner=>c_tag_fields } <list>  comma separated; default *  (* only for a single table or entity)| ).
    add( |  #{ lcl_runner=>c_tag_where } <cond>   optional; literals only, no host variables (no @var)| ).
    add( |  #{ lcl_runner=>c_tag_groupby } <list> optional; filled in automatically when FIELDS mixes fields and aggregates| ).
    add( |  #{ lcl_runner=>c_tag_having } <cond>  optional| ).
    add( |  #{ lcl_runner=>c_tag_orderby } <list> optional, comma separated| ).
    add( |  #{ lcl_runner=>c_tag_maxrows } <n>    rows to return; default { lcl_runner=>c_default_rows }, never more than { iv_cap } in this run| ).
    add( |  #{ lcl_runner=>c_tag_end }            ends the block| ).
    add( `  Drill-down tags (#QUESTION #ASK #USES #EXPECT #CHECK #ANSWER #CONCLUDE): see GUIDED INVESTIGATION.` ).
    add( `Continuation: a line that does not start with # continues the previous tag. Indent it. Use this for` ).
    add( `long FROM, FIELDS and WHERE clauses. Blank lines are ignored.` ).
    add( `Comments: a line starting with #* or #-- or # followed by a blank. A # directly followed by a letter` ).
    add( `must be one of the tags above, otherwise the file is refused.` ).
    add( `` ).
    add( `FIELDS ITEMS ALLOWED` ).
    add( `  src~field [AS alias]      src is the alias given in FROM (or the table name if no alias)` ).
    add( `  field [AS alias]          only when the field name is unique across the sources` ).
    add( `  COUNT( * ) AS name` ).
    add( `  COUNT( [DISTINCT] src~field ) AS name` ).
    add( |  { concat_lines_of( table = lcl_runner=>agg_functions( ) sep = `, ` ) } ( src~field ) AS name   (an alias is required on every aggregate)| ).
    add( `  *                         single table or entity only` ).
    add( `Write a space inside the brackets of aggregates: COUNT( * ), MAX( x ). Duplicate column names get` ).
    add( `_2, _3 ... "src.field" is accepted and converted to src~field outside quotes.` ).
    add( `` ).
    add( `FROM EXAMPLES (names and values in <> are placeholders)` ).
    add( `  <table>` ).
    add( `  <table1> AS a LEFT OUTER JOIN <table2> AS b ON b~<key1> = a~<key1> AND b~<key2> = a~<key2>` ).
    add( `  <cds_entity>( <parameter> = '<value>' ) AS c` ).
    add( `CDS entity parameters: no blank between the entity name and "(", blanks inside the brackets,` ).
    add( `parameter values as quoted literals. Joins and subqueries in WHERE are allowed.` ).
    add( `` ).
    add( `RULES (the runner checks the whole file first; if anything fails NOTHING runs)` ).
    add( `1. Keywords. These words are refused anywhere in the clauses, as whole words in any case, outside` ).
    add( `   quoted literals (a column such as UPDKZ or CREATED_BY is fine, a literal 'DELETE' is fine):` ).
    add_words( iv_label = `   ` it_words = lcl_runner=>dml_words( ) ).
    add_words( iv_label = `   also refused: ` it_words = lcl_runner=>other_words( ) ).
    add( `   (the runner writes its own INTO, and WITH / CTEs are not allowed; FOR UPDATE is refused through UPDATE)` ).
    add( `2. Native or HANA SQL is refused. Write ABAP SQL only. Refused words: `
         && concat_lines_of( table = lcl_runner=>native_words( ) sep = `, ` ) ).
    add( `   Refused characters outside quoted literals: `
         && concat_lines_of( table = lcl_runner=>native_chars( ) sep = ` ` ) ).
    add( `   so: no double-quoted names, no || (ABAP SQL concatenation is &&), no schema.table names, no TOP / LIMIT.` ).
    add( `   Also refused outside quoted literals: @ (no host variables) and { } except in a drill-down placeholder.` ).
    add( `   A number with decimals must be written as a quoted literal. An unclosed quote is refused.` ).
    add( `3. A semicolon anywhere (also inside a literal) is refused.` ).
    add( `4. The runner builds the SELECT itself from the tags, so the file never holds a statement of its own.` ).
    add( `   Text that belongs to no tag is refused, and so is an unknown tag such as #NOTE. Comments and the` ).
    add( `   free text of #TITLE, #QUESTION, #ASK, #CHECK, #ANSWER and #CONCLUDE are not scanned.` ).
    add( |5. Every query that passes 1-4 is resolved and syntax checked by this system's ABAP compiler (release { sy-saprl }).| ).
    add( `   Unknown tables or fields, no display authorization, or anything that is not valid ABAP SQL for this` ).
    add( `   release refuses the whole file, with the compiler message for each failing query.` ).
    add( `   Use plain ABAP SQL: comma separated field lists, quoted literals, <> and = comparisons, IS NULL.` ).
    add( `` ).
    add( `EXAMPLE (one block; names and values in <> are placeholders)` ).
    add( |#{ lcl_runner=>c_tag_id } Q01| ).
    add( |#{ lcl_runner=>c_tag_title } Rows per key and date| ).
    add( |#{ lcl_runner=>c_tag_from } <table>| ).
    add( |#{ lcl_runner=>c_tag_fields } <key_field>, <date_field>, COUNT( * ) AS cnt| ).
    add( |#{ lcl_runner=>c_tag_where } <field> = '<value>' AND <date_field> >= '<yyyymmdd>'| ).
    add( |#{ lcl_runner=>c_tag_groupby } <key_field>, <date_field>| ).
    add( |#{ lcl_runner=>c_tag_orderby } <key_field>, <date_field>| ).
    add( |#{ lcl_runner=>c_tag_maxrows } 200| ).
    add( |#{ lcl_runner=>c_tag_end }| ).
    add( `` ).
    add( `GUIDED INVESTIGATION (DRILL-DOWN FILE)` ).
    add( `Write the file the way an analyst guides a user step by step in a chat: "run this, look at that, select` ).
    add( `the rows that matter". The runner shows one step at a time in an ALV grid, with the SQL it executed. The` ).
    add( `user looks at the rows, selects rows only where a later step needs them, and presses Next. Previous goes` ).
    add( `back one step. Next follows the routing you wrote; only where a step has several #ANSWER branches does the` ).
    add( `user pick one from a short list. The user runs the file once.` ).
    add( `` ).
    add( `WHAT YOU GET BACK (the trail file)` ).
    add( `It never holds data values from SAP. For each step visited: the step id and title, your SQL as you wrote` ).
    add( `it (placeholders not expanded), the row count, how many rows the user selected, MET or NOT MET for #EXPECT,` ).
    add( `your #CHECK text, the #ANSWER branch the user picked (letter and text), where Next went, and at the end the` ).
    add( `conclusion reached. So every conclusion must follow from row counts, MET / NOT MET and the branch picked.` ).
    add( `Write your reasoning into the #CONCLUDE texts in advance; you will never see the rows.` ).
    add( `` ).
    add( `DRILL-DOWN TAGS (any of them makes the file a drill-down file; a file without them runs as before)` ).
    add( |  #{ lcl_runner=>c_tag_question } <text>   once, before the first #ID: the question or scenario the file answers| ).
    add( |  #{ lcl_runner=>c_tag_ask } <text>        per step: what to look at in the grid, and which rows to select when a later step uses them| ).
    add( |  #{ lcl_runner=>c_tag_uses } <id>[, <id>]  the earlier steps whose selected rows feed this step's placeholders| ).
    add( |  #{ lcl_runner=>c_tag_expect } ROWS <op> <n> [-> <id>]   op is one of = <> > >= < <=, checked against the row count| ).
    add( `                    and shown as MET or NOT MET. With -> <id>: when the rule is met, Next goes to <id>.` ).
    add( |  #{ lcl_runner=>c_tag_check } <text>  guidance shown in the grid header: what the user should judge in this step. It is also| ).
    add( `                    the title of the branch list when the step has several #ANSWER branches.` ).
    add( |  #{ lcl_runner=>c_tag_answer } <letter> <text> [-> <id>]   one line per branch, letters A to F, unique in the step.| ).
    add( `                    -> <id> leads to that step; an answer without a target ends the question with its` ).
    add( `                    #CONCLUDE. One answer, or several with the same target, is taken at once without asking.` ).
    add( |  #{ lcl_runner=>c_tag_conclude } <letter> <text>   your conclusion for an answer that ends the question| ).
    add( `WHERE NEXT GOES: 1. the #EXPECT target when the rule is met; 2. otherwise the #ANSWER branches (picked` ).
    add( `from a list when there are several); 3. otherwise the next step in the file. After the last step, or on` ).
    add( `an answer without a target, the question ends: the conclusion is shown and the trail file can be saved.` ).
    add( `The free-text tags allow continuation lines. In a drill-down file step ids use letters, digits and _ only` ).
    add( `and are unique. #NEXT and #OUTPUT are not tags, and the trail never holds result rows.` ).
    add( `` ).
    add( `PLACEHOLDERS (carry the selected rows into a later step)` ).
    add( `  <field> IN {<id>.<column>}   only in #WHERE or #HAVING, outside quotes, in exactly this form` ).
    add( `  <column> is an output column of step <id>: its alias, otherwise its field name.` ).
    add( `  At run time it stands for the distinct values of that column in the rows the user SELECTED in step <id>,` ).
    add( |  passed as a typed value list, never as text. At most { lcl_runner=>c_max_values } distinct values, at most { lcl_runner=>c_max_ph } placeholders per step.| ).
    add( `  A selection is needed only where a placeholder asks for one. A step without placeholders runs on Next` ).
    add( `  with nothing selected. Step <id> may be any earlier step on the path, not only the one just before: the` ).
    add( `  rows selected there are kept with that step and used. If step <id> has no selected rows, the step does` ).
    add( `  not run; the user stays on the grid with a message to select rows in <id> first.` ).
    add( `  Every <id> in a placeholder must be listed in #USES, and every #USES step must be used by a placeholder.` ).
    add( `` ).
    add( `FLOW RULES (checked with everything else before anything runs)` ).
    add( `  - every -> target is an existing step and not the step itself` ).
    add( `  - no loops: following #ANSWER and #EXPECT targets and the next-step-in-file rule never leads back to a step` ).
    add( `  - a #USES step must come before this step on some path (through targets or the next-step-in-file rule)` ).
    add( `  - #CONCLUDE names an answer letter of the same step that has no target, once per letter` ).
    add( `  - the run starts at the one step nothing leads to; if there are several, the user picks from a list` ).
    add( `` ).
    add( `HOW TO WRITE THE INVESTIGATION` ).
    add( `  1. Step 1 is broad: it finds the candidate records for the question.` ).
    add( `  2. Each #ASK says exactly what to look at (which columns, what would be unusual). Say which rows to select` ).
    add( `     only when a later step uses them, and end it with "then press Next".` ).
    add( `  3. A straight chain needs no #ANSWER: Next runs the next step in the file. Use #ANSWER only where the` ).
    add( `     user's judgement of the grid decides the next step or the conclusion; never ask whether rows were selected.` ).
    add( `  4. The last step of each path gets a #CHECK, #ANSWER lines without a target and a #CONCLUDE for each, so the` ).
    add( `     user picks the conclusion that matches the grid.` ).
    add( `  5. Use #EXPECT where the row count alone decides, e.g. ROWS = 0 -> <id> for "nothing found, check ...".` ).
    add( `  6. Put every field the user needs to judge into #FIELDS, and keep each step small.` ).
    add( `` ).
    add( `DRILL-DOWN EXAMPLE (names and values in <> are placeholders)` ).
    add( `#QUESTION Why does <record> '<value>' not show <expected_result>?` ).
    add( `#ID Q01` ).
    add( `#TITLE Candidate records` ).
    add( `#FROM <table>` ).
    add( `#FIELDS <key_field>, <date_field>, <status_field>` ).
    add( `#WHERE <field> = '<value>'` ).
    add( `#ORDERBY <date_field>` ).
    add( `#MAXROWS 200` ).
    add( `#ASK Look at <status_field> and <date_field>. Select the rows dated after '<yyyymmdd>', then press Next.` ).
    add( `#EXPECT ROWS = 0 -> Q03` ).
    add( `#END` ).
    add( `#ID Q02` ).
    add( `#TITLE Follow-up records for the selected keys` ).
    add( `#FROM <table2>` ).
    add( `#FIELDS <key_field>, <field_a>, <field_b>` ).
    add( `#WHERE <key_field> IN {Q01.<key_field>}` ).
    add( `#USES Q01` ).
    add( `#ASK Compare <field_a> with <field_b> on each row, then press Next.` ).
    add( `#EXPECT ROWS > 0` ).
    add( `#CHECK Does <field_a> equal <field_b> on every row?` ).
    add( `#ANSWER A Yes, on every row` ).
    add( `#ANSWER B No, at least one row differs` ).
    add( `#CONCLUDE A <conclusion for A>` ).
    add( `#CONCLUDE B <conclusion for B>` ).
    add( `#END` ).
    add( `#ID Q03` ).
    add( `#TITLE Nothing found in Q01: look in <table3>` ).
    add( `#FROM <table3>` ).
    add( `#FIELDS <key_field>, <field_c>` ).
    add( `#WHERE <field_c> = '<value>'` ).
    add( `#ASK Look for a row for '<value>', then press Next.` ).
    add( `#CHECK Is there a row for '<value>'?` ).
    add( `#ANSWER A Yes` ).
    add( `#ANSWER B No` ).
    add( `#CONCLUDE A <conclusion for A>` ).
    add( `#CONCLUDE B <conclusion for B>` ).
    add( `#END` ).
    add( `` ).
    add( `FIELD LISTS` ).
    DATA(lv_names) = 0.
    LOOP AT it_names INTO DATA(lv_name).
      DATA(lv_upper) = to_upper( condense( lv_name ) ).
      IF lv_upper IS NOT INITIAL.
        lv_names += 1.
        add_entity( lv_upper ).
      ENDIF.
    ENDLOOP.
    IF lv_names = 0.
      add( `No table or CDS entity names were requested.` ).
    ELSE.
      add( `Only metadata was read to write this list; no data rows were read. If a CDS entity has parameters,` ).
      add( `its FROM needs them: name( p_name = 'value' ).` ).
    ENDIF.
    rt_lines = mt_out.
  ENDMETHOD.

  METHOD add.
    APPEND iv_line TO mt_out.
  ENDMETHOD.

  METHOD add_words.
    add( |{ iv_label }{ concat_lines_of( table = it_words sep = `, ` ) }| ).
  ENDMETHOD.

  METHOD add_entity.
    DATA(lv_auth) = lcl_runner=>check_auth( iv_name ).
    IF lv_auth IS NOT INITIAL.
      add( |{ iv_name }: NOT AVAILABLE - { lv_auth }| ).
      add( `` ).
      RETURN.
    ENDIF.

    DATA(lt_fields) = ddic_fields( iv_name ).
    IF lt_fields IS INITIAL.
      add( |{ iv_name }: NOT FOUND - not a known table, view or CDS entity, or no fields could be read| ).
      add( `` ).
      RETURN.
    ENDIF.

    DATA(lv_kind) = kind_text( iv_name ).
    DATA(lv_count) = lines( lt_fields ).
    add( |{ iv_name } ({ lv_kind }), { lv_count } fields| ).
    add( |  { `FIELD` WIDTH = 32 }{ `TYPE(LENGTH,DECIMALS)` WIDTH = 22 }{ `KEY` WIDTH = 5 }DESCRIPTION| ).
    LOOP AT lt_fields INTO DATA(ls_field).
      add( |  { ls_field-name WIDTH = 32 }{ ls_field-type WIDTH = 22 }{ ls_field-keyfld WIDTH = 5 }{ ls_field-text }| ).
    ENDLOOP.
    add( `` ).
  ENDMETHOD.

  METHOD kind_text.
    DATA lv_tab   TYPE tabname.
    DATA lv_class TYPE dd02l-tabclass.

    lv_tab = iv_name.
    SELECT SINGLE tabclass FROM dd02l
      WHERE tabname = @lv_tab AND as4local = 'A'
      INTO @lv_class.
    IF sy-subrc <> 0.
      rv_kind = `CDS entity`.
      RETURN.
    ENDIF.
    CASE lv_class.
      WHEN 'TRANSP' OR 'CLUSTER' OR 'POOL'.
        rv_kind = `table`.
      WHEN 'VIEW'.
        rv_kind = `view`.
      WHEN OTHERS.
        rv_kind = `DDIC object`.
    ENDCASE.
  ENDMETHOD.

  METHOD ddic_fields.
    DATA lt_dfies TYPE STANDARD TABLE OF dfies WITH EMPTY KEY.
    DATA lo_type  TYPE REF TO cl_abap_typedescr.
    DATA lv_tab   TYPE ddobjname.
    DATA lv_text  TYPE string.
    DATA lv_type  TYPE string.

    lv_tab = iv_name.
    CALL FUNCTION 'DDIF_FIELDINFO_GET'
      EXPORTING
        tabname        = lv_tab
        langu          = sy-langu
      TABLES
        dfies_tab      = lt_dfies
      EXCEPTIONS
        not_found      = 1
        internal_error = 2
        OTHERS         = 3.
    IF sy-subrc = 0.
      LOOP AT lt_dfies INTO DATA(ls_dfies).
        IF ls_dfies-fieldname(1) = '.'.
          CONTINUE.
        ENDIF.
        DATA(lv_len) = CONV i( ls_dfies-leng ).
        DATA(lv_dec) = CONV i( ls_dfies-decimals ).
        lv_text = ls_dfies-fieldtext.
        IF lv_text IS INITIAL.
          lv_text = ls_dfies-scrtext_m.
        ENDIF.
        lv_type = |{ ls_dfies-datatype }({ lv_len })|.
        IF lv_dec > 0.
          lv_type = |{ ls_dfies-datatype }({ lv_len },{ lv_dec })|.
        ENDIF.
        APPEND VALUE #( name   = ls_dfies-fieldname
                        type   = lv_type
                        keyfld = COND #( WHEN ls_dfies-keyflag = abap_true THEN `KEY` ELSE `` )
                        text   = lv_text ) TO rt_fields.
      ENDLOOP.
    ENDIF.
    IF rt_fields IS NOT INITIAL.
      RETURN.
    ENDIF.

    " no DDIC field info (for example a CDS view entity): read the structure by RTTI
    cl_abap_typedescr=>describe_by_name(
      EXPORTING  p_name         = iv_name
      RECEIVING  p_descr_ref    = lo_type
      EXCEPTIONS type_not_found = 1
                 OTHERS         = 2 ).
    IF sy-subrc = 0 AND lo_type IS INSTANCE OF cl_abap_structdescr.
      rtti_fields( EXPORTING io_struct = CAST #( lo_type ) CHANGING ct_fields = rt_fields ).
    ENDIF.
  ENDMETHOD.

  METHOD rtti_fields.
    LOOP AT io_struct->get_components( ) INTO DATA(ls_comp).
      IF ls_comp-as_include = abap_true.
        IF ls_comp-type IS INSTANCE OF cl_abap_structdescr.
          rtti_fields( EXPORTING io_struct = CAST #( ls_comp-type ) CHANGING ct_fields = ct_fields ).
        ENDIF.
      ELSE.
        DATA(lv_kind) = ls_comp-type->type_kind.
        DATA(lv_len)  = ls_comp-type->length.
        DATA(lv_dec)  = ls_comp-type->decimals.
        DATA(lv_rel)  = ls_comp-type->get_relative_name( ).
        DATA(lv_type) = |{ lv_kind }({ lv_len })|.
        IF lv_dec > 0.
          lv_type = |{ lv_kind }({ lv_len },{ lv_dec })|.
        ENDIF.
        APPEND VALUE #( name = ls_comp-name type = lv_type text = lv_rel ) TO ct_fields.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_in.
  gv_file = lcl_runner=>f4_open( ).
  IF gv_file IS NOT INITIAL.
    p_in = gv_file.
  ENDIF.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_out.
  gv_file = lcl_runner=>f4_save( ).
  IF gv_file IS NOT INITIAL.
    p_out = gv_file.
  ENDIF.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    screen-active = COND i( WHEN screen-group1 = 'RUN' AND p_exp = abap_true THEN 0
                            WHEN screen-group1 = 'EXP' AND p_run = abap_true THEN 0
                            ELSE 1 ).
    MODIFY SCREEN.
  ENDLOOP.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_gout.
  gv_file = lcl_runner=>f4_save( iv_name = `zfi_sql_runner_format_guide.txt` ).
  IF gv_file IS NOT INITIAL.
    p_gout = gv_file.
  ENDIF.

AT SELECTION-SCREEN.
  IF p_cap < 1.
    MESSAGE TEXT-e03 TYPE 'E'.
  ENDIF.

START-OF-SELECTION.
  IF p_exp = abap_true.
    DATA(lt_names) = VALUE string_table( FOR ls_nam IN s_nam[] WHERE ( sign = 'I' ) ( CONV string( ls_nam-low ) ) ).
    DATA(lo_guide) = NEW lcl_guide( ).
    DATA(lt_guide) = lo_guide->build( iv_cap = p_cap it_names = lt_names ).
    gv_file = p_gout.
    IF gv_file IS INITIAL.
      gv_file = lcl_runner=>f4_save( iv_name = `zfi_sql_runner_format_guide.txt` ).
    ENDIF.
    DATA(lv_ok) = abap_false.
    IF gv_file IS NOT INITIAL.
      lv_ok = lcl_runner=>write_file( iv_file = gv_file it_lines = lt_guide ).
    ENDIF.
    IF lv_ok = abap_true.
      WRITE / |{ TEXT-m02 } { gv_file }|.
    ELSE.
      WRITE / TEXT-e18.
      ULINE.
      LOOP AT lt_guide INTO gv_line.
        WRITE / gv_line.
      ENDLOOP.
    ENDIF.
    RETURN.
  ENDIF.

  IF p_in IS INITIAL.
    MESSAGE TEXT-e17 TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.
  gt_input = lcl_runner=>upload( CONV #( p_in ) ).
  IF gt_input IS INITIAL.
    MESSAGE TEXT-e01 TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  go_runner = NEW #( ).
  go_runner->run( it_lines = gt_input iv_cap = p_cap ).
  IF go_runner->mv_drill = abap_true AND go_runner->mv_refused = abap_false.
    " drill-down file: one step at a time; only the trail file (no data values) is written
    go_runner->drill( iv_input = CONV #( p_in ) iv_file = CONV #( p_out ) ).
    RETURN.
  ENDIF.
  IF go_runner->mt_results IS INITIAL.
    MESSAGE TEXT-e04 TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  CLEAR gv_msg.
  IF p_down = abap_true.
    gv_file = p_out.
    IF gv_file IS INITIAL.
      gv_file = lcl_runner=>f4_save( ).
    ENDIF.
    IF gv_file IS NOT INITIAL.
      gv_msg = go_runner->download( iv_file = gv_file iv_input = CONV #( p_in ) ).
    ENDIF.
  ENDIF.

  FORMAT COLOR COL_HEADING INTENSIFIED ON.
  gv_line = |{ TEXT-h01 }  { sy-sysid }/{ sy-mandt }  { sy-datum DATE = ISO } { sy-uzeit TIME = ISO }|.
  WRITE / gv_line.
  FORMAT COLOR OFF.
  WRITE / TEXT-h02.
  IF go_runner->mv_refused = abap_true.
    FORMAT COLOR COL_NEGATIVE INTENSIFIED ON.
    WRITE / TEXT-e05.
    FORMAT COLOR OFF.
  ENDIF.
  IF gv_msg IS NOT INITIAL.
    WRITE / gv_msg.
  ENDIF.
  ULINE.
  FORMAT COLOR COL_HEADING INTENSIFIED OFF.
  gv_line = |{ 'ID' WIDTH = 10 }{ 'STATUS' WIDTH = 8 }{ 'ROWS' WIDTH = 8 ALIGN = RIGHT }{ 'MS' WIDTH = 8 ALIGN = RIGHT }  TITLE / MESSAGE / SQL|.
  WRITE / gv_line.
  FORMAT COLOR OFF.
  ULINE.

  LOOP AT go_runner->mt_results INTO gs_res.
    gv_idx = sy-tabix.
    IF gs_res-status = lcl_runner=>c_ok.
      FORMAT COLOR COL_POSITIVE INTENSIFIED OFF.
    ELSE.
      FORMAT COLOR COL_NEGATIVE INTENSIFIED OFF.
    ENDIF.
    gv_line = |{ gs_res-id WIDTH = 10 }{ gs_res-status WIDTH = 8 }{ gs_res-rows WIDTH = 8 ALIGN = RIGHT }{ gs_res-ms WIDTH = 8 ALIGN = RIGHT }  { gs_res-title }|.
    WRITE / gv_line.
    HIDE gv_idx.
    FORMAT COLOR OFF.
    gt_chunks = lcl_runner=>chunks( iv_text = gs_res-message iv_width = 200 ).
    LOOP AT gt_chunks INTO gv_line.
      WRITE /37 gv_line.
      HIDE gv_idx.
    ENDLOOP.
    gt_chunks = lcl_runner=>chunks( iv_text = gs_res-sql iv_width = 200 ).
    LOOP AT gt_chunks INTO gv_line.
      WRITE /37 gv_line COLOR COL_NORMAL INTENSIFIED OFF.
      HIDE gv_idx.
    ENDLOOP.
    SKIP.
  ENDLOOP.
  CLEAR gv_idx.

AT LINE-SELECTION.
  IF gv_idx > 0.
    go_runner->show_result( gv_idx ).
    CLEAR gv_idx.
  ENDIF.
