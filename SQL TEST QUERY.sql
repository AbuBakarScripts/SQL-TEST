-- Q1. List top 5 customers by total order amount.
-- Retrieve the top 5 customers who have spent the most across all sales orders. Show CustomerID,
-- CustomerName, and TotalSpent.

SELECT TOP 5
	cust.CustomerID,
	Name,
	SUM(TotalAmount) TotalSpent
FROM Customer cust
JOIN SalesOrder ord
ON cust.CustomerID = ord.CustomerID
GROUP BY cust.CustomerID,Name
ORDER BY TotalSpent DESC;

-- Q2. Find the number of products supplied by each supplier.
-- Display SupplierID, SupplierName, and ProductCount. Only include suppliers that have more than 10
-- products.

SELECT 
	sup.SupplierID,
	Name,
	COUNT(Quantity) Product_Count
FROM Supplier sup
JOIN PurchaseOrder pur_order
ON sup.SupplierID = pur_order.SupplierID
JOIN SalesOrderDetail ord_detail
ON pur_order.OrderID = ord_detail.OrderID
GROUP BY sup.SupplierID,Name
HAVING COUNT(Quantity) > 10;

-- Q3. Identify products that have been ordered but never returned.
-- Show ProductID, ProductName, and total order quantity.
-- product,returndetail,returns

SELECT 
	prod.ProductID,
	Name,
	SUM(Quantity) Total_Quantity
FROM product prod
JOIN SalesOrderDetail ord_detail
ON prod.ProductID = ord_detail.ProductID
WHERE NOT EXISTS (
SELECT 1 
FROM ReturnDetail ret_detail
WHERE ret_detail.ProductID = prod.ProductID
)
GROUP BY prod.ProductID,Name;

-- Q4. For each category, find the most expensive product.
-- Display CategoryID, CategoryName, ProductName, and Price. Use a subquery to get the max price
-- per category.

SELECT 
	cat.CategoryID,
	prod.Name ProductName,
	cat.Name CategoryName,
	Price
FROM Product prod
JOIN Category cat
ON prod.CategoryID = cat.CategoryID
WHERE prod.price = (
SELECT MAX(price) Max_Price
FROM Product prod2
WHERE prod2.CategoryID = cat.CategoryID
)
ORDER BY cat.CategoryID;

-- Q5. List all sales orders with customer name, product name, category, and supplier.
-- For each sales order, display:
-- OrderID, CustomerName, ProductName, CategoryName, SupplierName, and Quantity.

SELECT 
	so.OrderID,
	cust.Name CustomerName,
	prod.Name ProdName,
	cat.Name CategoryName,
	sup.Name SupplierName,
	so_detail.Quantity
FROM SalesOrder so
JOIN SalesOrderDetail so_detail
ON so.OrderID = so_detail.OrderID
JOIN Customer cust
ON so.CustomerID = cust.CustomerID
JOIN Product prod
ON so_detail.ProductID = prod.ProductID
JOIN Category cat
ON cat.CategoryID = prod.CategoryID
JOIN PurchaseOrder pur_order
ON pur_order.OrderID = so.OrderID
JOIN Supplier sup
ON sup.SupplierID = pur_order.SupplierID;

--Q6. Find all shipments with details of warehouse, manager, and products shipped.
--Display:
--ShipmentID, WarehouseName, ManagerName, ProductName, QuantityShipped, and TrackingNumber.

SELECT
    sh.ShipmentID,
    w.WarehouseID,
    e.Name AS ManagerName,
    p.Name AS ProductName,
    sd.Quantity AS QuantityShipped,
    sh.TrackingNumber
FROM dbo.Shipment sh
JOIN dbo.Warehouse w ON sh.WarehouseID = w.WarehouseID
JOIN dbo.Employee e ON w.ManagerID = e.EmployeeID
JOIN dbo.ShipmentDetail sd ON sh.ShipmentID = sd.ShipmentID
JOIN dbo.Product p ON sd.ProductID = p.ProductID
ORDER BY sh.ShipmentID;
 
--Q7. Find the top 3 highest-value orders per customer using RANK(). Display CustomerID, CustomerName, OrderID, and TotalAmount.

SELECT
    CustomerID,
    CustomerName,
    OrderID,
    TotalAmount
FROM (
    SELECT
        c.CustomerID,
        c.Name AS CustomerName,
        so.OrderID,
        so.TotalAmount,
        RANK() OVER (
            PARTITION BY c.CustomerID
            ORDER BY so.TotalAmount DESC
        ) AS rnk
    FROM dbo.Customer c
    JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
) AS RankedOrders
WHERE rnk <= 3
ORDER BY CustomerID, rnk;
 

--Q8. For each product, show its sales history with the previous and next sales quantities (based on order date). Display ProductID, ProductName, OrderID, OrderDate, Quantity, PrevQuantity, and NextQuantity.

SELECT
    p.ProductID,
    p.Name AS ProductName,
    so.OrderID,
    so.OrderDate,
    sod.Quantity,
    LAG(sod.Quantity) OVER (
        PARTITION BY p.ProductID
        ORDER BY so.OrderDate
    ) AS PrevQuantity,
    LEAD(sod.Quantity) OVER (
        PARTITION BY p.ProductID
        ORDER BY so.OrderDate
    ) AS NextQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
JOIN dbo.SalesOrder so ON sod.OrderID = so.OrderID
ORDER BY p.ProductID, so.OrderDate;
 
--Q9. Create a view named vw_CustomerOrderSummary that shows for each customer:
--CustomerID, CustomerName, TotalOrders, TotalAmountSpent, and LastOrderDate.

CREATE OR ALTER VIEW dbo.vw_CustomerOrderSummary AS
SELECT
    c.CustomerID,
    c.Name AS CustomerName,
    COUNT(so.OrderID) AS TotalOrders,
    SUM(so.TotalAmount) AS TotalAmountSpent,
    MAX(so.OrderDate) AS LastOrderDate
FROM dbo.Customer c
JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name;
GO
 
SELECT * FROM dbo.vw_CustomerOrderSummary ORDER BY TotalAmountSpent DESC;
 

--Q10. Write a stored procedure sp_GetSupplierSales that takes a SupplierID as input and returns the total sales amount for all products supplied by that supplier.

CREATE OR ALTER PROCEDURE dbo.sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SELECT
        sup.SupplierID,
        sup.Name AS SupplierName,
        SUM(sod.TotalAmount) AS TotalSalesAmount
    FROM dbo.Supplier sup
    JOIN dbo.PurchaseOrder po ON sup.SupplierID = po.SupplierID
    JOIN dbo.PurchaseOrderDetail pod ON po.OrderID = pod.OrderID
    JOIN dbo.Product p ON pod.ProductID = p.ProductID
    JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
    WHERE sup.SupplierID = @SupplierID
    GROUP BY sup.SupplierID, sup.Name;
END;
GO
 
EXEC dbo.sp_GetSupplierSales @SupplierID = 1;
