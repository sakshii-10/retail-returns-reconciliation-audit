# Returns Reconciliation & Data Quality Audit

An audit of a real UK online retailer's transaction data, built the way a finance
controls team would approach it: control totals, reconciliation of credit notes
to original sales, and a ranked register of exceptions. SQL Server for the
logic, Power BI for the control dashboard.

> **Honesty rules**
> - Real data only. Nothing is synthetic and no errors were planted.
> - Every finding is labelled **Confirmed issue**, **Cannot verify from this
>   data** or **Explained by design**.
> - The matching rules are my own judgement. The data has no general ledger, so
>   this audits the data's internal consistency, not a company's books.

## The question
Can the returns (credit notes) in this data be traced to original sales, and how
trustworthy is the data once loaded?

## Data
- **Source:** Online Retail II, UCI Machine Learning Repository
  https://archive.ics.uci.edu/dataset/502/online+retail+ii
- **Citation:** Chen, D. (2012). Online Retail II [Dataset]. UCI Machine Learning
  Repository. https://doi.org/10.24432/C5CG6D (CC BY 4.0)
- **Contents:** about 1.07M invoice lines, Dec 2009 to Dec 2011, one UK-based
  non-store online retailer.
- Raw files are not stored in this repo (see Setup).

## Approach
| Layer | Purpose |
|---|---|
| `raw` | Source loaded exactly as received, plus source sheet |
| `stg` | Typed, lightly cleaned, documented rules only |
| `chk` | Check views, results table, exception register |

1. **Control totals:** row counts and revenue totals tied from source to raw to
   staging. The load fails if they don't tie.
2. **Overlap and duplicates:** tests whether the two periods double count
   transactions around December 2010, and duplicate lines within invoices.
3. **Returns reconciliation:** each credit line (invoice starting with "C") is
   compared with earlier sales to the same customer for the same product.
4. **Data quality checks:** missing customer IDs, zero or negative prices,
   non-product codes, extreme price variation.
5. **Exception register:** every exception group ranked by £ value, with age,
   severity and classification.

## Returns matching rule
A credit line is matched to sales of the **same customer and same product**
dated **on or before** the credit.

| Status | Meaning | Classification |
|---|---|---|
| Matched | Prior sold quantity covers the credit quantity | OK |
| Credit exceeds sold qty | Credit is larger than prior sales | Confirmed issue |
| No prior sale in dataset | No earlier sale found; may predate the data window | Cannot verify |
| Customer ID missing | Cannot be matched | Cannot verify |

[Add: how earlier credits are netted off, and any limitations.]

## Checks
| # | Category | Check | Rows tested | Rows failed | £ affected |
|---|---|---|---|---|---|
| 1 | Integrity | Source to staging control totals | [ ] | [ ] | [ ] |
| 2 | Integrity | Period overlap double counting | [ ] | [ ] | [ ] |
| 3 | Integrity | Duplicate lines within invoice | [ ] | [ ] | [ ] |
| 4 | Reconciliation | Credit exceeds sold quantity | [ ] | [ ] | [ ] |
| 5 | Reconciliation | Credit with no prior sale | [ ] | [ ] | [ ] |
| 6 | Completeness | Missing customer ID | [ ] | [ ] | [ ] |
| 7 | Validity | Zero or negative price | [ ] | [ ] | [ ] |
| 8 | Classification | Non-product codes in sales | [ ] | [ ] | [ ] |
| 9 | Consistency | Price spikes vs monthly median | [ ] | [ ] | [ ] |

## Headline findings
[Fill in after running. Suggested form:]
- X% of credit value matched a prior sale; Y% could not be verified from the data
  window; Z% exceeded the quantity sold.
- N% of line revenue has no customer ID.
- The December 2010 overlap would have overstated revenue by £___ if left in.
- Non-product codes account for £___ of recorded sales.

## Power BI dashboard
1. **Control summary:** pass rate, rows and £ affected, checks by category
2. **Returns reconciliation:** credit value by match status and month
3. **Exception register:** severity, age buckets, drill-through to rows

[Add screenshots here.]

## Limitations
- No general ledger exists, so this is internal consistency, not a book-to-ledger
  reconciliation.
- Returns may relate to purchases before December 2009, so "no prior sale" is
  not treated as an error.
- Matching on customer + product is a simplification (it ignores invoice
  references, which the data doesn't provide).
- Severity bands and price thresholds are my own and are documented in
  `/docs/rules.md`.

## Setup
1. Download `online_retail_II.xlsx` from the UCI link above into `data/raw/`
   (git-ignored).
2. Create a SQL Server Express database called `recon`.
3. Run the loader in `/python`, then the scripts in `/sql` in numbered order.
4. Open `/powerbi/recon_audit.pbix` and refresh.

**Stack:** SQL Server Express, SSMS, Python (pandas, pyodbc), Power BI

## Folder structure
/sql        numbered scripts (01_schema, 02_load_checks, 03_returns, ...)
/python     loader
/powerbi    dashboard file
/docs       rules, findings, screenshots

## Author
Sakshi Kothari · [LinkedIn] · skothari.me
