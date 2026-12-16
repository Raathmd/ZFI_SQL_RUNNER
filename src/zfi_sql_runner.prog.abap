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

    METHODS run
      IMPORTING it_lines TYPE string_table
                iv_cap   TYPE i.
    METHODS show_result
      IMPORTING iv_index TYPE i.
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
      END OF ty_prep,
      tt_prep TYPE STANDARD TABLE OF ty_prep WITH EMPTY KEY.

    DATA mt_comp   TYPE tt_comp.
    DATA mt_entity TYPE tt_entity.
    DATA mt_issue  TYPE tt_issue.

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

    CLEAR: mt_results, mt_issue, mv_refused.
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
          WHEN c_tag_title OR c_tag_from OR c_tag_fields OR c_tag_where OR c_tag_groupby OR c_tag_having OR c_tag_orderby OR c_tag_maxrows.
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
            ENDCASE.
          WHEN OTHERS.
            " comment line such as #* or #-- ; an unknown word tag is refused
            lv_up = to_upper( lv_second ).
            IF lv_up CA sy-abcde.
              lv_block = COND i( WHEN lv_open = abap_true THEN lines( rt_queries ) + 1 ELSE 0 ).
              add_issue( iv_index = lv_block iv_text = |#{ lv_rest } [{ TEXT-e08 }]| ).
            ENDIF.
            CLEAR lv_tag.
        ENDCASE.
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

    rs_result-id      = is_query-id.
    rs_result-title   = clean( is_query-title ).
    rs_result-sql     = is_prep-sql.
    rs_result-columns = is_prep-columns.
    rs_result-status  = c_error.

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
      lv_sql_fields = `*`.
    ELSE.
      LOOP AT lt_items INTO DATA(lv_item).
        parse_item( EXPORTING iv_item = lv_item it_sources = lt_sources CHANGING ct_cols = lt_cols ).
      ENDLOOP.
      DATA(lt_components) = VALUE abap_component_tab( FOR col1 IN lt_cols ( name = col1-name type = col1-type ) ).
      lo_struct = cl_abap_structdescr=>get( lt_components ).
      cs_prep-columns = VALUE #( FOR col2 IN lt_cols ( col2-name ) ).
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
    DATA lx_any  TYPE REF TO cx_root.

    LOOP AT it_queries INTO DATA(ls_query).
      DATA(lv_idx) = sy-tabix.
      CLEAR ls_prep.
      " step 1: keyword and native SQL guard on every clause that reaches the SELECT
      scan( iv_index = lv_idx iv_where = `FROM`    iv_text = ls_query-from_clause ).
      scan( iv_index = lv_idx iv_where = `FIELDS`  iv_text = ls_query-field_list ).
      scan( iv_index = lv_idx iv_where = `WHERE`   iv_text = ls_query-where_cond ).
      scan( iv_index = lv_idx iv_where = `GROUPBY` iv_text = ls_query-group_by ).
      scan( iv_index = lv_idx iv_where = `HAVING`  iv_text = ls_query-having_cond ).
      scan( iv_index = lv_idx iv_where = `ORDERBY` iv_text = ls_query-order_by ).
      scan( iv_index = lv_idx iv_where = `MAXROWS` iv_text = ls_query-max_rows ).
      " step 2: only a query that passed step 1 is resolved and syntax checked
      DATA(lv_clean) = xsdbool( NOT line_exists( mt_issue[ qidx = lv_idx ] ) ).
      IF lv_clean = abap_true.
        TRY.
            prepare( EXPORTING is_query = ls_query iv_cap = iv_cap CHANGING cs_prep = ls_prep ).
            DATA(lv_msg) = check_syntax( ls_prep ).
            IF lv_msg IS NOT INITIAL.
              add_issue( iv_index = lv_idx iv_text = |{ TEXT-e11 } { lv_msg }| ).
            ENDIF.
          CATCH cx_root INTO lx_any.
            add_issue( iv_index = lv_idx iv_text = |{ TEXT-e14 } { err_text( lx_any ) }| ).
        ENDTRY.
      ENDIF.
      APPEND ls_prep TO et_prep.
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

    lt_source = VALUE #( ( `REPORT zfi_sql_check.` ) ( `START-OF-SELECTION.` ) ).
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
    add( `nothing before or after the file. The user will describe the data they want: turn each question` ).
    add( `into one query block. Use only tables and CDS entities that exist; the FIELD LISTS section at the end` ).
    add( `gives the exact field names for the ones the user asked about. The runner only reads data: it runs` ).
    add( `nothing but a SELECT, and it refuses the WHOLE file if any rule below is broken.` ).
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
    add( `   A number with decimals must be written as a quoted literal. An unclosed quote is refused.` ).
    add( `3. A semicolon anywhere (also inside a literal) is refused.` ).
    add( `4. The runner builds the SELECT itself from the tags, so the file never holds a statement of its own.` ).
    add( `   Text that belongs to no tag is refused, and so is an unknown tag such as #NOTE. Comments and the` ).
    add( `   #TITLE text are not scanned.` ).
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
