
CREATE TABLE IF NOT EXISTS DimRobot (
    RobotID INTEGER PRIMARY KEY,
    Model TEXT NOT NULL,
    FOREIGN KEY (RobotID) REFERENCES Robot(RobotID)
);

CREATE TABLE IF NOT EXISTS DimRoute (
    RouteID INTEGER PRIMARY KEY,
    RouteName TEXT NOT NULL,
    FOREIGN KEY (RouteID) REFERENCES Route(RouteID)
);

CREATE TABLE IF NOT EXISTS DimDate (
    DateID TEXT PRIMARY KEY
);

CREATE TABLE IF NOT EXISTS FactAGV (
    TransferID INTEGER PRIMARY KEY,
    RobotID INTEGER NOT NULL,
    RouteID INTEGER NOT NULL,
    DateID TEXT NOT NULL,
    ContainerCount INTEGER NOT NULL,
    DurationSeconds REAL NOT NULL,
    EnergyWh REAL NOT NULL,
    HasError INTEGER NOT NULL CHECK(HasError IN (0, 1)),
    FOREIGN KEY (TransferID)
        REFERENCES TransferFact(TransferID),
    FOREIGN KEY (RobotID)
        REFERENCES DimRobot(RobotID),
    FOREIGN KEY (RouteID)
        REFERENCES DimRoute(RouteID),
    FOREIGN KEY (DateID)
        REFERENCES DimDate(DateID)
);

INSERT OR IGNORE INTO DimRobot
SELECT RobotID, Model FROM Robot;

INSERT OR IGNORE INTO DimRoute
SELECT RouteID, RouteName FROM Route;

INSERT OR IGNORE INTO DimDate
SELECT DISTINCT TransferDate FROM TransferFact;

INSERT OR IGNORE INTO FactAGV (
    TransferID, RobotID, RouteID, DateID,
    ContainerCount, DurationSeconds,
    EnergyWh, HasError
)
SELECT
    TransferID, RobotID, RouteID, TransferDate,
    ContainerCount, DurationSeconds,
    EnergyConsumed, HasError
FROM v_agv_facts;

CREATE INDEX IF NOT EXISTS idx_factagv_date
ON FactAGV(DateID);

CREATE INDEX IF NOT EXISTS idx_factagv_robot_route
ON FactAGV(RobotID, RouteID);


-- ROLAP-группировка


SELECT
    r.Model AS "Робот",
    d.DateID AS "Дата",
    rt.RouteName AS "Маршрут",
    COUNT(*) AS "Перевозок",
    SUM(f.ContainerCount) AS "Контейнеров",
    SUM(f.DurationSeconds) AS "Время (с)",
    ROUND(SUM(f.EnergyWh), 3) AS "Энергия (Вт·ч)",
    SUM(f.HasError) AS "Задержек"
FROM FactAGV f
JOIN DimRobot r ON f.RobotID = r.RobotID
JOIN DimRoute rt ON f.RouteID = rt.RouteID
JOIN DimDate d ON f.DateID = d.DateID
GROUP BY r.Model, d.DateID, rt.RouteName
ORDER BY r.Model, d.DateID, rt.RouteName;


-- Roll-up


SELECT
    r.Model AS "Робот",
    rt.RouteName AS "Маршрут",
    COUNT(*) AS "Перевозок",
    SUM(f.DurationSeconds) AS "Время (с)",
    ROUND(SUM(f.EnergyWh), 3) AS "Энергия (Вт·ч)"
FROM FactAGV f
JOIN DimRobot r ON f.RobotID = r.RobotID
JOIN DimRoute rt ON f.RouteID = rt.RouteID
GROUP BY r.Model, rt.RouteName
ORDER BY r.Model, rt.RouteName;


-- Slice


SELECT
    r.Model AS "Робот",
    rt.RouteName AS "Маршрут",
    COUNT(*) AS "Перевозок",
    SUM(f.DurationSeconds) AS "Время (с)"
FROM FactAGV f
JOIN DimRobot r ON f.RobotID = r.RobotID
JOIN DimRoute rt ON f.RouteID = rt.RouteID
WHERE f.DateID = '2026-12-01'
GROUP BY r.Model, rt.RouteName
ORDER BY r.Model, rt.RouteName;


-- Dice


SELECT
    r.Model AS "Робот",
    f.DateID AS "Дата",
    rt.RouteName AS "Маршрут",
    COUNT(*) AS "Перевозок",
    SUM(f.DurationSeconds) AS "Время (с)"
FROM FactAGV f
JOIN DimRobot r ON f.RobotID = r.RobotID
JOIN DimRoute rt ON f.RouteID = rt.RouteID
WHERE f.DateID BETWEEN '2026-12-07' AND '2026-12-08'
  AND r.Model IN ('AGV-120', 'AGV-150')
  AND rt.RouteName IN ('ТПА → ОТК', 'ТПА → Упаковка')
GROUP BY r.Model, f.DateID, rt.RouteName
ORDER BY r.Model, f.DateID, rt.RouteName;


-- Drill-down


SELECT
    f.TransferID AS "№ перевозки",
    r.Model AS "Робот",
    rt.RouteName AS "Маршрут",
    f.DateID AS "Дата",
    f.ContainerCount AS "Контейнеров",
    f.DurationSeconds AS "Время (с)",
    f.EnergyWh AS "Энергия (Вт·ч)"
FROM FactAGV f
JOIN DimRobot r ON f.RobotID = r.RobotID
JOIN DimRoute rt ON f.RouteID = rt.RouteID
WHERE r.Model = 'AGV-120'
  AND f.DateID = '2026-12-01'
  AND rt.RouteName = 'ТПА → ОТК'
ORDER BY f.TransferID;
