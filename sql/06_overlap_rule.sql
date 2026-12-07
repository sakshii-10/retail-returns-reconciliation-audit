USE recon;
GO

IF COL_LENGTH('stg.sales_lines', 'is_overlap_duplicate') IS NULL
    ALTER TABLE stg.sales_lines
        ADD is_overlap_duplicate BIT NOT NULL
        CONSTRAINT df_stg_overlap DEFAULT 0;
GO

-- Flag only lines proven identical in both sheets (from chk.v_overlap_compare)
UPDATE stg.sales_lines SET is_overlap_duplicate = 0;

UPDATE stg.sales_lines
SET is_overlap_duplicate = 1
WHERE line_id IN (
    SELECT line_id_sheet1
    FROM chk.v_overlap_compare
    WHERE presence = 'In both sheets'
);
GO

CREATE OR ALTER VIEW stg.v_sales_analysis
AS
SELECT *
FROM stg.sales_lines
WHERE is_overlap_duplicate = 0
GO

-- Re-point the duplicate check at the de-duplicated data
CREATE OR ALTER VIEW chk.v_duplicate_groups
AS
SELECT
    source_sheet, invoice_no, stock_code, description, quantity,
    invoice_date, unit_price, customer_id, country,
    MAX(CAST(is_credit AS INT))        AS is_credit,
    COUNT(*)                           AS copies,
    COUNT(*) - 1                       AS extra_copies,
    (COUNT(*) - 1) * MAX(line_total)   AS extra_value
FROM stg.v_sales_analysis
GROUP BY source_sheet, invoice_no, stock_code, description, quantity,
         invoice_date, unit_price, customer_id, country
HAVING COUNT(*) > 1
GO

-- Check 1: what was flagged, and what remains
SELECT COUNT(*) AS rows_flagged, SUM(line_total) AS value_flagged
FROM stg.sales_lines WHERE is_overlap_duplicate = 1;

SELECT COUNT(*) AS rows_for_analysis, SUM(line_total) AS value_for_analysis
FROM stg.v_sales_analysis;

-- Check 2: possible duplicates, now without the overlap double count
SELECT is_credit,
       COUNT(*)          AS duplicate_groups,
       SUM(extra_copies) AS extra_lines,
       SUM(extra_value)  AS extra_value
FROM chk.v_duplicate_groups
GROUP BY is_credit
ORDER BY is_credit;
GO