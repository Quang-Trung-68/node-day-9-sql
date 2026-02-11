--  Bài 1: Tính tổng doanh thu của hệ thống
ALTER TABLE order_items ADD COLUMN price_at_purchase DECIMAL (20, 2) NOT NULL DEFAULT 0;
UPDATE order_items oi
JOIN products p ON p.id = oi.product_id
SET oi.price_at_purchase = p.current_price;
ALTER TABLE orders ADD COLUMN total_price DECIMAL (20, 2) NOT NULL DEFAULT 0;
UPDATE orders o
SET total_price = (SELECT SUM(quantity * price_at_purchase) FROM order_items oi WHERE o.id = oi.order_id);
-- Bài 2: Lấy ra 5 khách hàng chi tiêu nhiều nhất trong tháng 1/2026
SELECT
	u.id,
	u.full_name,
	t.total_payment
FROM
	users u
	JOIN (
		SELECT
			od.user_id,
			SUM(od.total_price) AS total_payment
		FROM
			orders od
		WHERE
			od.order_date >= '2026-01-01'
			AND od.order_date < '2026-02-01'
			AND od.STATUS = 'completed'
		GROUP BY
			od.user_id
		ORDER BY
			total_payment DESC
			LIMIT 5
	) t ON u.id = t.user_id;
-- 	Bài 3: Lấy ra 5 user có số lượng bình luận nhiều nhất trong tháng 1/2026
SELECT
	u.id,
	u.full_name,
	total_comments
FROM
	users u
	JOIN (
		SELECT
			cm.user_id,
			COUNT(*) total_comments
		FROM
			comments cm
		WHERE
			cm.created_at >= '2026-01-01'
			AND cm.created_at < '2026-02-01'
		GROUP BY
			user_id
		ORDER BY
			COUNT(*) DESC
			LIMIT 5
	) user_total_comments ON u.id = user_total_comments.user_id;
-- Bài 4: Lấy ra tất cả sản phẩm kèm số lượng bình luận
SELECT
	p.id,
	p.`name`,
	p.current_price,
	COALESCE(p_total_comments.total_comments, 0) total_comments
FROM
	products p
	LEFT JOIN (SELECT cm.product_id, COUNT(*) total_comments FROM comments cm GROUP BY cm.product_id) p_total_comments ON p.id = p_total_comments.product_id
ORDER BY
	COALESCE(p_total_comments.total_comments, 0) DESC;
-- Bài 5: Lấy ra các khách hàng có tổng chi tiêu lớn hơn mức chi tiêu trung bình
SELECT
    u.id,
    u.full_name,
    SUM(o.total_price) AS total_payment,
    avg_table.avg_payment
FROM users u
JOIN orders o 
    ON u.id = o.user_id
JOIN (
    SELECT AVG(user_total) AS avg_payment
    FROM (
        SELECT SUM(total_price) AS user_total
        FROM orders
        WHERE order_date >= '2026-01-01'
          AND order_date <  '2026-02-01'
          AND status = 'completed'
        GROUP BY user_id
    ) t
) avg_table
WHERE o.order_date >= '2026-01-01'
  AND o.order_date <  '2026-02-01'
  AND o.status = 'completed'
GROUP BY u.id, u.full_name, avg_table.avg_payment
HAVING SUM(o.total_price) > avg_table.avg_payment;

-- Bài 6: Với mỗi danh mục, tìm sản phẩm có tổng số lượng bán ra nhiều nhất
SELECT
	p.id,
	p.NAME,
	p.category,
	pt.total_quantity
FROM
	products p
	JOIN (SELECT oi.product_id, SUM(oi.quantity) AS total_quantity FROM order_items oi GROUP BY oi.product_id) pt ON p.id = pt.product_id
WHERE
	(p.category, pt.total_quantity) IN (
		SELECT
			p2.category,
			MAX(t2.total_quantity)
		FROM
			products p2
			JOIN (SELECT product_id, SUM(quantity) AS total_quantity FROM order_items GROUP BY product_id) t2 ON p2.id = t2.product_id
		GROUP BY
			p2.category
	);
	
-- Bài 7: Tạo một báo cáo tổng hợp cho từng khách hàng
SELECT
    u.id,
    u.full_name,
    COUNT(DISTINCT o.id) AS total_orders,
    COALESCE(SUM(o.total_price), 0) AS total_payment,
    COALESCE(COUNT(DISTINCT c.id), 0) AS total_comments,
    CASE 
        WHEN COUNT(DISTINCT o.id) > 0
        THEN SUM(o.total_price) / COUNT(DISTINCT o.id)
        ELSE 0
    END AS avg_payment_per_order
FROM users u
LEFT JOIN orders o 
    ON u.id = o.user_id
    AND o.order_date >= '2026-01-01'
    AND o.order_date <  '2026-02-01'
    AND o.status = 'completed'
LEFT JOIN comments c 
    ON u.id = c.user_id
    AND c.created_at >= '2026-01-01'
    AND c.created_at <  '2026-02-01'
GROUP BY u.id, u.full_name
ORDER BY total_payment DESC;

	
-- Bài 8: Tìm các sản phẩm chưa từng được bán
SELECT
	p.id,p.`name`, p.current_price, p.category
FROM
	products p
WHERE
	NOT EXISTS (SELECT 1 FROM order_items oi WHERE p.id = oi.product_id);
-- Bài 9: Tính doanh thu theo từng tháng
SELECT
	DATE_FORMAT(order_date, '%m-%Y') AS MONTH,
	COUNT(*) AS total_orders,
	SUM(total_price) AS total_revenue,
	SUM(total_price) / COUNT(*) AS avg_revenue_per_order
FROM
	orders
WHERE
	order_date >= '2025-12-01'
	AND order_date < '2026-02-01'
GROUP BY
	DATE_FORMAT(order_date, '%m-%Y')
ORDER BY
	MONTH;
	
-- 	Bài 10: Tìm khách hàng trung thành
SELECT
	u.id,
	u.full_name,
	COUNT(o.id) AS total_orders,
	SUM(o.total_price) AS total_payment
FROM
	users u
	JOIN orders o ON u.id = o.user_id
WHERE
	o.order_date >= '2026-01-01'
	AND o.order_date < '2026-02-01'
	AND o.STATUS = 'completed'
GROUP BY
	u.id,
	u.full_name
HAVING
	COUNT(o.id) >= 2
	AND SUM(o.total_price) >= 30000000;