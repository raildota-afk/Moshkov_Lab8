
CREATE TABLE IF NOT EXISTS Robot (
    RobotID INTEGER PRIMARY KEY,
    Model TEXT NOT NULL,
    SerialNumber TEXT NOT NULL UNIQUE,
    CommissioningDate TEXT NOT NULL,
    Status INTEGER NOT NULL CHECK(Status IN (0,1)),
    PowerType TEXT NOT NULL,
    MaxLoad REAL NOT NULL CHECK(MaxLoad > 0),
    MaxSpeed REAL NOT NULL CHECK(MaxSpeed > 0),
    BatteryWh REAL NOT NULL CHECK(BatteryWh > 0)
);

CREATE TABLE IF NOT EXISTS Route (
    RouteID INTEGER PRIMARY KEY,
    RouteName TEXT NOT NULL UNIQUE,
    StartPoint TEXT NOT NULL,
    EndPoint TEXT NOT NULL,
    RouteLength REAL NOT NULL CHECK(RouteLength > 0),
    RouteComplexity INTEGER NOT NULL
        CHECK(RouteComplexity BETWEEN 1 AND 5)
);

CREATE TABLE IF NOT EXISTS Location (
    LocationID INTEGER PRIMARY KEY,
    RouteID INTEGER NOT NULL,
    CoordinateX REAL NOT NULL,
    CoordinateY REAL NOT NULL,
    Zone TEXT NOT NULL,
    SurfaceType TEXT NOT NULL,
    Obstacles TEXT NOT NULL,
    UNIQUE(LocationID, RouteID),
    FOREIGN KEY(RouteID) REFERENCES Route(RouteID)
);

CREATE TABLE IF NOT EXISTS Operator (
    OperatorID INTEGER PRIMARY KEY,
    OperatorName TEXT NOT NULL,
    Qualification TEXT NOT NULL,
    AccessLevel INTEGER NOT NULL
        CHECK(AccessLevel BETWEEN 1 AND 5)
);

CREATE TABLE IF NOT EXISTS Task (
    TaskID INTEGER PRIMARY KEY,
    TaskDescription TEXT NOT NULL,
    Priority INTEGER NOT NULL
        CHECK(Priority BETWEEN 1 AND 5),
    Deadline TEXT NOT NULL,
    Status TEXT NOT NULL
        CHECK(Status IN (
            'planned', 'active', 'completed'
        ))
);

CREATE TABLE IF NOT EXISTS RobotTask (
    RobotID INTEGER NOT NULL,
    TaskID INTEGER NOT NULL,
    PRIMARY KEY(RobotID, TaskID),
    FOREIGN KEY(RobotID) REFERENCES Robot(RobotID),
    FOREIGN KEY(TaskID) REFERENCES Task(TaskID)
);

CREATE TABLE IF NOT EXISTS Sensor (
    SensorID INTEGER PRIMARY KEY,
    RobotID INTEGER NOT NULL,
    SensorType TEXT NOT NULL,
    RobotLocation TEXT NOT NULL,
    MeasurementRange TEXT NOT NULL,
    UNIQUE(SensorID, RobotID),
    FOREIGN KEY(RobotID) REFERENCES Robot(RobotID)
);

CREATE TABLE IF NOT EXISTS Command (
    CommandID INTEGER PRIMARY KEY,
    RobotID INTEGER NOT NULL,
    OperatorID INTEGER NOT NULL,
    TaskID INTEGER NOT NULL,
    RouteID INTEGER NOT NULL,
    LocationID INTEGER NOT NULL,
    CommandType TEXT NOT NULL,
    CommandParams TEXT NOT NULL
        CHECK(json_valid(CommandParams)),
    ExecutionTime TEXT NOT NULL,
    ExecutionStatus TEXT NOT NULL
        CHECK(ExecutionStatus IN (
            'completed', 'failed', 'cancelled'
        )),
    LoadKg REAL NOT NULL CHECK(LoadKg >= 0),
    DurationSeconds REAL NOT NULL
        CHECK(DurationSeconds > 0),
    UNIQUE(CommandID, RobotID),
    UNIQUE(CommandID, RobotID, RouteID),
    FOREIGN KEY(RobotID, TaskID)
        REFERENCES RobotTask(RobotID, TaskID),
    FOREIGN KEY(OperatorID)
        REFERENCES Operator(OperatorID),
    FOREIGN KEY(LocationID, RouteID)
        REFERENCES Location(LocationID, RouteID)
);

CREATE TABLE IF NOT EXISTS Measurement (
    MeasurementID INTEGER PRIMARY KEY,
    SensorID INTEGER NOT NULL,
    RobotID INTEGER NOT NULL,
    CommandID INTEGER NOT NULL UNIQUE,
    MeasurementTime TEXT NOT NULL,
    Value REAL NOT NULL CHECK(Value >= 0),
    Unit TEXT NOT NULL,
    UNIQUE(MeasurementID, CommandID, RobotID),
    FOREIGN KEY(SensorID, RobotID)
        REFERENCES Sensor(SensorID, RobotID),
    FOREIGN KEY(CommandID, RobotID)
        REFERENCES Command(CommandID, RobotID)
);

CREATE TABLE IF NOT EXISTS EnergyConsumption (
    RecordID INTEGER PRIMARY KEY,
    CommandID INTEGER NOT NULL UNIQUE,
    RobotID INTEGER NOT NULL,
    MeasurementTime TEXT NOT NULL,
    ChargeLevel REAL NOT NULL
        CHECK(ChargeLevel BETWEEN 0 AND 100),
    EnergyConsumed REAL NOT NULL
        CHECK(EnergyConsumed >= 0),
    RemainingCharge REAL NOT NULL
        CHECK(RemainingCharge BETWEEN 0 AND 100),
    UNIQUE(RecordID, CommandID, RobotID),
    FOREIGN KEY(CommandID, RobotID)
        REFERENCES Command(CommandID, RobotID)
);

CREATE TABLE IF NOT EXISTS Error (
    ErrorID INTEGER PRIMARY KEY,
    CommandID INTEGER NOT NULL,
    RobotID INTEGER NOT NULL,
    ErrorCode TEXT NOT NULL,
    ErrorDescription TEXT NOT NULL,
    OccurrenceTime TEXT NOT NULL,
    ResolutionStatus TEXT NOT NULL
        CHECK(ResolutionStatus IN (
            'open', 'resolved'
        )),
    FOREIGN KEY(CommandID, RobotID)
        REFERENCES Command(CommandID, RobotID)
);

CREATE TABLE IF NOT EXISTS TransferFact (
    TransferID INTEGER PRIMARY KEY,
    CommandID INTEGER NOT NULL UNIQUE,
    RobotID INTEGER NOT NULL,
    RouteID INTEGER NOT NULL,
    MeasurementID INTEGER NOT NULL UNIQUE,
    EnergyRecordID INTEGER NOT NULL UNIQUE,
    TransferDate TEXT NOT NULL,
    ContainerCount INTEGER NOT NULL
        CHECK(ContainerCount > 0),
    FOREIGN KEY(CommandID, RobotID, RouteID)
        REFERENCES Command(CommandID, RobotID, RouteID),
    FOREIGN KEY(MeasurementID, CommandID, RobotID)
        REFERENCES Measurement(
            MeasurementID, CommandID, RobotID
        ),
    FOREIGN KEY(EnergyRecordID, CommandID, RobotID)
        REFERENCES EnergyConsumption(
            RecordID, CommandID, RobotID
        )
);
