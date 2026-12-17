-- Вариант 6: Кинотеатр
-- Задание 3: Бизнес-логика (Триггер + Отчёт + Приватность через VIEW)

-- 1. ТРИГГЕР: Нельзя продать или забронировать два активных билета на одно место на один сеанс
CREATE OR REPLACE FUNCTION check_seat_availability()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status IN ('sold', 'reserved') THEN
        IF EXISTS (
            SELECT 1 FROM tickets
            WHERE session_id = NEW.session_id
              AND seat_id = NEW.seat_id
              AND status IN ('sold', 'reserved')
              AND ticket_id <> COALESCE(NEW.ticket_id, -1)
        ) THEN
            RAISE EXCEPTION 'Ошибка: место % на сеанс % уже занято!', NEW.seat_id, NEW.session_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_prevent_double_booking
BEFORE INSERT OR UPDATE ON tickets
FOR EACH ROW EXECUTE FUNCTION check_seat_availability();

-- 2. ОТЧЁТ: Заполняемость залов по фильмам за последнюю неделю
SELECT 
    f.title AS film_title,
    h.name AS hall_name,
    COUNT(DISTINCT s.session_id) AS total_sessions,
    COUNT(t.ticket_id) FILTER (WHERE t.status = 'sold') AS tickets_sold,
    (SELECT COUNT(*) FROM seats st WHERE st.hall_id = h.hall_id) * COUNT(DISTINCT s.session_id) AS total_capacity,
    ROUND(
        (COUNT(t.ticket_id) FILTER (WHERE t.status = 'sold')::NUMERIC / 
        NULLIF((SELECT COUNT(*) FROM seats st WHERE st.hall_id = h.hall_id) * COUNT(DISTINCT s.session_id), 0)) * 100, 
        2
    ) AS occupancy_percent
FROM sessions s
JOIN films f ON s.film_id = f.film_id
JOIN halls h ON s.hall_id = h.hall_id
LEFT JOIN tickets t ON s.session_id = t.session_id
WHERE s.start_time >= CURRENT_DATE - INTERVAL '7 days'
GROUP BY f.title, h.name, h.hall_id
ORDER BY occupancy_percent DESC;

-- 3. ПРИВАТНОСТЬ (VIEW): Кассир видит расписание и фильмы, но не видит себестоимость проката (rental_cost)
CREATE OR REPLACE VIEW v_cashier_sessions AS
SELECT 
    s.session_id,
    f.title AS film_title,
    g.name AS genre,
    f.duration_min,
    h.name AS hall_name,
    h.hall_type,
    s.start_time,
    s.base_price
FROM sessions s
JOIN films f ON s.film_id = f.film_id
JOIN genres g ON f.genre_id = g.genre_id
JOIN halls h ON s.hall_id = h.hall_id;
