WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET ECHO OFF VERIFY OFF FEEDBACK OFF SERVEROUTPUT ON

PROMPT Creating TR17 tables and indexes
@@01_schema.sql
PROMPT Loading the sample workbook records
@@02_seed.sql
PROMPT Installing generated keys
@@02_generated_keys.sql
PROMPT Installing the workflow package and history guards
@@03_workflows.sql
PROMPT Installing reporting views
@@04_views.sql
PROMPT Installing JSON export support
@@08_export_support.sql

DECLARE
    l_invalid NUMBER;
BEGIN
    SELECT COUNT(*) INTO l_invalid FROM user_objects WHERE status = 'INVALID';
    IF l_invalid > 0 THEN
        FOR err IN (
            SELECT name, type, line, position, text
            FROM user_errors WHERE attribute = 'ERROR'
            ORDER BY name, type, sequence
        ) LOOP
            dbms_output.put_line(err.name || ' ' || err.type || ' ' ||
                                 err.line || ':' || err.position || ' ' || err.text);
        END LOOP;
        raise_application_error(-20090, 'TR17 installation contains invalid objects.');
    END IF;
    dbms_output.put_line('TR17 objects compiled successfully.');
END;
/
