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
), tour_limits AS (
    SELECT MIN(total_cost) AS min_cost, MAX(total_cost) AS max_cost
    FROM complete_tours
)
SELECT total_cost, tour
FROM complete_tours
CROSS JOIN tour_limits
WHERE total_cost IN (min_cost, max_cost)
ORDER BY total_cost, tour;
