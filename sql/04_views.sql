CREATE OR REPLACE VIEW tr17_item_options AS
SELECT io.item_id,
       LISTAGG(mo.description, ', ' ON OVERFLOW TRUNCATE '...')
           WITHIN GROUP (ORDER BY mo.option_id) AS preparation_options
FROM OrderItemOption io
JOIN MenuOption mo ON mo.option_id = io.option_id
GROUP BY io.item_id;

CREATE OR REPLACE VIEW tr17_order_line_balance AS
SELECT i.order_id, i.item_id, i.menu_code, m.name AS item_name, i.remark,
       opt.preparation_options, i.quantity, i.total_price,
       NVL(a.paid_quantity, 0) AS paid_quantity,
       i.quantity - NVL(a.paid_quantity, 0) AS unpaid_quantity,
       (i.quantity - NVL(a.paid_quantity, 0)) * (i.total_price / i.quantity) AS outstanding_subtotal
FROM OrderItem i
JOIN MenuItem m ON m.menu_code = i.menu_code
LEFT JOIN tr17_item_options opt ON opt.item_id = i.item_id
LEFT JOIN (
    SELECT pi.item_id, SUM(pi.paid_quantity) AS paid_quantity
    FROM PaymentItem pi
    JOIN Payment p ON p.payment_id = pi.payment_id
    WHERE p.payment_time IS NOT NULL
    GROUP BY pi.item_id
) a ON a.item_id = i.item_id
WHERE i.deleted = 0;

CREATE OR REPLACE VIEW tr17_order_balance AS
SELECT o.order_id, o.table_num, o.created_by_staff_id, o.order_time, o.last_updated,
       o.order_status, o.payment_status, o.grand_total, o.num_customer,
       CASE WHEN o.table_num IS NULL THEN 'Takeaway'
            WHEN o.created_by_staff_id IS NULL THEN 'QR dine-in'
            ELSE 'Staff dine-in' END AS order_channel,
       NVL(a.paid_quantity, 0) AS paid_quantity,
       NVL(a.unpaid_quantity, 0) AS unpaid_quantity,
       NVL(a.outstanding_subtotal, 0) AS outstanding_subtotal,
       CASE WHEN o.order_status = 'cancelled' THEN 'cancelled'
            WHEN o.payment_status = 'paid' THEN 'fully paid'
            WHEN a.paid_quantity > 0 THEN 'partly paid'
            ELSE 'unpaid' END AS payment_progress
FROM CustomerOrder o
LEFT JOIN (
    SELECT order_id, SUM(paid_quantity) AS paid_quantity, SUM(unpaid_quantity) AS unpaid_quantity,
           SUM(outstanding_subtotal) AS outstanding_subtotal
    FROM tr17_order_line_balance
    GROUP BY order_id
) a ON a.order_id = o.order_id;

CREATE OR REPLACE VIEW tr17_receipt_lines AS
SELECT p.payment_id, p.order_id, p.payment_time, p.payment_mode,
       i.item_id, i.menu_code, m.name AS item_name, m.category,
       opt.preparation_options, i.remark, pi.paid_quantity,
       i.total_price / i.quantity AS unit_price,
       (i.total_price / i.quantity) * pi.paid_quantity AS line_subtotal
FROM Payment p
JOIN PaymentItem pi ON pi.payment_id = p.payment_id
JOIN OrderItem i ON i.item_id = pi.item_id
JOIN MenuItem m ON m.menu_code = i.menu_code
LEFT JOIN tr17_item_options opt ON opt.item_id = i.item_id
WHERE p.payment_time IS NOT NULL;

CREATE OR REPLACE VIEW tr17_receipt_totals AS
WITH merchandise AS (
    SELECT payment_id, SUM(line_subtotal) AS items_subtotal
    FROM tr17_receipt_lines GROUP BY payment_id
), adjustments AS (
    SELECT p.payment_id, p.order_id, p.staff_id, s.staff_name,
           o.table_num, o.order_channel, p.payment_time, p.payment_mode, p.amount,
           p.discount_id, d.discount_name, d.discount_type, d.discount_value,
           m.items_subtotal,
           CASE d.discount_type
               WHEN 'fixed RM' THEN d.discount_value
               WHEN 'percentage' THEN m.items_subtotal * d.discount_value / 100
               ELSE 0
           END AS applied_discount
    FROM Payment p
    JOIN merchandise m ON m.payment_id = p.payment_id
    JOIN tr17_order_balance o ON o.order_id = p.order_id
    JOIN Staff s ON s.staff_id = p.staff_id
    LEFT JOIN Discount d ON d.discount_id = p.discount_id
)
SELECT a.*,
       (items_subtotal - applied_discount) * 0.10 AS service_charge,
       (items_subtotal - applied_discount) * 1.10 * 0.06 AS sst,
       amount - (items_subtotal - applied_discount) * 1.10 * 1.06 AS rounding_adjustment,
       ROUND((items_subtotal - applied_discount) * 1.10 * 1.06, 2) AS expected_amount
FROM adjustments a;

-- Demo statement 1. Count payments and distinct orders independently.
CREATE OR REPLACE VIEW tr17_daily_sales AS
SELECT TRUNC(CAST(payment_time AS DATE)) AS sales_day,
       COUNT(*) AS checkout_count,
       COUNT(DISTINCT order_id) AS order_count,
       SUM(amount) AS collected_rm
FROM Payment
WHERE payment_time IS NOT NULL
GROUP BY TRUNC(CAST(payment_time AS DATE));
