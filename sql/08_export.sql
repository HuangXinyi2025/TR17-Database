-- Read a consistent Oracle snapshot in a single SELECT. Supply the authenticated
-- manager or owner ID in params. NULL bounds select the full retention period.
-- An order with activity in the range brings its full history so IDs still link.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET LONG 1000000 LONGCHUNKSIZE 32767 LINESIZE 32767 PAGESIZE 0 FEEDBACK OFF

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
)
SELECT JSON_OBJECT(
    'roles' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(r.*) ORDER BY role_id RETURNING CLOB)
        FROM Role r), TO_CLOB('[]')) FORMAT JSON,
    'staff' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(
        'STAFF_ID' VALUE staff_id, 'STAFF_NAME' VALUE staff_name, 'ROLE_ID' VALUE role_id,
        'EMPLOYMENT_STATUS' VALUE employment_status) ORDER BY staff_id RETURNING CLOB)
        FROM Staff), TO_CLOB('[]')) FORMAT JSON,
    'attendance' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(a.*) ORDER BY attendance_id RETURNING CLOB)
        FROM selected_attendance a), TO_CLOB('[]')) FORMAT JSON,
    'cafeTables' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(t.*) ORDER BY table_num RETURNING CLOB)
        FROM CafeTable t), TO_CLOB('[]')) FORMAT JSON,
    'menuItems' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(m.*) ORDER BY menu_code RETURNING CLOB)
        FROM MenuItem m), TO_CLOB('[]')) FORMAT JSON,
    'menuOptions' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(m.*) ORDER BY option_id RETURNING CLOB)
        FROM MenuOption m), TO_CLOB('[]')) FORMAT JSON,
    'menuItemOptions' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(m.*)
        ORDER BY menu_item_option_id RETURNING CLOB) FROM MenuItemOption m), TO_CLOB('[]')) FORMAT JSON,
    'discounts' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(d.*) ORDER BY discount_id RETURNING CLOB)
        FROM Discount d), TO_CLOB('[]')) FORMAT JSON,
    'orders' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(o.*) ORDER BY o.order_id RETURNING CLOB)
        FROM CustomerOrder o JOIN selected_orders x ON x.order_id = o.order_id), TO_CLOB('[]')) FORMAT JSON,
    'orderItems' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(i.*) ORDER BY item_id RETURNING CLOB)
        FROM selected_lines i), TO_CLOB('[]')) FORMAT JSON,
    'orderItemOptions' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(o.*)
        ORDER BY o.order_item_option_id RETURNING CLOB)
        FROM OrderItemOption o JOIN selected_lines i ON i.item_id = o.item_id), TO_CLOB('[]')) FORMAT JSON,
    'itemUpdates' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(u.*) ORDER BY u.update_id RETURNING CLOB)
        FROM UpdateItem u JOIN selected_lines i ON i.item_id = u.item_id), TO_CLOB('[]')) FORMAT JSON,
    'cancellations' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(c.*)
        ORDER BY c.cancellation_id RETURNING CLOB)
        FROM Cancellation c JOIN selected_lines i ON i.item_id = c.item_id), TO_CLOB('[]')) FORMAT JSON,
    'payments' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(p.*) ORDER BY payment_id RETURNING CLOB)
        FROM selected_payments p), TO_CLOB('[]')) FORMAT JSON,
    'paymentItems' VALUE COALESCE((SELECT JSON_ARRAYAGG(JSON_OBJECT(pi.*)
        ORDER BY pi.payment_item_id RETURNING CLOB)
        FROM PaymentItem pi JOIN selected_payments p ON p.payment_id = pi.payment_id), TO_CLOB('[]')) FORMAT JSON
    RETURNING CLOB PRETTY
) AS tr17_export
FROM authorised;
