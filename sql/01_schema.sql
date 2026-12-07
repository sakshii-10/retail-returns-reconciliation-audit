USE recon;
GO

IF SCHEMA_ID('raw') IS NULL EXEC('CREATE SCHEMA raw');
IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');
IF SCHEMA_ID('chk') IS NULL EXEC('CREATE SCHEMA chk');
GO

-- Raw layer: loaded exactly as received, plus where each row came from
DROP TABLE IF EXISTS raw.sales_lines;
CREATE TABLE raw.sales_lines (
    raw_id        INT IDENTITY(1,1) PRIMARY KEY,
    source_sheet  NVARCHAR(50)  NOT NULL,
    source_row    INT           NOT NULL,   -- Excel row number in that sheet (header = row 1)
    invoice       NVARCHAR(20)  NULL,
    stock_code    NVARCHAR(40)  NULL,
    description   NVARCHAR(500) NULL,
    quantity      INT           NULL,
    invoice_date  DATETIME2(0)  NULL,
    price         DECIMAL(18,4) NULL,
    customer_id   NVARCHAR(20)  NULL,
    country       NVARCHAR(100) NULL
);

-- Control totals taken from the Excel file itself, before loading
DROP TABLE IF EXISTS chk.control_totals;
CREATE TABLE chk.control_totals (
    stage          NVARCHAR(20)  NOT NULL,  -- 'source'
    source_sheet   NVARCHAR(50)  NOT NULL,
    row_count      INT           NOT NULL,
    sum_quantity   BIGINT        NOT NULL,
    sum_line_total DECIMAL(18,2) NOT NULL,
    captured_at    DATETIME2(0)  NOT NULL DEFAULT SYSDATETIME()
);
GO