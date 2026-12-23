-- TR17 Assignment 2. Run in the project schema in Oracle Database 11g XE or later.
-- The workbook uses the original IDs. Generated IDs are aligned after loading it.
ALTER SESSION SET TIME_ZONE = 'Asia/Kuala_Lumpur';

CREATE TABLE Role (
    role_id          NUMBER(9),
    role_name        VARCHAR2(20 CHAR) NOT NULL,
    role_description VARCHAR2(250 CHAR),
    CONSTRAINT role_pk PRIMARY KEY (role_id),
    CONSTRAINT role_name_uk UNIQUE (role_name),
    CONSTRAINT role_name_ck CHECK (role_name IN ('staff', 'manager', 'owner'))
);

CREATE TABLE Staff (
    staff_id          NUMBER(9),
    staff_name        VARCHAR2(100 CHAR) NOT NULL,
    role_id           NUMBER(9) NOT NULL,
    login_code        VARCHAR2(50 CHAR) NOT NULL,
    employment_status VARCHAR2(10 CHAR) DEFAULT 'Active' NOT NULL,
    CONSTRAINT staff_pk PRIMARY KEY (staff_id),
    CONSTRAINT staff_role_fk FOREIGN KEY (role_id) REFERENCES Role (role_id),
    CONSTRAINT staff_login_uk UNIQUE (login_code),
    CONSTRAINT staff_status_ck CHECK (employment_status IN ('Active', 'Inactive'))
);

CREATE TABLE Attendance (
    attendance_id      NUMBER(9),
    staff_id           NUMBER(9) NOT NULL,
    clock_in_datetime  TIMESTAMP DEFAULT LOCALTIMESTAMP NOT NULL,
    clock_out_datetime TIMESTAMP,
    CONSTRAINT attendance_pk PRIMARY KEY (attendance_id),
    CONSTRAINT attendance_staff_fk FOREIGN KEY (staff_id) REFERENCES Staff (staff_id),
    CONSTRAINT attendance_time_ck CHECK (clock_out_datetime > clock_in_datetime)
);

CREATE TABLE CafeTable (
    table_num NUMBER(6),
    capacity  NUMBER(6) NOT NULL,
    CONSTRAINT cafetable_pk PRIMARY KEY (table_num),
    CONSTRAINT cafetable_number_ck CHECK (table_num > 0),
    CONSTRAINT cafetable_capacity_ck CHECK (capacity > 0)
);

CREATE TABLE MenuItem (
    menu_code    VARCHAR2(16 CHAR),
    name         VARCHAR2(100 CHAR) NOT NULL,
    category     VARCHAR2(40 CHAR) NOT NULL,
    base_price   NUMBER(10,2) NOT NULL,
    availability NUMBER(1) DEFAULT 1 NOT NULL,
    CONSTRAINT menuitem_pk PRIMARY KEY (menu_code),
    CONSTRAINT menuitem_price_ck CHECK (base_price >= 0),
    CONSTRAINT menuitem_available_ck CHECK (availability IN (0, 1))
);

CREATE TABLE MenuOption (
    option_id               NUMBER(9),
    option_category         VARCHAR2(40 CHAR),
    description             VARCHAR2(100 CHAR) NOT NULL,
    option_additional_price NUMBER(10,2) DEFAULT 0 NOT NULL,
    CONSTRAINT menuoption_pk PRIMARY KEY (option_id),
    CONSTRAINT menuoption_price_ck CHECK (option_additional_price >= 0)
);

CREATE TABLE MenuItemOption (
    menu_item_option_id NUMBER(9),
    menu_code          VARCHAR2(16 CHAR) NOT NULL,
    option_id          NUMBER(9) NOT NULL,
    CONSTRAINT menuitemoption_pk PRIMARY KEY (menu_item_option_id),
    CONSTRAINT menuitemoption_pair_uk UNIQUE (menu_code, option_id),
    CONSTRAINT menuitemoption_menu_fk FOREIGN KEY (menu_code) REFERENCES MenuItem (menu_code),
    CONSTRAINT menuitemoption_option_fk FOREIGN KEY (option_id) REFERENCES MenuOption (option_id)
);

CREATE TABLE Discount (
    discount_id    NUMBER(9),
    discount_name  VARCHAR2(100 CHAR) NOT NULL,
    discount_type  VARCHAR2(12 CHAR) NOT NULL,
    discount_value NUMBER(10,2) NOT NULL,
    start_date     DATE NOT NULL,
    end_date       DATE,
    CONSTRAINT discount_pk PRIMARY KEY (discount_id),
    CONSTRAINT discount_value_ck CHECK (
        discount_value > 0 AND
        (discount_type = 'fixed RM' OR (discount_type = 'percentage' AND discount_value <= 100))
    ),
    CONSTRAINT discount_dates_ck CHECK (
        start_date = TRUNC(start_date) AND
        (end_date IS NULL OR (end_date = TRUNC(end_date) AND end_date >= start_date))
    )
);

CREATE TABLE CustomerOrder (
    order_id            NUMBER(9),
    table_num           NUMBER(6),
    created_by_staff_id NUMBER(9),
    grand_total         NUMBER(14,2) DEFAULT 0 NOT NULL,
    order_time          TIMESTAMP DEFAULT LOCALTIMESTAMP NOT NULL,
    last_updated        TIMESTAMP DEFAULT LOCALTIMESTAMP NOT NULL,
    order_status        VARCHAR2(10 CHAR) DEFAULT 'ordered' NOT NULL,
    payment_status      VARCHAR2(6 CHAR) DEFAULT 'unpaid' NOT NULL,
    num_customer        NUMBER(6) NOT NULL,
    CONSTRAINT customerorder_pk PRIMARY KEY (order_id),
    CONSTRAINT customerorder_table_fk FOREIGN KEY (table_num) REFERENCES CafeTable (table_num),
    CONSTRAINT customerorder_staff_fk FOREIGN KEY (created_by_staff_id) REFERENCES Staff (staff_id),
    CONSTRAINT customerorder_origin_ck CHECK (table_num IS NOT NULL OR created_by_staff_id IS NOT NULL),
    CONSTRAINT customerorder_total_ck CHECK (grand_total >= 0 AND num_customer > 0),
    CONSTRAINT customerorder_time_ck CHECK (last_updated >= order_time)
);

ALTER TABLE CustomerOrder ADD CONSTRAINT customerorder_state_ck CHECK (
    (order_status = 'ordered' AND payment_status = 'unpaid') OR
    (order_status = 'completed' AND payment_status = 'paid') OR
    (order_status = 'cancelled' AND payment_status = 'unpaid' AND grand_total = 0)
);

CREATE TABLE OrderItem (
    item_id     NUMBER(9),
    order_id    NUMBER(9) NOT NULL,
    menu_code   VARCHAR2(16 CHAR) NOT NULL,
    quantity    NUMBER(6) NOT NULL,
    total_price NUMBER(14,2) NOT NULL,
    remark      VARCHAR2(250 CHAR),
    deleted     NUMBER(1) DEFAULT 0 NOT NULL,
    CONSTRAINT orderitem_pk PRIMARY KEY (item_id),
    CONSTRAINT orderitem_order_fk FOREIGN KEY (order_id) REFERENCES CustomerOrder (order_id),
    CONSTRAINT orderitem_menu_fk FOREIGN KEY (menu_code) REFERENCES MenuItem (menu_code),
    CONSTRAINT orderitem_amount_ck CHECK (quantity > 0 AND total_price >= 0),
    CONSTRAINT orderitem_deleted_ck CHECK (deleted IN (0, 1))
);

CREATE TABLE OrderItemOption (
    order_item_option_id NUMBER(9),
    item_id              NUMBER(9) NOT NULL,
    option_id            NUMBER(9) NOT NULL,
    CONSTRAINT orderitemoption_pk PRIMARY KEY (order_item_option_id),
    CONSTRAINT orderitemoption_pair_uk UNIQUE (item_id, option_id),
    CONSTRAINT orderitemoption_item_fk FOREIGN KEY (item_id) REFERENCES OrderItem (item_id),
    CONSTRAINT orderitemoption_opt_fk FOREIGN KEY (option_id) REFERENCES MenuOption (option_id)
);

CREATE TABLE UpdateItem (
    update_id           NUMBER(9),
    item_id             NUMBER(9) NOT NULL,
    quantity_change     NUMBER(7) NOT NULL,
    updated_by_staff_id NUMBER(9) NOT NULL,
    updated_datetime    TIMESTAMP DEFAULT LOCALTIMESTAMP NOT NULL,
    CONSTRAINT updateitem_pk PRIMARY KEY (update_id),
    CONSTRAINT updateitem_item_fk FOREIGN KEY (item_id) REFERENCES OrderItem (item_id),
    CONSTRAINT updateitem_staff_fk FOREIGN KEY (updated_by_staff_id) REFERENCES Staff (staff_id),
    CONSTRAINT updateitem_change_ck CHECK (quantity_change <> 0)
);

CREATE TABLE Cancellation (
    cancellation_id        NUMBER(9),
    item_id                NUMBER(9) NOT NULL,
    requested_by_staff_id  NUMBER(9) NOT NULL,
    authorised_by_staff_id NUMBER(9),
    reason                 VARCHAR2(250 CHAR) NOT NULL,
    cancellation_datetime  TIMESTAMP,
    CONSTRAINT cancellation_pk PRIMARY KEY (cancellation_id),
    CONSTRAINT cancellation_item_uk UNIQUE (item_id),
    CONSTRAINT cancellation_item_fk FOREIGN KEY (item_id) REFERENCES OrderItem (item_id),
    CONSTRAINT cancellation_requester_fk FOREIGN KEY (requested_by_staff_id) REFERENCES Staff (staff_id),
    CONSTRAINT cancellation_authoriser_fk FOREIGN KEY (authorised_by_staff_id) REFERENCES Staff (staff_id),
    CONSTRAINT cancellation_approval_ck CHECK (
        (authorised_by_staff_id IS NULL AND cancellation_datetime IS NULL) OR
        (authorised_by_staff_id IS NOT NULL AND cancellation_datetime IS NOT NULL)
    )
);

CREATE TABLE Payment (
    payment_id   NUMBER(9),
    order_id     NUMBER(9) NOT NULL,
    amount       NUMBER(14,2) DEFAULT 0 NOT NULL,
    discount_id  NUMBER(9),
    payment_mode VARCHAR2(15 CHAR),
    payment_time TIMESTAMP,
    staff_id     NUMBER(9) NOT NULL,
    CONSTRAINT payment_pk PRIMARY KEY (payment_id),
    CONSTRAINT payment_order_fk FOREIGN KEY (order_id) REFERENCES CustomerOrder (order_id),
    CONSTRAINT payment_discount_fk FOREIGN KEY (discount_id) REFERENCES Discount (discount_id),
    CONSTRAINT payment_staff_fk FOREIGN KEY (staff_id) REFERENCES Staff (staff_id),
    CONSTRAINT payment_amount_ck CHECK (amount >= 0),
    CONSTRAINT payment_checkout_ck CHECK (
        (payment_time IS NULL AND payment_mode IS NULL AND amount = 0 AND discount_id IS NULL) OR
        (payment_time IS NOT NULL AND payment_mode IS NOT NULL AND payment_mode IN ('Cash', 'DuitNow QR'))
    )
);

CREATE TABLE PaymentItem (
    payment_item_id NUMBER(9),
    payment_id      NUMBER(9) NOT NULL,
    item_id         NUMBER(9) NOT NULL,
    paid_quantity   NUMBER(6) NOT NULL,
    CONSTRAINT paymentitem_pk PRIMARY KEY (payment_item_id),
    CONSTRAINT paymentitem_pair_uk UNIQUE (payment_id, item_id),
    CONSTRAINT paymentitem_payment_fk FOREIGN KEY (payment_id) REFERENCES Payment (payment_id),
    CONSTRAINT paymentitem_item_fk FOREIGN KEY (item_id) REFERENCES OrderItem (item_id),
    CONSTRAINT paymentitem_quantity_ck CHECK (paid_quantity > 0)
);

CREATE UNIQUE INDEX attendance_open_uk
    ON Attendance (CASE WHEN clock_out_datetime IS NULL THEN staff_id END);
CREATE INDEX attendance_staff_time_ix ON Attendance (staff_id, clock_in_datetime);
CREATE INDEX orderitem_order_ix ON OrderItem (order_id);
CREATE INDEX customerorder_table_ix ON CustomerOrder (table_num, order_time);
CREATE INDEX updateitem_item_ix ON UpdateItem (item_id);
CREATE INDEX payment_order_ix ON Payment (order_id);
CREATE INDEX payment_time_ix ON Payment (payment_time);
CREATE INDEX paymentitem_item_ix ON PaymentItem (item_id);
