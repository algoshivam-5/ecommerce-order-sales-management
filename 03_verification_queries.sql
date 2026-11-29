-- Run these statements after importing the seed data.

PRAGMA foreign_keys = ON;

-- 1. List all tables
SELECT name
FROM sqlite_master
WHERE type = 'table' AND name NOT LIKE 'sqlite_%'
ORDER BY name;

-- 2. Row counts for every main table
SELECT 'customers' AS table_name, COUNT(*) AS total_rows FROM customers
UNION ALL SELECT 'customer_addresses', COUNT(*) FROM customer_addresses
UNION ALL SELECT 'categories', COUNT(*) FROM categories
UNION ALL SELECT 'suppliers', COUNT(*) FROM suppliers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'inventory', COUNT(*) FROM inventory
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'payments', COUNT(*) FROM payments
UNION ALL SELECT 'inventory_transactions', COUNT(*) FROM inventory_transactions;

-- 3. Check for broken foreign-key references (expected: no rows)
PRAGMA foreign_key_check;

-- 4. Dashboard summary
SELECT
    (SELECT COUNT(*) FROM customers) AS total_customers,
    (SELECT COUNT(*) FROM products WHERE is_active = 1) AS active_products,
    (SELECT COUNT(*) FROM orders) AS total_orders,
    (SELECT COUNT(*) FROM orders WHERE order_status = 'pending') AS pending_orders,
    (SELECT COUNT(*) FROM orders WHERE order_status = 'delivered') AS delivered_orders,
    ROUND(COALESCE((SELECT SUM(total_amount) FROM orders
                    WHERE order_status NOT IN ('cancelled', 'refunded')), 0), 2) AS non_cancelled_sales;

-- 5. Best-selling products
SELECT p.product_name, SUM(oi.quantity) AS units_sold,
       ROUND(SUM(oi.line_total), 2) AS item_revenue
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_status NOT IN ('cancelled', 'refunded')
GROUP BY p.product_id, p.product_name
ORDER BY units_sold DESC, item_revenue DESC
LIMIT 10;

-- 6. Revenue by category
SELECT c.category_name,
       ROUND(COALESCE(SUM(oi.line_total), 0), 2) AS item_revenue
FROM categories c
LEFT JOIN products p ON p.category_id = c.category_id
LEFT JOIN order_items oi ON oi.product_id = p.product_id
LEFT JOIN orders o ON o.order_id = oi.order_id
    AND o.order_status NOT IN ('cancelled', 'refunded')
GROUP BY c.category_id, c.category_name
ORDER BY item_revenue DESC;

-- 7. Low-stock products
SELECT p.sku, p.product_name,
       i.stock_quantity, i.reserved_quantity,
       (i.stock_quantity - i.reserved_quantity) AS available_quantity,
       i.reorder_level
FROM inventory i
JOIN products p ON p.product_id = i.product_id
WHERE (i.stock_quantity - i.reserved_quantity) <= i.reorder_level
ORDER BY available_quantity;
