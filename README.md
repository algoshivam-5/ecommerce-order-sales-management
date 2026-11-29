# E-Commerce Order & Sales Management — SQLite setup

## Files
- `01_schema.sql`: creates the 10 relational tables, constraints and indexes.
- `02_seed_data_sqlite.sql`: supplied sample data, adjusted only by removing the MySQL `USE ecommerce_db;` statement.
- `03_verification_queries.sql`: checks tables, row counts, relationships and dashboard metrics.
- `ecommerce_db.sqlite`: prebuilt database created and tested from the two SQL files.

## Open in VS Code
1. Open this folder in VS Code.
2. Install a SQLite extension/viewer in VS Code.
3. Open `ecommerce_db.sqlite` using the extension's **Open Database** command.
4. Open `03_verification_queries.sql` and run queries against `ecommerce_db.sqlite`.

## Rebuild the database from SQL (Mac terminal)
Run these commands from this folder:

```bash
rm -f ecommerce_db.sqlite
sqlite3 ecommerce_db.sqlite < 01_schema.sql
sqlite3 ecommerce_db.sqlite < 02_seed_data_sqlite.sql
sqlite3 ecommerce_db.sqlite < 03_verification_queries.sql
```

If the `sqlite3` command is missing, install SQLite using Homebrew:
```bash
brew install sqlite
```

## Important notes about the supplied sample data
- The supplied sample records use USA addresses and USD currency. They have been preserved rather than silently converted.
- The sample data includes 25 customers, 28 addresses, 6 categories, 6 suppliers, 30 products, 30 inventory rows, 65 orders, order items, payment records and stock transactions.
- `line_total` is a generated column. SQLite calculates it from quantity, unit price and discount; do not insert a value into it.
- Foreign-key enforcement is enabled in the schema. When opening a new SQLite connection in an application, execute `PRAGMA foreign_keys = ON;` for that connection too.
- SQLite stores date/time values here as ISO-like TEXT (`YYYY-MM-DD HH:MM:SS`) for easy sorting and dashboard grouping.
- This schema is designed to match the provided Python app's SQLite table/column expectations.
