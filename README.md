# ZABAP_SQL_RUNNER

ABAP report `ZABAP_SQL_RUNNER` ("ABAP SQL runner"): a small paste-and-run tool for one ABAP SQL SELECT. Paste a SELECT from an AI chat (or type it) into the edit box on the selection screen, press Execute (F8), and the rows are shown in an ALV grid. Back (F3) returns to the edit box with the SQL unchanged, so it can be edited and run again. No file selection is needed.

The report is strictly read-only and accepts ABAP SQL only. The pasted text is checked before anything runs: it must be exactly one plain SELECT statement (keyword and character guard, clause check, display authorization for every table, then this system's own ABAP syntax check). If any check fails, nothing runs and the reason is shown. The rules are in docs/HOWTO.txt.

The selection screen has four toolbar buttons: **Paste from clipboard**, **Copy SQL**, **Clear** and **Copy AI guide**. Copy AI guide puts a short ABAP SQL dialect guide on the clipboard, to paste into an AI chat before asking for a query.

The code is in abapGit format (starting folder `/src/`, folder logic PREFIX).

## Pull it into SAP (abapGit standalone offline repo)

1. Download the ZIP: https://github.com/Raathmd/ZFI_SQL_RUNNER-/archive/refs/heads/main.zip
2. In abapGit (transaction ZABAPGIT), open the offline repo of the package, choose **Import ZIP** and pick the downloaded file.
3. Choose **Pull**, select the transport request when asked, and let it activate.
4. Run the report with SE38 > ZABAP_SQL_RUNNER > F8.

To get a later version, download a fresh ZIP, Import ZIP, then Pull again.

The program was renamed from ZFI_SQL_RUNNER to ZABAP_SQL_RUNNER; the repo file names follow the new name.

## Contents

- `src/zabap_sql_runner.prog.abap`: the report source
- `src/zabap_sql_runner.prog.xml`: program attributes, title, text symbols and selection texts
- `src/package.devc.xml`: package description
- `docs/HOWTO.txt`: how to use it and what is accepted
