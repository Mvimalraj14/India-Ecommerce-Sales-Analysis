CREATE DATABASE ecommerce_db;
use ecommerce_db ;
show tables ;
SELECT * FROM list_of_orders ;
SELECT * FROM order_details ;
SELECT * FROM sales_target ;

#---DATA CLEANING
#--1.remove duplicates

-- Staging table 1
use ecommerce_db ;
drop table list_of_orders_staging ;
create table list_of_orders_staging
like list_of_orders ;
SELECT * FROM list_of_orders_staging LIMIT 5;
insert list_of_orders_staging
select * from list_of_orders ;

-- Staging table 2

create table order_details_staging
like order_details ;
SELECT * FROM order_details_staging LIMIT 5;
insert order_details_staging
select * from order_details ;

-- Staging table 3

create table sales_target_staging
like sales_target ;
SELECT * FROM sales_target_staging LIMIT 5;
insert sales_target_staging
select * from sales_target ;

SELECT * ,
row_number() over(partition by `order id`,`order date`,`customername`) as row_num
FROM list_of_orders_staging ;
SELECT * FROM list_of_orders_staging ;

SELECT *,
ROW_NUMBER() OVER(
PARTITION BY `Order ID`, `Amount`, `Profit`, `Category`
) AS row_num
FROM order_details_staging;

SELECT *,
ROW_NUMBER() OVER(
PARTITION BY `Month of order date`, `Category`
) AS row_num
FROM sales_target_staging;



WITH duplicate_cte AS (
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY `Order ID`, `Order Date`, `CustomerName`
) AS row_num
FROM list_of_orders_staging
)
SELECT * FROM duplicate_cte
WHERE row_num > 1;

WITH duplicate_cte AS (
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY `Order ID`, `amount`, `profit`,`category`
) AS row_num
FROM order_details_staging
)
SELECT * FROM duplicate_cte
WHERE row_num > 1;

WITH duplicate_cte AS (
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY `Month of Order Date`, `category`
) AS row_num
FROM sales_target_staging
)
SELECT * FROM duplicate_cte
WHERE row_num > 1;

#--2.standardizing data
-- Check for extra spaces in text columns

SELECT CustomerName,trim(CustomerName) 
FROM list_of_orders_staging;

update list_of_orders_staging
set CustomerName = trim(CustomerName);

select * from list_of_orders_staging ;

SELECT State,trim(State)
FROM list_of_orders_staging ;

update list_of_orders_staging 
SET STATE = TRIM(STATE) ;

select * from list_of_orders_staging ;

SELECT CITY,TRIM(CITY)
FROM list_of_orders_staging ;

UPDATE list_of_orders_staging
SET CITY = TRIM(CITY) ;

select * from list_of_orders_staging ;

#CHANGING DATE TYPE FROM TEXT TO DATE
update list_of_orders_staging
set `order date` = str_to_date(`order DATE`,'%d-%m-%Y') ;

alter table list_of_orders_staging
modify column `Order Date` date ; 

select * from order_details_staging ;

select category,trim(category) 
from order_details_staging ;

update order_details_staging
set category = trim(Category) ;

select `sub-category`,trim(`sub-category`)
from order_details_staging ;

update order_details_staging
set `sub-category` = trim(`sub-category`) ;

select * from order_details_staging ;

select * from sales_target_staging ;
#converting month of order date to proper datetime format
alter table sales_target_staging
rename column `Month of Order Date` to `Month` ;

update sales_target_staging
set Month  = str_to_date(concat('01-', Month),'%d-%b-%Y');

ALTER TABLE sales_target_staging
MODIFY COLUMN Month date ;
select * from sales_target_staging ;

#--NULL VALUES

SELECT * FROM list_of_orders_staging
WHERE `Order ID` IS NULL
OR `CustomerName` IS NULL
OR `State` IS NULL
OR `City` IS NULL;

SELECT * FROM order_details_staging
WHERE `Order ID` IS NULL
OR `Amount` IS NULL
OR `Category` IS NULL;

SELECT * FROM sales_target_staging
WHERE Month IS NULL
OR Category IS NULL
OR Target IS NULL;


SELECT * FROM list_of_orders_staging ;
SELECT * FROM order_details_staging ;
SELECT * FROM sales_target_staging ;

#--- EDA-EXPLORATORY DATA ANALYSIS

-- Step 1: General Overview

-- Total number of orders
SELECT COUNT(`Order ID`) AS Total_Orders
FROM list_of_orders_staging;

-- Total revenue generated
SELECT ROUND(SUM(Amount), 2) AS Total_Revenue
FROM order_details_staging;

-- Total profit earned
SELECT ROUND(SUM(Profit), 2) AS Total_Profit
FROM order_details_staging;

-- Total quantity sold
SELECT SUM(Quantity) AS Total_Quantity
FROM order_details_staging;

-- Overall profit margin %
SELECT ROUND(SUM(Profit)/SUM(Amount)*100, 2) 
AS Profit_Margin_Percentage
FROM order_details_staging;

-- Total sales by category
SELECT Category, 
ROUND(SUM(Amount), 2) AS Total_Sales
FROM order_details_staging
GROUP BY Category
ORDER BY Total_Sales DESC;

-- Total sales by sub-category
SELECT `Sub-Category`,
ROUND(SUM(Amount), 2) AS Total_Sales
FROM order_details_staging
GROUP BY `Sub-Category`
ORDER BY Total_Sales DESC;

-- Top 10 customers by revenue
SELECT o.CustomerName,
ROUND(SUM(d.Amount), 2) AS Total_Revenue
FROM list_of_orders_staging o
JOIN order_details_staging d ON o.`Order ID` = d.`Order ID`
GROUP BY o.CustomerName
ORDER BY Total_Revenue DESC
LIMIT 10;

SELECT MONTH(`ORDER DATE`) AS MONTH_NUMBER,
MONTHNAME(`ORDER DATE`) AS MONTH_NAME,
ROUND(SUM(D.AMOUNT), 2) AS MONTHLY_SALES
FROM list_of_orders_staging o
JOIN order_details_staging D
ON O.`ORDER ID` = D.`Order ID`
group by MONTH_NUMBER, MONTH_NAME
ORDER BY MONTH_NUMBER ; 

#PROFIT ANALYSIS
SELECT Category,
ROUND(SUM(Profit), 2) AS Total_Profit
FROM order_details_staging
GROUP BY Category
ORDER BY Total_Profit DESC;

SELECT `Sub-Category`,
ROUND(SUM(Profit), 2) AS Total_Profit
FROM order_details_staging
GROUP BY `Sub-Category`
ORDER BY Total_Profit DESC;

SELECT o.State,
ROUND(SUM(d.Profit), 2) AS Total_Profit
FROM list_of_orders_staging o
JOIN order_details_staging d
ON o.`Order ID` = d.`Order ID`
GROUP BY o.State
ORDER BY Total_Profit DESC;

SELECT Category,
ROUND(SUM(Profit)/SUM(Amount)*100, 2) 
AS Profit_Margin_Percentage
FROM order_details_staging
GROUP BY Category
ORDER BY Profit_Margin_Percentage DESC;

-- Total orders by state
SELECT o.State,
COUNT(o.`Order ID`) AS Total_Orders
FROM list_of_orders_staging o
JOIN order_details_staging d
ON o.`Order ID` = d.`Order ID`
GROUP BY o.State
ORDER BY Total_Orders DESC;


SELECT 
s.Category,
s.Month,
s.Target,
ROUND(SUM(d.Amount), 2) AS Actual_Sales,
ROUND(SUM(d.Amount) - s.Target, 2) AS Difference,
CASE
    WHEN SUM(d.Amount) >= s.Target THEN 'Target Achieved'
    ELSE 'Target Missed'
END AS Status
FROM sales_target_staging s
JOIN order_details_staging d ON s.Category = d.Category
JOIN list_of_orders_staging o ON d.`Order ID` = o.`Order ID`
WHERE MONTH(o.`Order Date`) = MONTH(s.Month)
AND YEAR(o.`Order Date`) = YEAR(s.Month)
GROUP BY s.Category, s.Month, s.Target
ORDER BY s.Month, s.Category;

-- Count Target Achieved vs Missed
SELECT Status, COUNT(*) AS Total_Count
FROM (
SELECT 
CASE
    WHEN SUM(d.Amount) >= s.Target THEN 'Target Achieved'
    ELSE 'Target Missed'
END AS Status
FROM sales_target_staging s
JOIN order_details_staging d ON s.Category = d.Category
JOIN list_of_orders_staging o ON d.`Order ID` = o.`Order ID`
WHERE MONTH(o.`Order Date`) = MONTH(s.Month)
AND YEAR(o.`Order Date`) = YEAR(s.Month)
GROUP BY s.Category, s.Month, s.Target
) AS summary
GROUP BY Status;

SELECT 
MONTHNAME(o.`Order Date`) AS Month,
MONTH(o.`Order Date`) AS Month_Num,
ROUND(SUM(d.Amount), 2) AS Monthly_Sales,
ROUND(SUM(SUM(d.Amount)) OVER(
ORDER BY MONTH(o.`Order Date`)
), 2) AS Running_Total
FROM list_of_orders_staging o
JOIN order_details_staging d
ON o.`Order ID` = d.`Order ID`
GROUP BY Month, Month_Num
ORDER BY Month_Num;

SELECT `Sub-Category`,
ROUND(SUM(Profit)/SUM(Amount)*100, 2) 
AS Profit_Margin_Percentage,
RANK() OVER(
ORDER BY SUM(Profit)/SUM(Amount)*100 DESC
) AS Ranking
FROM order_details_staging
GROUP BY `Sub-Category`;

