# TR17 database project

Assignment 2 implements the Tiffin Room 17 café ordering and POS database for Oracle Database 11g Release 2 Express Edition (XE). The design covers menu items and preparation options, customer orders, payment allocations, cancellation approvals, staff and attendance.

## Assignment Oracle 11g XE connection

On the configured Windows PC, connect as the `TR17` project user to `127.0.0.1:1522` using `XE` as the service name. Port 1522 lets 11g XE run alongside the Oracle 26ai development container on port 1521. The project credential is saved under the Windows user's profile at `%LOCALAPPDATA%\TR17\Oracle11gXEProject.credential.xml`.

In desktop SQL Developer, choose **Service Name** on the Basic connection screen. A standard 11g XE installation defaults to port 1521, so use the host and port provided by the lab if working there. SQL*Plus from the 11g XE installation can also run the scripts below.

If a fresh project account is needed, have an Oracle administrator create it and assign a tablespace quota. Below is an example for the default `USERS` tablespace. Choose a private password when creating the account.

```sql
CREATE USER TR17 IDENTIFIED BY "<choose-a-private-password>"
    DEFAULT TABLESPACE USERS QUOTA 50M ON USERS;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE VIEW,
      CREATE PROCEDURE, CREATE TRIGGER TO TR17;
```

## Local Oracle 26ai development connection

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

From the repository root, connect through SQL*Plus or a client compatible with the target server. Run the installation as the fresh project schema owner. The installer creates the tables, loads the workbook records and starts the generated IDs above the imported IDs.

```sql
@sql/install.sql
@sql/06_verify.sql
@sql/05_reports.sql
@sql/07_demo.sql
```

`06_verify.sql` expects the sample dataset and rolls back the test writes. The `99_reset.sql` script drops the project objects and their rows in the project or verification owner schema.

See [Oracle verification results](docs/verification.md) for the expected and observed outcomes.

| File | Purpose |
| --- | --- |
| [01_schema.sql](sql/01_schema.sql) | Creates 15 base tables, constraints and indexes, including an `ALTER TABLE` example. |
| [02_seed.sql](sql/02_seed.sql) | Imports 159 records with the original workbook IDs. |
| [02_generated_keys.sql](sql/02_generated_keys.sql) | Creates sequences and insert triggers for new IDs after loading the sample rows. |
| [03_workflows.sql](sql/03_workflows.sql) | Implements transactional order entry, item updates, cancellation, checkout and attendance. |
| [04_views.sql](sql/04_views.sql) | Calculates line balances, receipts and daily sales. |
| [05_reports.sql](sql/05_reports.sql) | Runs search, reporting, attendance and audit queries using joins, aggregates and subqueries. |
| [06_verify.sql](sql/06_verify.sql) | Checks the sample data, DML, constraints and successful and rejected workflows. |
| [07_demo.sql](sql/07_demo.sql) | Runs three examples for the recorded demonstration. |
| [08_export_support.sql](sql/08_export_support.sql) and [08_export.sql](sql/08_export.sql) | Return a manager or owner export as a single consistent JSON result. |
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
- [Oracle Database 11g XE schema accounts](https://docs.oracle.com/cd/E17781_01/server.112/e18804/users_secure.htm) and [Oracle 11g sequence pseudocolumns](https://docs.oracle.com/html/E26088_02/pseudocolumns002.htm).
