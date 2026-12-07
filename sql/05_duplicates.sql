USE recon;
GO

-- Groups of identical lines repeated within the same sheet
CREATE OR ALTER VIEW chk.v_duplicate_groups
AS
SELECT
    source_sheet, invoice_no, stock_code, description, quantity,
    invoice_date, unit_price, customer_id, country,
    MAX(CAST(is_credit AS INT))        AS is_credit,
    COUNT(*)                           AS copies,
    COUNT(*) - 1                       AS extra_copies,
    (COUNT(*) - 1) * MAX(line_total)   AS extra_value
FROM stg.sales_lines
GROUP BY source_sheet, invoice_no, stock_code, description, quantity,
         invoice_date, unit_price, customer_id, country
HAVING COUNT(*) > 1
GO

-- Result 3: possible duplicate lines, by sheet and sales vs credits
SELECT source_sheet, is_credit,
       COUNT(*)          AS duplicate_groups,
       SUM(extra_copies) AS extra_lines,
       SUM(extra_value)  AS extra_value
FROM chk.v_duplicate_groups
GROUP BY source_sheet, is_credit
ORDER BY source_sheet, is_credit;

-- Result 4: for context, total lines per sheet
SELECT source_sheet, COUNT(*) AS total_lines, SUM(line_total) AS total_value
FROM stg.sales_lines
GROUP BY source_sheet;
GO