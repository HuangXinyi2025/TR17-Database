-- First run the marked CREATE OR REPLACE VIEW in 04_views.sql as demo statement 1.
-- The three executable examples below complete the four-statement demonstration.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON PAGESIZE 40 LINESIZE 150

-- Demo statement 2. Pay for part of an existing balance and roll back the demonstration.
DECLARE
    l_quantities tr17_pos.payment_quantities;
    l_payment    Payment.payment_id%TYPE;
    l_amount     Payment.amount%TYPE;
    l_balance    CustomerOrder.grand_total%TYPE;
    l_status     CustomerOrder.payment_status%TYPE;
BEGIN
    SAVEPOINT demo_checkout;
    l_quantities(15) := 1;
    l_payment := tr17_pos.checkout(6, 6, 'DuitNow QR', l_quantities);
    SELECT p.amount, o.outstanding_subtotal, o.payment_status
    INTO l_amount, l_balance, l_status
    FROM Payment p JOIN tr17_order_balance o ON o.order_id = p.order_id
    WHERE p.payment_id = l_payment;
    dbms_output.put_line(
        'Order 6: charged RM' || TO_CHAR(l_amount, 'FM999999990.00') ||
        ', remaining item subtotal RM' || TO_CHAR(l_balance, 'FM999999990.00') ||
        ', status ' || l_status
    );
    ROLLBACK TO demo_checkout;
END;
/

-- Demo statement 3. Show the two receipts on order 2.
SELECT t.payment_id, t.payment_mode, COUNT(*) AS distinct_lines,
       SUM(l.paid_quantity) AS units_paid, SUM(l.line_subtotal) AS item_subtotal, t.amount
FROM tr17_receipt_totals t
JOIN tr17_receipt_lines l ON l.payment_id = t.payment_id
WHERE t.order_id = 2
GROUP BY t.payment_id, t.payment_mode, t.amount
ORDER BY t.payment_id;

-- Demo statement 4. Put checkout counts and distinct order counts side by side.
SELECT TO_CHAR(sales_day, 'YYYY-MM-DD') AS sales_day,
       checkout_count, order_count, collected_rm
FROM tr17_daily_sales
WHERE sales_day >= DATE '2026-11-20' AND sales_day < DATE '2026-11-23'
ORDER BY sales_day;
