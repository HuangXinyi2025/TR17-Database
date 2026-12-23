-- Destructive reset for this project schema or its isolated verification copy.
-- This removes the TR17 objects and sample rows. Rebuild with @sql/install.sql.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON FEEDBACK OFF

DECLARE
    PROCEDURE drop_object(p_statement VARCHAR2, p_missing_code NUMBER) IS
    BEGIN
        EXECUTE IMMEDIATE p_statement;
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> p_missing_code THEN RAISE; END IF;
    END drop_object;
BEGIN
    IF sys_context('USERENV', 'SESSION_USER') NOT IN ('TR17', 'TR17_VERIFY')
        OR sys_context('USERENV', 'SESSION_USER') <> sys_context('USERENV', 'CURRENT_SCHEMA') THEN
        raise_application_error(-20091, 'Reset is limited to the TR17 project owner and verification owner.');
    END IF;

    drop_object('DROP VIEW tr17_daily_sales', -942);
    drop_object('DROP VIEW tr17_receipt_totals', -942);
    drop_object('DROP VIEW tr17_receipt_lines', -942);
    drop_object('DROP VIEW tr17_order_balance', -942);
    drop_object('DROP VIEW tr17_order_line_balance', -942);
    drop_object('DROP VIEW tr17_item_options', -942);
    drop_object('DROP PACKAGE tr17_pos', -4043);
    drop_object('DROP FUNCTION tr17_json_string', -4043);
    drop_object('DROP TABLE PaymentItem PURGE', -942);
    drop_object('DROP TABLE Payment PURGE', -942);
    drop_object('DROP TABLE Cancellation PURGE', -942);
    drop_object('DROP TABLE UpdateItem PURGE', -942);
    drop_object('DROP TABLE OrderItemOption PURGE', -942);
    drop_object('DROP TABLE OrderItem PURGE', -942);
    drop_object('DROP TABLE CustomerOrder PURGE', -942);
    drop_object('DROP TABLE Discount PURGE', -942);
    drop_object('DROP TABLE MenuItemOption PURGE', -942);
    drop_object('DROP TABLE MenuOption PURGE', -942);
    drop_object('DROP TABLE MenuItem PURGE', -942);
    drop_object('DROP TABLE CafeTable PURGE', -942);
    drop_object('DROP TABLE Attendance PURGE', -942);
    drop_object('DROP TABLE Staff PURGE', -942);
    drop_object('DROP TABLE Role PURGE', -942);
    drop_object('DROP SEQUENCE tr17_paymentitem_seq', -2289);
    drop_object('DROP SEQUENCE tr17_payment_seq', -2289);
    drop_object('DROP SEQUENCE tr17_cancellation_seq', -2289);
    drop_object('DROP SEQUENCE tr17_updateitem_seq', -2289);
    drop_object('DROP SEQUENCE tr17_orderitemoption_seq', -2289);
    drop_object('DROP SEQUENCE tr17_orderitem_seq', -2289);
    drop_object('DROP SEQUENCE tr17_customerorder_seq', -2289);
    drop_object('DROP SEQUENCE tr17_discount_seq', -2289);
    drop_object('DROP SEQUENCE tr17_menuitemoption_seq', -2289);
    drop_object('DROP SEQUENCE tr17_menuoption_seq', -2289);
    drop_object('DROP SEQUENCE tr17_attendance_seq', -2289);
    drop_object('DROP SEQUENCE tr17_staff_seq', -2289);
    drop_object('DROP SEQUENCE tr17_role_seq', -2289);
    dbms_output.put_line('TR17 objects dropped.');
END;
/
