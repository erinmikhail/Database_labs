-- 3. Месячный отчёт по закрытым арендам в разрезе классов машин.
-- Месяц договора определяется по фактической дате возврата.
BEGIN;

CREATE MATERIALIZED VIEW IF NOT EXISTS monthly_rental_stats AS
Select date_trunc('month', r.actual_return_date::timestamp)::date AS rental_month,
       c.class_id, cc.class_name,
       COUNT(*) AS completed_rentals,
       SUM(r.actual_return_date - r.start_date) AS rented_days,
       COUNT(*) FILTER (WHERE r.actual_return_date > r.end_date) AS late_returns
FROM rentals AS r
Join cars AS c ON c.car_id = r.car_id
Join car_classes AS cc ON cc.class_id = c.class_id
Where r.status = 'completed'
Group By date_trunc('month', r.actual_return_date::timestamp)::date,
         c.class_id, cc.class_name
WITH NO DATA;

REFRESH MATERIALIZED VIEW monthly_rental_stats;

COMMIT;


-- 4. Отчёт используется для планирования автопарка и читается несколько раз в день.
-- Храним рассчитанные месячные итоги. Обновляем раз в сутки перед началом рабочего дня.
-- Для этого отчёта допустимо отставание до 24 часов.

-- Проверка: закрываем договор № 38 класса № 2 с опозданием на один день.
-- До REFRESH итог прежний. После REFRESH: +1 договор, +8 дней, +1 просрочка.
BEGIN;

Select *
FROM monthly_rental_stats
Where rental_month = DATE '2026-10-01' AND class_id = 2;

UPDATE rentals
SET status = 'completed', actual_return_date = end_date + 1
Where rental_id = 38 AND status = 'active'
RETURNING rental_id, start_date, end_date, actual_return_date, status;

Select *
FROM monthly_rental_stats
Where rental_month = DATE '2026-10-01' AND class_id = 2;

REFRESH MATERIALIZED VIEW monthly_rental_stats;

Select *
FROM monthly_rental_stats
Where rental_month = DATE '2026-10-01' AND class_id = 2;

ROLLBACK;
