BEGIN;

CREATE OR REPLACE VIEW rental_cards AS
Select r.rental_id, cl.client_id, cl.full_name, cl.phone,
       c.car_id, c.brand, c.model, c.license_plate, cc.class_name,
       r.start_date, r.end_date, r.actual_return_date, r.status
FROM rentals AS r
Join clients AS cl ON cl.client_id = r.client_id
Join cars AS c ON c.car_id = r.car_id
Join car_classes AS cc ON cc.class_id = c.class_id;

CREATE OR REPLACE VIEW car_ranking AS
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
FROM car_stats;

CREATE OR REPLACE VIEW cars_in_maintenance AS
Select car_id, brand, model, status
FROM cars
Where status = 'maintenance'
WITH CHECK OPTION;

COMMIT;


BEGIN;

Select rental_id, full_name, phone
FROM rental_cards
Where rental_id = 1;

UPDATE clients
SET phone = '+7-900-000-00-00'
Where client_id = 1;

Select rental_id, full_name, phone
FROM rental_cards
Where rental_id = 1;

ROLLBACK;


Select car_id, class_id, completed_rentals, place
FROM car_ranking
Where class_id = 1 AND place <= 2
Order By place, car_id;


BEGIN;

UPDATE cars_in_maintenance
SET model = 'E-Class W213'
Where car_id = 6
RETURNING car_id, model, status;

DO $$
BEGIN
    UPDATE cars_in_maintenance
    SET status = 'available'
    Where car_id = 6;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Машина № 6 отсутствует в списке на обслуживании';
    END IF;

    RAISE EXCEPTION 'Ожидался отказ WITH CHECK OPTION';
EXCEPTION
    WHEN with_check_option_violation THEN
        RAISE NOTICE 'WITH CHECK OPTION отклонил смену статуса машины № 6';
END;
$$;

Select car_id, model, status
FROM cars_in_maintenance
Where car_id = 6;

ROLLBACK;
