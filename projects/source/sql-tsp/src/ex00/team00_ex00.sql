CREATE TABLE graph (
    point1 VARCHAR NOT NULL,
    point2 VARCHAR NOT NULL,
    cost INTEGER NOT NULL
);

INSERT INTO graph (point1, point2, cost)
VALUES
    ('a', 'b', 10),
    ('b', 'a', 10),
    ('a', 'c', 15),
    ('c', 'a', 15),
    ('a', 'd', 20),
    ('d', 'a', 20),
    ('b', 'c', 35),
    ('c', 'b', 35),
    ('b', 'd', 25),
    ('d', 'b', 25),
    ('c', 'd', 30),
    ('d', 'c', 30);

WITH RECURSIVE tours AS (
    SELECT
        point1 AS last_point,
        point2,
        cost AS total_cost,
        ARRAY[point1, point2]::VARCHAR[] AS tour
    FROM graph
    WHERE point1 = 'a'

    UNION ALL

    SELECT
        g.point1 AS last_point,
        g.point2,
        t.total_cost + g.cost,
        t.tour || g.point2
    FROM tours AS t
    JOIN graph AS g ON g.point1 = t.point2
    WHERE g.point2 <> ALL(t.tour)
), complete_tours AS (
    SELECT
        total_cost + finish.cost AS total_cost,
        tour || finish.point2 AS tour
    FROM tours
    JOIN graph AS finish
        ON finish.point1 = tours.point2
       AND finish.point2 = 'a'
    WHERE cardinality(tours.tour) = 4
)
SELECT total_cost, tour
FROM complete_tours
WHERE total_cost = (SELECT MIN(total_cost) FROM complete_tours)
ORDER BY total_cost, tour;
