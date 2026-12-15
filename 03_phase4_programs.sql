-- Pharmacy project: Phase 4 stored programs and triggers.

USE pharmacy_db;

DROP TRIGGER IF EXISTS trg_sale_item_before_insert;
DROP TRIGGER IF EXISTS trg_sale_item_after_insert;
DROP TRIGGER IF EXISTS trg_batch_before_update;
DROP PROCEDURE IF EXISTS sp_low_stock_report;
DROP PROCEDURE IF EXISTS sp_expiring_batch_report;
DROP PROCEDURE IF EXISTS sp_record_sale_line;
DROP PROCEDURE IF EXISTS sp_receive_purchase_line;
DROP FUNCTION IF EXISTS fn_sale_total;
DROP FUNCTION IF EXISTS fn_medicine_stock_status;

DELIMITER $$

-- Cursor: list medicines whose usable stock is at/below the reorder level.
CREATE PROCEDURE sp_low_stock_report()
BEGIN
  DECLARE v_done BOOLEAN DEFAULT FALSE;
  DECLARE v_id INT;
  DECLARE v_name VARCHAR(120);
  DECLARE v_stock BIGINT;
  DECLARE v_reorder INT;
  DECLARE cur_low CURSOR FOR
    SELECT m.MedicineID, m.MedicineName,
           COALESCE(SUM(CASE WHEN b.ExpiryDate >= CURDATE() THEN b.Quantity ELSE 0 END),0),
           m.ReorderLevel
    FROM Medicine m LEFT JOIN Batch b ON b.MedicineID = m.MedicineID
    GROUP BY m.MedicineID, m.MedicineName, m.ReorderLevel
    HAVING COALESCE(SUM(CASE WHEN b.ExpiryDate >= CURDATE() THEN b.Quantity ELSE 0 END),0) <= m.ReorderLevel;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
  CREATE TEMPORARY TABLE IF NOT EXISTS tmp_low_stock (
    MedicineID INT, MedicineName VARCHAR(120), UsableStock BIGINT, ReorderLevel INT
  );
  DELETE FROM tmp_low_stock;
  OPEN cur_low;
  read_loop: LOOP
    FETCH cur_low INTO v_id, v_name, v_stock, v_reorder;
    IF v_done THEN LEAVE read_loop; END IF;
    INSERT INTO tmp_low_stock VALUES (v_id, v_name, v_stock, v_reorder);
  END LOOP;
  CLOSE cur_low;
  SELECT * FROM tmp_low_stock ORDER BY MedicineID;
  DROP TEMPORARY TABLE tmp_low_stock;
END$$

-- Cursor: list batches expiring within p_days.
CREATE PROCEDURE sp_expiring_batch_report(IN p_days INT)
BEGIN
  DECLARE v_done BOOLEAN DEFAULT FALSE;
  DECLARE v_batch INT;
  DECLARE v_number VARCHAR(60);
  DECLARE v_name VARCHAR(120);
  DECLARE v_expiry DATE;
  DECLARE v_qty INT;
  DECLARE cur_exp CURSOR FOR
    SELECT b.BatchID, b.BatchNumber, m.MedicineName, b.ExpiryDate, b.Quantity
    FROM Batch b JOIN Medicine m ON m.MedicineID = b.MedicineID
    WHERE b.ExpiryDate BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL p_days DAY)
    ORDER BY b.ExpiryDate;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
  IF p_days IS NULL OR p_days < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Days must be zero or more';
  END IF;
  CREATE TEMPORARY TABLE IF NOT EXISTS tmp_expiring (
    BatchID INT, BatchNumber VARCHAR(60), MedicineName VARCHAR(120), ExpiryDate DATE, Quantity INT
  );
  DELETE FROM tmp_expiring;
  OPEN cur_exp;
  read_loop: LOOP
    FETCH cur_exp INTO v_batch, v_number, v_name, v_expiry, v_qty;
    IF v_done THEN LEAVE read_loop; END IF;
    INSERT INTO tmp_expiring VALUES (v_batch, v_number, v_name, v_expiry, v_qty);
  END LOOP;
  CLOSE cur_exp;
  SELECT * FROM tmp_expiring ORDER BY ExpiryDate;
  DROP TEMPORARY TABLE tmp_expiring;
END$$

-- Validate and deduct stock for every inserted sale line.
CREATE TRIGGER trg_sale_item_before_insert
BEFORE INSERT ON SaleItem FOR EACH ROW
BEGIN
  DECLARE v_medicine INT DEFAULT NULL;
  DECLARE v_expiry DATE DEFAULT NULL;
  DECLARE v_quantity INT DEFAULT NULL;
  DECLARE EXIT HANDLER FOR NOT FOUND
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch does not exist';
  IF NEW.Quantity <= 0 OR NEW.SellingPrice <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity and price must be positive';
  END IF;
  SELECT MedicineID, ExpiryDate, Quantity
    INTO v_medicine, v_expiry, v_quantity
    FROM Batch WHERE BatchID = NEW.BatchID FOR UPDATE;
  IF v_medicine <> NEW.MedicineID THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch and medicine do not match';
  END IF;
  IF v_expiry < CURDATE() THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Expired batch cannot be sold';
  END IF;
  IF v_quantity < NEW.Quantity THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock';
  END IF;
END$$

CREATE TRIGGER trg_sale_item_after_insert
AFTER INSERT ON SaleItem FOR EACH ROW
BEGIN
  UPDATE Batch SET Quantity = Quantity - NEW.Quantity WHERE BatchID = NEW.BatchID;
END$$

-- Check changes to batch details.
CREATE TRIGGER trg_batch_before_update
BEFORE UPDATE ON Batch FOR EACH ROW
BEGIN
  IF NEW.Quantity < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity cannot be negative';
  END IF;
  IF NEW.ExpiryDate <= NEW.ManufactureDate THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Expiry must follow manufacture date';
  END IF;
  IF NEW.MedicineID <> OLD.MedicineID AND
     (EXISTS (SELECT 1 FROM SaleItem WHERE BatchID = OLD.BatchID) OR
      EXISTS (SELECT 1 FROM PurchaseItem WHERE BatchID = OLD.BatchID)) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch is already used in transactions';
  END IF;
END$$

-- Procedure: add sale line; the trigger checks and updates stock.
CREATE PROCEDURE sp_record_sale_line(
  IN p_sale_id INT, IN p_medicine_id INT, IN p_batch_id INT,
  IN p_quantity INT, IN p_selling_price DECIMAL(10,2)
)
BEGIN
  INSERT INTO SaleItem (SaleID, MedicineID, BatchID, Quantity, SellingPrice)
  VALUES (p_sale_id, p_medicine_id, p_batch_id, p_quantity, p_selling_price);
  SELECT LAST_INSERT_ID() AS SaleItemID;
END$$

-- Procedure: add a purchase line and increase the batch quantity.
CREATE PROCEDURE sp_receive_purchase_line(
  IN p_purchase_id INT, IN p_medicine_id INT, IN p_batch_id INT,
  IN p_quantity INT, IN p_purchase_price DECIMAL(10,2)
)
BEGIN
  DECLARE v_medicine INT DEFAULT NULL;
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;
  SELECT MedicineID INTO v_medicine FROM Batch WHERE BatchID = p_batch_id FOR UPDATE;
  IF v_medicine IS NULL OR v_medicine <> p_medicine_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Batch and medicine do not match';
  END IF;
  IF p_quantity <= 0 OR p_purchase_price <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Quantity and price must be positive';
  END IF;
  INSERT INTO PurchaseItem (PurchaseID, MedicineID, BatchID, Quantity, PurchasePrice)
  VALUES (p_purchase_id, p_medicine_id, p_batch_id, p_quantity, p_purchase_price);
  UPDATE Batch SET Quantity = Quantity + p_quantity WHERE BatchID = p_batch_id;
  COMMIT;
  SELECT LAST_INSERT_ID() AS PurchaseItemID;
END$$

-- Function: calculate a sale total from its detail lines.
CREATE FUNCTION fn_sale_total(p_sale_id INT)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
  DECLARE v_total DECIMAL(12,2) DEFAULT 0.00;
  SELECT COALESCE(SUM(Quantity * SellingPrice),0.00) INTO v_total
  FROM SaleItem WHERE SaleID = p_sale_id;
  RETURN v_total;
END$$

-- Function: classify a medicine by usable quantity and reorder level.
CREATE FUNCTION fn_medicine_stock_status(p_medicine_id INT)
RETURNS VARCHAR(20)
READS SQL DATA
BEGIN
  DECLARE v_reorder INT DEFAULT 0;
  DECLARE v_stock BIGINT DEFAULT 0;
  DECLARE v_batches INT DEFAULT 0;
  SELECT ReorderLevel INTO v_reorder FROM Medicine WHERE MedicineID = p_medicine_id;
  SELECT COALESCE(SUM(CASE WHEN ExpiryDate >= CURDATE() THEN Quantity ELSE 0 END),0), COUNT(*)
    INTO v_stock, v_batches FROM Batch WHERE MedicineID = p_medicine_id;
  IF v_stock = 0 AND v_batches > 0 THEN RETURN 'Expired';
  ELSEIF v_stock = 0 THEN RETURN 'Out of Stock';
  ELSEIF v_stock <= v_reorder THEN RETURN 'Low Stock';
  ELSE RETURN 'Available';
  END IF;
END$$

DELIMITER ;

-- Run these demo statements one at a time when presenting Phase 4:
CALL sp_low_stock_report();
CALL sp_expiring_batch_report(90);
SELECT fn_sale_total(1) AS SaleTotal;
SELECT MedicineName, fn_medicine_stock_status(MedicineID) AS StockStatus FROM Medicine;
-- Optional sale demonstration (changes stock by one):
-- CALL sp_record_sale_line(1, 1, 1, 1, 2.50);
-- SELECT Quantity FROM Batch WHERE BatchID = 1;
