-- Run after loading a fresh schema. Keep imported IDs and allocate new ones
-- above each table's largest ID using Oracle 11g sequences and insert triggers.
DECLARE
    PROCEDURE create_key(p_table VARCHAR2, p_column VARCHAR2) IS
        l_sequence VARCHAR2(30) := 'tr17_' || p_table || '_seq';
        l_trigger  VARCHAR2(30) := 'tr17_' || p_table || '_key';
        l_start    NUMBER;
    BEGIN
        EXECUTE IMMEDIATE 'SELECT GREATEST(NVL(MAX(' || p_column ||
                          '), 0), 0) + 1 FROM ' || p_table
            INTO l_start;
        EXECUTE IMMEDIATE 'CREATE SEQUENCE ' || l_sequence || ' START WITH ' ||
                          TO_CHAR(l_start, 'FM9999999990') || ' MAXVALUE 999999999';
        EXECUTE IMMEDIATE 'CREATE TRIGGER ' || l_trigger ||
                          ' BEFORE INSERT ON ' || p_table ||
                          ' FOR EACH ROW WHEN (NEW.' || p_column || ' IS NULL) ' ||
                          'BEGIN SELECT ' || l_sequence || '.NEXTVAL INTO :NEW.' ||
                          p_column || ' FROM dual; END;';
    END create_key;
BEGIN
    create_key('Role', 'role_id');
    create_key('Staff', 'staff_id');
    create_key('Attendance', 'attendance_id');
    create_key('MenuOption', 'option_id');
    create_key('MenuItemOption', 'menu_item_option_id');
    create_key('Discount', 'discount_id');
    create_key('CustomerOrder', 'order_id');
    create_key('OrderItem', 'item_id');
    create_key('OrderItemOption', 'order_item_option_id');
    create_key('UpdateItem', 'update_id');
    create_key('Cancellation', 'cancellation_id');
    create_key('Payment', 'payment_id');
    create_key('PaymentItem', 'payment_item_id');
END;
/
