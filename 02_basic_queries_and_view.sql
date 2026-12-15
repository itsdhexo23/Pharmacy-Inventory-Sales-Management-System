-- Pharmacy project: syllabus SQL practice (run after 01_schema_and_sample_data.sql).
USE pharmacy_db;

-- SELECT, WHERE, ORDER BY, DISTINCT and LIMIT
SELECT MedicineName, UnitPrice
FROM Medicine
WHERE UnitPrice > 0
ORDER BY MedicineName;

SELECT DISTINCT PaymentMethod FROM Sale;
SELECT * FROM Medicine LIMIT 5;

-- INNER JOIN: medicine with its category and manufacturer
SELECT m.MedicineID, m.MedicineName, c.CategoryName, f.ManufacturerName
FROM Medicine m
INNER JOIN Category c ON m.CategoryID = c.CategoryID
INNER JOIN Manufacturer f ON m.ManufacturerID = f.ManufacturerID;

-- LEFT JOIN: include medicines even if no batch exists
SELECT m.MedicineName, b.BatchNumber, b.Quantity, b.ExpiryDate
FROM Medicine m
LEFT JOIN Batch b ON m.MedicineID = b.MedicineID
ORDER BY m.MedicineName;

-- Aggregate functions, GROUP BY and HAVING
SELECT m.MedicineName, SUM(b.Quantity) AS TotalStock
FROM Medicine m
LEFT JOIN Batch b ON m.MedicineID = b.MedicineID
GROUP BY m.MedicineID, m.MedicineName
HAVING SUM(b.Quantity) >= 0;

-- Sale totals are derived from detail rows, not stored in Sale.
SELECT s.SaleID, SUM(si.Quantity * si.SellingPrice) AS SaleTotal
FROM Sale s
JOIN SaleItem si ON s.SaleID = si.SaleID
GROUP BY s.SaleID;

-- A view is a saved SELECT query.
CREATE OR REPLACE VIEW v_medicine_stock AS
SELECT m.MedicineID, m.MedicineName, m.ReorderLevel,
       COALESCE(SUM(CASE WHEN b.ExpiryDate >= CURDATE() THEN b.Quantity ELSE 0 END),0) AS UsableStock
FROM Medicine m
LEFT JOIN Batch b ON b.MedicineID = m.MedicineID
GROUP BY m.MedicineID, m.MedicineName, m.ReorderLevel;

SELECT * FROM v_medicine_stock ORDER BY MedicineID;
