-- Day 109: Prescriptive Analytics
-- Integer product-mix optimization by enumerating all allowed quantities.
BEGIN;
DROP TABLE IF EXISTS product_options;
CREATE TABLE product_options (
    product_code TEXT PRIMARY KEY,
    contribution NUMERIC(12,2) NOT NULL CHECK (contribution >= 0),
    labor_per_unit NUMERIC(10,2) NOT NULL CHECK (labor_per_unit >= 0),
    material_per_unit NUMERIC(10,2) NOT NULL CHECK (material_per_unit >= 0),
    demand_cap INTEGER NOT NULL CHECK (demand_cap >= 0)
);
INSERT INTO product_options VALUES
('A',40,2,3,50),('B',30,1,2,70);

WITH capacity AS (
    SELECT 100::numeric AS labor_available, 140::numeric AS material_available
),
candidates AS (
    SELECT a.qty AS qty_a, b.qty AS qty_b,
           a.qty * pa.contribution + b.qty * pb.contribution AS total_contribution,
           a.qty * pa.labor_per_unit + b.qty * pb.labor_per_unit AS labor_used,
           a.qty * pa.material_per_unit + b.qty * pb.material_per_unit AS material_used
    FROM generate_series(0,50) AS a(qty)
    CROSS JOIN generate_series(0,70) AS b(qty)
    CROSS JOIN product_options pa
    CROSS JOIN product_options pb
    WHERE pa.product_code = 'A' AND pb.product_code = 'B'
),
feasible AS (
    SELECT c.*, cap.labor_available, cap.material_available
    FROM candidates c CROSS JOIN capacity cap
    WHERE c.labor_used <= cap.labor_available
      AND c.material_used <= cap.material_available
)
SELECT qty_a, qty_b, total_contribution, labor_used, material_used,
       labor_available - labor_used AS unused_labor,
       material_available - material_used AS unused_material
FROM feasible
ORDER BY total_contribution DESC, qty_a, qty_b
LIMIT 1;
COMMIT;