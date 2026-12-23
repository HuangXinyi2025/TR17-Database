-- Read a consistent Oracle snapshot using one cursor. Supply the authenticated
-- manager or owner ID in params. NULL bounds select the full retention period.
-- An order with activity in the range brings its full history so IDs still link.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF LONG 1000000 LONGCHUNKSIZE 32767 LINESIZE 32767 PAGESIZE 0 FEEDBACK OFF
VARIABLE tr17_export CLOB

DECLARE
    CURSOR export_rows IS
        WITH params AS (
            SELECT 1 AS actor_id, CAST(NULL AS TIMESTAMP) AS range_start, CAST(NULL AS TIMESTAMP) AS range_end
            FROM dual
        ), authorised AS (
            SELECT p.range_start, p.range_end
            FROM params p
            JOIN Staff s ON s.staff_id = p.actor_id AND s.employment_status = 'Active'
            JOIN Role r ON r.role_id = s.role_id AND r.role_name IN ('manager', 'owner')
        ), order_events AS (
            SELECT order_id, order_time AS event_time FROM CustomerOrder
            UNION ALL
            SELECT order_id, payment_time FROM Payment WHERE payment_time IS NOT NULL
            UNION ALL
            SELECT i.order_id, c.cancellation_datetime
            FROM Cancellation c JOIN OrderItem i ON i.item_id = c.item_id
            WHERE c.cancellation_datetime IS NOT NULL
            UNION ALL
            SELECT i.order_id, u.updated_datetime FROM UpdateItem u JOIN OrderItem i ON i.item_id = u.item_id
        ), selected_orders AS (
            SELECT DISTINCT e.order_id
            FROM order_events e CROSS JOIN authorised a
            WHERE (a.range_start IS NULL OR e.event_time >= a.range_start)
              AND (a.range_end IS NULL OR e.event_time < a.range_end)
        ), selected_lines AS (
            SELECT i.* FROM OrderItem i JOIN selected_orders o ON o.order_id = i.order_id
        ), selected_payments AS (
            SELECT p.* FROM Payment p JOIN selected_orders o ON o.order_id = p.order_id
        ), selected_attendance AS (
            SELECT t.* FROM Attendance t CROSS JOIN authorised a
            WHERE (a.range_start IS NULL OR t.clock_out_datetime IS NULL OR t.clock_out_datetime > a.range_start)
              AND (a.range_end IS NULL OR t.clock_in_datetime < a.range_end)
        ), sections AS (
            SELECT 1 AS section_id, 'roles' AS section_name FROM dual
            UNION ALL
            SELECT 2, 'staff' FROM dual
            UNION ALL
            SELECT 3, 'attendance' FROM dual
            UNION ALL
            SELECT 4, 'cafeTables' FROM dual
            UNION ALL
            SELECT 5, 'menuItems' FROM dual
            UNION ALL
            SELECT 6, 'menuOptions' FROM dual
            UNION ALL
            SELECT 7, 'menuItemOptions' FROM dual
            UNION ALL
            SELECT 8, 'discounts' FROM dual
            UNION ALL
            SELECT 9, 'orders' FROM dual
            UNION ALL
            SELECT 10, 'orderItems' FROM dual
            UNION ALL
            SELECT 11, 'orderItemOptions' FROM dual
            UNION ALL
            SELECT 12, 'itemUpdates' FROM dual
            UNION ALL
            SELECT 13, 'cancellations' FROM dual
            UNION ALL
            SELECT 14, 'payments' FROM dual
            UNION ALL
            SELECT 15, 'paymentItems' FROM dual
        ), records AS (
            SELECT 1 AS section_id, role_id AS numeric_key, CAST(NULL AS VARCHAR2(16)) AS text_key,
                   '{"ROLE_ID":' || NVL(TO_CHAR(role_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ROLE_NAME":' || tr17_json_string(role_name) ||
                   ',"ROLE_DESCRIPTION":' || tr17_json_string(role_description) || '}' AS payload
            FROM Role
            UNION ALL
            SELECT 2, staff_id, NULL,
                   '{"STAFF_ID":' || NVL(TO_CHAR(staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"STAFF_NAME":' || tr17_json_string(staff_name) ||
                   ',"ROLE_ID":' || NVL(TO_CHAR(role_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"EMPLOYMENT_STATUS":' || tr17_json_string(employment_status) || '}'
            FROM Staff
            UNION ALL
            SELECT 3, attendance_id, NULL,
                   '{"ATTENDANCE_ID":' || NVL(TO_CHAR(attendance_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"STAFF_ID":' || NVL(TO_CHAR(staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"CLOCK_IN_DATETIME":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(clock_in_datetime, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) ||
                   ',"CLOCK_OUT_DATETIME":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(clock_out_datetime, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) || '}'
            FROM selected_attendance
            UNION ALL
            SELECT 4, table_num, NULL,
                   '{"TABLE_NUM":' || NVL(TO_CHAR(table_num, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"CAPACITY":' || NVL(TO_CHAR(capacity, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM CafeTable
            UNION ALL
            SELECT 5, NULL, menu_code,
                   '{"MENU_CODE":' || tr17_json_string(menu_code) ||
                   ',"NAME":' || tr17_json_string(name) ||
                   ',"CATEGORY":' || tr17_json_string(category) ||
                   ',"BASE_PRICE":' || NVL(TO_CHAR(base_price, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"AVAILABILITY":' || NVL(TO_CHAR(availability, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM MenuItem
            UNION ALL
            SELECT 6, option_id, NULL,
                   '{"OPTION_ID":' || NVL(TO_CHAR(option_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"OPTION_CATEGORY":' || tr17_json_string(option_category) ||
                   ',"DESCRIPTION":' || tr17_json_string(description) ||
                   ',"OPTION_ADDITIONAL_PRICE":' || NVL(TO_CHAR(option_additional_price, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM MenuOption
            UNION ALL
            SELECT 7, menu_item_option_id, NULL,
                   '{"MENU_ITEM_OPTION_ID":' || NVL(TO_CHAR(menu_item_option_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"MENU_CODE":' || tr17_json_string(menu_code) ||
                   ',"OPTION_ID":' || NVL(TO_CHAR(option_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM MenuItemOption
            UNION ALL
            SELECT 8, discount_id, NULL,
                   '{"DISCOUNT_ID":' || NVL(TO_CHAR(discount_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"DISCOUNT_NAME":' || tr17_json_string(discount_name) ||
                   ',"DISCOUNT_TYPE":' || tr17_json_string(discount_type) ||
                   ',"DISCOUNT_VALUE":' || NVL(TO_CHAR(discount_value, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"START_DATE":' || tr17_json_string(TO_CHAR(start_date, 'YYYY-MM-DD"T"HH24:MI:SS')) ||
                   ',"END_DATE":' || tr17_json_string(TO_CHAR(end_date, 'YYYY-MM-DD"T"HH24:MI:SS')) || '}'
            FROM Discount
            UNION ALL
            SELECT 9, o.order_id, NULL,
                   '{"ORDER_ID":' || NVL(TO_CHAR(o.order_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"TABLE_NUM":' || NVL(TO_CHAR(table_num, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"CREATED_BY_STAFF_ID":' || NVL(TO_CHAR(created_by_staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"GRAND_TOTAL":' || NVL(TO_CHAR(grand_total, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ORDER_TIME":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(order_time, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) ||
                   ',"LAST_UPDATED":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(last_updated, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) ||
                   ',"ORDER_STATUS":' || tr17_json_string(order_status) ||
                   ',"PAYMENT_STATUS":' || tr17_json_string(payment_status) ||
                   ',"NUM_CUSTOMER":' || NVL(TO_CHAR(num_customer, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM CustomerOrder o JOIN selected_orders x ON x.order_id = o.order_id
            UNION ALL
            SELECT 10, item_id, NULL,
                   '{"ITEM_ID":' || NVL(TO_CHAR(item_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ORDER_ID":' || NVL(TO_CHAR(order_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"MENU_CODE":' || tr17_json_string(menu_code) ||
                   ',"QUANTITY":' || NVL(TO_CHAR(quantity, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"TOTAL_PRICE":' || NVL(TO_CHAR(total_price, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"REMARK":' || tr17_json_string(remark) ||
                   ',"DELETED":' || NVL(TO_CHAR(deleted, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM selected_lines
            UNION ALL
            SELECT 11, o.order_item_option_id, NULL,
                   '{"ORDER_ITEM_OPTION_ID":' || NVL(TO_CHAR(order_item_option_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ITEM_ID":' || NVL(TO_CHAR(o.item_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"OPTION_ID":' || NVL(TO_CHAR(option_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM OrderItemOption o JOIN selected_lines i ON i.item_id = o.item_id
            UNION ALL
            SELECT 12, u.update_id, NULL,
                   '{"UPDATE_ID":' || NVL(TO_CHAR(update_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ITEM_ID":' || NVL(TO_CHAR(u.item_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"QUANTITY_CHANGE":' || NVL(TO_CHAR(quantity_change, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"UPDATED_BY_STAFF_ID":' || NVL(TO_CHAR(updated_by_staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"UPDATED_DATETIME":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(updated_datetime, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) || '}'
            FROM UpdateItem u JOIN selected_lines i ON i.item_id = u.item_id
            UNION ALL
            SELECT 13, c.cancellation_id, NULL,
                   '{"CANCELLATION_ID":' || NVL(TO_CHAR(cancellation_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ITEM_ID":' || NVL(TO_CHAR(c.item_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"REQUESTED_BY_STAFF_ID":' || NVL(TO_CHAR(requested_by_staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"AUTHORISED_BY_STAFF_ID":' || NVL(TO_CHAR(authorised_by_staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"REASON":' || tr17_json_string(reason) ||
                   ',"CANCELLATION_DATETIME":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(cancellation_datetime, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) || '}'
            FROM Cancellation c JOIN selected_lines i ON i.item_id = c.item_id
            UNION ALL
            SELECT 14, payment_id, NULL,
                   '{"PAYMENT_ID":' || NVL(TO_CHAR(payment_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ORDER_ID":' || NVL(TO_CHAR(order_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"AMOUNT":' || NVL(TO_CHAR(amount, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"DISCOUNT_ID":' || NVL(TO_CHAR(discount_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"PAYMENT_MODE":' || tr17_json_string(payment_mode) ||
                   ',"PAYMENT_TIME":' || tr17_json_string(RTRIM(RTRIM(TO_CHAR(payment_time, 'YYYY-MM-DD"T"HH24:MI:SS.FF6'), '0'), '.')) ||
                   ',"STAFF_ID":' || NVL(TO_CHAR(staff_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM selected_payments
            UNION ALL
            SELECT 15, pi.payment_item_id, NULL,
                   '{"PAYMENT_ITEM_ID":' || NVL(TO_CHAR(payment_item_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"PAYMENT_ID":' || NVL(TO_CHAR(pi.payment_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"ITEM_ID":' || NVL(TO_CHAR(item_id, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') ||
                   ',"PAID_QUANTITY":' || NVL(TO_CHAR(paid_quantity, 'TM9', 'NLS_NUMERIC_CHARACTERS=''.,'''), 'null') || '}'
            FROM PaymentItem pi JOIN selected_payments p ON p.payment_id = pi.payment_id
        )
        SELECT s.section_name, r.payload
        FROM authorised a CROSS JOIN sections s
        LEFT JOIN records r ON r.section_id = s.section_id
        ORDER BY s.section_id, r.numeric_key, r.text_key;

    l_export    CLOB;
    l_section   VARCHAR2(20);
    l_first_row BOOLEAN;

    PROCEDURE append_text(p_text VARCHAR2) IS
    BEGIN
        DBMS_LOB.APPEND(l_export, TO_CLOB(p_text));
    END append_text;
BEGIN
    FOR entry IN export_rows LOOP
        IF l_section IS NULL OR l_section <> entry.section_name THEN
            IF l_section IS NULL THEN
                DBMS_LOB.CREATETEMPORARY(l_export, TRUE, DBMS_LOB.SESSION);
                append_text('{' || CHR(10));
            ELSE
                append_text('],' || CHR(10));
            END IF;
            append_text('  "' || entry.section_name || '": [');
            l_section := entry.section_name;
            l_first_row := TRUE;
        END IF;

        IF entry.payload IS NOT NULL THEN
            IF NOT l_first_row THEN
                append_text(',');
            END IF;
            append_text(CHR(10) || '    ' || entry.payload || CHR(10));
            l_first_row := FALSE;
        END IF;
    END LOOP;

    IF l_section IS NOT NULL THEN
        append_text(']' || CHR(10) || '}');
    END IF;
    :tr17_export := l_export;
EXCEPTION WHEN OTHERS THEN
    IF DBMS_LOB.ISTEMPORARY(l_export) = 1 THEN
        DBMS_LOB.FREETEMPORARY(l_export);
    END IF;
    RAISE;
END;
/
SELECT :tr17_export AS tr17_export FROM dual WHERE :tr17_export IS NOT NULL;
