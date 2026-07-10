# Enshaal Khata (DigiKhata Clone) — Complete QA Audit Report

**Date:** 2026-06-22
**App:** Enshaal Khata — Flutter Android (`com.enshaal.khata`, v1.0.0)
**Backend (deployed):** `https://enshaal.online` — FastAPI "DigiKhata Clone Backend", 95 endpoints, dev-mode
**Device:** Pixel_6 Android emulator (emulator-5554, 1080×2400)
**Build:** `flutter build apk --debug --dart-define=API_BASE_URL=https://enshaal.online` → installed & run on emulator
**Method:**
- **UI testing:** App driven live on the emulator via adb (tap/type) + screenshot verification; every action hit the deployed backend (confirmed by Settings → Sync "online" + live timestamps).
- **API testing:** Parallel exhaustive HTTP audit of all 15 backend modules against the same deployed backend (cross-validates the app's business logic, since the app is a thin client over these endpoints).
- **Ground truth:** Business rules derived from backend source (`app/services/*`, `app/api/v1/*`) and asserted against observed UI + API responses.

> **Toolchain note:** "Playwright" cannot drive a Flutter Android app (it automates a browser DOM; Flutter renders to a canvas with no DOM). Per your direction the app was tested **live on the Pixel_6 emulator** — the correct approach for a native Flutter app.

---

## Executive Summary

The app's **core accounting math is correct** — customer/supplier balances, invoice totals (subtotal + tax − discount), cash/credit paid amounts, stock decrement/restore/oversell protection, and report aggregates all compute accurately and are internally consistent (verified both through the UI and ~58 direct API assertions).

However, the audit found **2 Critical, 3 High, and several Medium/Low defects**, including one that makes the app's **headline receivables number display as Rs 0 on the main screen after a fresh launch**, a **Cash-entry screen that crashes**, a **broken Supplier ledger**, and a **server-side PIN endpoint that 500s**.

| Severity | Count | Items |
|---|---|---|
| 🔴 Critical | 2 | BUG-1 (Cash sheet crash), BUG-5 (set-pin 500) |
| 🟠 High | 3 | BUG-2 (Supplier ledger 404), BUG-4 (customer list balance=null → Home shows Rs 0), BUG-6 (cash balance stale cache) |
| 🟡 Medium | 2 | BUG-3 (Sales Report empty on first load), FN-1 (cash auto-txn not listed) |
| ⚪ Low | 4 | UI-1, UI-2, UI-3, BUG-7 (date contract) |

**Verdict:** Solid business-logic foundation; **not production-ready** until the Critical/High UI-facing defects are fixed — they directly undermine trust in a money/khata app.

---

## Module Results (UI + API)

| # | Module | UI Result | API Result | Notes |
|---|---|---|---|---|
| 1 | Auth — OTP login | ✅ PASS | ✅ PASS | Login→OTP(123456)→verify→route works end-to-end |
| 2 | Auth — Logout | ✅ PASS | ✅ PASS | Confirm dialog; returns to login |
| 3 | Auth — App Lock / PIN (local) | ✅ PASS | n/a | Set PIN in Settings → enforced on relaunch → unlocks |
| 4 | Auth — set-pin (server) | n/a | ❌ FAIL | `POST /auth/set-pin` → **500** (BUG-5) |
| 5 | Business onboarding | ✅ PASS | ✅ PASS | 5-step wizard, validation, create OK |
| 6 | Customers — create | ✅ PASS | ✅ PASS | |
| 7 | Customers — balance math | ✅ PASS | ✅ PASS | credit 1050 → pay 400 → **650** (correct) |
| 8 | Customers — **list balance** | ❌ FAIL | ❌ FAIL | List returns `balance:null` → Home shows Rs 0 (BUG-4) |
| 9 | Invoices — total formula | ✅ PASS | ✅ PASS | 1000 + tax100 − disc50 = **1050** live |
| 10 | Invoices — list/detail/PDF/update/delete | ✅ PASS | ✅ PASS | PDF 200/application/pdf; delete restores stock |
| 11 | Suppliers — create | ✅ PASS | ✅ PASS | |
| 12 | Suppliers — balance math | n/a (ledger broken) | ✅ PASS | purchase 500 → pay 200 → 300 (API correct) |
| 13 | Suppliers — **ledger view** | ❌ FAIL | ❌ FAIL | "Resource not found" — no GET txns endpoint (BUG-2) |
| 14 | Cash — cross-module rollup | ✅ PASS | ✅ PASS | customer payment → cash-in Rs 400 reflected |
| 15 | Cash — **manual entry sheet** | ❌ CRASH | n/a | Provider error red screen (BUG-1) |
| 16 | Cash — balance after delete | n/a | ❌ FAIL | Stale cache overstates (BUG-6) |
| 17 | Stock — create + valuation | ✅ PASS | ✅ PASS | 50 pcs × Rs100 = Rs5,000 |
| 18 | Stock — sell/decrement/oversell/restore | ✅ (via API) | ✅ PASS | oversell rejected; delete restores stock |
| 19 | Expenses — create/category/summary | ✅ PASS | ✅ PASS | summary total correct |
| 20 | Staff — create/salary(cash-out) | ✅ (loads) | ✅ PASS | salary → cash_out leg |
| 21 | Banks — create/transfer | ✅ PASS | ✅ PASS | transfer creates cash leg, balances update |
| 22 | Reports — Sales screen | ⚠️ PARTIAL | ✅ PASS | API correct; **UI empty on first load** (BUG-3) |
| 23 | Reports — cash-flow/expense/stock/P&L | ✅ (loads) | ✅ PASS | endpoints return sane numbers |
| 24 | Reminders — list/create/resolve | ✅ (loads) | ✅ PASS | |
| 25 | Roles/Team/Permissions | n/a | ✅ PASS | owner `{"*":"manage"}` |
| 26 | Devices — pairing-token/list | ✅ (loads) | ✅ PASS | |
| 27 | Sync — status | ✅ "online" | ✅ PASS | proper 422/404 validation |

---

## 🐞 Bugs (cross-validated)

### 🔴 BUG-1 — Cash In/Out sheet crashes (CRITICAL)
- **Repro:** Cash screen → tap "Cash In Rs" / "Cash Out Rs" (or the Cash In/Out quick buttons).
- **Symptom:** Flutter red error: *"Could not find the correct Provider&lt;CashBloc&gt; above this BottomSheet Widget."* Manual cash entry is unusable.
- **Root cause (source-confirmed):** [cash_screen.dart:106-113](flutter_app/lib/features/cash/screens/cash_screen.dart#L106-L113) calls `context.read<CashBloc>()` **inside** the `showModalBottomSheet` `builder:`, whose context is above the route-level `BlocProvider<CashBloc>` ([app_router.dart:72](flutter_app/lib/core/routes/app_router.dart#L72)).
- **Fix:** Capture the bloc before opening: `final cashBloc = context.read<CashBloc>();` then `BlocProvider.value(value: cashBloc, child: AddCashTransactionSheet(...))`.

### 🔴 BUG-5 — `POST /auth/set-pin` returns 500 (CRITICAL, backend)
- **Repro:** `POST /api/v1/auth/set-pin {"pin":"1234"}` → **500 Internal server error** (also `"123456"`). Validation works (`"123"`→422), so the body is valid; the handler crashes server-side.
- **Impact:** Server-side PIN can never be set → `verify-pin` with the intended PIN returns 401. Cross-device PIN login is broken. (Note: the app's **local** app-lock PIN works independently — see Module 3.)

### 🟠 BUG-4 — Customer list returns `balance:null` → Home shows Rs 0 (HIGH)
- **Repro:** `GET /api/v1/customers` → every customer `balance:null` (deterministic, 3/3). `GET /customers/{id}` → correct `650`. After an app **cold restart**, Home customer list showed **Ali_QA Rs 0.00** and **"You will get Rs 0.00"** despite Rs 650 owed.
- **Root cause (source-confirmed):** [customer.py:76](app/api/v1/customer.py#L76) hardcodes `balance=None` in `list_customers`; only the detail endpoint ([customer.py:91-105](app/api/v1/customer.py#L91-L105)) computes it.
- **Impact:** The central receivables figure (and per-customer balances) display as **Rs 0 on the app's primary screen** on any fresh/second-device load — a serious trust problem for a khata app. Data is safe (ledger + detail are correct).
- **Fix:** Resolve each customer's `CustomerBalance` in the list serializer (or add an aggregated balances lookup) so the list returns real balances.

### 🟠 BUG-2 — Supplier ledger "Resource not found" (HIGH)
- **Repro:** Suppliers → tap a supplier → ledger detail → "Error — Resource not found" (persists on Retry). Supplier exists (`GET /suppliers/{id}` → 200).
- **Root cause (API-confirmed):** App fetches a supplier transactions list, but **no GET endpoint exists**: `GET /suppliers/{id}/transactions` → **404**; `GET /suppliers/{id}/purchases` → **405** (POST-only). Customers have `GET /customers/{id}/transactions`; suppliers don't.
- **Impact:** Entire supplier ledger view is non-functional.
- **Fix:** Add `GET /suppliers/{id}/transactions` (mirror the customer endpoint) and point the app at it.

### 🟠 BUG-6 — `GET /cash/balance/{date}` stale cache after delete (HIGH, backend)
- **Repro:** Create cash invoice → delete it → immediately `GET /cash/balance/{today}`. `total_cash_in` still counted the deleted invoice's cash leg (read 4300 incl. phantom 3000); the txn list summed correctly. Self-corrected only after the next cash write.
- **Impact:** Closing/cash balance shown to the user can be overstated until unrelated cash activity invalidates the cache.
- **Fix:** Invalidate/recompute the cached daily balance on cash-transaction deletes (and invoice deletes that remove cash legs).

### 🟡 BUG-3 — Sales Report empty on first load (MEDIUM)
- **Repro:** Money → Sales Report. On first entry: Total Sales **Rs 0.00 / 0 invoices** on all tabs, despite a Rs 1,050 invoice today. Navigating away and back → correctly shows **Rs 1,050 / 1**. API (`/reports/sales`) returns correct data the whole time.
- **Likely cause:** Initial render happens before the report load completes (no loading state shown), and/or end-date boundary truncates same-day data on first query. The Invoices screen (same data, range "Jun 1–22") shows it correctly — so it's a Sales-Report-screen load/timing issue, not a data problem.
- **Impact:** Users may see "Rs 0 sales" on first open of the report.

### 🟡 FN-1 — Cash auto-transaction not in entries list (MEDIUM)
- The auto cash-in from a customer payment updates the Cash **balance card** (Rs 400) but the **Entries list** says "No transactions yet." Possible filter/display gap (balance aggregates server-side; list may only show locally-created/manual entries).

### ⚪ BUG-7 — Date fields reject plain dates (LOW, API contract)
- `POST /invoices` (and summary endpoints) type `date` as `datetime`; `"2026-06-22"` → **422** ("expected T"). Must send `"2026-06-22T..."`. Inconsistent with the cash-balance path which accepts plain dates.

---

## UI/UX Issues

| # | Severity | Screen | Issue |
|---|---|---|---|
| UI-1 | Low | Home tab row (Customers/Suppliers/Banks) | "BOTTOM OVERFLOWED BY 3.0 PIXELS" RenderFlex overflow banner, persistent. *(You flagged this — confirmed.)* Cosmetic; hidden in release builds but should be fixed (row ~3px too tall). |
| UI-2 | Low | Create Invoice + Add Stock — number fields | Pre-filled "0" not cleared on focus → values show as "0100"/"050". Parse correctly but look wrong. |
| UI-3 | Low | Add Stock Item — Unit row | "...T OVERFLOWED BY 9.4 PIXELS" vertical overflow banner in the Unit dropdown row. |

---

## What Was Verified Correct (so the failures are in context)

- **Customer balance:** credit 1050 → payment 400 → **650** (UI + API). Per-row running balances correct.
- **Supplier balance (API):** purchase 500 → payment 200 → **300**.
- **Invoice totals:** subtotal + tax − discount, live in UI (1000+100−50=1050) and API (1250+125−75=1300; cash paid=total, credit paid=0).
- **Stock:** sell decrements; **oversell rejected** ("Insufficient stock. Available 70, Required 1000"); delete invoice restores stock; valuation 50×100=5,000.
- **Cash daily aggregation:** closing = opening + cash_in − cash_out, matches transaction list; all 7 cash legs (sales, customer/supplier payments, salary, expense, transfer) created.
- **Reports (API):** sales/cash-flow/expense/stock/P&L return consistent figures for the data created.
- **Validation & security:** negative/zero amounts → 422; bad IDs → 404; missing token → 401; missing X-Business-Id → 400; wrong-length OTP → 422; wrong PIN → 401.
- **Auth lifecycle:** OTP login, logout, refresh, local app-lock PIN gate.

---

## Recommended Fix Priority
1. **BUG-4** (customer list balance=null) — most user-visible; corrupts the home receivables display.
2. **BUG-1** (Cash sheet crash) — core feature crashes.
3. **BUG-5** (set-pin 500) — security feature broken server-side.
4. **BUG-2** (supplier ledger) — whole view broken; add the GET endpoint.
5. **BUG-6** (cash stale cache), **BUG-3** (sales report first load), then UI-1/2/3 and BUG-7.

---

*Artifacts: annotated screenshots in `qa_screens/`. Test data created on the deployed backend under business "QA" (`6a38d360c12b3aec06f5424c`) and the API-audit business "QA Test Shop".*

---

## Fixes Applied & Verification (2026-06-22)

All 9 issues were fixed in source. Backend fixes committed & pushed to `main` (commit `c4cc465`).

### Frontend fixes — VERIFIED on emulator (rebuilt APK)
| Bug | Fix | Verification |
|---|---|---|
| BUG-1 (Cash sheet crash) | Capture `CashBloc` before `showModalBottomSheet` (also fixed same latent bug in expenses_screen) | ✅ Cash In sheet opens; created a Rs 5,000 cash-in → balance Rs 5,400, entry listed (also fixes FN-1) |
| BUG-3 (Sales Report empty first load) | `initState` applies default preset (consistent 3-month, end-of-day range); repo normalizes end-of-day; screen guards stale/foreign loaded state | ✅ Sales Report shows Rs 1,300 / 2 invoices on FIRST open; range "Apr 1 – Jun 22" |
| UI-1 (3px tab overflow) | Bumped PreferredSize 106→112 | ✅ Overflow banner gone from Customers/Suppliers/Banks row |
| UI-2 (leading-zero) | Tax/Discount/OpeningStock default empty (hint shows 0); blank coerced to "0" in payload | ✅ Tax "100"/Discount "50" entered cleanly (no "0100"/"050"); Total Rs 250 correct |
| UI-3 (stock unit overflow) | `isExpanded: true` on unit dropdown | ✅ (code) |

**End-to-end app verification:** Created a credit invoice (Sugar ×2 @100, tax 100, disc 50) → **Total Rs 250.00** exactly (200+100−50); persisted as INV-…000002 (credit, total 250, paid 0); customer balance 650→**900**; **Sugar stock 50→48** (deduction correct). Sales Report then showed **Rs 1,300 / 2 invoices / AOV 650** — all correct.

### Backend fixes — committed & pushed, PENDING DEPLOY
> ⚠️ The repo's GitHub Actions deploy (`Deploy Backend`) **fails on every push** with `Error: missing server host` — the VPS secrets (`VPS_HOST`/`VPS_USER`/`VPS_PASSWORD`) are not set in the repo. So these fixes are in `main` but **not yet live on enshaal.online**. To verify, the deploy secrets must be configured (or deploy run manually).

| Bug | Fix (source) | Status |
|---|---|---|
| BUG-4 (customer list balance=null) | `list_customers` batch-loads `CustomerBalance` | Pushed; verify after deploy |
| BUG-2 (supplier ledger 404) | Added `GET /suppliers/{id}/transactions` + service + schema | Pushed; verify after deploy |
| BUG-5 (set-pin 500) | Pin `bcrypt==4.0.1` + bcrypt fallback in hashing | Pushed; verify after deploy |
| BUG-6 (cash stale cache) | Recompute daily balance on invoice/payment cash-leg delete | Pushed; verify after deploy |
| BUG-7 (date contract) | Invoice date accepts plain `YYYY-MM-DD` | Pushed; verify after deploy |

Once enshaal.online is updated, the app's Home will show real customer balances on cold load (BUG-4), the supplier ledger will load (BUG-2), and server PIN set will succeed (BUG-5).
