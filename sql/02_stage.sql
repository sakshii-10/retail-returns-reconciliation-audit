USE recon;
GO

DROP TABLE IF EXISTS stg.sales_lines;
CREATE TABLE stg.sales_lines (
    line_id       INT           NOT NULL PRIMARY KEY,  -- same as raw_id
    source_sheet  NVARCHAR(50)  NOT NULL,
    source_row    INT           NOT NULL,
    invoice_no    NVARCHAR(20)  NULL,
    stock_code    NVARCHAR(40)  NULL,
    description   NVARCHAR(500) NULL,
    quantity      INT           NULL,
    invoice_date  DATETIME2(0)  NULL,
    unit_price    DECIMAL(18,4) NULL,
    customer_id   INT           NULL,       -- NULL = missing in source
    country       NVARCHAR(100) NULL,
    line_total    DECIMAL(18,4) NULL,       -- quantity x unit_price
    is_credit     BIT           NOT NULL    -- invoice starts with C
);

INSERT INTO stg.sales_lines
    (line_id, source_sheet, source_row, invoice_no, stock_code, description,
     quantity, invoice_date, unit_price, customer_id, country, line_total, is_credit)
SELECT
    raw_id, source_sheet, source_row, invoice, stock_code, description,
    quantity, invoice_date, price,
    TRY_CAST(customer_id AS INT),
    country,
    CAST(quantity AS DECIMAL(18,4)) * price,
    CASE WHEN invoice LIKE 'C%' THEN 1 ELSE 0 END
FROM raw.sales_lines;

CREATE INDEX ix_stg_cust_stock_date
    ON stg.sales_lines (customer_id, stock_code, invoice_date);
GO