-- Pharmacy Inventory & Sales Management System
-- Phase 3: normalized tables and sample data (run this file first).
-- MySQL 8.x

CREATE DATABASE IF NOT EXISTS pharmacy_db;
USE pharmacy_db;

-- Drop tables in child-to-parent order so this file can be rerun.
DROP TABLE IF EXISTS SaleItem;
DROP TABLE IF EXISTS PurchaseItem;
DROP TABLE IF EXISTS Sale;
DROP TABLE IF EXISTS Purchase;
DROP TABLE IF EXISTS Batch;
DROP TABLE IF EXISTS Medicine;
DROP TABLE IF EXISTS Manufacturer;
DROP TABLE IF EXISTS Category;
DROP TABLE IF EXISTS Supplier;
DROP TABLE IF EXISTS Customer;
DROP TABLE IF EXISTS Employee;

CREATE TABLE Employee (
  EmployeeID INT AUTO_INCREMENT PRIMARY KEY,
  FirstName VARCHAR(50) NOT NULL,
  LastName VARCHAR(50) NOT NULL,
  Phone VARCHAR(20),
  Email VARCHAR(120) UNIQUE,
  Role VARCHAR(40) NOT NULL,
  Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active'
);

CREATE TABLE Customer (
  CustomerID INT AUTO_INCREMENT PRIMARY KEY,
  FirstName VARCHAR(50) NOT NULL,
  LastName VARCHAR(50) NOT NULL,
  Phone VARCHAR(20),
  Email VARCHAR(120) UNIQUE
);

CREATE TABLE Supplier (
  SupplierID INT AUTO_INCREMENT PRIMARY KEY,
  SupplierName VARCHAR(120) NOT NULL,
  Phone VARCHAR(20),
  Email VARCHAR(120),
  Street VARCHAR(120),
  City VARCHAR(60),
  State VARCHAR(60),
  PIN VARCHAR(10)
);

CREATE TABLE Category (
  CategoryID INT AUTO_INCREMENT PRIMARY KEY,
  CategoryName VARCHAR(80) NOT NULL UNIQUE,
  Description VARCHAR(255)
);

CREATE TABLE Manufacturer (
  ManufacturerID INT AUTO_INCREMENT PRIMARY KEY,
  ManufacturerName VARCHAR(120) NOT NULL UNIQUE,
  ContactEmail VARCHAR(120),
  ContactPhone VARCHAR(20)
);

CREATE TABLE Medicine (
  MedicineID INT AUTO_INCREMENT PRIMARY KEY,
  MedicineName VARCHAR(120) NOT NULL,
  GenericName VARCHAR(120),
  UnitPrice DECIMAL(10,2) NOT NULL,
  ReorderLevel INT NOT NULL DEFAULT 0,
  CategoryID INT NOT NULL,
  ManufacturerID INT NOT NULL,
  CHECK (UnitPrice > 0),
  CHECK (ReorderLevel >= 0),
  FOREIGN KEY (CategoryID) REFERENCES Category(CategoryID),
  FOREIGN KEY (ManufacturerID) REFERENCES Manufacturer(ManufacturerID)
);

CREATE TABLE Batch (
  BatchID INT AUTO_INCREMENT PRIMARY KEY,
  BatchNumber VARCHAR(60) NOT NULL,
  ManufactureDate DATE NOT NULL,
  ExpiryDate DATE NOT NULL,
  Quantity INT NOT NULL DEFAULT 0,
  PurchasePrice DECIMAL(10,2) NOT NULL,
  MedicineID INT NOT NULL,
  UNIQUE (MedicineID, BatchNumber),
  CHECK (ExpiryDate > ManufactureDate),
  CHECK (Quantity >= 0),
  CHECK (PurchasePrice >= 0),
  FOREIGN KEY (MedicineID) REFERENCES Medicine(MedicineID)
);

CREATE TABLE Purchase (
  PurchaseID INT AUTO_INCREMENT PRIMARY KEY,
  PurchaseDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  SupplierID INT NOT NULL,
  EmployeeID INT NOT NULL,
  FOREIGN KEY (SupplierID) REFERENCES Supplier(SupplierID),
  FOREIGN KEY (EmployeeID) REFERENCES Employee(EmployeeID)
);

CREATE TABLE PurchaseItem (
  PurchaseItemID INT AUTO_INCREMENT PRIMARY KEY,
  PurchaseID INT NOT NULL,
  MedicineID INT NOT NULL,
  BatchID INT NOT NULL,
  Quantity INT NOT NULL,
  PurchasePrice DECIMAL(10,2) NOT NULL,
  CHECK (Quantity > 0),
  CHECK (PurchasePrice > 0),
  FOREIGN KEY (PurchaseID) REFERENCES Purchase(PurchaseID),
  FOREIGN KEY (MedicineID) REFERENCES Medicine(MedicineID),
  FOREIGN KEY (BatchID) REFERENCES Batch(BatchID)
);

CREATE TABLE Sale (
  SaleID INT AUTO_INCREMENT PRIMARY KEY,
  SaleDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CustomerID INT NOT NULL,
  EmployeeID INT NOT NULL,
  PaymentMethod ENUM('Cash','Card','UPI') NOT NULL,
  FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
  FOREIGN KEY (EmployeeID) REFERENCES Employee(EmployeeID)
);

CREATE TABLE SaleItem (
  SaleItemID INT AUTO_INCREMENT PRIMARY KEY,
  SaleID INT NOT NULL,
  MedicineID INT NOT NULL,
  BatchID INT NOT NULL,
  Quantity INT NOT NULL,
  SellingPrice DECIMAL(10,2) NOT NULL,
  CHECK (Quantity > 0),
  CHECK (SellingPrice > 0),
  FOREIGN KEY (SaleID) REFERENCES Sale(SaleID),
  FOREIGN KEY (MedicineID) REFERENCES Medicine(MedicineID),
  FOREIGN KEY (BatchID) REFERENCES Batch(BatchID)
);

-- Starter records from the phase document. Totals are derived from line items.
INSERT INTO Employee (EmployeeID,FirstName,LastName,Role,Status)
VALUES (1,'Asha','Sharma','Pharmacist','Active');
INSERT INTO Customer (CustomerID,FirstName,LastName)
VALUES (1,'Ravi','Kumar');
INSERT INTO Supplier (SupplierID,SupplierName)
VALUES (1,'City Pharma Supply');
INSERT INTO Category (CategoryID,CategoryName)
VALUES (1,'Tablets');
INSERT INTO Manufacturer (ManufacturerID,ManufacturerName)
VALUES (1,'Health Labs');
INSERT INTO Medicine
  (MedicineID,MedicineName,GenericName,UnitPrice,ReorderLevel,CategoryID,ManufacturerID)
VALUES (1,'Paracetamol 500 mg','Paracetamol',2.50,20,1,1);
INSERT INTO Batch
  (BatchID,BatchNumber,ManufactureDate,ExpiryDate,Quantity,PurchasePrice,MedicineID)
VALUES (1,'PAR-2026-01','2026-01-01','2027-12-31',100,1.20,1);
INSERT INTO Purchase (PurchaseID,SupplierID,EmployeeID) VALUES (1,1,1);
INSERT INTO PurchaseItem (PurchaseItemID,PurchaseID,MedicineID,BatchID,Quantity,PurchasePrice)
VALUES (1,1,1,1,100,1.20);
INSERT INTO Sale (SaleID,CustomerID,EmployeeID,PaymentMethod) VALUES (1,1,1,'UPI');
INSERT INTO SaleItem (SaleItemID,SaleID,MedicineID,BatchID,Quantity,SellingPrice)
VALUES (1,1,1,1,2,2.50);

SHOW TABLES;
