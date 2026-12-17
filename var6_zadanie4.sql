-- Вариант 6: Кинотеатр
-- Задание 4: Масштабирование под онлайн-продажи (нагрузка x10)

-- 1. Добавляем колонку version для оптимистичной блокировки и время истечения онлайн-брони
ALTER TABLE tickets
    ADD COLUMN version INT NOT NULL DEFAULT 1,
    ADD COLUMN reserved_until TIMESTAMP;

-- 2. Жесткий частичный уникальный индекс на уровне ядра БД (защита от Race Condition при высокой конкуренции)
-- Разрешает только один активный (sold или reserved) билет на место, но допускает повторную продажу после возврата (returned)
CREATE UNIQUE INDEX uidx_active_ticket_seat 
ON tickets (session_id, seat_id) 
WHERE status IN ('sold', 'reserved');

-- 3. Индекс для быстрой очистки просроченных онлайн-броней фоновым воркером
CREATE INDEX idx_tickets_reserved_until 
ON tickets (reserved_until) 
WHERE status = 'reserved';

-- 4. Пример безопасной транзакции онлайн-покупки с пессимистичной блокировкой строки места (SELECT ... FOR UPDATE)
BEGIN;

-- Блокируем конкретное место в зале на время оформления заказа
SELECT seat_id FROM seats WHERE seat_id = 15 FOR UPDATE;

-- Проверяем, свободно ли место, и создаем бронь на 10 минут
INSERT INTO tickets (session_id, seat_id, client_id, shift_id, final_price, status, reserved_until)
VALUES (1, 15, 42, 1, 550.00, 'reserved', CURRENT_TIMESTAMP + INTERVAL '10 minutes');

COMMIT;
