-- Source: TR17_sample_data.xlsx, December 16, 2026 version.
-- Cancellation 2 is pending. Its timestamp is SQL NULL because the data dictionary defines an approval time.
-- Staff login codes are fictional values in the source workbook.
SET DEFINE OFF

-- Role (3 rows)
INSERT INTO Role (role_id, role_name, role_description)
VALUES (1, 'staff', 'Takes orders and payments, clocks in and out');
INSERT INTO Role (role_id, role_name, role_description)
VALUES (2, 'manager', 'Authorises discounts and cancellations; reviews changes and reports');
INSERT INTO Role (role_id, role_name, role_description)
VALUES (3, 'owner', 'Full access including sales, attendance and data export');

-- Staff (7 rows)
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (1, 'Tan Mei Ling', 3, 'TR17-OWN01', 'Active');
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (2, 'Daniel Wong Kah Wai', 2, 'TR17-MGR01', 'Active');
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (3, 'Nur Aina Zainal', 1, 'TR17-STF01', 'Active');
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (4, 'Kumar Raj', 1, 'TR17-STF02', 'Active');
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (5, 'Siti Hajar Ismail', 1, 'TR17-STF03', 'Active');
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (6, 'Lee Jia Hao', 1, 'TR17-STF04', 'Active');
INSERT INTO Staff (staff_id, staff_name, role_id, login_code, employment_status)
VALUES (7, 'Farah Nabila Roslan', 1, 'TR17-STF05', 'Inactive');

-- Attendance (10 rows)
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (1, 1, TIMESTAMP '2026-11-20 10:00:00', TIMESTAMP '2026-11-20 15:00:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (2, 2, TIMESTAMP '2026-11-20 07:55:00', TIMESTAMP '2026-11-20 17:10:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (3, 3, TIMESTAMP '2026-11-20 08:00:00', TIMESTAMP '2026-11-20 16:02:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (4, 4, TIMESTAMP '2026-11-20 08:30:00', TIMESTAMP '2026-11-20 17:00:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (5, 2, TIMESTAMP '2026-11-21 08:00:00', TIMESTAMP '2026-11-21 17:00:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (6, 5, TIMESTAMP '2026-11-21 07:50:00', TIMESTAMP '2026-11-21 16:00:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (7, 3, TIMESTAMP '2026-11-21 09:00:00', TIMESTAMP '2026-11-21 17:05:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (8, 4, TIMESTAMP '2026-11-22 09:00:00', TIMESTAMP '2026-11-22 18:03:00');
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (9, 3, TIMESTAMP '2026-11-22 11:00:00', NULL);
INSERT INTO Attendance (attendance_id, staff_id, clock_in_datetime, clock_out_datetime)
VALUES (10, 6, TIMESTAMP '2026-11-22 10:00:00', NULL);

-- CafeTable (8 rows)
INSERT INTO CafeTable (table_num, capacity)
VALUES (1, 2);
INSERT INTO CafeTable (table_num, capacity)
VALUES (2, 2);
INSERT INTO CafeTable (table_num, capacity)
VALUES (3, 4);
INSERT INTO CafeTable (table_num, capacity)
VALUES (4, 4);
INSERT INTO CafeTable (table_num, capacity)
VALUES (5, 4);
INSERT INTO CafeTable (table_num, capacity)
VALUES (6, 6);
INSERT INTO CafeTable (table_num, capacity)
VALUES (7, 6);
INSERT INTO CafeTable (table_num, capacity)
VALUES (8, 2);

-- MenuItem (12 rows)
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('CF01', 'Americano', 'Coffee', 8, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('CF02', 'Latte', 'Coffee', 10, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('CF03', 'Cappuccino', 'Coffee', 10, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('TE01', 'Teh Tarik', 'Tea', 5.5, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('TE02', 'Iced Lemon Tea', 'Tea', 6.5, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('TE03', 'Matcha Latte', 'Tea', 12, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('BK01', 'Butter Croissant', 'Bakery', 7, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('BK02', 'Blueberry Muffin', 'Bakery', 6.5, 0);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('BK03', 'Cheesecake Slice', 'Dessert', 11, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('MN01', 'Nasi Lemak Set', 'Main', 12.9, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('MN02', 'Chicken Sandwich', 'Main', 13.5, 1);
INSERT INTO MenuItem (menu_code, name, category, base_price, availability)
VALUES ('SD01', 'Fries', 'Side', 8.5, 1);

-- MenuOption (9 rows)
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (1, 'Size', 'Large', 2);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (2, 'Milk', 'Oat milk', 2.5);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (3, 'Sugar level', 'Less sugar', 0);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (4, 'Sugar level', 'No sugar', 0);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (5, 'Shot', 'Extra shot', 3);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (6, 'Ice level', 'Less ice', 0);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (7, 'Serving', 'Heated', 0);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (8, 'Add-on', 'Extra cheese', 1.5);
INSERT INTO MenuOption (option_id, option_category, description, option_additional_price)
VALUES (9, 'Spice level', 'Less spicy', 0);

-- MenuItemOption (24 rows)
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (1, 'CF01', 1);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (2, 'CF01', 5);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (3, 'CF01', 6);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (4, 'CF02', 1);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (5, 'CF02', 2);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (6, 'CF02', 5);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (7, 'CF02', 3);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (8, 'CF03', 1);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (9, 'CF03', 2);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (10, 'CF03', 5);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (11, 'TE01', 1);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (12, 'TE01', 3);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (13, 'TE01', 4);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (14, 'TE02', 1);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (15, 'TE02', 3);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (16, 'TE02', 4);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (17, 'TE02', 6);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (18, 'TE03', 1);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (19, 'TE03', 2);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (20, 'TE03', 3);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (21, 'BK01', 7);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (22, 'BK02', 7);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (23, 'SD01', 8);
INSERT INTO MenuItemOption (menu_item_option_id, menu_code, option_id)
VALUES (24, 'MN01', 9);

-- Discount (3 rows)
INSERT INTO Discount (discount_id, discount_name, discount_type, discount_value, start_date, end_date)
VALUES (1, 'Student Discount', 'percentage', 10, DATE '2026-01-01', NULL);
INSERT INTO Discount (discount_id, discount_name, discount_type, discount_value, start_date, end_date)
VALUES (2, 'Happy Hour', 'percentage', 15, DATE '2026-06-01', DATE '2027-12-31');
INSERT INTO Discount (discount_id, discount_name, discount_type, discount_value, start_date, end_date)
VALUES (3, 'Manager Goodwill', 'fixed RM', 5, DATE '2026-01-01', NULL);

-- CustomerOrder (9 rows)
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (1, 3, 3, 39, TIMESTAMP '2026-11-20 12:10:00', TIMESTAMP '2026-11-20 12:38:00', 'completed', 'paid', 2);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (2, 5, 4, 46.8, TIMESTAMP '2026-11-20 13:05:00', TIMESTAMP '2026-11-20 13:52:00', 'completed', 'paid', 4);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (3, NULL, 5, 29, TIMESTAMP '2026-11-21 08:25:00', TIMESTAMP '2026-11-21 08:31:00', 'completed', 'paid', 1);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (4, 2, 5, 36, TIMESTAMP '2026-11-21 10:15:00', TIMESTAMP '2026-11-21 10:48:00', 'completed', 'paid', 2);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (5, 6, 6, 28, TIMESTAMP '2026-11-22 14:30:00', TIMESTAMP '2026-11-22 14:36:00', 'ordered', 'unpaid', 3);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (6, 4, 6, 31.9, TIMESTAMP '2026-11-22 15:05:00', TIMESTAMP '2026-11-22 15:40:00', 'ordered', 'unpaid', 3);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (7, 7, NULL, 35, TIMESTAMP '2026-11-22 17:10:00', TIMESTAMP '2026-11-22 17:45:00', 'completed', 'paid', 4);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (8, 8, 3, 23, TIMESTAMP '2026-11-22 18:00:00', TIMESTAMP '2026-11-22 18:12:00', 'ordered', 'unpaid', 2);
INSERT INTO CustomerOrder (order_id, table_num, created_by_staff_id, grand_total, order_time, last_updated, order_status, payment_status, num_customer)
VALUES (9, 1, NULL, 0, TIMESTAMP '2026-11-22 19:00:00', TIMESTAMP '2026-11-22 19:08:00', 'cancelled', 'unpaid', 2);

-- OrderItem (23 rows)
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (1, 1, 'CF02', 1, 14.5, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (2, 1, 'MN02', 1, 13.5, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (3, 1, 'BK03', 1, 11, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (4, 2, 'MN01', 2, 25.8, 'Both less spicy', 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (5, 2, 'TE01', 2, 11, 'Less sugar', 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (6, 2, 'SD01', 1, 10, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (7, 3, 'CF01', 2, 22, 'Takeaway', 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (8, 3, 'BK01', 1, 7, 'Takeaway', 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (9, 4, 'TE03', 2, 29, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (10, 4, 'CF03', 1, 12, NULL, 1);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (11, 4, 'BK01', 1, 7, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (12, 5, 'TE02', 3, 19.5, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (13, 5, 'SD01', 1, 8.5, 'Serve first', 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (14, 6, 'MN01', 1, 12.9, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (15, 6, 'CF01', 1, 8, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (16, 6, 'BK03', 1, 11, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (17, 7, 'TE01', 2, 11, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (18, 7, 'SD01', 1, 10, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (19, 7, 'BK01', 2, 14, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (20, 8, 'CF02', 1, 12, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (21, 8, 'BK03', 1, 11, NULL, 0);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (22, 9, 'CF03', 1, 12.5, NULL, 1);
INSERT INTO OrderItem (item_id, order_id, menu_code, quantity, total_price, remark, deleted)
VALUES (23, 9, 'TE02', 1, 6.5, NULL, 1);

-- OrderItemOption (21 rows)
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (1, 1, 1);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (2, 1, 2);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (3, 4, 9);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (4, 5, 3);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (5, 6, 8);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (6, 7, 5);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (7, 8, 7);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (8, 9, 2);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (9, 9, 3);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (10, 10, 1);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (11, 11, 7);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (12, 12, 3);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (13, 12, 6);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (14, 14, 9);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (15, 15, 6);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (16, 17, 4);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (17, 18, 8);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (18, 19, 7);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (19, 20, 1);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (20, 22, 2);
INSERT INTO OrderItemOption (order_item_option_id, item_id, option_id)
VALUES (21, 23, 4);

-- UpdateItem (3 rows)
INSERT INTO UpdateItem (update_id, item_id, quantity_change, updated_by_staff_id, updated_datetime)
VALUES (1, 9, 1, 5, TIMESTAMP '2026-11-21 10:19:00');
INSERT INTO UpdateItem (update_id, item_id, quantity_change, updated_by_staff_id, updated_datetime)
VALUES (2, 11, 1, 5, TIMESTAMP '2026-11-21 10:25:00');
INSERT INTO UpdateItem (update_id, item_id, quantity_change, updated_by_staff_id, updated_datetime)
VALUES (3, 12, 1, 6, TIMESTAMP '2026-11-22 14:36:00');

-- Cancellation (4 rows)
INSERT INTO Cancellation (cancellation_id, item_id, requested_by_staff_id, authorised_by_staff_id, reason, cancellation_datetime)
VALUES (1, 10, 5, 2, 'Wrong drink entered', TIMESTAMP '2026-11-21 10:22:00');
INSERT INTO Cancellation (cancellation_id, item_id, requested_by_staff_id, authorised_by_staff_id, reason, cancellation_datetime)
VALUES (2, 20, 3, NULL, 'Customer waited too long (pending manager decision)', NULL);
INSERT INTO Cancellation (cancellation_id, item_id, requested_by_staff_id, authorised_by_staff_id, reason, cancellation_datetime)
VALUES (3, 22, 3, 2, 'Whole order cancelled by customer', TIMESTAMP '2026-11-22 19:08:00');
INSERT INTO Cancellation (cancellation_id, item_id, requested_by_staff_id, authorised_by_staff_id, reason, cancellation_datetime)
VALUES (4, 23, 3, 2, 'Whole order cancelled by customer', TIMESTAMP '2026-11-22 19:08:00');

-- Payment (7 rows)
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (1, 1, 45.47, NULL, 'Cash', TIMESTAMP '2026-11-20 12:38:00', 3);
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (2, 2, 21.45, NULL, 'DuitNow QR', TIMESTAMP '2026-11-20 13:50:00', 4);
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (3, 2, 33.11, NULL, 'Cash', TIMESTAMP '2026-11-20 13:52:00', 4);
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (4, 3, 30.43, 1, 'DuitNow QR', TIMESTAMP '2026-11-21 08:31:00', 5);
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (5, 4, 36.15, 3, 'Cash', TIMESTAMP '2026-11-21 10:48:00', 5);
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (6, 6, 15.04, NULL, 'DuitNow QR', TIMESTAMP '2026-11-22 15:40:00', 6);
INSERT INTO Payment (payment_id, order_id, amount, discount_id, payment_mode, payment_time, staff_id)
VALUES (7, 7, 34.69, 2, 'Cash', TIMESTAMP '2026-11-22 17:45:00', 4);

-- PaymentItem (16 rows)
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (1, 1, 1, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (2, 1, 2, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (3, 1, 3, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (4, 2, 4, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (5, 2, 5, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (6, 3, 4, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (7, 3, 5, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (8, 3, 6, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (9, 4, 7, 2);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (10, 4, 8, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (11, 5, 9, 2);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (12, 5, 11, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (13, 6, 14, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (14, 7, 17, 2);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (15, 7, 18, 1);
INSERT INTO PaymentItem (payment_item_id, payment_id, item_id, paid_quantity)
VALUES (16, 7, 19, 2);

COMMIT;

-- Start generated keys above the highest imported ID in each identity column.
ALTER TABLE Role MODIFY role_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE Staff MODIFY staff_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE Attendance MODIFY attendance_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE MenuOption MODIFY option_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE MenuItemOption MODIFY menu_item_option_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE Discount MODIFY discount_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE CustomerOrder MODIFY order_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE OrderItem MODIFY item_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE OrderItemOption MODIFY order_item_option_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE UpdateItem MODIFY update_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE Cancellation MODIFY cancellation_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE Payment MODIFY payment_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);
ALTER TABLE PaymentItem MODIFY payment_item_id GENERATED BY DEFAULT AS IDENTITY (START WITH LIMIT VALUE);

SET DEFINE ON
