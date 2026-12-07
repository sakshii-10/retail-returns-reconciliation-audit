USE recon;
GO

-- Every line dated in the overlap window, with a key built from all its fields
CREATE OR ALTER VIEW chk.v_overlap_window
AS
SELECT
    line_id, source_sheet, invoice_no, line_total,
    CONCAT(invoice_no,'|',stock_code,'|',description,'|',quantity,'|',
           CONVERT(VARCHAR(19), invoice_date, 120),'|',unit_price,'|',
           customer_id,'|',country) AS line_key,
    ROW_NUMBER() OVER (
        PARTITION BY source_sheet, invoice_no, stock_code, description, quantity,
                     invoice_date, unit_price, customer_id, country
        ORDER BY source_row) AS dup_seq
FROM stg.sales_lines
WHERE invoice_date >= '2010-12-01' AND invoice_date < '2010-12-10'
GO

-- Compare the two sheets line by line (dup_seq stops repeated identical lines being mismatched)
CREATE OR ALTER VIEW chk.v_overlap_compare
AS
SELECT
    COALESCE(a.line_key, b.line_key)       AS line_key,
    COALESCE(a.invoice_no, b.invoice_no)   AS invoice_no,
    COALESCE(a.line_total, b.line_total)   AS line_total,
    a.line_id                              AS line_id_sheet1,
    b.line_id                              AS line_id_sheet2,
    CASE WHEN a.line_id IS NOT NULL AND b.line_id IS NOT NULL THEN 'In both sheets'
         WHEN a.line_id IS NOT NULL THEN 'Only in 2009-2010 sheet'
         ELSE 'Only in 2010-2011 sheet' END AS presence
FROM (SELECT * FROM chk.v_overlap_window WHERE source_sheet = 'Year 2009-2010') AS a
FULL OUTER JOIN
     (SELECT * FROM chk.v_overlap_window WHERE source_sheet = 'Year 2010-2011') AS b
  ON a.line_key = b.line_key AND a.dup_seq = b.dup_seq
GO

-- Result 1: lines in the window, per sheet
SELECT source_sheet, COUNT(*) AS lines_in_window, SUM(line_total) AS value_in_window
FROM chk.v_overlap_window
GROUP BY source_sheet;

-- Result 2: how many match
SELECT presence, COUNT(*) AS line_count, COUNT(DISTINCT invoice_no) AS invoices, SUM(line_total) AS value
FROM chk.v_overlap_compare
GROUP BY presence
ORDER BY presence;
GO