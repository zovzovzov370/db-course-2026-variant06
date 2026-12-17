Проектирование базы данных: Вариант 6 — Кинотеатр

1. Выбор СУБД и обоснование
* Выбранная СУБД: PostgreSQL 15+
* Обоснование выбора:
  * Строгая типизация данных и надежная поддержка целостности (FOREIGN KEY, CHECK, UNIQUE).
  * Мощный механизм транзакций и блокировок на уровне строк (SELECT ... FOR UPDATE), что критически важно для предотвращения двойной продажи одного и того же места в зале при высокой нагрузке.
  * Удобная работа с представлениями (VIEW) и ролевой моделью доступа для сокрытия коммерческой тайны (себестоимости проката) от кассиров.

---

2. Допущения и своя трактовка ТЗ
При проектировании схемы были приняты следующие бизнес-правила:
1. Схема зала: Каждый зал имеет фиксированную сетку мест (ряд и номер места), при этом места делятся на категории (Стандарт, VIP, Love-места), от которых зависит базовая цена билета.
2. Динамическое ценообразование: Итоговая стоимость билета формируется исходя из типа места, времени сеанса (утро/день/вечер/ночь) и примененной скидки/акции.
3. Продажа и бронь: Один билет привязывается строго к одному сеансу и одному месту. Если билет оформлен через кассу без регистрации клиента, поле client_id может принимать значение NULL.
4. Возвраты: Возврат билета не удаляет запись о продаже из истории, а переводит билет в статус returned и создает запись в таблице refunds, освобождая место для повторной продажи.
5. Учет смен: Кассир может оформлять продажи только в рамках открытой кассовой смены.

---

3. Пошаговая нормализация (Задание 1)

Исходная «плоская» таблица:
Sales_Flat(session_id, film_title, hall_name, row_num, seat_num, session_date, session_time, client_name, client_phone, price, cashier_name)

Функциональные зависимости (ФЗ):
* session_id $\rightarrow$ film_title, hall_name, session_date, session_time
* (hall_name, row_num, seat_num) $\rightarrow$ характеристики конкретного места
* client_phone $\rightarrow$ client_name
* (session_id, hall_name, row_num, seat_num) $\rightarrow$ price, client_phone, cashier_name

Шаг 1: Приведение к 1НФ (Первая нормальная форма)
* Обоснование: Все атрибуты атомарны (нет списков в одной ячейке), повторяющихся групп столбцов нет. Вводим суррогатный первичный ключ ticket_id для однозначной идентификации каждой строки продажи.
* Результат: Tickets_1NF(ticket_id [PK], session_id, film_title, hall_name, row_num, seat_num, session_date, session_time, client_name, client_phone, price, cashier_name)

Шаг 2: Приведение к 2НФ (Вторая нормальная форма)
* Обоснование: Устраняем частичные зависимости неключевых атрибутов от составного логического ключа (session_id, row_num, seat_num). Информация о сеансе зависит только от session_id, а данные клиента — от его телефона. Выносим сеансы и клиентов в отдельные таблицы.
* Результат:
  * Sessions_2NF(session_id [PK], film_title, hall_name, session_date, session_time)
  * Clients_2NF(client_id [PK], client_name, client_phone)
  * Tickets_2NF(ticket_id [PK], session_id [FK], client_id [FK], row_num, seat_num, price, cashier_name)

Шаг 3: Приведение к 3НФ (Третья нормальная форма)
* Обоснование: Устраняем транзитивные зависимости. Название фильма, название зала и ФИО кассира являются справочными сущностями и не должны дублироваться строками в таблицах транзакций. Выносим справочники фильмов, залов, мест и кассиров.
* Результат:
  * Films(film_id [PK], title)
  * Halls(hall_id [PK], hall_name)
  * Seats(seat_id [PK], hall_id [FK], row_num, seat_num)
  * Cashiers(cashier_id [PK], cashier_name)
  * Sessions(session_id [PK], film_id [FK], hall_id [FK], session_date, session_time)
  * Clients(client_id [PK], client_name, client_phone)
  * Tickets(ticket_id [PK], session_id [FK], seat_id [FK], client_id [FK], cashier_id [FK], price)

 Шаг 4: Проверка BCNF (Нормальная форма Бойса — Кодда)
* Обоснование: В каждой полученной таблице все детерминанты являются потенциальными ключами. В таблице Seats пара (hall_id, row_num, seat_num) уникальна и является кандидатом в ключи, нетривиальных зависимостей от неключевых атрибутов нет. Схема полностью соответствует BCNF.

---

4. ERD-диаграмма (Задание 2)

@startuml
hide circle
skinparam linetype ortho

entity "genres" as genres {
  *genre_id : serial <<PK>>
  --
  *name : varchar(50)
}

entity "films" as films {
  *film_id : serial <<PK>>
  --
  *genre_id : int <<FK>>
  *title : varchar(150)
  *duration_min : int
  *rental_cost : numeric(10,2)
}

entity "halls" as halls {
  *hall_id : serial <<PK>>
  --
  *name : varchar(50)
  *hall_type : varchar(30)
}

entity "seat_types" as seat_types {
  *seat_type_id : serial <<PK>>
  --
  *name : varchar(50)
  *price_multiplier : numeric(3,2)
}

entity "seats" as seats {
  *seat_id : serial <<PK>>
  --
  *hall_id : int <<FK>>
  *seat_type_id : int <<FK>>
  *row_num : int
  *seat_num : int
}

entity "sessions" as sessions {
  *session_id : serial <<PK>>
  --
  *film_id : int <<FK>>
  *hall_id : int <<FK>>
  *start_time : timestamp
  *base_price : numeric(10,2)
}

entity "clients" as clients {
  *client_id : serial <<PK>>
  --
  *full_name : varchar(100)
  *phone : varchar(20)
  bonus_points : int
}

entity "cashiers" as cashiers {
  *cashier_id : serial <<PK>>
  --
  *full_name : varchar(100)
  *login : varchar(50)
}

entity "shifts" as shifts {
  *shift_id : serial <<PK>>
  --
  *cashier_id : int <<FK>>
  *opened_at : timestamp
  closed_at : timestamp
}

entity "promotions" as promotions {
  *promo_id : serial <<PK>>
  --
  *title : varchar(100)
  *discount_percent : numeric(5,2)
  *is_active : boolean
}

entity "tickets" as tickets {
  *ticket_id : serial <<PK>>
  --
  *session_id : int <<FK>>
  *seat_id : int <<FK>>
  client_id : int <<FK>>
  shift_id : int <<FK>>
  promo_id : int <<FK>>
  *final_price : numeric(10,2)
  *status : varchar(20)
  *sold_at : timestamp
}

entity "refunds" as refunds {
  *refund_id : serial <<PK>>
  --
  *ticket_id : int <<FK>>
  *refunded_at : timestamp
  *reason : text
}

genres ||--o{ films
films ||--o{ sessions
halls ||--o{ seats
seat_types ||--o{ seats
halls ||--o{ sessions
sessions ||--o{ tickets
seats ||--o{ tickets
clients ||--o{ tickets
shifts ||--o{ tickets
promotions ||--o{ tickets
tickets ||--o| refunds
@enduml
---

5. Масштабирование под онлайн-продажи: Diff «Было → Стало» (Задание 4)

Проблема («Было»):
* При росте нагрузки в 10 раз два пользователя могут одновременно нажать «Купить» на одно и то же место.
* Обычный триггер проверки перед вставкой без жестких ограничений на уровне БД не спасает от состояния гонки (Race Condition).
* Отсутствует механизм временного удержания места (бронирования на 10 минут), пока клиент вводит данные банковской карты.

Решение («Стало»):
1. **Частичный уникальный индекс (UNIQUE INDEX):** Гарантирует на уровне ядра СУБД, что на один session_id и seat_id может существовать только один активный билет (со статусом reserved или sold), но разрешает повторную продажу, если предыдущий билет был возвращен (returned).
2. **Оптимистичная блокировка (version):** В таблицу tickets добавлена колонка version для контроля конкурентного изменения статуса билета без долгого удержания блокировок.
3. **Механизм временного резерва (reserved_until):** Добавлено поле времени истечения брони для онлайн-покупок.
4. **Пессимистичная блокировка (SELECT ... FOR UPDATE):** При оформлении заказа строка места блокируется на время транзакции покупки.
