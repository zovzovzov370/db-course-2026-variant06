-- Вариант 6: Кинотеатр
-- Задание 1: Нормализованная схема (приведена к 3НФ / BCNF)

CREATE TABLE films (
    film_id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL
);

CREATE TABLE halls (
    hall_id SERIAL PRIMARY KEY,
    hall_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE seats (
    seat_id SERIAL PRIMARY KEY,
    hall_id INT NOT NULL REFERENCES halls(hall_id) ON DELETE CASCADE,
    row_num INT NOT NULL CHECK (row_num > 0),
    seat_num INT NOT NULL CHECK (seat_num > 0),
    UNIQUE (hall_id, row_num, seat_num)
);

CREATE TABLE cashiers (
    cashier_id SERIAL PRIMARY KEY,
    cashier_name VARCHAR(100) NOT NULL
);

CREATE TABLE clients (
    client_id SERIAL PRIMARY KEY,
    client_name VARCHAR(100) NOT NULL,
    client_phone VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE sessions (
    session_id SERIAL PRIMARY KEY,
    film_id INT NOT NULL REFERENCES films(film_id),
    hall_id INT NOT NULL REFERENCES halls(hall_id),
    session_date DATE NOT NULL,
    session_time TIME NOT NULL
);

CREATE TABLE tickets (
    ticket_id SERIAL PRIMARY KEY,
    session_id INT NOT NULL REFERENCES sessions(session_id),
    seat_id INT NOT NULL REFERENCES seats(seat_id),
    client_id INT REFERENCES clients(client_id),
    cashier_id INT NOT NULL REFERENCES cashiers(cashier_id),
    price NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
    UNIQUE (session_id, seat_id)
);
