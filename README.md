# ZFI_SQL_RUNNER

ABAP report `ZFI_SQL_RUNNER` ("SQL runner"). It reads a text file of queries, runs each one as a read-only SELECT (with SE16-style table authorization checks) and lists one line per query. Double-click a line to see its rows in an ALV grid. It can also write all results to one tab-separated UTF-8 file.

The report is strictly query-only and accepts ABAP SQL only. The whole input file is validated first (keyword and native-SQL guard, then this system's own ABAP syntax check). If any query fails, nothing runs and each failing query is listed with its reasons. The rules are in docs/HOWTO.txt.

A file can also be a guided investigation ("drill-down" file): the AI writes a question and the steps in advance, each with what to look at, optional branches with conclusions, and placeholders such as `{Q01.<column>}` that carry the rows you select in one step into a later one. The report shows one step at a time in an ALV grid with the executed SQL; you select rows where a later step needs them and press Next (or Previous to go back). It writes only a trail file: the path taken, row counts, selected-row counts, rule results, branches picked and the conclusion, never SAP data values.

The selection screen has a second mode, "Export AI format guide". It writes a UTF-8 text file with the input format, the rules (generated from the same lists the validator uses), an example and, optionally, the field lists of tables or CDS entities you name, so an AI can write query files for the runner.

The code is in abapGit format (starting folder `/src/`, folder logic PREFIX). The target SAP package is `ZQUERY_RUN`.

## Pull it into package ZQUERY_RUN (abapGit standalone offline repo)

1. Download the ZIP: https://github.com/Raathmd/ZFI_SQL_RUNNER-/archive/refs/heads/main.zip
2. In abapGit (transaction ZABAPGIT), choose **New Offline**. Use package `ZQUERY_RUN`, and create the package first if it does not exist yet.
3. Open the new repo, choose **Import ZIP** and pick the downloaded file.
4. Choose **Pull**, select the transport request when asked, and let it activate.
5. Run the report with SE38 > ZFI_SQL_RUNNER > F8.

To get a later version, download a fresh ZIP, Import ZIP, then Pull again.

## Contents

- `src/zfi_sql_runner.prog.abap`: the report source
- `src/zfi_sql_runner.prog.xml`: program attributes, title, GUI status ZDRILL (drill-down toolbar), text symbols and selection texts
- `src/package.devc.xml`: package description ("SQL runner")
- `docs/HOWTO.txt`: input file format and how to run it (its manual install steps are not needed when you pull with abapGit)
