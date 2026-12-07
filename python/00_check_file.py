import pandas as pd

path = "data/raw/online_retail_II.xlsx"
sheets = pd.read_excel(path, sheet_name=None, dtype={"Invoice": str, "StockCode": str})

total = 0
for name, df in sheets.items():
    print(name, df.shape, "| dates:", df["InvoiceDate"].min(), "to", df["InvoiceDate"].max())
    total += len(df)
print("Total rows:", total)