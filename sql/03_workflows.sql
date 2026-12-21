-- Operational writes for signed-in staff. The caller supplies the verified staff ID
-- and owns COMMIT or ROLLBACK. Each routine rolls back its own failed changes.
CREATE OR REPLACE PACKAGE tr17_pos AUTHID DEFINER AS
    TYPE option_list IS TABLE OF MenuOption.option_id%TYPE INDEX BY PLS_INTEGER;
    TYPE order_line IS RECORD (
        menu_code MenuItem.menu_code%TYPE,
        quantity  NUMBER,
        remark    OrderItem.remark%TYPE,
        options   option_list
    );
    TYPE order_lines IS TABLE OF order_line INDEX BY PLS_INTEGER;
    TYPE payment_quantities IS TABLE OF NUMBER INDEX BY PLS_INTEGER;

    FUNCTION create_order(
        p_table_num    CafeTable.table_num%TYPE,
        p_staff_id     Staff.staff_id%TYPE,
        p_num_customer NUMBER,
        p_lines        order_lines
    ) RETURN CustomerOrder.order_id%TYPE;

    FUNCTION add_item(
        p_order_id CustomerOrder.order_id%TYPE,
        p_staff_id Staff.staff_id%TYPE,
        p_line     order_line
    ) RETURN OrderItem.item_id%TYPE;

    PROCEDURE change_quantity(
        p_item_id  OrderItem.item_id%TYPE,
        p_staff_id Staff.staff_id%TYPE,
        p_change   NUMBER
    );

    FUNCTION request_cancellation(
        p_item_id  OrderItem.item_id%TYPE,
        p_staff_id Staff.staff_id%TYPE,
        p_reason   Cancellation.reason%TYPE
    ) RETURN Cancellation.cancellation_id%TYPE;

    PROCEDURE approve_cancellation(
        p_cancellation_id Cancellation.cancellation_id%TYPE,
        p_authoriser_id   Staff.staff_id%TYPE
    );

    PROCEDURE cancel_order(
        p_order_id      CustomerOrder.order_id%TYPE,
        p_requester_id  Staff.staff_id%TYPE,
        p_authoriser_id Staff.staff_id%TYPE,
        p_reason        Cancellation.reason%TYPE
    );

    -- Map each selected item ID to the quantity to pay. An empty map means
    -- all outstanding quantities. The caller selects an eligible promotion ID.
    FUNCTION checkout(
        p_order_id    CustomerOrder.order_id%TYPE,
        p_staff_id    Staff.staff_id%TYPE,
        p_mode        Payment.payment_mode%TYPE,
        p_quantities  payment_quantities,
        p_discount_id Discount.discount_id%TYPE DEFAULT NULL
    ) RETURN Payment.payment_id%TYPE;

    FUNCTION checkout_discretionary(
        p_order_id      CustomerOrder.order_id%TYPE,
        p_staff_id      Staff.staff_id%TYPE,
        p_mode          Payment.payment_mode%TYPE,
        p_quantities    payment_quantities,
        p_authoriser_id Staff.staff_id%TYPE,
        p_discount_name Discount.discount_name%TYPE,
        p_discount_type Discount.discount_type%TYPE,
        p_discount_value NUMBER
    ) RETURN Payment.payment_id%TYPE;

    FUNCTION clock_in(p_staff_id Staff.staff_id%TYPE) RETURN Attendance.attendance_id%TYPE;
    PROCEDURE clock_out(p_staff_id Staff.staff_id%TYPE);
    PROCEDURE assert_manager(p_staff_id Staff.staff_id%TYPE);
END tr17_pos;
/

-- The source model versions menu and discount definitions through new records.
CREATE OR REPLACE TRIGGER tr17_menu_version_guard
BEFORE UPDATE OF menu_code, name, category, base_price ON MenuItem
BEGIN
    raise_application_error(-20030, 'Create a new menu code for revised item details or pricing.');
END;
/

CREATE OR REPLACE TRIGGER tr17_option_version_guard
BEFORE UPDATE ON MenuOption
BEGIN
    raise_application_error(-20031, 'Create a new option ID for revised option details or pricing.');
END;
/

CREATE OR REPLACE TRIGGER tr17_discount_version_guard
BEFORE UPDATE OF discount_id, discount_name, discount_type, discount_value, start_date ON Discount
BEGIN
    raise_application_error(-20032, 'Create a new discount ID for changed terms. An existing end date can be amended.');
END;
/

CREATE OR REPLACE TRIGGER tr17_payment_history_guard
BEFORE UPDATE OR DELETE ON Payment
FOR EACH ROW
BEGIN
    IF :OLD.payment_time IS NOT NULL THEN
        raise_application_error(-20033, 'Completed payments are retained as recorded.');
    END IF;
    IF UPDATING('ORDER_ID') OR UPDATING('PAYMENT_ID') THEN
        raise_application_error(-20034, 'Payment identifiers and their order cannot be reassigned.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER tr17_allocation_guard
BEFORE INSERT OR UPDATE OR DELETE ON PaymentItem
FOR EACH ROW
DECLARE
    l_order_id Payment.order_id%TYPE;
    l_line_order_id OrderItem.order_id%TYPE;
    l_deleted OrderItem.deleted%TYPE;
    l_paid_at Payment.payment_time%TYPE;

    PROCEDURE check_payment(p_payment_id Payment.payment_id%TYPE) IS
    BEGIN
        SELECT order_id, payment_time INTO l_order_id, l_paid_at
        FROM Payment WHERE payment_id = p_payment_id;
        IF l_paid_at IS NOT NULL THEN
            raise_application_error(-20035, 'Allocations for a completed payment are retained as recorded.');
        END IF;
    END check_payment;
BEGIN
    IF UPDATING OR DELETING THEN
        check_payment(:OLD.payment_id);
    END IF;
    IF INSERTING OR UPDATING THEN
        check_payment(:NEW.payment_id);
        SELECT order_id, deleted INTO l_line_order_id, l_deleted
        FROM OrderItem WHERE item_id = :NEW.item_id;
        IF l_line_order_id <> l_order_id OR l_deleted <> 0 THEN
            raise_application_error(-20016, 'Allocate only active items from the payment order.');
        END IF;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER tr17_paid_line_guard
BEFORE UPDATE OR DELETE ON OrderItem
FOR EACH ROW
DECLARE
    l_receipts NUMBER;
BEGIN
    IF UPDATING('ORDER_ID') OR UPDATING('ITEM_ID') OR UPDATING('MENU_CODE') THEN
        raise_application_error(-20036, 'An order line cannot be reassigned.');
    END IF;
    SELECT COUNT(*) INTO l_receipts
    FROM PaymentItem pi JOIN Payment p ON p.payment_id = pi.payment_id
    WHERE pi.item_id = :OLD.item_id AND p.payment_time IS NOT NULL;
    IF l_receipts > 0 THEN
        raise_application_error(-20012, 'A line with completed payments is retained as recorded.');
    END IF;
END;
/

CREATE OR REPLACE TRIGGER tr17_paid_options_guard
BEFORE INSERT OR UPDATE OR DELETE ON OrderItemOption
FOR EACH ROW
DECLARE
    l_count NUMBER;

    PROCEDURE check_history(p_item_id OrderItem.item_id%TYPE) IS
    BEGIN
        SELECT COUNT(*) INTO l_count
        FROM PaymentItem pi JOIN Payment p ON p.payment_id = pi.payment_id
        WHERE pi.item_id = p_item_id AND p.payment_time IS NOT NULL;
        IF l_count > 0 THEN
            raise_application_error(-20012, 'Options on an item with a completed payment cannot be changed.');
        END IF;
    END check_history;
BEGIN
    IF UPDATING OR DELETING THEN
        check_history(:OLD.item_id);
    END IF;
    IF INSERTING OR UPDATING THEN
        check_history(:NEW.item_id);
        SELECT COUNT(*) INTO l_count
        FROM OrderItem i JOIN MenuItemOption mio ON mio.menu_code = i.menu_code
        WHERE i.item_id = :NEW.item_id AND i.deleted = 0 AND mio.option_id = :NEW.option_id;
        IF l_count = 0 THEN
            raise_application_error(-20006, 'The selected option is unavailable for this menu item.');
        END IF;
    END IF;
END;
/

CREATE OR REPLACE PACKAGE BODY tr17_pos AS
    FUNCTION cafe_now RETURN TIMESTAMP IS
    BEGIN
        RETURN CAST(SYSTIMESTAMP AT TIME ZONE 'Asia/Kuala_Lumpur' AS TIMESTAMP);
    END cafe_now;

    PROCEDURE check_staff(p_staff_id Staff.staff_id%TYPE, p_manager BOOLEAN DEFAULT FALSE) IS
        l_role Role.role_name%TYPE;
    BEGIN
        SELECT r.role_name INTO l_role
        FROM Staff s JOIN Role r ON r.role_id = s.role_id
        WHERE s.staff_id = p_staff_id AND s.employment_status = 'Active';

        IF p_manager AND l_role NOT IN ('manager', 'owner') THEN
            raise_application_error(-20001, 'An active manager or owner must approve this action.');
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            raise_application_error(-20002, 'An active staff account is required.');
    END check_staff;

    PROCEDURE assert_manager(p_staff_id Staff.staff_id%TYPE) IS
    BEGIN
        check_staff(p_staff_id, TRUE);
    END assert_manager;

    PROCEDURE lock_open_order(p_order_id CustomerOrder.order_id%TYPE) IS
        l_status CustomerOrder.order_status%TYPE;
    BEGIN
        SELECT order_status INTO l_status
        FROM CustomerOrder WHERE order_id = p_order_id FOR UPDATE;

        IF l_status <> 'ordered' THEN
            raise_application_error(-20003, 'This order is closed.');
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            raise_application_error(-20004, 'Order not found.');
    END lock_open_order;

    FUNCTION paid_units(p_item_id OrderItem.item_id%TYPE) RETURN NUMBER IS
        l_units NUMBER;
    BEGIN
        SELECT NVL(SUM(pi.paid_quantity), 0) INTO l_units
        FROM PaymentItem pi JOIN Payment p ON p.payment_id = pi.payment_id
        WHERE pi.item_id = p_item_id AND p.payment_time IS NOT NULL;
        RETURN l_units;
    END paid_units;

    PROCEDURE refresh_order(p_order_id CustomerOrder.order_id%TYPE, p_now TIMESTAMP) IS
        l_lines  NUMBER;
        l_total  NUMBER;
        l_unpaid NUMBER;
    BEGIN
        SELECT COUNT(*), NVL(SUM(i.total_price), 0),
               NVL(SUM(i.quantity - NVL(a.paid_quantity, 0)), 0)
        INTO l_lines, l_total, l_unpaid
        FROM OrderItem i
        LEFT JOIN (
            SELECT pi.item_id, SUM(pi.paid_quantity) AS paid_quantity
            FROM Payment p JOIN PaymentItem pi ON pi.payment_id = p.payment_id
            WHERE p.order_id = p_order_id AND p.payment_time IS NOT NULL
            GROUP BY pi.item_id
        ) a ON a.item_id = i.item_id
        WHERE i.order_id = p_order_id AND i.deleted = 0;

        UPDATE CustomerOrder
        SET grand_total = l_total,
            order_status = CASE WHEN l_lines = 0 THEN 'cancelled'
                                WHEN l_unpaid = 0 THEN 'completed' ELSE 'ordered' END,
            payment_status = CASE WHEN l_lines > 0 AND l_unpaid = 0 THEN 'paid' ELSE 'unpaid' END,
            last_updated = p_now
        WHERE order_id = p_order_id;
    END refresh_order;

    PROCEDURE check_quantity(p_quantity NUMBER) IS
    BEGIN
        IF p_quantity IS NULL OR p_quantity < 1 OR p_quantity > 999999
            OR p_quantity <> TRUNC(p_quantity) THEN
            raise_application_error(-20005, 'Quantity must be a positive whole number of at most six digits.');
        END IF;
    END check_quantity;

    FUNCTION insert_line(
        p_order_id CustomerOrder.order_id%TYPE,
        p_line     order_line
    ) RETURN OrderItem.item_id%TYPE IS
        l_item_id OrderItem.item_id%TYPE;
        l_price   MenuItem.base_price%TYPE;
        l_delta   MenuOption.option_additional_price%TYPE;
        l_option  PLS_INTEGER;
    BEGIN
        check_quantity(p_line.quantity);
        SELECT base_price INTO l_price
        FROM MenuItem WHERE menu_code = p_line.menu_code AND availability = 1;

        INSERT INTO OrderItem (order_id, menu_code, quantity, total_price, remark)
        VALUES (p_order_id, p_line.menu_code, p_line.quantity, l_price * p_line.quantity, p_line.remark)
        RETURNING item_id INTO l_item_id;

        l_option := p_line.options.FIRST;
        WHILE l_option IS NOT NULL LOOP
            BEGIN
                SELECT mo.option_additional_price INTO l_delta
                FROM MenuItemOption mio JOIN MenuOption mo ON mo.option_id = mio.option_id
                WHERE mio.menu_code = p_line.menu_code AND mio.option_id = p_line.options(l_option);
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    raise_application_error(-20006, 'The selected option is unavailable for this menu item.');
            END;

            INSERT INTO OrderItemOption (item_id, option_id)
            VALUES (l_item_id, p_line.options(l_option));
            l_price := l_price + l_delta;
            l_option := p_line.options.NEXT(l_option);
        END LOOP;

        UPDATE OrderItem SET total_price = l_price * p_line.quantity WHERE item_id = l_item_id;
        RETURN l_item_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            raise_application_error(-20007, 'The selected menu item is unavailable.');
    END insert_line;

    FUNCTION create_order(
        p_table_num    CafeTable.table_num%TYPE,
        p_staff_id     Staff.staff_id%TYPE,
        p_num_customer NUMBER,
        p_lines        order_lines
    ) RETURN CustomerOrder.order_id%TYPE IS
        l_order_id CustomerOrder.order_id%TYPE;
        l_item_id  OrderItem.item_id%TYPE;
        l_capacity CafeTable.capacity%TYPE;
        l_line     PLS_INTEGER;
        l_now      TIMESTAMP := cafe_now;
    BEGIN
        SAVEPOINT tr17_create_order;
        check_quantity(p_num_customer);
        IF p_lines.COUNT = 0 OR (p_table_num IS NULL AND p_staff_id IS NULL) THEN
            raise_application_error(-20008, 'An order needs items and a table or staff member.');
        END IF;
        IF p_staff_id IS NOT NULL THEN
            check_staff(p_staff_id);
        END IF;
        IF p_table_num IS NOT NULL THEN
            SELECT capacity INTO l_capacity FROM CafeTable WHERE table_num = p_table_num;
            IF p_num_customer > l_capacity THEN
                raise_application_error(-20009, 'The customer count exceeds table capacity.');
            END IF;
        END IF;

        INSERT INTO CustomerOrder (table_num, created_by_staff_id, order_time, last_updated, num_customer)
        VALUES (p_table_num, p_staff_id, l_now, l_now, p_num_customer)
        RETURNING order_id INTO l_order_id;

        l_line := p_lines.FIRST;
        WHILE l_line IS NOT NULL LOOP
            l_item_id := insert_line(l_order_id, p_lines(l_line));
            l_line := p_lines.NEXT(l_line);
        END LOOP;
        refresh_order(l_order_id, l_now);
        RETURN l_order_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO tr17_create_order;
            raise_application_error(-20010, 'Cafe table not found.');
        WHEN OTHERS THEN
            ROLLBACK TO tr17_create_order;
            RAISE;
    END create_order;

    FUNCTION add_item(
        p_order_id CustomerOrder.order_id%TYPE,
        p_staff_id Staff.staff_id%TYPE,
        p_line     order_line
    ) RETURN OrderItem.item_id%TYPE IS
        l_item_id OrderItem.item_id%TYPE;
        l_now     TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_add_item;
        check_staff(p_staff_id);
        lock_open_order(p_order_id);
        l_now := cafe_now;
        l_item_id := insert_line(p_order_id, p_line);
        INSERT INTO UpdateItem (item_id, quantity_change, updated_by_staff_id, updated_datetime)
        VALUES (l_item_id, p_line.quantity, p_staff_id, l_now);
        refresh_order(p_order_id, l_now);
        RETURN l_item_id;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO tr17_add_item;
            RAISE;
    END add_item;

    FUNCTION item_order(p_item_id OrderItem.item_id%TYPE) RETURN CustomerOrder.order_id%TYPE IS
        l_order_id CustomerOrder.order_id%TYPE;
    BEGIN
        SELECT order_id INTO l_order_id FROM OrderItem WHERE item_id = p_item_id;
        RETURN l_order_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            raise_application_error(-20011, 'Order item not found.');
    END item_order;

    PROCEDURE check_removable_item(p_item_id OrderItem.item_id%TYPE) IS
        l_deleted OrderItem.deleted%TYPE;
    BEGIN
        SELECT deleted INTO l_deleted FROM OrderItem WHERE item_id = p_item_id;
        IF l_deleted = 1 OR paid_units(p_item_id) > 0 THEN
            raise_application_error(-20012, 'This line was cancelled or already has a completed payment.');
        END IF;
    END check_removable_item;

    PROCEDURE change_quantity(
        p_item_id  OrderItem.item_id%TYPE,
        p_staff_id Staff.staff_id%TYPE,
        p_change   NUMBER
    ) IS
        l_order_id CustomerOrder.order_id%TYPE;
        l_quantity OrderItem.quantity%TYPE;
        l_price    OrderItem.total_price%TYPE;
        l_now      TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_change_quantity;
        check_staff(p_staff_id);
        l_order_id := item_order(p_item_id);
        lock_open_order(l_order_id);
        check_removable_item(p_item_id);
        IF p_change IS NULL OR p_change = 0 OR p_change <> TRUNC(p_change) THEN
            raise_application_error(-20013, 'Quantity change must be a nonzero whole number.');
        END IF;

        SELECT quantity, total_price INTO l_quantity, l_price FROM OrderItem WHERE item_id = p_item_id;
        check_quantity(l_quantity + p_change);
        l_now := cafe_now;
        INSERT INTO UpdateItem (item_id, quantity_change, updated_by_staff_id, updated_datetime)
        VALUES (p_item_id, p_change, p_staff_id, l_now);
        UPDATE OrderItem
        SET quantity = l_quantity + p_change,
            total_price = ROUND((l_price / l_quantity) * (l_quantity + p_change), 2)
        WHERE item_id = p_item_id;
        refresh_order(l_order_id, l_now);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO tr17_change_quantity;
            RAISE;
    END change_quantity;

    FUNCTION request_cancellation(
        p_item_id  OrderItem.item_id%TYPE,
        p_staff_id Staff.staff_id%TYPE,
        p_reason   Cancellation.reason%TYPE
    ) RETURN Cancellation.cancellation_id%TYPE IS
        l_cancellation_id Cancellation.cancellation_id%TYPE;
    BEGIN
        SAVEPOINT tr17_request_cancel;
        check_staff(p_staff_id);
        lock_open_order(item_order(p_item_id));
        check_removable_item(p_item_id);
        INSERT INTO Cancellation (item_id, requested_by_staff_id, reason)
        VALUES (p_item_id, p_staff_id, TRIM(p_reason))
        RETURNING cancellation_id INTO l_cancellation_id;
        RETURN l_cancellation_id;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK TO tr17_request_cancel;
            raise_application_error(-20014, 'A cancellation already exists for this line.');
        WHEN OTHERS THEN
            ROLLBACK TO tr17_request_cancel;
            RAISE;
    END request_cancellation;

    PROCEDURE approve_line(
        p_item_id       OrderItem.item_id%TYPE,
        p_authoriser_id Staff.staff_id%TYPE,
        p_now           TIMESTAMP
    ) IS
    BEGIN
        check_removable_item(p_item_id);
        UPDATE Cancellation
        SET authorised_by_staff_id = p_authoriser_id, cancellation_datetime = p_now
        WHERE item_id = p_item_id AND authorised_by_staff_id IS NULL;
        IF SQL%ROWCOUNT = 0 THEN
            raise_application_error(-20015, 'No pending cancellation exists for this line.');
        END IF;
        UPDATE OrderItem SET deleted = 1 WHERE item_id = p_item_id;
    END approve_line;

    PROCEDURE approve_cancellation(
        p_cancellation_id Cancellation.cancellation_id%TYPE,
        p_authoriser_id   Staff.staff_id%TYPE
    ) IS
        l_order_id CustomerOrder.order_id%TYPE;
        l_item_id  OrderItem.item_id%TYPE;
        l_now      TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_approve_cancel;
        assert_manager(p_authoriser_id);
        SELECT item_id INTO l_item_id FROM Cancellation WHERE cancellation_id = p_cancellation_id;
        l_order_id := item_order(l_item_id);
        lock_open_order(l_order_id);
        l_now := cafe_now;
        approve_line(l_item_id, p_authoriser_id, l_now);
        refresh_order(l_order_id, l_now);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO tr17_approve_cancel;
            raise_application_error(-20015, 'Cancellation request not found.');
        WHEN OTHERS THEN
            ROLLBACK TO tr17_approve_cancel;
            RAISE;
    END approve_cancellation;

    PROCEDURE cancel_order(
        p_order_id      CustomerOrder.order_id%TYPE,
        p_requester_id  Staff.staff_id%TYPE,
        p_authoriser_id Staff.staff_id%TYPE,
        p_reason        Cancellation.reason%TYPE
    ) IS
        l_now TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_cancel_order;
        check_staff(p_requester_id);
        assert_manager(p_authoriser_id);
        lock_open_order(p_order_id);
        l_now := cafe_now;
        FOR line IN (
            SELECT i.item_id, c.cancellation_id
            FROM OrderItem i LEFT JOIN Cancellation c ON c.item_id = i.item_id
            WHERE i.order_id = p_order_id AND i.deleted = 0
            ORDER BY i.item_id
        ) LOOP
            IF line.cancellation_id IS NULL THEN
                INSERT INTO Cancellation (item_id, requested_by_staff_id, reason)
                VALUES (line.item_id, p_requester_id, TRIM(p_reason));
            END IF;
            approve_line(line.item_id, p_authoriser_id, l_now);
        END LOOP;
        refresh_order(p_order_id, l_now);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO tr17_cancel_order;
            RAISE;
    END cancel_order;

    FUNCTION record_payment(
        p_order_id    CustomerOrder.order_id%TYPE,
        p_staff_id    Staff.staff_id%TYPE,
        p_mode        Payment.payment_mode%TYPE,
        p_quantities  payment_quantities,
        p_discount_id Discount.discount_id%TYPE,
        p_now         TIMESTAMP
    ) RETURN Payment.payment_id%TYPE IS
        l_payment_id Payment.payment_id%TYPE;
        l_subtotal   NUMBER := 0;
        l_allocations PLS_INTEGER := 0;
        l_discount_type Discount.discount_type%TYPE;
        l_discount_value NUMBER := 0;
        l_checkout_date DATE := TRUNC(CAST(p_now AS DATE));
        l_item_id PLS_INTEGER;
        l_remaining NUMBER;

        PROCEDURE allocate(p_item_id OrderItem.item_id%TYPE, p_quantity NUMBER) IS
            l_order_id OrderItem.order_id%TYPE;
            l_ordered  OrderItem.quantity%TYPE;
            l_total    OrderItem.total_price%TYPE;
            l_deleted  OrderItem.deleted%TYPE;
        BEGIN
            check_quantity(p_quantity);
            SELECT order_id, quantity, total_price, deleted
            INTO l_order_id, l_ordered, l_total, l_deleted
            FROM OrderItem WHERE item_id = p_item_id;

            IF l_order_id <> p_order_id OR l_deleted <> 0
                OR p_quantity > l_ordered - paid_units(p_item_id) THEN
                raise_application_error(-20016, 'Allocation must use an active line and fit its remaining quantity.');
            END IF;

            INSERT INTO PaymentItem (payment_id, item_id, paid_quantity)
            VALUES (l_payment_id, p_item_id, p_quantity);
            l_subtotal := l_subtotal + (l_total / l_ordered) * p_quantity;
            l_allocations := l_allocations + 1;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                raise_application_error(-20016, 'An allocated line was not found.');
        END allocate;

    BEGIN
        IF p_mode IS NULL OR p_mode NOT IN ('Cash', 'DuitNow QR') THEN
            raise_application_error(-20017, 'Choose Cash or DuitNow QR.');
        END IF;
        INSERT INTO Payment (order_id, staff_id) VALUES (p_order_id, p_staff_id)
        RETURNING payment_id INTO l_payment_id;

        IF p_quantities.COUNT = 0 THEN
            FOR line IN (
                SELECT item_id, quantity FROM OrderItem WHERE order_id = p_order_id AND deleted = 0
                ORDER BY item_id
            ) LOOP
                l_remaining := line.quantity - paid_units(line.item_id);
                IF l_remaining > 0 THEN
                    allocate(line.item_id, l_remaining);
                END IF;
            END LOOP;
        ELSE
            l_item_id := p_quantities.FIRST;
            WHILE l_item_id IS NOT NULL LOOP
                allocate(l_item_id, p_quantities(l_item_id));
                l_item_id := p_quantities.NEXT(l_item_id);
            END LOOP;
        END IF;

        IF l_allocations = 0 THEN
            raise_application_error(-20018, 'There are no remaining items to pay.');
        END IF;
        IF p_discount_id IS NOT NULL THEN
            BEGIN
                SELECT discount_type, discount_value INTO l_discount_type, l_discount_value
                FROM Discount
                WHERE discount_id = p_discount_id AND start_date <= l_checkout_date
                    AND (end_date IS NULL OR end_date >= l_checkout_date);
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    raise_application_error(-20019, 'The discount is not valid on the checkout date.');
            END;
            IF l_discount_type = 'percentage' THEN
                l_discount_value := l_subtotal * l_discount_value / 100;
            END IF;
            IF l_discount_value > l_subtotal THEN
                raise_application_error(-20020, 'The discount exceeds the merchandise subtotal.');
            END IF;
        END IF;

        UPDATE Payment
        SET amount = ROUND((l_subtotal - l_discount_value) * 1.10 * 1.06, 2),
            discount_id = p_discount_id, payment_mode = p_mode, payment_time = p_now
        WHERE payment_id = l_payment_id;
        refresh_order(p_order_id, p_now);
        RETURN l_payment_id;
    END record_payment;

    FUNCTION checkout(
        p_order_id    CustomerOrder.order_id%TYPE,
        p_staff_id    Staff.staff_id%TYPE,
        p_mode        Payment.payment_mode%TYPE,
        p_quantities  payment_quantities,
        p_discount_id Discount.discount_id%TYPE DEFAULT NULL
    ) RETURN Payment.payment_id%TYPE IS
    BEGIN
        SAVEPOINT tr17_checkout;
        check_staff(p_staff_id);
        lock_open_order(p_order_id);
        RETURN record_payment(p_order_id, p_staff_id, p_mode, p_quantities, p_discount_id, cafe_now);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO tr17_checkout;
            RAISE;
    END checkout;

    FUNCTION checkout_discretionary(
        p_order_id      CustomerOrder.order_id%TYPE,
        p_staff_id      Staff.staff_id%TYPE,
        p_mode          Payment.payment_mode%TYPE,
        p_quantities    payment_quantities,
        p_authoriser_id Staff.staff_id%TYPE,
        p_discount_name Discount.discount_name%TYPE,
        p_discount_type Discount.discount_type%TYPE,
        p_discount_value NUMBER
    ) RETURN Payment.payment_id%TYPE IS
        l_discount_id Discount.discount_id%TYPE;
        l_now TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_discretionary;
        check_staff(p_staff_id);
        assert_manager(p_authoriser_id);
        lock_open_order(p_order_id);
        l_now := cafe_now;
        INSERT INTO Discount (discount_name, discount_type, discount_value, start_date)
        VALUES (TRIM(p_discount_name), p_discount_type, p_discount_value, TRUNC(CAST(l_now AS DATE)))
        RETURNING discount_id INTO l_discount_id;
        RETURN record_payment(p_order_id, p_staff_id, p_mode, p_quantities, l_discount_id, l_now);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO tr17_discretionary;
            RAISE;
    END checkout_discretionary;

    PROCEDURE lock_clock_staff(p_staff_id Staff.staff_id%TYPE) IS
        l_id Staff.staff_id%TYPE;
    BEGIN
        SELECT staff_id INTO l_id FROM Staff
        WHERE staff_id = p_staff_id AND employment_status = 'Active' FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            raise_application_error(-20002, 'An active staff account is required.');
    END lock_clock_staff;

    FUNCTION clock_in(p_staff_id Staff.staff_id%TYPE) RETURN Attendance.attendance_id%TYPE IS
        l_id Attendance.attendance_id%TYPE;
        l_now TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_clock_in;
        lock_clock_staff(p_staff_id);
        l_now := cafe_now;
        INSERT INTO Attendance (staff_id, clock_in_datetime)
        VALUES (p_staff_id, l_now)
        RETURNING attendance_id INTO l_id;
        RETURN l_id;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK TO tr17_clock_in;
            raise_application_error(-20021, 'This staff member is already clocked in.');
        WHEN OTHERS THEN
            ROLLBACK TO tr17_clock_in;
            RAISE;
    END clock_in;

    PROCEDURE clock_out(p_staff_id Staff.staff_id%TYPE) IS
        l_now TIMESTAMP;
    BEGIN
        SAVEPOINT tr17_clock_out;
        lock_clock_staff(p_staff_id);
        l_now := cafe_now;
        UPDATE Attendance SET clock_out_datetime = l_now
        WHERE staff_id = p_staff_id AND clock_out_datetime IS NULL;
        IF SQL%ROWCOUNT = 0 THEN
            raise_application_error(-20022, 'This staff member has no open attendance record.');
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO tr17_clock_out;
            RAISE;
    END clock_out;
END tr17_pos;
/
