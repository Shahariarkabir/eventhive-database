-- EventHive · schema.sql
-- Database: PostgreSQL
-- Creates the three tables: users, events, bookings
-- Run this file once in an empty database.

-- 1. USERS
-- Everyone who has an account. The role is attendee (default) or organizer.
CREATE TABLE users (
    id         SERIAL PRIMARY KEY,
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(150) NOT NULL UNIQUE,
    password   TEXT         NOT NULL,                      -- hashed, never plain text
    role       VARCHAR(20)  NOT NULL DEFAULT 'attendee'
               CHECK (role IN ('attendee', 'organizer')),
    created_at TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- 2. EVENTS
-- Each event belongs to one organizer (a row in users).
-- Two events can have the same title, so title is NOT unique.
CREATE TABLE events (
    id              SERIAL PRIMARY KEY,
    title           VARCHAR(200)   NOT NULL,
    description     TEXT           NOT NULL,
    category        VARCHAR(50)    NOT NULL,
    date            TIMESTAMPTZ    NOT NULL,               -- date and time of the event
    location        VARCHAR(200)   NOT NULL,
    total_seats     INT            NOT NULL CHECK (total_seats > 0),
    available_seats INT            NOT NULL
                    CHECK (available_seats >= 0 AND available_seats <= total_seats),
    price           NUMERIC(10, 2) NOT NULL CHECK (price >= 0),
    organizer_id    INT            NOT NULL REFERENCES users (id),
    created_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

-- 3. BOOKINGS
-- One booking = one user reserving one or more tickets for one event.
-- This table connects users and events (many-to-many).
-- total_price is saved at booking time, so a later price change
-- on the event does not change old bookings.
CREATE TABLE bookings (
    id             SERIAL PRIMARY KEY,
    event_id       INT            NOT NULL REFERENCES events (id),
    attendee_id    INT            NOT NULL REFERENCES users (id),
    tickets_booked INT            NOT NULL CHECK (tickets_booked >= 1),
    total_price    NUMERIC(10, 2) NOT NULL CHECK (total_price >= 0),
    status         VARCHAR(20)    NOT NULL DEFAULT 'confirmed'
                   CHECK (status IN ('confirmed', 'cancelled')),
    created_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

-- 4. KEEP updated_at FRESH
-- This small function runs before every UPDATE and sets updated_at to now.
CREATE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER users_set_updated_at
BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER events_set_updated_at
BEFORE UPDATE ON events
FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER bookings_set_updated_at
BEFORE UPDATE ON bookings
FOR EACH ROW EXECUTE FUNCTION set_updated_at();
