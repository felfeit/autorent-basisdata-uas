-- AutoRent master deployment script
-- Purpose: Build, populate, query, demonstrate, and test the database.
-- Execution order: 0 of 8; run from the repository root using @sql/run_all.sql.
--
-- Oracle SQL Developer: open this file and select Run Script (F5).
-- SQLcl from repository root: @sql/run_all.sql
-- Connect as the development schema in FREEPDB1; do not use SYS or SYSTEM.

SET SERVEROUTPUT ON SIZE UNLIMITED;
SET DEFINE OFF;
WHENEVER SQLERROR EXIT SQL.SQLCODE;

PROMPT =========================================
PROMPT AutoRent deployment and verification start
PROMPT =========================================

@@00_clean_sql_reset.sql
@@01_d03_schema_ddl.sql
@@02_d04_seed_data_dml.sql
@@03_d05_portfolio_queries.sql
@@04_d06_transactions_and_views.sql
@@05_d07_optimization_plsql_security.sql
@@../tests/06_d08_smoke_test.sql
@@../tests/07_d08_negative_test_cases.sql

--PROMPT =========================================
--PROMPT AutoRent deployment and verification done
--PROMPT =========================================
