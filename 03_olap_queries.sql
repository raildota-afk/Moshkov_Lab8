-- Аналитическое представление


CREATE VIEW IF NOT EXISTS v_agv_facts AS
SELECT
    t.TransferID,
    t.TransferDate,
    r.RobotID,
    r.Model,
    rt.RouteID,
    rt.RouteName,
    t.ContainerCount,
    c.LoadKg,
    c.DurationSeconds,
    e.EnergyConsumed,
    m.Value AS SensorLoadKg,
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM Error er
            WHERE er.CommandID = t.CommandID
        ) THEN 1
        ELSE 0
    END AS HasError
FROM TransferFact t
JOIN Command c
    ON t.CommandID = c.CommandID
JOIN Robot r
    ON t.RobotID = r.RobotID
JOIN Route rt
    ON t.RouteID = rt.RouteID
JOIN EnergyConsumption e
    ON t.EnergyRecordID = e.RecordID
JOIN Measurement m
    ON t.MeasurementID = m.MeasurementID;


-- Анализ по роботам


SELECT
    Model AS "Модель робота",
    COUNT(*) AS "Перевозок",
    SUM(ContainerCount) AS "Контейнеров",
    ROUND(SUM(DurationSeconds), 2)
        AS "Время (с)",
    ROUND(AVG(DurationSeconds), 2)
        AS "Среднее время (с)",
    ROUND(SUM(EnergyConsumed), 3)
        AS "Энергия (Вт·ч)",
    SUM(HasError) AS "Задержек"
FROM v_agv_facts
GROUP BY Model
ORDER BY Model;


-- Анализ по маршрутам


SELECT
    RouteName AS "Маршрут",
    COUNT(*) AS "Перевозок",
    SUM(ContainerCount) AS "Контейнеров",
    ROUND(SUM(DurationSeconds), 2)
        AS "Время (с)",
    ROUND(AVG(DurationSeconds), 2)
        AS "Среднее время (с)",
    ROUND(SUM(EnergyConsumed), 3)
        AS "Энергия (Вт·ч)",
    SUM(HasError) AS "Задержек"
FROM v_agv_facts
GROUP BY RouteID, RouteName
ORDER BY RouteID;


-- Анализ по дням


SELECT
    TransferDate AS "Дата",
    COUNT(*) AS "Перевозок",
    SUM(ContainerCount) AS "Контейнеров",
    ROUND(SUM(DurationSeconds), 2)
        AS "Время (с)",
    ROUND(SUM(EnergyConsumed), 3)
        AS "Энергия (Вт·ч)",
    SUM(HasError) AS "Задержек"
FROM v_agv_facts
GROUP BY TransferDate
ORDER BY TransferDate;


-- Подробная OLAP-агрегация


SELECT
    Model,
    TransferDate,
    RouteName,
    COUNT(*) AS Transfers,
    SUM(ContainerCount) AS Containers,
    SUM(DurationSeconds) AS TotalSeconds,
    SUM(EnergyConsumed) AS TotalEnergyWh,
    SUM(HasError) AS Errors
FROM v_agv_facts
GROUP BY
    Model,
    TransferDate,
    RouteName
ORDER BY
    Model,
    TransferDate,
    RouteName;
