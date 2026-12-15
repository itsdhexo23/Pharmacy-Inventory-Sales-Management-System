# Pharmacy DBMS project: VS Code and MySQL

This project follows the four phases in the case study: Phase 1 (scope and entities), Phase 2 (ER model and relational tables), Phase 3 (normalized schema and sample rows), and Phase 4 (stored programs and triggers). The syllabus image includes the SQL topics used here: DDL, DML, joins, grouping, views, procedures, functions, cursors and triggers.

## 1. Install and open

1. Install **MySQL Community Server 8.x** and remember the root password you choose.
2. Install **Visual Studio Code**.
3. In VS Code, install the **SQLTools** extension and its **SQLTools MySQL/MariaDB** driver (or another MySQL extension that can run a selected `.sql` file).
4. Open the folder containing these three `.sql` files in VS Code.
5. In the SQLTools sidebar, create a MySQL connection: host `localhost`, port `3306`, user `root`, your MySQL password. Test and save the connection.

## 2. Run the project

Run each file in this order, using the extension's **Run current file** command while connected to MySQL:

1. `01_schema_and_sample_data.sql` creates `pharmacy_db`, all 11 tables, and starter data. It drops/recreates the tables, so running it again resets the project data.
2. `02_basic_queries_and_view.sql` demonstrates SELECT, WHERE, ORDER BY, DISTINCT, LIMIT, INNER/LEFT JOIN, aggregate functions, GROUP BY, HAVING and a view.
3. `03_phase4_programs.sql` creates the Phase 4 cursor procedures, sale and purchase procedures, functions and triggers.

After each run, look at the **Results** or **Output** panel. To confirm the database is selected, run `USE pharmacy_db; SHOW TABLES;`.

## 3. Suggested viva demonstration

1. Show the three project files and explain that Phase 1 identifies the pharmacy scope and entities; Phase 2 maps relationships into tables; Phase 3 normalizes and creates the schema; Phase 4 adds stored programs and triggers.
2. Run `SHOW TABLES;` and explain one primary key and a few foreign keys.
3. Run the join query in file 2, then show the grouped stock query and derived sale total.
4. Run `CALL sp_low_stock_report();`, `CALL sp_expiring_batch_report(90);`, and the two `SELECT` statements for the functions.
5. To demonstrate the sale trigger, uncomment the optional `CALL sp_record_sale_line(...)` and stock `SELECT` at the bottom of file 3 and run those lines. The batch quantity will decrease by one. Run the call only once unless you want to keep reducing the sample stock.

## Important notes

- The sale trigger validates the batch, expiry and available quantity before accepting a line, then reduces stock after insertion.
- Purchase and sale totals are calculated from their line tables; they are not stored in the header tables.
- `01_schema_and_sample_data.sql` is the reset step. Do not rerun it during the demonstration unless you want to reset all data.
- If a routine creation gives a delimiter error, make sure you ran the whole file through the MySQL extension, rather than sending only the currently selected part. The `DELIMITER` commands are needed for routines and triggers.
- For the course viva, focus on the database concepts and SQL shown here. No separate web app or programming language is required.
