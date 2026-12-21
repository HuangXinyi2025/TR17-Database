WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET PAGESIZE 100 LINESIZE 200 TAB OFF
ALTER SESSION SET NLS_DATE_FORMAT = 'YYYY-MM-DD';
ALTER SESSION SET NLS_TIMESTAMP_FORMAT = 'YYYY-MM-DD HH24:MI:SS';
COLUMN name FORMAT A24
COLUMN item_name FORMAT A24
COLUMN category FORMAT A12
COLUMN option_category FORMAT A16
COLUMN description FORMAT A24
COLUMN preparation_options FORMAT A30
COLUMN remark FORMAT A24
COLUMN staff_name FORMAT A24
COLUMN processed_by FORMAT A24
COLUMN requested_by FORMAT A24
COLUMN authorised_by FORMAT A24
COLUMN discount_name FORMAT A22
COLUMN reason FORMAT A48
COLUMN order_time FORMAT A19
COLUMN payment_time FORMAT A19
COLUMN cancellation_datetime FORMAT A19
COLUMN updated_datetime FORMAT A19
COLUMN clock_in_datetime FORMAT A19
COLUMN clock_out_datetime FORMAT A19
COLUMN sales_day FORMAT A10
COLUMN period_type FORMAT A6
COLUMN period_start FORMAT A12
COLUMN shift_state FORMAT A11

PROMPT Available menu search with preparation choices
SELECT m.menu_code, m.name, m.category, m.base_price,
       mo.option_category, mo.description, mo.option_additional_price
FROM MenuItem m
LEFT JOIN MenuItemOption mio ON mio.menu_code = m.menu_code
LEFT JOIN MenuOption mo ON mo.option_id = mio.option_id
WHERE m.availability = 1
  AND (m.menu_code = 'CF02' OR LOWER(m.name) LIKE '%latte%' OR m.category = 'Coffee')
ORDER BY m.menu_code, mo.option_category, mo.option_id;

PROMPT Active order search by an order ID or a table number
WITH filters AS (SELECT 6 AS order_id, CAST(NULL AS NUMBER) AS table_num FROM dual)
SELECT o.order_id, o.table_num, o.payment_progress, i.item_id, i.item_name,
       i.preparation_options, i.remark, i.quantity, i.paid_quantity, i.unpaid_quantity,
       i.outstanding_subtotal
FROM tr17_order_balance o
JOIN tr17_order_line_balance i ON i.order_id = o.order_id
CROSS JOIN filters f
WHERE o.order_status = 'ordered'
  AND (f.order_id IS NULL OR o.order_id = f.order_id)
  AND (f.table_num IS NULL OR o.table_num = f.table_num)
ORDER BY o.order_id, i.item_id;

PROMPT Current outstanding balances at each table
SELECT table_num, COUNT(*) AS open_orders, SUM(unpaid_quantity) AS unpaid_units,
       SUM(outstanding_subtotal) AS outstanding_rm
FROM tr17_order_balance
WHERE order_status = 'ordered' AND unpaid_quantity > 0
GROUP BY table_num
ORDER BY table_num;

PROMPT Receipt header and item allocations for a selected payment
SELECT payment_id, order_id, order_channel, table_num, payment_time, payment_mode,
       staff_name, items_subtotal, discount_name, applied_discount, ROUND(service_charge, 4) AS service_charge,
       ROUND(sst, 4) AS sst, ROUND(rounding_adjustment, 4) AS rounding_adjustment, amount
FROM tr17_receipt_totals
WHERE payment_id = 4;

SELECT payment_id, item_id, item_name, preparation_options, paid_quantity, unit_price, line_subtotal
FROM tr17_receipt_lines
WHERE payment_id = 4
ORDER BY item_id;

PROMPT Historical-order search with order and checkout filters
WITH filters AS (
    SELECT DATE '2026-11-20' AS from_date, DATE '2026-11-23' AS until_date,
           CAST(NULL AS NUMBER) AS table_num, CAST(NULL AS NUMBER) AS creator_id,
           'Cash' AS payment_mode, CAST(NULL AS NUMBER) AS cashier_id,
           CAST(NULL AS DATE) AS checkout_day
    FROM dual
)
SELECT o.order_id, o.order_time, o.order_channel, o.table_num, o.created_by_staff_id,
       o.order_status, o.payment_progress, o.grand_total
FROM tr17_order_balance o CROSS JOIN filters f
WHERE (f.from_date IS NULL OR o.order_time >= f.from_date)
  AND (f.until_date IS NULL OR o.order_time < f.until_date)
  AND (f.table_num IS NULL OR o.table_num = f.table_num)
  AND (f.creator_id IS NULL OR o.created_by_staff_id = f.creator_id)
  AND (
      (f.payment_mode IS NULL AND f.cashier_id IS NULL AND f.checkout_day IS NULL)
      OR EXISTS (
          SELECT 1 FROM Payment p
          WHERE p.order_id = o.order_id AND p.payment_time IS NOT NULL
            AND (f.payment_mode IS NULL OR p.payment_mode = f.payment_mode)
            AND (f.cashier_id IS NULL OR p.staff_id = f.cashier_id)
            AND (f.checkout_day IS NULL OR
                 (p.payment_time >= f.checkout_day AND p.payment_time < f.checkout_day + 1))
      )
  )
ORDER BY o.order_id;

PROMPT Split bill history. Each receipt remains a separate checkout
SELECT t.payment_id, t.payment_time, t.payment_mode, l.item_name,
       l.paid_quantity, l.line_subtotal
FROM tr17_receipt_totals t
JOIN tr17_receipt_lines l ON l.payment_id = t.payment_id
WHERE t.order_id = 2
ORDER BY t.payment_id, l.item_id;

PROMPT Daily, monthly and yearly sales, followed by payment-mode totals
SELECT sales_day, checkout_count, order_count, collected_rm
FROM tr17_daily_sales
WHERE sales_day >= DATE '2026-11-20' AND sales_day < DATE '2026-11-23'
ORDER BY sales_day;

WITH completed AS (
    SELECT order_id, CAST(payment_time AS DATE) AS paid_on, amount
    FROM Payment
    WHERE payment_time >= DATE '2026-01-01' AND payment_time < DATE '2027-01-01'
)
SELECT 'month' AS period_type, TRUNC(paid_on, 'MM') AS period_start,
       COUNT(*) AS checkouts, COUNT(DISTINCT order_id) AS orders, SUM(amount) AS collected_rm
FROM completed
GROUP BY TRUNC(paid_on, 'MM')
UNION ALL
SELECT 'year', TRUNC(paid_on, 'YYYY'), COUNT(*), COUNT(DISTINCT order_id), SUM(amount)
FROM completed
GROUP BY TRUNC(paid_on, 'YYYY')
ORDER BY period_type, period_start;

SELECT payment_mode, COUNT(*) AS checkout_count, SUM(amount) AS collected_rm
FROM Payment
WHERE payment_time >= DATE '2026-11-20' AND payment_time < DATE '2026-11-23'
GROUP BY payment_mode
ORDER BY payment_mode;

PROMPT Paid item and category performance before checkout adjustments
SELECT menu_code, item_name, SUM(paid_quantity) AS units_sold, SUM(line_subtotal) AS item_sales_rm
FROM tr17_receipt_lines
WHERE payment_time >= DATE '2026-11-20' AND payment_time < DATE '2026-11-23'
GROUP BY menu_code, item_name
ORDER BY units_sold DESC, item_sales_rm DESC, menu_code;

SELECT category, SUM(paid_quantity) AS units_sold, SUM(line_subtotal) AS item_sales_rm
FROM tr17_receipt_lines
WHERE payment_time >= DATE '2026-11-20' AND payment_time < DATE '2026-11-23'
GROUP BY category
ORDER BY item_sales_rm DESC, category;

PROMPT Hourly order counts and collected sales
WITH hourly_events AS (
    SELECT TRUNC(CAST(order_time AS DATE), 'HH24') AS time_bucket, 1 AS orders_placed, 0 AS collected_rm
    FROM CustomerOrder
    WHERE order_time >= DATE '2026-11-20' AND order_time < DATE '2026-11-23'
    UNION ALL
    SELECT TRUNC(CAST(payment_time AS DATE), 'HH24'), 0, amount
    FROM Payment
    WHERE payment_time >= DATE '2026-11-20' AND payment_time < DATE '2026-11-23'
)
SELECT TO_CHAR(time_bucket, 'YYYY-MM-DD HH24:MI') AS hour_start,
       SUM(orders_placed) AS orders_placed, SUM(collected_rm) AS collected_rm
FROM hourly_events
GROUP BY time_bucket
ORDER BY time_bucket;

PROMPT Daily close for November 22 with current balances on orders opened that day
WITH report_date AS (SELECT DATE '2026-11-22' AS sales_day FROM dual)
SELECT r.sales_day,
       (SELECT COUNT(*) FROM Payment p
        WHERE p.payment_time >= r.sales_day AND p.payment_time < r.sales_day + 1) AS checkouts,
       (SELECT NVL(SUM(p.amount), 0) FROM Payment p
        WHERE p.payment_time >= r.sales_day AND p.payment_time < r.sales_day + 1) AS collected_rm,
       (SELECT NVL(SUM(t.applied_discount), 0) FROM tr17_receipt_totals t
        WHERE t.payment_time >= r.sales_day AND t.payment_time < r.sales_day + 1) AS discounts_rm,
       (SELECT COUNT(*) FROM Cancellation c
        WHERE c.cancellation_datetime >= r.sales_day AND c.cancellation_datetime < r.sales_day + 1) AS approved_lines,
       (SELECT NVL(SUM(o.outstanding_subtotal), 0) FROM tr17_order_balance o
        WHERE o.order_time >= r.sales_day AND o.order_time < r.sales_day + 1
          AND o.order_status = 'ordered') AS current_outstanding_rm
FROM report_date r;

PROMPT Cancellation approvals and pending requests
SELECT c.cancellation_id, i.order_id, i.item_id, m.name, requester.staff_name AS requested_by,
       approver.staff_name AS authorised_by, c.cancellation_datetime,
       CASE WHEN c.authorised_by_staff_id IS NULL THEN 'pending'
            WHEN o.order_status = 'cancelled' THEN 'whole order'
            ELSE 'line only' END AS scope,
       c.reason
FROM Cancellation c
JOIN OrderItem i ON i.item_id = c.item_id
JOIN CustomerOrder o ON o.order_id = i.order_id
JOIN MenuItem m ON m.menu_code = i.menu_code
JOIN Staff requester ON requester.staff_id = c.requested_by_staff_id
LEFT JOIN Staff approver ON approver.staff_id = c.authorised_by_staff_id
ORDER BY c.cancellation_id;

PROMPT Discount and quantity-change audit
SELECT payment_id, order_id, payment_time, staff_name AS processed_by, discount_name,
       discount_type, discount_value, applied_discount, amount
FROM tr17_receipt_totals
WHERE discount_id IS NOT NULL
ORDER BY payment_time, payment_id;

SELECT u.update_id, i.order_id, u.item_id, u.quantity_change, s.staff_name, u.updated_datetime
FROM UpdateItem u
JOIN OrderItem i ON i.item_id = u.item_id
JOIN Staff s ON s.staff_id = u.updated_by_staff_id
WHERE u.updated_datetime >= DATE '2026-11-20' AND u.updated_datetime < DATE '2026-11-23'
ORDER BY u.updated_datetime, u.update_id;

PROMPT Attendance overlapping a date range, including open shifts
WITH period AS (
    SELECT TIMESTAMP '2026-11-20 00:00:00' AS range_start,
           TIMESTAMP '2026-11-23 00:00:00' AS range_end,
           CAST(NULL AS NUMBER) AS staff_id
    FROM dual
)
SELECT s.staff_id, s.staff_name, a.clock_in_datetime, a.clock_out_datetime,
       CASE WHEN a.clock_out_datetime IS NULL THEN 'open' ELSE 'closed' END AS shift_state
FROM Attendance a JOIN Staff s ON s.staff_id = a.staff_id
CROSS JOIN period p
WHERE a.clock_in_datetime < p.range_end
  AND (a.clock_out_datetime IS NULL OR a.clock_out_datetime > p.range_start)
  AND (p.staff_id IS NULL OR p.staff_id = a.staff_id)
ORDER BY a.clock_in_datetime, a.attendance_id;

WITH period AS (
    SELECT TIMESTAMP '2026-11-20 00:00:00' AS range_start,
           TIMESTAMP '2026-11-23 00:00:00' AS range_end
    FROM dual
)
SELECT s.staff_id, s.staff_name,
       ROUND(SUM(CASE WHEN a.clock_out_datetime IS NOT NULL THEN 24 *
           (CAST(LEAST(a.clock_out_datetime, p.range_end) AS DATE)
            - CAST(GREATEST(a.clock_in_datetime, p.range_start) AS DATE)) ELSE 0 END), 2) AS completed_hours,
       SUM(CASE WHEN a.clock_out_datetime IS NULL THEN 1 ELSE 0 END) AS open_shifts
FROM Attendance a JOIN Staff s ON s.staff_id = a.staff_id
CROSS JOIN period p
WHERE a.clock_in_datetime < p.range_end
  AND (a.clock_out_datetime IS NULL OR a.clock_out_datetime > p.range_start)
GROUP BY s.staff_id, s.staff_name
ORDER BY s.staff_id;

PROMPT Remaining balance and staff present in the supplied accountability window
WITH shift_window AS (
    SELECT 6 AS order_id, TIMESTAMP '2026-11-22 15:00:00' AS shift_start,
           TIMESTAMP '2026-11-22 16:00:00' AS shift_end
    FROM dual
)
SELECT o.order_id, o.outstanding_subtotal, s.staff_id, s.staff_name
FROM shift_window w
JOIN tr17_order_balance o ON o.order_id = w.order_id AND o.unpaid_quantity > 0
CROSS JOIN Staff s
WHERE EXISTS (
    SELECT 1 FROM Attendance a
    WHERE a.staff_id = s.staff_id AND a.clock_in_datetime < w.shift_end
      AND (a.clock_out_datetime IS NULL OR a.clock_out_datetime > w.shift_start)
)
ORDER BY s.staff_id;
