-- Вариант 6: Кинотеатр
-- Задание 2: Полная схема БД (12 таблиц, PK, FK, индексы)

CREATE TABLE genres (
    genre_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE films (
    film_id SERIAL PRIMARY KEY,
    genre_id INT NOT NULL REFERENCES genres(genre_id),
    title VARCHAR(150) NOT NULL,
    duration_min INT NOT NULL CHECK (duration_min > 0),
    rental_cost NUMERIC(12, 2) NOT NULL CHECK (rental_cost >= 0) -- Себестоимость проката (скрыта от кассира)
);

CREATE TABLE halls (
    hall_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    hall_type VARCHAR(30) NOT NULL DEFAULT '2D' -- 2D, 3D, IMAX
);

CREATE TABLE seat_types (
    seat_type_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE, -- Стандарт, VIP, Love-место
    price_multiplier NUMERIC(3, 2) NOT NULL DEFAULT 1.00 CHECK (price_multiplier > 0)
);

CREATE TABLE seats (
    seat_id SERIAL PRIMARY KEY,
    hall_id INT NOT NULL REFERENCES halls(hall_id) ON DELETE CASCADE,
    seat_type_id INT NOT NULL REFERENCES seat_types(seat_type_id),
    row_num INT NOT NULL CHECK (row_num > 0),
    seat_num INT NOT NULL CHECK (seat_num > 0),
    UNIQUE (hall_id, row_num, seat_num)
);

CREATE TABLE sessions (
    session_id SERIAL PRIMARY KEY,
    film_id INT NOT NULL REFERENCES films(film_id),
    hall_id INT NOT NULL REFERENCES halls(hall_id),
    start_time TIMESTAMP NOT NULL,
    base_price NUMERIC(10, 2) NOT NULL CHECK (base_price >= 0)
);

CREATE TABLE clients (
    client_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    bonus_points INT NOT NULL DEFAULT 0 CHECK (bonus_points >= 0)
);

CREATE TABLE cashiers (
    cashier_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    login VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE shifts (
    shift_id SERIAL PRIMARY KEY,
    cashier_id INT NOT NULL REFERENCES cashiers(cashier_id),
    opened_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    closed_at TIMESTAMP
);

CREATE TABLE promotions (
    promo_id SERIAL PRIMARY KEY,
    title VARCHAR(100) NOT NULL,
    discount_percent NUMERIC(5, 2) NOT NULL CHECK (discount_percent BETWEEN 0 AND 100),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE tickets (
    ticket_id SERIAL PRIMARY KEY,
    session_id INT NOT NULL REFERENCES sessions(session_id),
    seat_id INT NOT NULL REFERENCES seats(seat_id),
    client_id INT REFERENCES clients(client_id),
    shift_id INT NOT NULL REFERENCES shifts(shift_id),
    promo_id INT REFERENCES promotions(promo_id),
    final_price NUMERIC(10, 2) NOT NULL CHECK (final_price >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'sold' CHECK (status IN ('reserved', 'sold', 'returned')),
    sold_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE refunds (
    refund_id SERIAL PRIMARY KEY,
    ticket_id INT NOT NULL UNIQUE REFERENCES tickets(ticket_id),
    refunded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reason TEXT
);

-- Индексы для ускорения поиска и отчетов
CREATE INDEX idx_sessions_start_time ON sessions(start_time);
CREATE INDEX idx_sessions_film_id ON sessions(film_id);
CREATE INDEX idx_tickets_session_id ON tickets(session_id);
CREATE INDEX idx_tickets_sold_at ON tickets(sold_at);
