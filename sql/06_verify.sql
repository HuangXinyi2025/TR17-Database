-- Verify a freshly seeded schema. Every test write is rolled back.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON FEEDBACK OFF VERIFY OFF

DECLARE
    l_count NUMBER;
    l_total NUMBER;
    l_rows  NUMBER := 0;

    PROCEDURE expect(p_condition BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_condition IS NULL OR NOT p_condition THEN
            raise_application_error(-20990, 'FAIL ' || p_label);
        END IF;
    END expect;
BEGIN
    SELECT COUNT(*) INTO l_count FROM user_tables;
    expect(l_count = 15, '15 base tables');
    SELECT COUNT(*) INTO l_count FROM user_objects WHERE status <> 'VALID';
    expect(l_count = 0, 'all schema objects compiled');
    SELECT COUNT(*) INTO l_count FROM user_constraints
    WHERE status <> 'ENABLED' OR validated <> 'VALIDATED';
    expect(l_count = 0, 'all constraints are enabled and validated');
    FOR fixture IN (
        SELECT 'ROLE' AS table_name, 3 AS row_count FROM dual UNION ALL
        SELECT 'STAFF', 7 FROM dual UNION ALL
        SELECT 'ATTENDANCE', 10 FROM dual UNION ALL
        SELECT 'CAFETABLE', 8 FROM dual UNION ALL
        SELECT 'MENUITEM', 12 FROM dual UNION ALL
        SELECT 'MENUOPTION', 9 FROM dual UNION ALL
        SELECT 'MENUITEMOPTION', 24 FROM dual UNION ALL
        SELECT 'DISCOUNT', 3 FROM dual UNION ALL
        SELECT 'CUSTOMERORDER', 9 FROM dual UNION ALL
        SELECT 'ORDERITEM', 23 FROM dual UNION ALL
        SELECT 'ORDERITEMOPTION', 21 FROM dual UNION ALL
        SELECT 'UPDATEITEM', 3 FROM dual UNION ALL
        SELECT 'CANCELLATION', 4 FROM dual UNION ALL
        SELECT 'PAYMENT', 7 FROM dual UNION ALL
        SELECT 'PAYMENTITEM', 16 FROM dual
    ) LOOP
        EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || fixture.table_name INTO l_count;
        expect(l_count = fixture.row_count, 'sample row count for ' || fixture.table_name);
        l_rows := l_rows + l_count;
    END LOOP;
    dbms_output.put_line('PASS 15 tables, ' || l_rows || ' source rows, valid objects and constraints');

    SELECT COUNT(*) INTO l_count
    FROM OrderItem i JOIN MenuItem m ON m.menu_code = i.menu_code
    WHERE i.total_price <> i.quantity * (m.base_price + NVL((
        SELECT SUM(mo.option_additional_price)
        FROM OrderItemOption io JOIN MenuOption mo ON mo.option_id = io.option_id
        WHERE io.item_id = i.item_id
    ), 0));
    expect(l_count = 0, 'all line prices reconcile');

    SELECT COUNT(*) INTO l_count
    FROM CustomerOrder o
    WHERE o.grand_total <> NVL((
        SELECT SUM(i.total_price) FROM OrderItem i WHERE i.order_id = o.order_id AND i.deleted = 0
    ), 0);
    expect(l_count = 0, 'all 9 order totals reconcile');

    SELECT COUNT(*) INTO l_count
    FROM PaymentItem pi JOIN Payment p ON p.payment_id = pi.payment_id
    JOIN OrderItem i ON i.item_id = pi.item_id
    WHERE p.order_id <> i.order_id OR i.deleted <> 0;
    expect(l_count = 0, 'allocations reference valid active lines in the same order');

    SELECT COUNT(*) INTO l_count
    FROM tr17_order_line_balance WHERE unpaid_quantity < 0;
    expect(l_count = 0, 'no line is overpaid');
    SELECT COUNT(*) INTO l_count
    FROM tr17_order_balance
    WHERE (order_status = 'completed' AND unpaid_quantity <> 0)
       OR (order_status = 'ordered' AND unpaid_quantity <= 0);
    expect(l_count = 0, 'order status follows the outstanding quantities');
    dbms_output.put_line('PASS all 23 line prices and 9 order totals reconcile');

    SELECT COUNT(*), SUM(amount) INTO l_count, l_total
    FROM tr17_receipt_totals WHERE amount = expected_amount;
    expect(l_count = 7 AND l_total = 216.34, 'all 7 payments reconcile to RM216.34');
    SELECT COUNT(*), SUM(amount) INTO l_count, l_total
    FROM tr17_receipt_totals WHERE order_id = 2;
    expect(l_count = 2 AND l_total = 54.56, 'split order 2 has 2 separate receipts totaling RM54.56');
    SELECT outstanding_subtotal INTO l_total FROM tr17_order_balance
    WHERE order_id = 6 AND payment_progress = 'partly paid';
    expect(l_total = 19, 'order 6 has RM19.00 outstanding');
    SELECT SUM(outstanding_subtotal) INTO l_total
    FROM tr17_order_balance WHERE order_status = 'ordered';
    expect(l_total = 70, 'sample outstanding balance totals RM70.00');
    SELECT COUNT(*) INTO l_count
    FROM tr17_daily_sales
    WHERE sales_day = DATE '2026-11-20' AND checkout_count = 3
        AND order_count = 2 AND collected_rm = 100.03;
    expect(l_count = 1, 'daily sales counts split orders correctly');

    SELECT COUNT(*) INTO l_count
    FROM Cancellation c JOIN OrderItem i ON i.item_id = c.item_id
    WHERE c.cancellation_id = 2 AND c.authorised_by_staff_id IS NULL
        AND c.cancellation_datetime IS NULL AND i.deleted = 0;
    expect(l_count = 1, 'the pending cancellation remains active without approval time');
    SELECT COUNT(*) INTO l_count FROM Attendance WHERE clock_out_datetime IS NULL;
    expect(l_count = 2, 'two employee shifts are still open in the sample');
    dbms_output.put_line('PASS 7 checkouts total RM216.34; split receipts, outstanding balances and daily counts agree');
    dbms_output.put_line('PASS pending cancellation and two open attendance records agree');
END;
/

DECLARE
    l_lines          tr17_pos.order_lines;
    l_added_line     tr17_pos.order_line;
    l_quantities     tr17_pos.payment_quantities;
    l_order          CustomerOrder.order_id%TYPE;
    l_qr_order       CustomerOrder.order_id%TYPE;
    l_item           OrderItem.item_id%TYPE;
    l_extra_item     OrderItem.item_id%TYPE;
    l_request        Cancellation.cancellation_id%TYPE;
    l_payment        Payment.payment_id%TYPE;
    l_discount       Discount.discount_id%TYPE;
    l_attendance     Attendance.attendance_id%TYPE;
    l_count          NUMBER;
    l_expected       NUMBER;
    l_total          NUMBER;
    l_demo_table     CafeTable.table_num%TYPE;

    PROCEDURE expect(p_condition BOOLEAN, p_label VARCHAR2) IS
    BEGIN
        IF p_condition IS NULL OR NOT p_condition THEN
            raise_application_error(-20990, 'FAIL ' || p_label);
        END IF;
    END expect;
BEGIN
    SAVEPOINT tr17_verify_start;

    SELECT MAX(table_num) + 1 INTO l_demo_table FROM CafeTable;
    INSERT INTO CafeTable (table_num, capacity) VALUES (l_demo_table, 2);
    UPDATE CafeTable SET capacity = 4 WHERE table_num = l_demo_table;
    SELECT capacity INTO l_count FROM CafeTable WHERE table_num = l_demo_table;
    expect(l_count = 4, 'UPDATE changes the inserted table capacity');
    DELETE FROM CafeTable WHERE table_num = l_demo_table;
    expect(SQL%ROWCOUNT = 1, 'DELETE removes the unreferenced test table');
    BEGIN
        INSERT INTO Staff (staff_name, role_id, login_code)
        VALUES ('Verification staff', 999999999, 'TR17-VERIFY-ONLY');
        expect(FALSE, 'foreign key should reject an invalid role');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -2291 THEN RAISE; END IF;
    END;
    BEGIN
        INSERT INTO MenuItemOption (menu_code, option_id) VALUES ('CF01', 1);
        expect(FALSE, 'duplicate offered option must be rejected');
    EXCEPTION WHEN DUP_VAL_ON_INDEX THEN NULL;
    END;
    dbms_output.put_line('PASS INSERT, UPDATE, DELETE, foreign key and unique offer');

    l_lines(1).menu_code := 'CF02';
    l_lines(1).quantity := 2;
    l_lines(1).options(1) := 1;
    l_lines(1).options(2) := 2;
    l_order := tr17_pos.create_order(NULL, 3, 1, l_lines);
    SELECT i.item_id, o.grand_total INTO l_item, l_total
    FROM OrderItem i JOIN CustomerOrder o ON o.order_id = i.order_id
    WHERE o.order_id = l_order AND o.table_num IS NULL;
    expect(l_order > 9 AND l_total = 29, 'takeaway and selected-option pricing');

    l_lines(2).menu_code := 'BK02';
    l_lines(2).quantity := 1;
    BEGIN
        l_qr_order := tr17_pos.create_order(1, NULL, 2, l_lines);
        expect(FALSE, 'unavailable item should abort the entire QR order');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20007 THEN RAISE; END IF;
    END;
    l_lines.DELETE(2);
    SELECT COUNT(*) INTO l_count FROM CustomerOrder;
    expect(l_count = 10, 'invalid second line rolled back the new order header and first line');
    SELECT COUNT(*) INTO l_count FROM OrderItem;
    expect(l_count = 24, 'failed QR order left no lines');

    l_added_line.menu_code := 'TE01';
    l_added_line.quantity := 1;
    l_added_line.options(1) := 2;
    BEGIN
        l_extra_item := tr17_pos.add_item(l_order, 3, l_added_line);
        expect(FALSE, 'option unavailable for item must fail');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20006 THEN RAISE; END IF;
    END;
    l_added_line.options.DELETE;
    l_extra_item := tr17_pos.add_item(l_order, 3, l_added_line);
    tr17_pos.change_quantity(l_item, 3, -1);
    SELECT grand_total INTO l_total FROM CustomerOrder WHERE order_id = l_order;
    expect(l_total = 20, 'add and quantity change recalculate the order subtotal');
    SELECT COUNT(*) INTO l_count FROM UpdateItem WHERE item_id IN (l_item, l_extra_item);
    expect(l_count = 2, 'add and change produce two audit records');
    BEGIN
        tr17_pos.change_quantity(l_item, 3, -1);
        expect(FALSE, 'changing to zero quantity must fail');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20005 THEN RAISE; END IF;
    END;
    dbms_output.put_line('PASS generated order IDs, customisation pricing, atomic invalid QR order and logged edits');

    l_lines(1).quantity := 1;
    l_qr_order := tr17_pos.create_order(1, NULL, 2, l_lines);
    SELECT COUNT(*) INTO l_count FROM tr17_order_balance
    WHERE order_id = l_qr_order AND order_channel = 'QR dine-in' AND grand_total = 14.50;
    expect(l_count = 1, 'valid QR order uses the table and no creator');

    l_request := tr17_pos.request_cancellation(l_extra_item, 3, 'Verification line cancellation');
    SELECT COUNT(*) INTO l_count FROM Cancellation c JOIN OrderItem i ON i.item_id = c.item_id
    WHERE c.cancellation_id = l_request AND c.cancellation_datetime IS NULL AND i.deleted = 0;
    expect(l_count = 1, 'request alone leaves the line active');
    BEGIN
        tr17_pos.approve_cancellation(l_request, 3);
        expect(FALSE, 'frontline staff cannot approve a cancellation');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20001 THEN RAISE; END IF;
    END;
    tr17_pos.approve_cancellation(l_request, 2);
    SELECT grand_total INTO l_total FROM CustomerOrder WHERE order_id = l_order;
    expect(l_total = 14.5, 'manager approval removes the line from the grand total');

    tr17_pos.cancel_order(8, 3, 2, 'Verification whole-order cancellation');
    SELECT COUNT(*) INTO l_count FROM tr17_order_balance
    WHERE order_id = 8 AND order_status = 'cancelled' AND grand_total = 0;
    expect(l_count = 1, 'whole-order cancellation clears totals');
    SELECT COUNT(*) INTO l_count FROM Cancellation c JOIN OrderItem i ON i.item_id = c.item_id
    WHERE i.order_id = 8 AND i.deleted = 1 AND c.authorised_by_staff_id = 2
        AND c.cancellation_datetime IS NOT NULL;
    expect(l_count = 2, 'whole-order approval logs both lines including the pending request');
    dbms_output.put_line('PASS QR order, pending cancellation, manager approval and whole-order cancellation');

    SELECT COUNT(*) INTO l_expected FROM Payment;
    l_quantities(12) := 1;
    l_quantities(13) := 2;
    BEGIN
        l_payment := tr17_pos.checkout(5, 3, 'Cash', l_quantities);
        expect(FALSE, 'over-allocation should fail after a valid first allocation');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20016 THEN RAISE; END IF;
    END;
    SELECT COUNT(*) INTO l_count FROM Payment;
    expect(l_count = l_expected, 'invalid second allocation did not leave a draft payment');
    SELECT COUNT(*) INTO l_count FROM PaymentItem;
    expect(l_count = 16, 'invalid second allocation did not leave a payment item');

    l_quantities.DELETE;
    l_quantities(15) := 1;
    BEGIN
        l_payment := tr17_pos.checkout(5, 3, 'Cash', l_quantities);
        expect(FALSE, 'allocation to another order must fail');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20016 THEN RAISE; END IF;
    END;
    BEGIN
        tr17_pos.change_quantity(14, 6, 1);
        expect(FALSE, 'a line with completed allocations must retain its quantity');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20012 THEN RAISE; END IF;
    END;
    l_payment := tr17_pos.checkout(6, 6, 'DuitNow QR', l_quantities);
    SELECT t.amount, o.outstanding_subtotal INTO l_total, l_count
    FROM tr17_receipt_totals t JOIN tr17_order_balance o ON o.order_id = t.order_id
    WHERE t.payment_id = l_payment AND o.payment_status = 'unpaid';
    expect(l_total = 9.33 AND l_count = 11, 'partial payment leaves the order unpaid with RM11 outstanding');
    l_quantities.DELETE;
    l_payment := tr17_pos.checkout(6, 6, 'Cash', l_quantities);
    SELECT t.amount, o.outstanding_subtotal INTO l_total, l_count
    FROM tr17_receipt_totals t JOIN tr17_order_balance o ON o.order_id = t.order_id
    WHERE t.payment_id = l_payment AND o.order_status = 'completed' AND o.payment_status = 'paid';
    expect(l_total = 12.83 AND l_count = 0, 'full remaining checkout closes the previously partial order');
    BEGIN
        UPDATE Payment SET amount = 0 WHERE payment_id = l_payment;
        expect(FALSE, 'finalised receipt amount must be immutable');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20033 THEN RAISE; END IF;
    END;
    BEGIN
        DELETE FROM PaymentItem WHERE payment_id = l_payment;
        expect(FALSE, 'completed payment allocations must be retained');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20035 THEN RAISE; END IF;
    END;
    dbms_output.put_line('PASS partial and final checkout, cross-order rejection, atomic over-allocation rejection and receipt history');

    SELECT COUNT(*) INTO l_expected FROM Discount;
    BEGIN
        l_payment := tr17_pos.checkout_discretionary(
            l_order, 3, 'Cash', l_quantities, 3, 'Verification goodwill', 'fixed RM', 5
        );
        expect(FALSE, 'frontline staff cannot authorise a new goodwill discount');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20001 THEN RAISE; END IF;
    END;
    BEGIN
        l_payment := tr17_pos.checkout_discretionary(
            l_order, 3, 'Cash', l_quantities, 2, 'Verification excessive discount', 'fixed RM', 100
        );
        expect(FALSE, 'fixed discount cannot exceed checkout subtotal');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20020 THEN RAISE; END IF;
    END;
    SELECT COUNT(*) INTO l_count FROM Discount;
    expect(l_count = l_expected, 'rejected discretionary checkout rolls back its discount definition');
    l_payment := tr17_pos.checkout_discretionary(
        l_order, 3, 'Cash', l_quantities, 2, 'Verification goodwill', 'fixed RM', 5
    );
    SELECT amount INTO l_total FROM Payment WHERE payment_id = l_payment AND staff_id = 3;
    expect(l_total = 11.08, 'manager approved RM5 and cashier collected RM11.08');

    INSERT INTO Discount (discount_name, discount_type, discount_value, start_date, end_date)
    VALUES ('Verification expired promotion', 'percentage', 10, DATE '2000-01-01', DATE '2000-01-02')
    RETURNING discount_id INTO l_discount;
    BEGIN
        l_payment := tr17_pos.checkout(l_qr_order, 3, 'Cash', l_quantities, l_discount);
        expect(FALSE, 'expired promotion must be rejected');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20019 THEN RAISE; END IF;
    END;
    INSERT INTO Discount (discount_name, discount_type, discount_value, start_date, end_date)
    VALUES ('Verification 10 percent', 'percentage', 10, DATE '2000-01-01', NULL)
    RETURNING discount_id INTO l_discount;
    l_payment := tr17_pos.checkout(l_qr_order, 3, 'Cash', l_quantities, l_discount);
    SELECT amount INTO l_total FROM Payment WHERE payment_id = l_payment;
    expect(l_total = 15.22, 'active percentage promotion applies before service and SST');
    dbms_output.put_line('PASS manager-authorised discount, expired and excessive discount rejection, and promotion rounding');

    l_attendance := tr17_pos.clock_in(4);
    BEGIN
        l_count := tr17_pos.clock_in(4);
        expect(FALSE, 'second open shift must be rejected');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20021 THEN RAISE; END IF;
    END;
    tr17_pos.clock_out(4);
    SELECT COUNT(*) INTO l_count FROM Attendance
    WHERE attendance_id = l_attendance AND clock_out_datetime > clock_in_datetime;
    expect(l_count = 1, 'clock-out closes the open shift in chronological order');
    BEGIN
        l_count := tr17_pos.clock_in(7);
        expect(FALSE, 'inactive staff cannot clock in');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20002 THEN RAISE; END IF;
    END;
    dbms_output.put_line('PASS clock-in, clock-out, duplicate open shift and inactive staff rules');

    ROLLBACK TO tr17_verify_start;
    SELECT COUNT(*), SUM(amount) INTO l_count, l_total FROM Payment;
    expect(l_count = 7 AND l_total = 216.34, 'test rollback restored the seven original payments');
    SELECT COUNT(*) INTO l_count FROM CustomerOrder;
    expect(l_count = 9, 'test rollback restored the nine original orders');
    dbms_output.put_line('PASS rollback restored the original sample data');
END;
/
