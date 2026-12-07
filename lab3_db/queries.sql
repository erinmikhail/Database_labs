-- 3 анал запроса
With car_stats AS (
    Select c.car_id, c.class_id, COUNT(r.rental_id) AS completed_rentals
    FROM cars AS c
    Left Join rentals AS r
           ON c.car_id = r.car_id AND r.status = 'completed'
    Group By c.car_id, c.class_id
)
Select car_id, class_id, completed_rentals,
       case
           when completed_rentals > 0 then
               dense_rank() over (partition by class_id order by completed_rentals desc)
       end AS place
FROM car_stats
Order By class_id, place NULLS LAST, car_id;



With rental_history AS (
    Select rental_id, client_id, start_date,
           lag(start_date) over (partition by client_id order by start_date, rental_id)
               AS previous_start_date
    FROM rentals
    Where status <> 'cancelled'
)
Select rental_id, client_id, start_date, previous_start_date,
       start_date - previous_start_date AS days_between_rentals
FROM rental_history
Order By client_id, start_date, rental_id;




With option_totals AS (
    Select rental_id, SUM(quantity * price_at_rental) AS options_total
    FROM rental_options
    Group By rental_id
),
rental_costs AS (
    Select r.rental_id, r.client_id,
           r.total_price + COALESCE(o.options_total, 0) AS rental_cost
    FROM rentals AS r
    Left Join option_totals AS o ON o.rental_id = r.rental_id
    Where r.status = 'completed'
),
client_totals AS (
    Select rental_id, client_id, rental_cost,
           SUM(rental_cost) over (partition by client_id) AS client_total
    FROM rental_costs
)
Select rental_id, client_id, rental_cost, client_total,
       ROUND(rental_cost * 100 / NULLIF(client_total, 0), 2) AS share_pct
FROM client_totals
Order By client_id, rental_id;

