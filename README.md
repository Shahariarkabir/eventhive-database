# EventHive Database Design and SQL Queries

## Project Overview
In Assignment 2 I built the backend of EventHive, an event and ticket booking app. This time there is no backend. I only worked on the database side of the same idea, using PostgreSQL.

I designed three tables (users, events and bookings), drew the ERD, and wrote four SQL queries that answer real questions an organizer could ask. For example, which events nobody has booked yet, and how much money the popular events made.

---

## Design Considerations
These are the things I had to think about while designing the tables.

- I kept it to three tables: users, events and bookings. Bookings is the table in the middle that connects a user to an event.
- A user is either an attendee or an organizer. Both can book tickets. The only limit is that an organizer should not book a ticket for their own event.
- I did not make the event title unique. In the sample data there are two events called "SQL Bootcamp" in two different cities, so only the id can tell them apart.
- For role and status I used VARCHAR with a CHECK rule, so only the allowed words can go in.
- available_seats cannot be less than 0 and cannot be more than total_seats. I added a CHECK for that.
- Money columns are NUMERIC(10, 2), so the value always has two digits after the point.
- I save total_price inside the booking at the moment of booking. Event 104 in the sample data changed its price from 300 to 350, and the old bookings still show the old amount. That is why the booking needs its own copy of the price.
- When a booking is cancelled I do not delete the row. It stays as history. It is just left out when counting tickets sold and revenue.
- All three tables have created_at and updated_at. I wrote a small trigger so updated_at changes by itself when a row is updated.
- The password column is for the hashed password, never the real one.

---

## Database Tables

### Users Table
Everyone who has an account, both attendees and organizers.

Attributes:
- id (Primary Key, SERIAL)
- name (VARCHAR, required)
- email (VARCHAR, required, Unique)
- password (TEXT, required, hashed)
- role (VARCHAR, attendee or organizer, default is attendee)
- created_at, updated_at (TIMESTAMPTZ, default NOW())

---

### Events Table
All the events. Every event is created by one organizer.

Attributes:
- id (Primary Key, SERIAL)
- title (VARCHAR, required, can repeat)
- description (TEXT, required)
- category (VARCHAR, required)
- date (TIMESTAMPTZ, required, the date and time the event starts)
- location (VARCHAR, required)
- total_seats (INT, required, must be more than 0)
- available_seats (INT, required, from 0 up to total_seats)
- price (NUMERIC(10, 2), required, 0 or more)
- organizer_id (Foreign Key to Users)
- created_at, updated_at (TIMESTAMPTZ, default NOW())

---

### Bookings Table
One row for every booking a user makes.

Attributes:
- id (Primary Key, SERIAL)
- event_id (Foreign Key to Events)
- attendee_id (Foreign Key to Users)
- tickets_booked (INT, required, minimum 1)
- total_price (NUMERIC(10, 2), required, saved at booking time)
- status (VARCHAR, confirmed or cancelled, default is confirmed)
- created_at, updated_at (TIMESTAMPTZ, default NOW())

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User organizes Events | 1:N | N:1 | An organizer can create many events, but an event has only one organizer. |
| User makes Bookings | 1:N | N:1 | A user can book many times, but one booking is made by one user. |
| Event receives Bookings | 1:N | N:1 | An event can be booked many times, but one booking is for one event. |
| Users and Events (attendance) | M:N | M:N | A user can go to many events and an event has many users coming. This works through the bookings table. |

A user is linked to events in two different ways. As an organizer the link is events.organizer_id. As an attendee the link goes through bookings. I kept these two separate.

---

## ERD
[EventHive ERD on drawSQL](https://drawsql.app/teams/shahariarkabir/diagrams/eventhive)

I made the ERD in drawSQL. It has the three tables with data types, primary keys and foreign keys, and the lines show the 1:N relationships. I also added yellow notes on the diagram for the constraints and the business rules, because those cannot be shown on the columns themselves.

---

## queries.sql Explanation

The four queries are in queries.sql in the same order as below. Each one starts with a comment like `-- Query 1`.

---

### Query 1: INNER JOIN
Requirement:
Show every booking with the name of the person who booked and the title of the event, ordered by booking id.

Explanation:
The booking row only has ids (attendee_id and event_id), not names. So I joined bookings with users to get the name and with events to get the title. I used INNER JOIN for both.
No booking gets lost, because a booking cannot exist without a real user and a real event.
I did not put any condition on status, so the cancelled bookings also show up, which is what the task wants.

---

### Query 2: NOT EXISTS
Requirement:
Find the events that have no booking at all.

Explanation:
For each event, the small query inside looks for a booking with the same event id. If it finds nothing, NOT EXISTS is true and the event is shown.
It is tempting to check only confirmed bookings here, but that would be wrong. Event 106 has one cancelled booking, and that still counts as booking history. So I left status out of the inner query.

---

### Query 3: WHERE, AND, ORDER BY
Requirement:
Show tech events that still have seats and start on or after 1 February 2027, 9:00 AM Dhaka time.

Explanation:
I needed three conditions together, so I joined them with AND: the category is tech, available_seats is more than 0, and the date is on or after the cutoff.
I used >= and not >, because Git Workshop starts exactly at the cutoff time and it should be in the result.
Then I sorted by date, and by event id for events that start at the same time.

---

### Query 4: GROUP BY and HAVING
Requirement:
For events with more than two confirmed bookings, show how many confirmed bookings they have, how many tickets were sold and the revenue.

Explanation:
First WHERE removes the cancelled bookings, so they never get counted.
Then GROUP BY puts the remaining bookings into one group per event. I grouped by event id, so the two "SQL Bootcamp" events stay as two separate rows.
COUNT gives the number of confirmed bookings. SUM gives the tickets sold and the revenue.
After that, HAVING keeps only the events where the count is more than 2. I could not do this part in WHERE, because WHERE runs before the groups exist.
The result is sorted by revenue from highest to lowest. Events 101 and 107 both made 3000, so the smaller id comes first.

---

## Key Features
- Three tables connected with primary keys and foreign keys
- CHECK, UNIQUE, NOT NULL and DEFAULT rules to keep bad data out
- The price is saved with the booking, so old bookings do not change
- Queries use INNER JOIN, NOT EXISTS, WHERE, GROUP BY, HAVING, COUNT and SUM
- I tested all four queries in PostgreSQL with the sample data (5 users, 7 events, 15 bookings) and the output matched

---

## Viva Video
[Watch my viva video on Google Drive](https://drive.google.com/drive/folders/1NrHqxyiV9-ga1r-5heHiDZOXnlQXUp1v?usp=sharing)

One video with all four answers in order: Question 1 (primary keys), Question 2 (foreign keys), Question 3 (WHERE and HAVING), Question 4 (INNER JOIN and LEFT JOIN).

---

## Conclusion
Doing this assignment made the difference between WHERE and HAVING much clearer to me, and also why a booking should keep its own price. Designing the tables first really did make the queries easier to write.
