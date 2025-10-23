create database store_data

use store_data

create table Sales_Data(
transaction_id varchar(15),
customer_id	varchar(15),
customer_name varchar(50),
customer_age int,
gender varchar(30),
product_id varchar(30),
product_name varchar(30),
product_category varchar(30),
quantiy	int,
prce float,
payment_mode varchar(30),
purchase_date date,
time_of_purchase time,
status VARCHAR(15)
);

SELECT * FROM Sales_Data

set dateformat dmy  -- day/month/year, sql follows yyy/mm/dd and we have dd/mm/yyyy in csv so for that we have written this
BULK INSERT sales_data
from 'C:\Users\HP\Data analysis\SQL\sales_store.csv'
	with (
	firstrow = 2,
	fieldterminator = ',',
	rowterminator='\n'
	);


-- Data Cleaning

-- Creating a copy for recovery purpose

select * into sales from Sales_Data

select * from sales
select * from Sales_Data

-- 1- checking duplicates

-- based on transaction id cause it is unique

select transaction_id,COUNT(*) from sales
group by transaction_id having COUNT(transaction_id)>1

-- to see t_id with whole data 
with cte as (
select *,
ROW_NUMBER() over (partition by transaction_id order by transaction_id) as row_num from sales 

)
--delete from cte where row_num = 2

--select * from cte where transaction_id in ('TXN240646','TXN342128','TXN855235','TXN981773')

select * from cte where row_num>1


-- step -2 : correction of the headers

exec sp_rename 'sales.quantiy','quantity','column'
exec sp_rename 'sales.prce','price','column'

-- step -3 : verifying datatypes

select COLUMN_NAME,data_type from INFORMATION_SCHEMA.COLUMNS where TABLE_NAME = 'sales'


-- STEP-4 : chaeck NULL values

select * from sales
where 
transaction_id is null
or
customer_id is null
or
customer_name is null
or
customer_age is null
or
gender is null
or
product_id is null
or 
product_name is null
or
product_category is null
or 
quantity is null
or
price is null
or
payment_mode is null
or 
payment_mode is null
or
purchase_date is null
or
time_of_purchase is null
or 
status is null


--- treating the null values ( deleting outliers and filling from the table )
delete from sales where transaction_id is null

-- filling:
select customer_id,transaction_id from sales where customer_name='Ehsaan Ram' 
update sales set customer_id='CUST9494' where transaction_id='TXN977900'

select customer_id,transaction_id from sales where customer_name='Damini Raju' 
update sales set customer_id='CUST1401' where transaction_id='TXN985663'


select customer_name,customer_age,gender from sales where customer_id='CUST1003'
update sales set customer_name='Mahika Saini',customer_age=35,gender='Male'  where transaction_id='TXN432798'

-- step 5: Data cleaning

-- gender
select distinct gender from sales

update sales set gender='M' where gender='Male'
update sales set gender='F' where gender='Female'

-- payment mode

select * from sales
select distinct payment_mode from sales

update sales set payment_mode='Credit Card' where payment_mode='CC'



-- solving bussiness insight questions  ( Data Analysis )


-- Bussiness Problems : 

-- 1) We don't know which products are in demand?
select top 5 product_name,SUM(quantity) as Total_Sale 
from sales 
where status='delivered'
group by product_name
order by Total_Sale desc 

-- 2) Which productrs are most frequantly cancelled?
select top 5 product_name,COUNT(*) as total_cancelled from sales 
where status='cancelled'
group by product_name
order by total_cancelled desc


-- 3) What time of the day has the highest number of purchase? ( Find peak Sale time )

select 
	case 
		when datepart(hour,time_of_purchase) between 1 and 5 then 'Night'
		when datepart(hour,time_of_purchase) between 6 and 11 then 'Morning'
		when datepart(hour,time_of_purchase) between 12 and 17 then 'Afternoon'
		when datepart(hour,time_of_purchase) between 18 and 23 then 'Evening'

		end 
		as time_of_day, count(*) as total_order
	from sales
	group by 
	case 
		when datepart(hour,time_of_purchase) between 1 and 5 then 'Night'
		when datepart(hour,time_of_purchase) between 6 and 11 then 'Morning'
		when datepart(hour,time_of_purchase) between 12 and 17 then 'Afternoon'
		when datepart(hour,time_of_purchase) between 18 and 23 then 'Evening'

		end 

	order by total_order desc


-- 4) Who are top 5 highest paying customer? ( FIND vip CUSTOMERS )

select * from sales

select top 5 customer_name,
format(SUM(price * quantity),'c0','en-in') as total_purchase  -- c -> stands for currency 0 -> no decimal numbers
from sales
group by customer_name
order by SUM(price * quantity) desc


-- 5) Which product categories generates the highest revenue ?
select product_category,   
format(SUM(quantity * price),'c0','en-in') as revenue
from sales
group by product_category
order by SUM(quantity * price) desc  -- because by 'revenue' it giving the wrong order


-- 6) what is the return/cancellation rate per category?

--> cancellation 
select product_category,
format(COUNT(case when status='cancelled' then 1 end) * 100.0/ COUNT(*),'N3') + ' %' as cancellation_rate 
--> N-> for number formate , 3 -> for three decimal
from sales
group by product_category
order by cancellation_rate desc


--> return 
select product_category,
format(COUNT(case when status='returned' then 1 end) * 100.0/ COUNT(*),'N3') + ' %' as returned_rate 
--> N-> for number formate , 3 -> for three decimal
from sales
group by product_category
order by returned_rate desc


--> 7) what is the most preffered payment mode?

select * from sales

select payment_mode,COUNT(payment_mode) as count_payment_mode
from sales
group by payment_mode
order by count_payment_mode desc



\]
--> how does age group affects the purchasing behaviour?

select 
	case 
		when customer_age between 18 and 25 then '18-25'
		when customer_age between 26 and 35 then '26-35'
		when customer_age between 36 and 50 then '36-50'
		else '51+'

	end as customer_age,
	format(SUM(price * quantity),'c0','en-IN') as total_purchase

from sales
group by 
	case 
		when customer_age between 18 and 25 then '18-25'
		when customer_age between 26 and 35 then '26-35'
		when customer_age between 36 and 50 then '36-50'
		else '51+'

	end

order by SUM(price * quantity) desc


-- 9) what's the monthly sales trend?

select 
	format(purchase_date,'yyyy-MM') as time_of_purchase,   --> or year(purchase_date), month(purchase_date) 
	FORMAT(SUM(quantity * price),'c0','en-IN') as total_sales,
	SUM(quantity) as total_quantity
from sales
group by format(purchase_date,'yyyy-MM')

--> 10) are certain gender buying more specific product categories?

select * from sales

-- method 1 : 
select gender,product_category,COUNT(product_category) as total_purchase
from sales
group by gender,product_category
order by total_purchase desc

-- method 2 : by sub-query

select * from 
( select gender,product_category from sales) as source_table
pivot (
	count(gender)
for gender in (F,M)
) as  pivot_table

order by product_category















