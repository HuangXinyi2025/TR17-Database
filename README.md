# TR17 database project

Assignment 2 implements the Tiffin Room 17 café ordering and POS database in Oracle. The design covers menu items and preparation options, customer orders, payment allocations, cancellation approvals, staff and attendance.

## Local Oracle connection

| Setting | Value |
| --- | --- |
| Database engine | Oracle AI Database 26ai Free |
| Docker container | `tr17-oracle` |
| Host | `127.0.0.1` |
| Port | `1521` |
| Service name | `FREEPDB1` |
| Project user | `TR17` |

In SQL Developer for VS Code, create a Basic connection with these values and select **Service Name**. The password on the configured Windows PC is saved in the account's encrypted credential file at `%LOCALAPPDATA%\TR17\OracleProject.credential.xml`. The Windows user who created it can copy the password locally to paste into the connection dialog.

```powershell
$tr17Credential = Import-Clixml -LiteralPath (Join-Path $env:LOCALAPPDATA 'TR17\OracleProject.credential.xml')
$tr17Credential.GetNetworkCredential().Password | Set-Clipboard
```

## Install and verify

For a fresh schema, connect through SQL*Plus or SQLcl from the repository root. The schema owner needs Oracle privileges to create tables, sequences, views, procedures and triggers, plus a quota on its data tablespace. The installation uses the DDL and PL/SQL below in dependency order.

```sql
@sql/install.sql
@sql/06_verify.sql
@sql/05_reports.sql
@sql/07_demo.sql
```

The verified local `TR17` schema already has the sample data. Start with the reports and demo there. `06_verify.sql` expects the sample dataset and rolls back the test writes. The `99_reset.sql` script drops the project objects and their rows in the project or verification owner schema.

See [Oracle verification results](docs/verification.md) for the expected and observed outcomes.

| File | Purpose |
| --- | --- |
| [01_schema.sql](sql/01_schema.sql) | Creates 15 base tables, constraints and indexes, including an `ALTER TABLE` example. |
| [02_seed.sql](sql/02_seed.sql) | Imports 159 sample records and aligns generated keys with the imported IDs. |
| [03_workflows.sql](sql/03_workflows.sql) | Implements transactional order entry, item updates, cancellation, checkout and attendance. |
| [04_views.sql](sql/04_views.sql) | Calculates line balances, receipts and daily sales. |
| [05_reports.sql](sql/05_reports.sql) | Runs search, reporting, attendance and audit queries using joins, aggregates and subqueries. |
| [06_verify.sql](sql/06_verify.sql) | Checks the sample data, DML, constraints and successful and rejected workflows. |
| [07_demo.sql](sql/07_demo.sql) | Runs three examples for the recorded demonstration. |
| [08_export.sql](sql/08_export.sql) | Returns a manager or owner export as a single consistent JSON result. |
| [99_reset.sql](sql/99_reset.sql) | Drops project objects for a clean reinstall. |

## Four statements for the recording

Show the `CustomerOrder`, `Payment` and `PaymentItem` tables briefly, then run these four statements in the Oracle environment. The brief caps the recording at seven minutes.

1. Run the marked `CREATE OR REPLACE VIEW tr17_daily_sales` statement in [04_views.sql](sql/04_views.sql). Explain why the view counts checkouts and distinct orders separately.
2. Run the checkout block in [07_demo.sql](sql/07_demo.sql). It charges RM9.33 for one remaining item on Order 6, shows RM11.00 still due, then rolls the example back.
3. Run the split-receipt query. Order 2 has a RM21.45 DuitNow QR receipt and a RM33.11 Cash receipt.
4. Run the daily-sales query. On 20 November 2026, two distinct orders produced three checkouts and RM100.03 collected.

## Design decisions

- The Oracle schema follows the linked 15-table model. It uses the sample's `completed` status for fully paid orders and the `DuitNow QR` payment label. Open orders may have zero payments, order items may have zero allocations, and pending cancellations may have no authoriser.
- The workbook gives pending Cancellation 2 an approval timestamp. The import leaves that approval time empty. Workbook IDs, financial values and the historical cashier on Payment 5 are carried through.
- A completed payment uses the saved line unit price, allocated quantities and the applicable discount. The calculation applies 10% service charge and then 6% SST, with rounding at the end. Sales use checkout dates. Outstanding balances are merchandise subtotals at report time.
- The database API expects the staff ID from the caller's authenticated session. Checkouts serialize on the order row, and the attendance flow uses a staff-row lock plus a unique index on open shifts. Checkout, item changes and cancellation updates succeed or roll back as a unit, with commits controlled by the caller.
- The promotion checkout expects a discount chosen from the application's predefined promotions. Creating a new discretionary discount requires an active manager or owner through the dedicated checkout routine. The model stores the cashier and discount definition. It has no field for a promotional/discretionary classification or the discount approver. The supplied goodwill checkout retains its original cashier and has no recorded approver.
- The linked design has no staff-meal order classification or menu photo field. Historical unpaid balances cannot be reproduced exactly from current order rows alone. The day-end query labels open balances as current.
- The retention export uses a manager or owner staff ID. It includes all reference tables, matching order histories and overlapping attendance. The export omits staff login codes.

## Sources

- [TR17 Data Model](https://docs.google.com/spreadsheets/d/16Fmy7EVUIRgNGFAljhrs6MVqvIAkm-su4afM51vrA4U/edit?gid=612006735#gid=612006735)
- [Design Database Function](https://docs.google.com/document/d/1xn_c2K9baH85Dpg5ER1MWIh4bGBEFfw6VL_sR7pzMZ8/edit?tab=t.0)
- [TR17 Interview Summary](https://docs.google.com/document/d/1V1fmEisDoZhxByWzH-3NwmL5hufBAVN2mKMz4R2-7F0/edit?tab=t.azcpb7uqnr18)
- Sample records from `TR17_sample_data.xlsx` and delivery requirements from `DB_Assignment 2026 (1).doc`.
- [Oracle identity columns and table constraints](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqlrf/CREATE-TABLE.html) and [Oracle savepoints](https://docs.oracle.com/en/database/oracle/oracle-database/26/sqlrf/SAVEPOINT.html).
