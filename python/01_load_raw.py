import pandas as pd
import pyodbc

# --- config: change SERVER if yours differs ---
SERVER   = r"LAPTOP-QRCGO3K8\SQLEXPRESS"
DATABASE = "recon"
DRIVER   = "ODBC Driver 17 for SQL Server"
PATH     = "data/raw/online_retail_II.xlsx"
CHUNK    = 100_000

CONN = (f"DRIVER={{{DRIVER}}};SERVER={SERVER};DATABASE={DATABASE};"
        "Trusted_Connection=yes;TrustServerCertificate=yes;")


def clean_customer(x):
    """Customer ID arrives as a float (13085.0) or blank. Keep as clean text, blank = NULL."""
    if pd.isna(x):
        return None
    return str(int(float(x)))


def col(df, name):
    """Column as a plain Python list, with NaN/NaT turned into None."""
    s = df[name].astype(object)
    return s.where(df[name].notna(), None).tolist()


print("Reading Excel (takes a minute or two)...")
sheets = pd.read_excel(PATH, sheet_name=None,
                       dtype={"Invoice": str, "StockCode": str})

conn = pyodbc.connect(CONN)
cur = conn.cursor()
cur.fast_executemany = True

# Re-runnable: clear what a previous run loaded
cur.execute("TRUNCATE TABLE raw.sales_lines")
cur.execute("DELETE FROM chk.control_totals WHERE stage = 'source'")

for sheet, df in sheets.items():
    # 1) Control totals from the file itself, BEFORE anything is loaded
    rows       = len(df)
    sum_qty    = int(df["Quantity"].sum())
    sum_value  = round(float((df["Quantity"] * df["Price"]).sum()), 2)
    cur.execute(
        "INSERT INTO chk.control_totals (stage, source_sheet, row_count, sum_quantity, sum_line_total) "
        "VALUES ('source', ?, ?, ?, ?)",
        sheet, rows, sum_qty, sum_value)
    print(f"{sheet}: source rows={rows:,}  qty={sum_qty:,}  value={sum_value:,.2f}")

    # 2) Load raw rows
    data = list(zip(
        [sheet] * rows,
        [i + 2 for i in range(rows)],          # Excel row number
        col(df, "Invoice"),
        col(df, "StockCode"),
        col(df, "Description"),
        col(df, "Quantity"),
        col(df, "InvoiceDate"),
        col(df, "Price"),
        [clean_customer(x) for x in df["Customer ID"]],
        col(df, "Country"),
    ))
    sql = ("INSERT INTO raw.sales_lines "
           "(source_sheet, source_row, invoice, stock_code, description, quantity, "
           "invoice_date, price, customer_id, country) VALUES (?,?,?,?,?,?,?,?,?,?)")
    for start in range(0, len(data), CHUNK):
        cur.executemany(sql, data[start:start + CHUNK])
        print(f"   loaded {min(start + CHUNK, len(data)):,} / {len(data):,}")

conn.commit()

cur.execute("SELECT source_sheet, COUNT(*) FROM raw.sales_lines GROUP BY source_sheet")
print("\nRows now in raw.sales_lines:")
for r in cur.fetchall():
    print("  ", r[0], f"{r[1]:,}")
conn.close()
print("Done.")