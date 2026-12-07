USE recon;
GO

CREATE OR ALTER VIEW chk.v_control_check
AS
SELECT
    s.source_sheet,
    s.row_count AS src_rows, r.row_count AS raw_rows, g.row_count AS stg_rows,
    s.sum_quantity AS src_qty, r.sum_quantity AS raw_qty, g.sum_quantity AS stg_qty,
    s.sum_line_total AS src_value, r.sum_line_total AS raw_value, g.sum_line_total AS stg_value,
    CASE WHEN s.row_count = r.row_count AND r.row_count = g.row_count
          AND s.sum_quantity = r.sum_quantity AND r.sum_quantity = g.sum_quantity
          AND ABS(s.sum_line_total - r.sum_line_total) < 0.05
          AND ABS(r.sum_line_total - g.sum_line_total) < 0.005
         THEN 'PASS' ELSE 'FAIL' END AS result
FROM chk.control_totals AS s
JOIN (
    SELECT source_sheet,
           COUNT(*) AS row_count,
           SUM(CAST(quantity AS BIGINT)) AS sum_quantity,
           CAST(SUM(CAST(quantity AS DECIMAL(18,4)) * price) AS DECIMAL(18,2)) AS sum_line_total
    FROM raw.sales_lines
    GROUP BY source_sheet
) AS r ON r.source_sheet = s.source_sheet
JOIN (
    SELECT source_sheet,
           COUNT(*) AS row_count,
           SUM(CAST(quantity AS BIGINT)) AS sum_quantity,
           CAST(SUM(line_total) AS DECIMAL(18,2)) AS sum_line_total
    FROM stg.sales_lines
    GROUP BY source_sheet
) AS g ON g.source_sheet = s.source_sheet
WHERE s.stage = 'source'
GO

IF EXISTS (SELECT 1 FROM chk.v_control_check WHERE result <> 'PASS')
   OR (SELECT COUNT(*) FROM chk.v_control_check) <> 2
BEGIN
    THROW 50001, 'Control totals do not tie: source vs raw vs staging', 1;
END
GO

SELECT * FROM chk.v_control_check;
GO