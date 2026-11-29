-- =========================================================
-- E-Commerce Order & Sales Management System
-- SQLite schema | Run before importing 02_seed_data_sqlite.sql
-- =========================================================

PRAGMA foreign_keys = ON;

-- 1. Customers
CREATE TABLE IF NOT EXISTS customers (
    customer_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    first_name       TEXT NOT NULL,
    last_name        TEXT NOT NULL,
    email            TEXT NOT NULL UNIQUE,
    phone            TEXT,
    customer_segment TEXT NOT NULL DEFAULT 'regular'
                     CHECK (customer_segment IN ('regular', 'vip', 'wholesale')),
    status           TEXT NOT NULL DEFAULT 'active'
                     CHECK (status IN ('active', 'inactive')),
    created_at       TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at       TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 2. Customer addresses
CREATE TABLE IF NOT EXISTS customer_addresses (
    address_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id    INTEGER NOT NULL,
    address_type   TEXT NOT NULL DEFAULT 'both'
                   CHECK (address_type IN ('billing', 'shipping', 'both')),
    street_address TEXT NOT NULL,
    city           TEXT NOT NULL,
    state          TEXT NOT NULL,
    postal_code    TEXT NOT NULL,
    country        TEXT NOT NULL DEFAULT 'USA',
    is_default     INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0, 1)),
    created_at     TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

-- 3. Categories (self-reference allows parent/child categories)
CREATE TABLE IF NOT EXISTS categories (
    category_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    category_name      TEXT NOT NULL UNIQUE,
    description        TEXT,
    parent_category_id INTEGER,
    is_active          INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at         TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (parent_category_id) REFERENCES categories(category_id)
);

-- 4. Suppliers
CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    supplier_name TEXT NOT NULL,
    contact_name  TEXT,
    email         TEXT NOT NULL UNIQUE,
    phone         TEXT,
    city          TEXT,
    country       TEXT NOT NULL DEFAULT 'USA',
    created_at    TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 5. Products
CREATE TABLE IF NOT EXISTS products (
    product_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    sku          TEXT NOT NULL UNIQUE,
    product_name TEXT NOT NULL,
    description  TEXT,
    category_id  INTEGER NOT NULL,
    supplier_id  INTEGER,
    cost_price   REAL NOT NULL CHECK (cost_price >= 0),
    unit_price   REAL NOT NULL CHECK (unit_price >= 0),
    is_active    INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    created_at   TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at   TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (category_id) REFERENCES categories(category_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
);

-- 6. Inventory (one inventory record per product)
CREATE TABLE IF NOT EXISTS inventory (
    inventory_id       INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id         INTEGER NOT NULL UNIQUE,
    stock_quantity     INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    reserved_quantity  INTEGER NOT NULL DEFAULT 0 CHECK (reserved_quantity >= 0),
    reorder_level      INTEGER NOT NULL DEFAULT 10 CHECK (reorder_level >= 0),
    warehouse_location TEXT NOT NULL DEFAULT 'WH-MAIN',
    last_restocked_at  TEXT,
    updated_at         TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE,
    CHECK (reserved_quantity <= stock_quantity)
);

-- 7. Orders
CREATE TABLE IF NOT EXISTS orders (
    order_id            INTEGER PRIMARY KEY AUTOINCREMENT,
    order_number        TEXT NOT NULL UNIQUE,
    customer_id         INTEGER NOT NULL,
    shipping_address_id INTEGER,
    order_status        TEXT NOT NULL DEFAULT 'pending'
                        CHECK (order_status IN
                          ('pending', 'confirmed', 'processing', 'shipped',
                           'delivered', 'cancelled', 'refunded')),
    payment_status      TEXT NOT NULL DEFAULT 'unpaid'
                        CHECK (payment_status IN ('unpaid', 'paid', 'refunded', 'partially_paid')),
    subtotal            REAL NOT NULL DEFAULT 0.0 CHECK (subtotal >= 0),
    tax_amount          REAL NOT NULL DEFAULT 0.0 CHECK (tax_amount >= 0),
    shipping_fee        REAL NOT NULL DEFAULT 0.0 CHECK (shipping_fee >= 0),
    discount_amount     REAL NOT NULL DEFAULT 0.0 CHECK (discount_amount >= 0),
    total_amount        REAL NOT NULL DEFAULT 0.0 CHECK (total_amount >= 0),
    notes               TEXT,
    order_date          TEXT NOT NULL DEFAULT (datetime('now')),
    shipped_at          TEXT,
    delivered_at        TEXT,
    updated_at          TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (shipping_address_id) REFERENCES customer_addresses(address_id)
);

-- 8. Order items (junction table between orders and products)
CREATE TABLE IF NOT EXISTS order_items (
    order_item_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id        INTEGER NOT NULL,
    product_id      INTEGER NOT NULL,
    quantity        INTEGER NOT NULL CHECK (quantity > 0),
    unit_price      REAL NOT NULL CHECK (unit_price >= 0),
    discount_amount REAL NOT NULL DEFAULT 0.0 CHECK (discount_amount >= 0),
    line_total      REAL GENERATED ALWAYS AS
                    ((quantity * unit_price) - discount_amount) STORED,
    created_at      TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    CHECK (discount_amount <= quantity * unit_price)
);

-- 9. Inventory transactions (stock movement history)
CREATE TABLE IF NOT EXISTS inventory_transactions (
    transaction_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    product_id         INTEGER NOT NULL,
    transaction_type   TEXT NOT NULL
                       CHECK (transaction_type IN ('restock', 'sale', 'return', 'adjustment')),
    quantity_change    INTEGER NOT NULL CHECK (quantity_change <> 0),
    reference_order_id INTEGER,
    notes              TEXT,
    created_at         TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (product_id) REFERENCES products(product_id),
    FOREIGN KEY (reference_order_id) REFERENCES orders(order_id) ON DELETE SET NULL
);

-- 10. Payments (an order can have multiple payment attempts/records)
CREATE TABLE IF NOT EXISTS payments (
    payment_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    order_id          INTEGER NOT NULL,
    payment_reference TEXT NOT NULL UNIQUE,
    payment_method    TEXT NOT NULL
                      CHECK (payment_method IN
                        ('credit_card', 'debit_card', 'upi', 'paypal',
                         'net_banking', 'cash_on_delivery')),
    amount            REAL NOT NULL CHECK (amount > 0),
    currency          TEXT NOT NULL DEFAULT 'USD',
    payment_status    TEXT NOT NULL DEFAULT 'pending'
                      CHECK (payment_status IN ('pending', 'completed', 'failed', 'refunded')),
    paid_at           TEXT,
    created_at        TEXT NOT NULL DEFAULT (datetime('now')),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- Helpful indexes for common joins, filters and dashboard queries
CREATE INDEX IF NOT EXISTS idx_addresses_customer
    ON customer_addresses(customer_id);
CREATE INDEX IF NOT EXISTS idx_products_category
    ON products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_supplier
    ON products(supplier_id);
CREATE INDEX IF NOT EXISTS idx_orders_customer
    ON orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_date
    ON orders(order_date);
CREATE INDEX IF NOT EXISTS idx_orders_status
    ON orders(order_status);
CREATE INDEX IF NOT EXISTS idx_order_items_order
    ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product
    ON order_items(product_id);
CREATE INDEX IF NOT EXISTS idx_payments_order
    ON payments(order_id);
CREATE INDEX IF NOT EXISTS idx_inventory_transactions_product
    ON inventory_transactions(product_id);
CREATE INDEX IF NOT EXISTS idx_inventory_transactions_order
    ON inventory_transactions(reference_order_id);
