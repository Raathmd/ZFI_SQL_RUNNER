REPORT zabap_sql_runner.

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

"! One pasted ABAP SQL SELECT: normalize, check, prepare the result type, run, show.
CLASS lcl_runner DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES tt_lines TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    CLASS-METHODS allowed
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS run
      IMPORTING it_lines TYPE tt_lines
                iv_max   TYPE i.
    CLASS-METHODS ai_guide
      RETURNING VALUE(rt_lines) TYPE tt_lines.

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
      BEGIN OF ty_tok,
        text  TYPE string,
        start TYPE i,
        end   TYPE i,
        depth TYPE i,
      END OF ty_tok,
      tt_tok TYPE STANDARD TABLE OF ty_tok WITH EMPTY KEY,
      BEGIN OF ty_query,
        distinct    TYPE abap_bool,
        single      TYPE abap_bool,
        field_list  TYPE string,
        from_clause TYPE string,
        where_cond  TYPE string,
        group_by    TYPE string,
        having_cond TYPE string,
        order_by    TYPE string,
        up_to       TYPE i,
      END OF ty_query,
      BEGIN OF ty_prep,
        distinct    TYPE abap_bool,
        from_clause TYPE string,
        field_list  TYPE string,
        where_cond  TYPE string,
        group_by    TYPE string,
        having_cond TYPE string,
        order_by    TYPE string,
        max_rows    TYPE i,
        columns     TYPE string_table,
        struct      TYPE REF TO cl_abap_structdescr,
      END OF ty_prep,
      BEGIN OF ty_result,
        ref     TYPE REF TO data,
        rows    TYPE i,
        ms      TYPE i,
        message TYPE string,
      END OF ty_result.

    DATA mt_comp   TYPE tt_comp.
    DATA mt_entity TYPE tt_entity.
    DATA mt_issue  TYPE string_table.

    METHODS normalize_input
      IMPORTING it_lines         TYPE tt_lines
      RETURNING VALUE(rv_text)   TYPE string.
    METHODS tokenize
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rt_tok)  TYPE tt_tok.
    METHODS parse_select
      IMPORTING iv_text           TYPE string
      RETURNING VALUE(rs_query)   TYPE ty_query
      RAISING   lcx_error.
    METHODS check_words
      IMPORTING iv_text TYPE string.
    METHODS prepare
      IMPORTING is_query        TYPE ty_query
                iv_max          TYPE i
      RETURNING VALUE(rs_prep)  TYPE ty_prep
      RAISING   lcx_error.
    METHODS check_syntax
      IMPORTING is_prep           TYPE ty_prep
      RETURNING VALUE(rv_message) TYPE string.
    METHODS split_source
      IMPORTING iv_text         TYPE string
      RETURNING VALUE(rt_lines) TYPE tt_lines.
    METHODS execute
      IMPORTING is_prep           TYPE ty_prep
      RETURNING VALUE(rs_result)  TYPE ty_result.
    METHODS show
      IMPORTING is_result TYPE ty_result
                is_prep   TYPE ty_prep.
    METHODS refuse.
    METHODS add_issue
      IMPORTING iv_text TYPE string.
    METHODS sql_text
      IMPORTING is_prep         TYPE ty_prep
      RETURNING VALUE(rv_text)  TYPE string.
    METHODS agg_functions
      RETURNING VALUE(rt_words) TYPE string_table.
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
    METHODS check_auth
      IMPORTING iv_name           TYPE string
      RETURNING VALUE(rv_message) TYPE string.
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
    METHODS clean
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    METHODS err_text
      IMPORTING ix_error       TYPE REF TO cx_root
      RETURNING VALUE(rv_text) TYPE string.
ENDCLASS.

"! The edit box on selection screen 1000: a text edit control in a docking container.
CLASS lcl_editor DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-METHODS create.
    CLASS-METHODS free.
    CLASS-METHODS read.
    CLASS-METHODS set
      IMPORTING it_lines TYPE lcl_runner=>tt_lines.
    CLASS-METHODS get
      RETURNING VALUE(rt_lines) TYPE lcl_runner=>tt_lines.
    CLASS-METHODS paste.
    CLASS-METHODS copy
      IMPORTING it_lines TYPE lcl_runner=>tt_lines.
    CLASS-DATA gt_lines TYPE lcl_runner=>tt_lines.

  PRIVATE SECTION.
    CLASS-DATA go_dock TYPE REF TO cl_gui_docking_container.
    CLASS-DATA go_edit TYPE REF TO cl_gui_textedit.
ENDCLASS.

TABLES sscrfields.

DATA go_runner TYPE REF TO lcl_runner.

SELECTION-SCREEN FUNCTION KEY 1.   " Paste from clipboard
SELECTION-SCREEN FUNCTION KEY 2.   " Copy SQL
SELECTION-SCREEN FUNCTION KEY 3.   " Clear
SELECTION-SCREEN FUNCTION KEY 4.   " Copy AI guide

SELECTION-SCREEN BEGIN OF LINE.
  SELECTION-SCREEN COMMENT 1(20) TEXT-c01 FOR FIELD p_max.
  PARAMETERS p_max TYPE i DEFAULT 1000 OBLIGATORY.
SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN COMMENT /1(79) TEXT-c02.


CLASS lcl_runner IMPLEMENTATION.

  METHOD allowed.
    " the only system / client combinations in which the tool may run
    rv_ok = xsdbool( ( sy-sysid = 'TA1' AND sy-mandt = '100' )
                  OR ( sy-sysid = 'DA1' AND sy-mandt = '100' )
                  OR ( sy-sysid = 'DA1' AND sy-mandt = '110' ) ).
  ENDMETHOD.

  METHOD run.
    DATA ls_query  TYPE ty_query.
    DATA ls_prep   TYPE ty_prep.
    DATA ls_result TYPE ty_result.
    DATA lx_any    TYPE REF TO cx_root.

    CLEAR: mt_issue, mt_comp, mt_entity.

    " 1. text: strip one outer markdown fence, join the lines, drop one trailing period
    DATA(lv_text) = normalize_input( it_lines ).
    IF lv_text IS INITIAL.
      add_issue( CONV string( TEXT-e01 ) ).
      refuse( ).
      RETURN.
    ENDIF.

    " 2. keyword / character guard on the whole text (outside literals)
    check_words( lv_text ).
    IF mt_issue IS NOT INITIAL.
      refuse( ).
      RETURN.
    ENDIF.

    " 3. it must be one SELECT, split into its clauses
    TRY.
        ls_query = parse_select( lv_text ).
      CATCH lcx_error INTO lx_any.
        add_issue( err_text( lx_any ) ).
        refuse( ).
        RETURN.
    ENDTRY.

    " 4. sources, display authority and the result row type
    TRY.
        ls_prep = prepare( is_query = ls_query iv_max = iv_max ).
      CATCH cx_root INTO lx_any.
        add_issue( err_text( lx_any ) ).
        refuse( ).
        RETURN.
    ENDTRY.

    " 5. this system's ABAP compiler checks the statement
    TRY.
        DATA(lv_msg) = check_syntax( ls_prep ).
        IF lv_msg IS NOT INITIAL.
          add_issue( |{ TEXT-e11 } { lv_msg }| ).
        ENDIF.
      CATCH cx_root INTO lx_any.
        add_issue( err_text( lx_any ) ).
    ENDTRY.
    IF mt_issue IS NOT INITIAL.
      refuse( ).
      RETURN.
    ENDIF.

    " 6. run it
    ls_result = execute( ls_prep ).
    IF ls_result-ref IS NOT BOUND.
      MESSAGE |{ TEXT-e03 } { ls_result-message }| TYPE 'I' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    show( is_result = ls_result is_prep = ls_prep ).
  ENDMETHOD.

  METHOD normalize_input.
    DATA lt_lines TYPE tt_lines.
    DATA lv_first TYPE i.
    DATA lv_last  TYPE i.
    DATA lv_line  TYPE string.
    DATA lv_fence TYPE abap_bool.

    DATA(lv_cr) = substring( val = cl_abap_char_utilities=>cr_lf len = 1 ).
    LOOP AT it_lines INTO lv_line.
      lv_line = replace( val = lv_line sub = lv_cr with = ` ` occ = 0 ).
      lv_line = replace( val = lv_line sub = cl_abap_char_utilities=>horizontal_tab with = ` ` occ = 0 ).
      APPEND lv_line TO lt_lines.
    ENDLOOP.

    " one outer markdown code fence: the first non-blank line starts with three backticks,
    " the last non-blank line is three backticks
    LOOP AT lt_lines INTO lv_line.
      DATA(lv_trim) = condense( lv_line ).
      IF lv_trim IS NOT INITIAL.
        IF lv_first = 0.
          lv_first = sy-tabix.
        ENDIF.
        lv_last = sy-tabix.
      ENDIF.
    ENDLOOP.
    IF lv_last > lv_first.
      DATA(lv_open) = condense( lt_lines[ lv_first ] ).
      DATA(lv_close) = condense( lt_lines[ lv_last ] ).
      DATA(lv_open_len) = strlen( lv_open ).
      IF lv_open_len >= 3 AND lv_close = ````````.
        IF substring( val = lv_open len = 3 ) = ````````.
          lv_fence = abap_true.
        ENDIF.
      ENDIF.
    ENDIF.
    IF lv_fence = abap_true.
      DELETE lt_lines INDEX lv_last.
      DELETE lt_lines INDEX lv_first.
    ENDIF.

    rv_text = concat_lines_of( table = lt_lines sep = ` ` ).
    rv_text = shift_left( val = shift_right( val = rv_text ) ).
    " a byte order mark or similar noise in front of SELECT is dropped
    WHILE strlen( rv_text ) > 0.
      DATA(lv_c) = to_upper( substring( val = rv_text len = 1 ) ).
      IF lv_c CA sy-abcde OR lv_c CA `0123456789'"(/`.
        EXIT.
      ENDIF.
      IF lv_c = ` `.
        EXIT.
      ENDIF.
      rv_text = substring( val = rv_text off = 1 ).
    ENDWHILE.
    rv_text = shift_left( val = rv_text ).
    DATA(lv_len) = strlen( rv_text ).
    IF lv_len > 0.
      IF substring( val = rv_text off = lv_len - 1 len = 1 ) = `.`.
        rv_text = substring( val = rv_text len = lv_len - 1 ).
        rv_text = shift_right( val = rv_text ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD tokenize.
    " words outside quotes, and single symbols; a quoted literal is one token
    CONSTANTS lc_word TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_/~.`.
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA ls_tok   TYPE ty_tok.
    DATA lv_open  TYPE abap_bool.
    DATA lv_depth TYPE i.
    DATA lv_word  TYPE abap_bool.

    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      lv_c = substring( val = iv_text off = lv_i len = 1 ).
      IF lv_quote IS NOT INITIAL.
        ls_tok-text = ls_tok-text && lv_c.
        IF lv_c = lv_quote.
          CLEAR lv_quote.
        ENDIF.
      ELSEIF lv_c = `'` OR lv_c = ````.
        IF lv_open = abap_true AND lv_word = abap_true.
          ls_tok-end = lv_i.
          APPEND ls_tok TO rt_tok.
          CLEAR ls_tok.
        ENDIF.
        IF lv_open = abap_false OR lv_word = abap_true.
          CLEAR ls_tok.
          ls_tok-start = lv_i.
          ls_tok-depth = lv_depth.
        ENDIF.
        lv_open  = abap_true.
        lv_word  = abap_false.
        lv_quote = lv_c.
        ls_tok-text = ls_tok-text && lv_c.
      ELSEIF lv_c CA lc_word.
        IF lv_open = abap_true AND lv_word = abap_false.
          ls_tok-end = lv_i.
          APPEND ls_tok TO rt_tok.
          CLEAR ls_tok.
        ENDIF.
        IF lv_open = abap_false.
          ls_tok-start = lv_i.
          ls_tok-depth = lv_depth.
          lv_open = abap_true.
        ENDIF.
        lv_word = abap_true.
        ls_tok-text = ls_tok-text && lv_c.
      ELSE.
        IF lv_open = abap_true.
          ls_tok-end = lv_i.
          APPEND ls_tok TO rt_tok.
          CLEAR: ls_tok, lv_open, lv_word.
        ENDIF.
        IF lv_c <> ` `.
          IF lv_c = `(`.
            lv_depth += 1.
          ENDIF.
          APPEND VALUE ty_tok( text = lv_c start = lv_i end = lv_i + 1
                               depth = COND #( WHEN lv_c = `(` THEN lv_depth - 1 ELSE lv_depth ) ) TO rt_tok.
          IF lv_c = `)`.
            lv_depth -= 1.
          ENDIF.
        ENDIF.
      ENDIF.
      lv_i += 1.
    ENDWHILE.
    IF lv_open = abap_true.
      ls_tok-end = lv_len.
      APPEND ls_tok TO rt_tok.
    ENDIF.
  ENDMETHOD.

  METHOD check_words.
    " refused words and characters, whole words only, outside quoted literals
    DATA lv_quote TYPE string.
    DATA lv_c     TYPE string.
    DATA lv_mask  TYPE string.
    DATA lv_word  TYPE string.
    DATA lt_tok   TYPE string_table.
    CONSTANTS lc_word TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/`.

    DATA(lt_bad) = VALUE string_table(
      ( `INSERT` ) ( `UPDATE` ) ( `DELETE` ) ( `MODIFY` ) ( `MERGE` ) ( `UPSERT` ) ( `REPLACE` )
      ( `TRUNCATE` ) ( `DROP` ) ( `CREATE` ) ( `ALTER` ) ( `RENAME` ) ( `GRANT` ) ( `REVOKE` )
      ( `COMMIT` ) ( `ROLLBACK` ) ( `CALL` ) ( `EXEC` ) ( `EXECUTE` ) ( `LOCK` )
      ( `INTO` ) ( `APPENDING` ) ( `CONNECTION` ) ( `WITH` ) ( `UNION` ) ( `INTERSECT` ) ( `EXCEPT` )
      ( `SPECIFIED` ) ( `BYPASSING` ) ( `PRIVILEGED` ) ( `OFFSET` ) ( `PACKAGE` )
      ( `LIMIT` ) ( `TOP` ) ).

    IF iv_text CS `;`.
      add_issue( CONV string( TEXT-e04 ) ).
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
      ELSEIF lv_c = `'` OR lv_c = ````.
        lv_quote = lv_c.
        lv_c = ` `.
      ENDIF.
      lv_mask = lv_mask && lv_c.
    ENDWHILE.
    IF lv_quote IS NOT INITIAL.
      add_issue( CONV string( TEXT-e10 ) ).
    ENDIF.

    " characters of native SQL or of other ABAP statements
    LOOP AT VALUE string_table( ( `"` ) ( `|` ) ( `:` ) ( `.` ) ( `@` ) ( `{` ) ( `}` ) ( `#` ) ) INTO DATA(lv_char).
      IF lv_mask CS lv_char.
        add_issue( |{ TEXT-e05 } { lv_char }| ).
      ENDIF.
    ENDLOOP.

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
    SPLIT lv_word AT space INTO TABLE lt_tok.
    LOOP AT lt_tok INTO DATA(lv_tok) WHERE table_line IS NOT INITIAL.
      IF line_exists( lt_bad[ table_line = lv_tok ] ).
        add_issue( |{ TEXT-e06 } { lv_tok }| ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD parse_select.
    " SELECT [SINGLE] [DISTINCT] <fields> FROM <source> [WHERE] [GROUP BY] [HAVING] [ORDER BY] [UP TO n ROWS]
    " or    SELECT [SINGLE] [DISTINCT] FROM <source> FIELDS <fields> ...
    DATA lv_pos    TYPE i.
    DATA lv_fields_at TYPE i.
    DATA lv_from_at   TYPE i.
    DATA lv_end_list  TYPE i.
    DATA lv_clause TYPE string.
    DATA lv_start  TYPE i.

    DATA(lt_tok) = tokenize( iv_text ).
    DATA(lv_n) = lines( lt_tok ).
    IF lv_n = 0.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e01 ).
    ENDIF.

    lv_pos = 1.
    IF to_upper( lt_tok[ 1 ]-text ) <> `SELECT` OR lt_tok[ 1 ]-depth <> 0.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ TEXT-e07 } { lt_tok[ 1 ]-text }|.
    ENDIF.
    lv_pos = 2.
    IF lv_pos <= lv_n AND to_upper( lt_tok[ lv_pos ]-text ) = `SINGLE`.
      rs_query-single = abap_true.
      lv_pos += 1.
    ENDIF.
    IF lv_pos <= lv_n AND to_upper( lt_tok[ lv_pos ]-text ) = `DISTINCT`.
      rs_query-distinct = abap_true.
      lv_pos += 1.
    ENDIF.

    " clause keywords at depth 0 after the SELECT options
    DATA(lv_i) = lv_pos.
    WHILE lv_i <= lv_n.
      DATA(ls_tok) = lt_tok[ lv_i ].
      IF ls_tok-depth = 0.
        DATA(lv_word) = to_upper( ls_tok-text ).
        CASE lv_word.
          WHEN `FROM`.
            IF lv_from_at = 0.
              lv_from_at = lv_i.
            ENDIF.
          WHEN `FIELDS`.
            IF lv_fields_at = 0.
              lv_fields_at = lv_i.
            ENDIF.
        ENDCASE.
      ENDIF.
      lv_i += 1.
    ENDWHILE.
    IF lv_from_at = 0.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e08 ).
    ENDIF.

    DATA(lv_new_syntax) = xsdbool( lv_from_at = lv_pos ).
    IF lv_new_syntax = abap_true.
      IF lv_fields_at = 0.
        " SELECT FROM <source> without FIELDS means all fields
        rs_query-field_list = `*`.
      ENDIF.
    ELSE.
      IF lv_fields_at <> 0.
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e09 ).
      ENDIF.
      lv_end_list = lv_from_at.
      rs_query-field_list = substring( val = iv_text off = lt_tok[ lv_pos ]-start
                                       len = lt_tok[ lv_end_list ]-start - lt_tok[ lv_pos ]-start ).
    ENDIF.

    " walk the clauses that follow FROM
    DATA(lv_from_start) = lt_tok[ lv_from_at ]-end.
    lv_clause = `FROM`.
    lv_start = lv_from_start.
    lv_i = lv_from_at + 1.
    WHILE lv_i <= lv_n + 1.
      DATA(lv_next) = VALUE string( ).
      DATA(lv_next_start) = strlen( iv_text ).
      DATA(lv_next_end) = strlen( iv_text ).
      DATA(lv_skip) = 1.
      IF lv_i <= lv_n.
        ls_tok = lt_tok[ lv_i ].
        IF ls_tok-depth = 0.
          lv_word = to_upper( ls_tok-text ).
          CASE lv_word.
            WHEN `WHERE` OR `HAVING` OR `FIELDS`.
              lv_next = lv_word.
            WHEN `GROUP` OR `ORDER`.
              IF lv_i < lv_n AND to_upper( lt_tok[ lv_i + 1 ]-text ) = `BY`.
                lv_next = lv_word.
                lv_skip = 2.
              ENDIF.
            WHEN `UP`.
              IF lv_i < lv_n AND to_upper( lt_tok[ lv_i + 1 ]-text ) = `TO`.
                lv_next = lv_word.
                lv_skip = 2.
              ENDIF.
          ENDCASE.
          IF lv_next IS NOT INITIAL.
            lv_next_start = ls_tok-start.
            lv_next_end = lt_tok[ lv_i + lv_skip - 1 ]-end.
          ENDIF.
        ENDIF.
      ELSE.
        lv_next = `END`.
      ENDIF.

      IF lv_next IS NOT INITIAL.
        DATA(lv_part) = substring( val = iv_text off = lv_start len = lv_next_start - lv_start ).
        lv_part = shift_left( val = shift_right( val = lv_part ) ).
        CASE lv_clause.
          WHEN `FROM`.   rs_query-from_clause = lv_part.
          WHEN `FIELDS`. rs_query-field_list  = lv_part.
          WHEN `WHERE`.  rs_query-where_cond  = lv_part.
          WHEN `GROUP`.  rs_query-group_by    = lv_part.
          WHEN `HAVING`. rs_query-having_cond = lv_part.
          WHEN `ORDER`.  rs_query-order_by    = lv_part.
          WHEN `UP`.
            " n ROWS
            DATA(lt_up) = VALUE string_table( ).
            SPLIT lv_part AT space INTO TABLE lt_up.
            DELETE lt_up WHERE table_line IS INITIAL.
            DATA(lv_up_n) = lines( lt_up ).
            IF lv_up_n < 1 OR lv_up_n > 2 OR ( lv_up_n = 2 AND to_upper( lt_up[ 2 ] ) <> `ROWS` )
               OR lt_up[ 1 ] CN `0123456789`.
              RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ TEXT-e12 } { lv_part }|.
            ENDIF.
            rs_query-up_to = lt_up[ 1 ].
            IF rs_query-up_to < 1.
              RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ TEXT-e12 } { lv_part }|.
            ENDIF.
        ENDCASE.
        IF lv_next = `END`.
          EXIT.
        ENDIF.
        " clauses must come in the ABAP SQL order and only once
        DATA(lv_order_prev) = SWITCH i( lv_clause WHEN `FROM` THEN 1 WHEN `FIELDS` THEN 2 WHEN `WHERE` THEN 3
                                                  WHEN `GROUP` THEN 4 WHEN `HAVING` THEN 5 WHEN `ORDER` THEN 6 ELSE 7 ).
        DATA(lv_order_next) = SWITCH i( lv_next WHEN `FIELDS` THEN 2 WHEN `WHERE` THEN 3 WHEN `GROUP` THEN 4
                                                 WHEN `HAVING` THEN 5 WHEN `ORDER` THEN 6 ELSE 7 ).
        IF lv_order_next <= lv_order_prev OR ( lv_next = `FIELDS` AND lv_new_syntax = abap_false ).
          RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ TEXT-e13 } { lv_next }|.
        ENDIF.
        lv_clause = lv_next.
        lv_start = lv_next_end.
        lv_i += lv_skip.
        CONTINUE.
      ENDIF.
      lv_i += 1.
    ENDWHILE.

    IF rs_query-from_clause IS INITIAL.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e08 ).
    ENDIF.
    IF rs_query-field_list IS INITIAL.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e14 ).
    ENDIF.
    IF lv_new_syntax = abap_false AND lv_pos >= lv_from_at.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e14 ).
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

    " row limit: the UP TO of the statement, but never more than Max rows
    DATA(lv_max) = iv_max.
    IF is_query-up_to > 0 AND is_query-up_to < lv_max.
      lv_max = is_query-up_to.
    ENDIF.
    IF is_query-single = abap_true AND lv_max > 1.
      lv_max = 1.
    ENDIF.

    " sources and authority (FROM plus any subqueries in WHERE / HAVING)
    DATA(lt_sources) = parse_sources( |FROM { lv_from }| ).
    IF lt_sources IS INITIAL.
      RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e08 ).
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
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = CONV string( TEXT-e17 ).
      ENDIF.
      DATA(lv_entity) = lt_sources[ 1 ]-name.
      lo_struct = get_entity( lv_entity ).
      rs_prep-columns = VALUE #( FOR comp IN mt_comp WHERE ( entity = lv_entity ) ( comp-name ) ).
      lv_sql_fields = `*`.
    ELSE.
      LOOP AT lt_items INTO DATA(lv_item).
        IF lv_item CS `*` AND lv_item <> `*`.
          " t~* : all fields of one source of a join
          DATA(lv_star) = condense( to_upper( lv_item ) ).
          IF lv_star NS `(`.
            RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |{ TEXT-e17 } ({ lv_item })|.
          ENDIF.
        ENDIF.
        parse_item( EXPORTING iv_item = lv_item it_sources = lt_sources CHANGING ct_cols = lt_cols ).
      ENDLOOP.
      DATA(lt_components) = VALUE abap_component_tab( FOR col1 IN lt_cols ( name = col1-name type = col1-type ) ).
      lo_struct = cl_abap_structdescr=>get( lt_components ).
      rs_prep-columns = VALUE #( FOR col2 IN lt_cols ( col2-name ) ).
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

    rs_prep-distinct    = is_query-distinct.
    rs_prep-from_clause = lv_from.
    rs_prep-field_list  = lv_sql_fields.
    rs_prep-where_cond  = lv_where.
    rs_prep-group_by    = lv_group.
    rs_prep-having_cond = lv_having.
    rs_prep-order_by    = lv_order.
    rs_prep-max_rows    = lv_max.
    rs_prep-struct      = lo_struct.
  ENDMETHOD.

  METHOD sql_text.
    rv_text = `SELECT`.
    IF is_prep-distinct = abap_true.
      rv_text = |{ rv_text } DISTINCT|.
    ENDIF.
    rv_text = |{ rv_text } { is_prep-field_list } FROM { is_prep-from_clause }|.
    IF is_prep-where_cond IS NOT INITIAL.
      rv_text = |{ rv_text } WHERE { is_prep-where_cond }|.
    ENDIF.
    IF is_prep-group_by IS NOT INITIAL.
      rv_text = |{ rv_text } GROUP BY { is_prep-group_by }|.
    ENDIF.
    IF is_prep-having_cond IS NOT INITIAL.
      rv_text = |{ rv_text } HAVING { is_prep-having_cond }|.
    ENDIF.
    IF is_prep-order_by IS NOT INITIAL.
      rv_text = |{ rv_text } ORDER BY { is_prep-order_by }|.
    ENDIF.
    rv_text = |{ rv_text } UP TO { is_prep-max_rows } ROWS|.
  ENDMETHOD.

  METHOD check_syntax.
    " the compiler of this release checks a copy of the statement in memory;
    " the copy is never generated, stored or submitted, and nothing is read from the database
    DATA lt_source TYPE tt_lines.
    DATA lv_msg    TYPE c LENGTH 240.
    DATA lv_word   TYPE c LENGTH 240.
    DATA lv_line   TYPE i.
    DATA lv_prog   TYPE trdir-name.
    DATA ls_dir    TYPE trdir.

    DATA(lv_stmt) = |SELECT |.
    IF is_prep-distinct = abap_true.
      lv_stmt = |{ lv_stmt }DISTINCT |.
    ENDIF.
    lv_stmt = |{ lv_stmt }FROM { is_prep-from_clause } FIELDS { is_prep-field_list }|.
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

    lt_source = VALUE #( ( `REPORT zabap_sql_check.` ) ( `START-OF-SELECTION.` ) ).
    APPEND LINES OF split_source( lv_stmt ) TO lt_source.

    lv_prog = `ZABAP_SQL_CHECK`.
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
        rv_message = |{ lv_text } [{ lv_bad }]|.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD execute.
    DATA lx_any TYPE REF TO cx_root.
    DATA lv_t0  TYPE i.
    DATA lv_t1  TYPE i.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.

    DATA(lv_from)   = is_prep-from_clause.
    DATA(lv_fields) = is_prep-field_list.
    DATA(lv_where)  = is_prep-where_cond.
    DATA(lv_group)  = is_prep-group_by.
    DATA(lv_having) = is_prep-having_cond.
    DATA(lv_order)  = is_prep-order_by.
    DATA(lv_max)    = is_prep-max_rows.

    TRY.
        DATA(lo_table) = cl_abap_tabledescr=>get( p_line_type = is_prep-struct ).
        CREATE DATA rs_result-ref TYPE HANDLE lo_table.
        ASSIGN rs_result-ref->* TO <lt_data>.

        GET RUN TIME FIELD lv_t0.
        IF is_prep-distinct = abap_true.
          SELECT DISTINCT FROM (lv_from)
            FIELDS (lv_fields)
            WHERE (lv_where)
            GROUP BY (lv_group)
            HAVING (lv_having)
            ORDER BY (lv_order)
            INTO CORRESPONDING FIELDS OF TABLE @<lt_data>
            UP TO @lv_max ROWS.
        ELSE.
          SELECT FROM (lv_from)
            FIELDS (lv_fields)
            WHERE (lv_where)
            GROUP BY (lv_group)
            HAVING (lv_having)
            ORDER BY (lv_order)
            INTO CORRESPONDING FIELDS OF TABLE @<lt_data>
            UP TO @lv_max ROWS.
        ENDIF.
        GET RUN TIME FIELD lv_t1.

        rs_result-ms   = ( lv_t1 - lv_t0 ) / 1000.
        rs_result-rows = lines( <lt_data> ).
        IF rs_result-rows >= lv_max.
          rs_result-message = |{ TEXT-m02 } { lv_max }|.
        ENDIF.

      CATCH cx_root INTO lx_any.
        CLEAR rs_result-ref.
        rs_result-message = err_text( lx_any ).
    ENDTRY.
  ENDMETHOD.

  METHOD show.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.

    ASSIGN is_result-ref->* TO <lt_data>.
    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_salv)
                                CHANGING  t_table      = <lt_data> ).
        lo_salv->get_functions( )->set_all( abap_true ).
        DATA(lv_header) = |{ TEXT-h01 } { is_result-rows } { TEXT-h02 } { is_result-ms } ms|.
        lo_salv->get_display_settings( )->set_list_header( lv_header ).

        DATA(lo_grid) = NEW cl_salv_form_layout_grid( ).
        DATA(lv_rows) = |{ is_result-rows }|.
        IF is_result-message IS NOT INITIAL.
          lv_rows = |{ lv_rows }  ({ is_result-message })|.
        ENDIF.
        lo_grid->create_label( row = 1 column = 1 text = TEXT-h03 ).
        lo_grid->create_text( row = 1 column = 2 text = lv_rows ).
        DATA(lv_sql) = sql_text( is_prep ).
        DATA(lv_len) = strlen( lv_sql ).
        IF lv_len > 200.
          lv_sql = substring( val = lv_sql len = 200 ) && ` ...`.
        ENDIF.
        lo_grid->create_label( row = 2 column = 1 text = TEXT-h04 ).
        lo_grid->create_text( row = 2 column = 2 text = lv_sql ).
        lo_salv->set_top_of_list( lo_grid ).

        DATA(lo_columns) = lo_salv->get_columns( ).
        lo_columns->set_optimize( abap_true ).
        LOOP AT is_prep-columns INTO DATA(lv_col).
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
        lo_salv->display( ).
      CATCH cx_salv_msg INTO DATA(lx_salv).
        MESSAGE lx_salv TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD refuse.
    DATA lv_text TYPE string.
    lv_text = concat_lines_of( table = mt_issue sep = | / | ).
    lv_text = |{ TEXT-e02 } { lv_text }|.
    DATA(lv_len) = strlen( lv_text ).
    IF lv_len > 400.
      lv_text = substring( val = lv_text len = 400 ).
    ENDIF.
    MESSAGE lv_text TYPE 'I' DISPLAY LIKE 'E'.
  ENDMETHOD.

  METHOD add_issue.
    IF NOT line_exists( mt_issue[ table_line = iv_text ] ).
      APPEND iv_text TO mt_issue.
    ENDIF.
  ENDMETHOD.

  METHOD agg_functions.
    rt_words = VALUE #( ( `COUNT` ) ( `MAX` ) ( `MIN` ) ( `SUM` ) ( `AVG` ) ).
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
        RAISE EXCEPTION TYPE lcx_error EXPORTING iv_text = |Unknown source "{ iv_src }" in the field list|.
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


  METHOD ai_guide.
    rt_lines = VALUE #(
      ( `Write one ABAP SQL SELECT statement for SAP S/4HANA (ABAP SQL, not native HANA SQL).` )
      ( `Answer with the statement only, optionally inside one markdown code fence. No explanation, no comments.` )
      ( ` ` )
      ( `FORM` )
      ( `  SELECT [DISTINCT] FIELD_1, FIELD_2 FROM Z_TABLE_A [AS a]` )
      ( `         [WHERE ...] [GROUP BY ...] [HAVING ...] [ORDER BY ...] [UP TO n ROWS].` )
      ( `  Joins: Z_TABLE_A AS a LEFT OUTER JOIN Z_TABLE_B AS b ON b~KEY_1 = a~KEY_1` )
      ( `  CDS view with parameters: Z_VIEW_B( P_NAME = 'value' ) AS v` )
      ( ` ` )
      ( `FIELD LIST` )
      ( `  FIELD_1, a~FIELD_2, FIELD_1 AS ALIAS_1, or * (one table or view only)` )
      ( `  COUNT( * ) AS CNT, COUNT( DISTINCT FIELD_1 ) AS CNT, MAX( FIELD_1 ) AS MAX_1,` )
      ( `  MIN( FIELD_1 ) AS MIN_1, SUM( FIELD_1 ) AS SUM_1, AVG( FIELD_1 ) AS AVG_1` )
      ( `  Every aggregate needs an alias (AS name). No other expressions or functions.` )
      ( ` ` )
      ( `RULES` )
      ( `  - Read-only: only SELECT. No INSERT, UPDATE, DELETE, MODIFY, DDL or COMMIT.` )
      ( `  - One statement only. No semicolon. A final period is allowed.` )
      ( `  - No INTO, APPENDING, CLIENT SPECIFIED, BYPASSING BUFFER, CONNECTION, WITH, UNION, OFFSET.` )
      ( `  - Conditions: = <> < > <= >=, AND OR NOT, IN ('a', 'b'), BETWEEN x AND y, LIKE 'A%',` )
      ( `    IS NULL, IS NOT NULL. Subqueries in WHERE / HAVING are allowed.` )
      ( `  - Text, dates and decimal numbers as quoted literals: 'ABC', '20261201', '1.50'.` )
      ( `  - No host variables (@name), no double quotes, no LIMIT / TOP (use UP TO n ROWS).` )
      ( `  - src.field and src~field are both accepted.` )
      ( `  - Only existing table, view or CDS names and their real field names.` ) ).
  ENDMETHOD.

ENDCLASS.

CLASS lcl_editor IMPLEMENTATION.

  METHOD create.
    IF go_edit IS BOUND.
      RETURN.
    ENDIF.
    go_dock = NEW cl_gui_docking_container( repid = sy-repid
                                            dynnr = '1000'
                                            side  = cl_gui_docking_container=>dock_at_bottom
                                            ratio = 82 ).
    go_edit = NEW cl_gui_textedit( parent = go_dock
                                   wordwrap_mode = cl_gui_textedit=>wordwrap_off ).
    go_edit->set_toolbar_mode( cl_gui_textedit=>false ).
    go_edit->set_statusbar_mode( cl_gui_textedit=>false ).
    go_edit->set_font_fixed( cl_gui_textedit=>true ).
    set( gt_lines ).
  ENDMETHOD.

  METHOD free.
    " the controls are released before the result grid; create( ) rebuilds them with gt_lines
    IF go_edit IS BOUND.
      go_edit->free( EXCEPTIONS OTHERS = 1 ).
      CLEAR go_edit.
    ENDIF.
    IF go_dock IS BOUND.
      go_dock->free( EXCEPTIONS OTHERS = 1 ).
      CLEAR go_dock.
    ENDIF.
  ENDMETHOD.

  METHOD read.
    DATA lt_stream TYPE lcl_runner=>tt_lines.
    IF go_edit IS NOT BOUND.
      RETURN.
    ENDIF.
    go_edit->get_text_as_stream( IMPORTING text = lt_stream
                                EXCEPTIONS OTHERS = 1 ).
    cl_gui_cfw=>flush( ).
    IF sy-subrc = 0.
      gt_lines = lt_stream.
    ENDIF.
  ENDMETHOD.

  METHOD set.
    gt_lines = it_lines.
    IF go_edit IS BOUND.
      go_edit->set_text_as_stream( EXPORTING text = gt_lines
                                  EXCEPTIONS OTHERS = 1 ).
      cl_gui_cfw=>flush( ).
    ENDIF.
  ENDMETHOD.

  METHOD get.
    rt_lines = gt_lines.
  ENDMETHOD.

  METHOD paste.
    DATA lt_clip TYPE lcl_runner=>tt_lines.
    DATA lv_len  TYPE i.
    cl_gui_frontend_services=>clipboard_import( IMPORTING data   = lt_clip
                                                         length = lv_len
                                               EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      MESSAGE TEXT-e18 TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
    cl_gui_cfw=>flush( ).
    set( lt_clip ).
  ENDMETHOD.

  METHOD copy.
    DATA lt_clip TYPE lcl_runner=>tt_lines.
    DATA lv_rc   TYPE i.
    lt_clip = it_lines.
    cl_gui_frontend_services=>clipboard_export( IMPORTING data = lt_clip
                                               CHANGING  rc   = lv_rc
                                               EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0.
      MESSAGE TEXT-m01 TYPE 'S'.
    ELSE.
      MESSAGE TEXT-e18 TYPE 'S' DISPLAY LIKE 'E'.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

INITIALIZATION.
  DATA(lv_allowed) = lcl_runner=>allowed( ).
  IF lv_allowed = abap_false.
    MESSAGE |{ TEXT-e19 } { sy-sysid }/{ sy-mandt }| TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE PROGRAM.
  ENDIF.
  sscrfields-functxt_01 = TEXT-f01.
  sscrfields-functxt_02 = TEXT-f02.
  sscrfields-functxt_03 = TEXT-f03.
  sscrfields-functxt_04 = TEXT-f04.

AT SELECTION-SCREEN OUTPUT.
  lcl_editor=>create( ).

AT SELECTION-SCREEN.
  " the edit box is still alive here; read it before the screen is processed further
  lcl_editor=>read( ).
  CASE sscrfields-ucomm.
    WHEN 'FC01'.
      lcl_editor=>paste( ).
    WHEN 'FC02'.
      lcl_editor=>copy( lcl_editor=>get( ) ).
    WHEN 'FC03'.
      lcl_editor=>set( VALUE #( ) ).
    WHEN 'FC04'.
      lcl_editor=>copy( lcl_runner=>ai_guide( ) ).
  ENDCASE.

START-OF-SELECTION.
  lcl_editor=>free( ).
  " checked again right before anything runs
  lv_allowed = lcl_runner=>allowed( ).
  IF lv_allowed = abap_false.
    MESSAGE |{ TEXT-e19 } { sy-sysid }/{ sy-mandt }| TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE PROGRAM.
  ENDIF.
  IF p_max < 1.
    MESSAGE TEXT-e20 TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.
  go_runner = NEW #( ).
  go_runner->run( it_lines = lcl_editor=>get( )
                  iv_max   = COND #( WHEN p_max > 100000 THEN 100000 ELSE p_max ) ).
