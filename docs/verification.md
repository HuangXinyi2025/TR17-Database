# TR17 Oracle verification results

The implementation was exercised in Oracle AI Database 26ai Free, release 23.26.4.0.0. The live schema is `TR17` in `FREEPDB1`. Windows SQLcl connected over `127.0.0.1:1521` with the project account and read all nine sample orders.

## Oracle 11g XE compatibility revision

The revised scripts replace identity columns, the newer `LISTAGG` overflow syntax, and SQL/JSON generation with features available in Oracle 11g Release 2. A fresh installation ran through the bundled SQL*Plus client on Oracle Database 11g XE 11.2.0.2.0 at `127.0.0.1:1522/XE`. The `TR17` schema contained 15 tables, 159 sample rows and zero invalid objects. The existing verification script passed, all reports and the demo ran, and the full export matched the original JSON for all 159 sample records.

The revised scripts also passed regression checks in temporary schemas on 26ai Free. Those checks covered reset and reinstall, the export date filter, access restrictions, escaping and option-list overflow.

## Expected and observed results

| Check | Expected | Observed in Oracle |
| --- | --- | --- |
| Clean install | 15 base tables, valid objects, enabled constraints | 15 tables, six views, one package and its body, seven history and integrity triggers. All objects compiled. |
| Sample import | 159 workbook records with the corrected pending approval timestamp | All 743 field values matched the workbook after applying the documented correction. |
| Order totals | Active line prices reconcile to the nine order totals | All 23 line prices and nine order totals matched. |
| Payments | Seven receipts sum to RM216.34 | All seven amounts recalculated from the allocations, discounts, service charge and SST. The stored total was RM216.34. |
| Split bill | One order is counted once even with two payments | Order 2 has RM21.45 and RM33.11 receipts. The 20 November sales view reports three checkouts across two orders. |
| Partial bill | Order 6 is unpaid with two items remaining | Its original merchandise balance is RM19.00. A test payment of RM9.33 left RM11.00 and status `unpaid`. The remainder payment of RM12.83 set the order to `completed` and `paid`. |
| Failed checkout | An invalid line rejects the whole checkout | Oracle rejected a cross-order line. It also rejected an over-allocation on the second selected line and removed the draft payment and first allocation. |
| Competing checkouts | Only one session can pay for the last unit of an item | Session B waited 11.7 seconds for the lock, then received the allocation error. Oracle recorded one paid unit for item 13. |
| New orders and changes | QR and takeaway can be created and invalid options are rejected | A takeaway with options totalled RM29.00. An unavailable second line rolled back the QR order and its first line. Adding a line and reducing quantity updated the subtotal and created two audit entries. |
| Cancellation | Staff can request it and a manager can approve it | The pending line stayed active. Staff approval was rejected. Manager approval recalculated the order, and whole-order cancellation recorded both lines and set the total to zero. |
| Discount | Valid promotion or manager-approved discretionary discount applies before fees | Oracle rejected an expired promotion and a discount larger than its subtotal. A manager-approved RM5 discount resulted in RM11.08. The 10% promotion test produced RM15.22. |
| Attendance | Only one open record per active member, with a later clock-out | Duplicate clock-in and inactive staff were rejected. Clock-out closed the open record. |
| DML and referential integrity | Insert, update and delete an unreferenced café table, reject invalid links and duplicates | All three DML operations worked. Oracle rejected an unknown role and a duplicate menu-option pairing. |
| Export | Manager receives eligible records with valid links and without login codes | The 22 November export contained orders 5–9, payments 6 and 7 and three overlapping attendance records. Frontline and inactive accounts returned no payload. |
| Reset and reinstall | Drop scripts work in a disposable schema | `TR17_VERIFY` dropped and rebuilt successfully. A fresh install then passed the verification and demo scripts again. |

## Sample report outputs

| Checkout date | Checkouts | Distinct orders | Collected |
| --- | ---: | ---: | ---: |
| 20 November 2026 | 3 | 2 | RM100.03 |
| 21 November 2026 | 2 | 2 | RM66.58 |
| 22 November 2026 | 2 | 2 | RM49.73 |
| Total | 7 | 6 | RM216.34 |

Cash accounted for four checkouts and RM149.42. DuitNow QR accounted for three checkouts and RM66.92. The open orders had RM70.00 in outstanding merchandise. For 22 November the day-end query showed RM49.73 collected, RM5.25 in discounts and two approved cancellation lines.

## Commands and scope

Run [06_verify.sql](../sql/06_verify.sql) on the sample data for the repeatable assertions. Run [05_reports.sql](../sql/05_reports.sql) for the report queries and use the four statements listed in the [README](../README.md) for the recording. A separate clean [install](../sql/install.sql) and [reset](../sql/99_reset.sql) were exercised in the verification schema.

The checkout concurrency check used order 5 and item 13 in the disposable schema. The first session allocated the last unit and held the order lock before committing. The second session attempted that same unit while the lock was held. The main `TR17` schema contains the seeded records after its verification run rolled back the test writes.
