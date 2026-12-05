---
name: realbiz-erp-9-1
description: >-
  Use this skill whenever the user mentions "RealBiz ERP 9.1", "RealBiz ERP", "Bliss ERP",
  or works on the RealBiz / Bliss ERP legacy PHP 5.6 codebase, including modules like
  LandPurchase, AssaignLandOwner, AssaignVendor, JournalVoucher, AdvancedPaymentLandOwner,
  AdvancedPaymentVendor, DrVoucher, or related accounting workflows.
---

# RealBiz ERP 9.1 Development & Architecture Guide

This skill encapsulates the architecture, coding standards, database conventions, UI components, and accounting workflows for **RealBiz ERP 9.1** (Bliss ERP).

---

## 1. Environment & Stack Constraints

- **Language:** Procedural PHP strictly compatible with **PHP 5.6.40**.
  - **Syntax Rules:**
    - Use `array(...)`, NOT short array `[...]` if targeting legacy files.
    - NEVER use PHP 7+ features: no null coalescing (`??`), no spaceship operator (`<=>`), no return type declarations, no arrow functions `fn() =>`.
    - Check array keys using `isset($arr["key"])` or `!empty($arr["key"])`.
- **Database Engine:** MySQL accessed via legacy `mysql_*` helper wrappers:
  - `SQL_Select($Entity, $Where, $OrderBy, $SingleRow, $RecordShowFrom, $RecordShowUpTo, $Debug)`
  - `SQL_InsertUpdate($Entity, $DataArray, $Where)` (empty `$Where` performs INSERT; non-empty performs UPDATE)
  - `SQL_Delete($Entity, $Where)`
- **Remote Hosting:**
  - Live Domain: `https://nibizapps.com/BlissERP/` (protected by Cloudflare; CLI testing requires `curl -s`).
  - Remote Directory: `/home/nibizapp/public_html/BlissERP/`
  - FTP Host: `ftp.nibizapps.com` (maps root `/` directly to `/home/nibizapp/public_html/BlissERP/script/`).
  - Core libraries: `/home/nibizapp/public_html/BlissERP/library/` (e.g. `html.php`, `database.php`).

---

## 2. Directory & Module Conventions

Modules reside under `script/<ModuleName>/` (locally mirrored in the project root):
Each module follows standard naming:
- `Scriptvariables.php`: Defines `$Entity`, `$EntityCaption`, `$OrderByValue`, `$UniqueField`.
- `Manage.php`: Datagrid display, search/filter, and delete handling.
- `Insertupdate.php`: HTML form interface for creating or editing records.
- `Insertupdateaction.php`: Form processor calling `SQL_InsertUpdate` and handling business logic.

### Routing URL Scheme:
```
index.php?Theme=default&Base=<ModuleName>&Script=<ActionName>
```
Helper: `ApplicationURL($Base, $Script, $ExtraParameter = "")`

---

## 3. DataGrid Component (`CTL_Datagrid` in `library/html.php`)

`CTL_Datagrid` renders the primary table UI. Because PHP 5.6 does not support named parameters, positional arguments must match exactly:

```php
CTL_Datagrid(
    $Entity,                // 1: Entity table alias
    $ColumnName,            // 2: Array of database field keys
    $ColumnTitle,           // 3: Array of human-readable headers
    $ColumnAlign,           // 4: Array of alignments ("left", "center", "right")
    $ColumnType,            // 5: Array of column types ("text", "date", "yes/no", "sql", etc.)
    $Rows,                  // 6: Dataset returned from SQL_Select
    $SearchHTML,            // 7: Search input box HTML
    $ActionLinks = true,    // 8: Render Options column (Edit, Delete, View, Additional)
    $SearchPanel = true,    // 9: Render top search box
    $ControlPanel = true,   // 10: Render control buttons
    $EntityAlias = "",      // 11: Caption displayed above table
    $AddButton = true,      // 12: Add button at top
    $AddButtonOnGrid = 1,   // 13: Forces IsDisplay=1 & PerAdd=1
    $EditButtonOnGrid = 1,  // 14: Forces IsDisplay=1 & PerEdit=1
    $DeleteButtonOnGrid = 1,// 15: Forces IsDisplay=1 & PerDelete=1
    $AdditionalLinkCaption = array(...), // 16: Additional button captions (e.g. array('<span class="btn btn-success m-1">Adv Payment</span>'))
    $AdditionalLinkField = array(...),   // 17: ID field appended to URL (e.g. array("AssaignvendorcontrocturID"))
    $AdditionalLinkURL = array(...),     // 18: Target URL prefix (e.g. array(ApplicationURL("AdvancedPaymentLandOwner", "Manage&AssaignLandOwnerID=")))
    $TableClass = "table table-bordered table-striped table-hover data-table" // 19
);
```

### Critical Datagrid Traps:
1. **The 1970 (`Jan 1, 70`) Date Trap:**
   - When `$ColumnType = "date"`, `date("M j, y", strtotime($Row[$Col]))` runs.
   - If `$Row[$Col]` is empty, `NULL`, or `'0000-00-00'`, `strtotime()` returns `false`, displaying `Jan 1, 70`.
   - **Rule:** Always sanitize dates before passing to `CTL_Datagrid` (fallback to `$Row["Date"]`), or ensure valid timestamps exist in the database.
2. **Options Column & Permissions Trap:**
   - In `library/html.php`, `$PerEdit`, `$PerDelete`, and `$PerView` are set by comparing `$_REQUEST["Base"]`.
   - Whenever creating a new module (e.g. `AssaignLandOwner`), ensure `library/html.php` includes `$_REQUEST["Base"] == "<NewModule>"` in its permission block, or explicitly pass `$EditButtonOnGrid = 1, $DeleteButtonOnGrid = 1`.
3. **Delete Button Visibility (Active vs Settled):**
   - If `$DeleteButtonOnGrid = 0`, the record-level field `$Row[$Entity."IsDisplay"]` controls delete visibility.
   - `$Row[$Entity."IsDisplay"] = 0`: Active/settled/locked -> Delete button hidden.
   - `$Row[$Entity."IsDisplay"] = 1`: Inactive/unsettled -> Delete button visible.

---

## 4. Accounting & Double-Entry Principles

Every purchase or voucher entry must maintain accounting equilibrium:

1. **Balanced Entries:**
   - Always create matching `dr` and `cr` entries in both `tbljournalvoucher` and `tbltransaction`.
   - **Land Purchase Example:**
     - **Debit:** Land Asset / Expense Head (`dr = Amount, cr = 0`).
     - **Credit:** Land Owner Account Payable Head (`dr = 0, cr = Amount`).
2. **Voucher Number Management:**
   - Vouchers share a sequential numbering scheme across the system.
   - Check the latest voucher:
     ```php
     $last = SQL_Select("journalvoucher", "1 ORDER BY VoucherNo DESC LIMIT 1");
     $VoucherNo = !empty($last) ? intval($last[0]["VoucherNo"]) + 1 : 1;
     while (!empty(SQL_Select("journalvoucher", "VoucherNo = {$VoucherNo}"))) { $VoucherNo++; }
     ```
3. **Auto-Generated Voucher Rules:**
   - Must tag `LandPurchaseID` (or `PurchaseID`).
   - Set `JournalVoucherIsDisplay = 0` and `JournalVoucherIsActive = 1`.
   - **Protection:** Do NOT allow deleting or editing auto-generated JVs directly from `JournalVoucher`. Direct users to edit the source purchase instead.
   - **Cancellation:** If the source purchase is updated to Inactive (`IsActive = 0`) or `Confirm = "Not Confirm"`, automatically delete the linked JVs and Transactions.
   - **Cascading Delete:** If the source purchase is deleted, automatically remove all associated JVs and Transactions.

---

## 5. Entity Polymorphism in `tblassaignvendorcontroctur`

A single polymorphic table, `tblassaignvendorcontroctur`, manages relationships between Projects (`CategoryID`, `CategoryName`) and third parties:
- **Vendors:** `VendorID`, `VendorName`
- **Contractors:** `ContructorID`, `ContructorName`
- **Land Owners:** `LandOwnerID`, `LandOwnerName`

**Auto-Assign Rule:**
When recording a Purchase (Material, Service, or Land), always verify whether the party is already assigned to the project:
```php
$exists = SQL_Select("assaignvendorcontroctur", "CategoryID = {$catID} AND LandOwnerID = {$ownerID}", "", true);
if (empty($exists)) {
    SQL_InsertUpdate("assaignvendorcontroctur", array(
        "CategoryID" => $catID,
        "CategoryName" => GetCategoryName($catID),
        "LandOwnerID" => $ownerID,
        "LandOwnerName" => $ownerName,
        "AssaignvendorcontrocturIsActive" => 1,
        "AssaignvendorcontrocturIsDisplay" => 1
    ), "");
}
```

---

## 6. Advanced Payment Tracking Pages

`AdvancedPaymentVendor` and `AdvancedPaymentLandOwner` follow a dual-ledger layout:
1. **Top Section (`journalvoucher`):**
   - Displays all confirmed purchase bills (`JournalVoucherIsDisplay = 0`).
   - Calculates **Total Bill Amount** (`sum(dr)`).
   - Compares against total paid to determine **Total Due** vs **Total Advance**.
2. **Bottom Section (`transaction`):**
   - Displays all payment vouchers (Debit Vouchers from `tbltransaction` with `BankCashID > 0` and `dr > 0`).
   - Shows detailed payments by Voucher No, Payment Date, Payment Mode, and Amount.

---

## 7. Voucher Printing Views (`JournalVoucher.php`)

Print views (called with `&NoHeader&NoFooter`) render formatted vouchers for printing.
- **URL Parameter Trap:** Grids typically pass `&JournalVoucherID=<ID>`, whereas legacy print scripts often checked `if (isset($_REQUEST["VoucherNo"]))`. If neither or the wrong key is passed, the script terminates without setting `$MainContent`, producing a blank white page.
- **Rule:** Always support both `JournalVoucherID` and `VoucherNo` flexibly by resolving the database `VoucherNo` from `JournalVoucherID` before rendering.

---

## 8. FTP Deployment & Live Verification Workflow

1. Keep local project files synchronized with the FTP server (`ftp.nibizapps.com`).
2. Upload files via Python `ftplib` in binary mode (`storbinary('STOR ...', f)`).
3. Test endpoints with `curl -s` (e.g. `curl -s "https://nibizapps.com/BlissERP/index.php?..."`).
4. Never leave temporary test scripts in production; delete them immediately after verification.
