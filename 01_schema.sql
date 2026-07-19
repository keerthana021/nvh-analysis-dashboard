-- =====================================================================
-- NVH Analysis Pipeline — MySQL Schema
-- Migrated from sql/01_schema.sql (SQLite). See docs/mysql_migration_notes.md
-- for the exact differences and why each one was needed.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS nvh_analysis;
USE nvh_analysis;

DROP TABLE IF EXISTS FactComplaint;
DROP TABLE IF EXISTS FactTripTelemetry;
DROP TABLE IF EXISTS DimVehicleModel;
DROP TABLE IF EXISTS DimWeatherCondition;
DROP TABLE IF EXISTS DimDate;
DROP TABLE IF EXISTS stg_vca_raw;
DROP TABLE IF EXISTS stg_nhtsa_raw;
DROP TABLE IF EXISTS stg_ebike_trip_index_raw;

-- ---------------------------------------------------------------------
-- STAGING LAYER
-- ---------------------------------------------------------------------

CREATE TABLE stg_vca_raw (
    manufacturer        VARCHAR(100),
    model                VARCHAR(150),
    variant              VARCHAR(255),
    fuel_type            VARCHAR(50),
    engine_capacity_cc   DECIMAL(10,2),
    noise_level_dba      DECIMAL(6,2),
    co2_gkm              DECIMAL(10,2),
    approval_year        INT
) ENGINE=InnoDB;

CREATE TABLE stg_nhtsa_raw (
    odi_number              VARCHAR(20),
    manufacturer             VARCHAR(150),
    make                     VARCHAR(50),
    model                    VARCHAR(150),
    model_year               INT,
    date_of_incident          VARCHAR(20),
    date_complaint_filed      VARCHAR(20),
    components                TEXT,
    summary                   TEXT,
    crash                     VARCHAR(10),
    fire                      VARCHAR(10),
    number_of_injuries        INT,
    number_of_deaths          INT,
    vin                       VARCHAR(20)
) ENGINE=InnoDB;

CREATE TABLE stg_ebike_trip_index_raw (
    trip_id             INT,
    height_range         VARCHAR(50),
    weight_range         VARCHAR(50),
    duration_s           DECIMAL(10,2),
    distance_km          DECIMAL(10,3),
    avg_speed_kmh        DECIMAL(6,2),
    total_ascent_m       DECIMAL(10,2),
    avg_grade_pct        DECIMAL(6,2),
    start_voltage_v      DECIMAL(6,2),
    end_voltage_v        DECIMAL(6,2),
    energy_pct           DECIMAL(6,2),
    wh_per_km            DECIMAL(10,4),
    assist_level         INT,
    wind_speed_kmh       DECIMAL(6,2),
    wind_direction       VARCHAR(5),
    weather              VARCHAR(50),
    precipitation_mm     DECIMAL(6,2),
    temperature_c        DECIMAL(5,2),
    trip_date            VARCHAR(20)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- STAR SCHEMA
-- ---------------------------------------------------------------------

CREATE TABLE DimVehicleModel (
    model_key           INT AUTO_INCREMENT PRIMARY KEY,
    manufacturer         VARCHAR(100) NOT NULL,
    model                 VARCHAR(150) NOT NULL,
    vehicle_category      VARCHAR(20) NOT NULL,
    avg_noise_dba          DECIMAL(6,2),
    min_noise_dba          DECIMAL(6,2),
    max_noise_dba          DECIMAL(6,2),
    variant_count           INT,
    UNIQUE KEY uq_model (manufacturer, model, vehicle_category)
) ENGINE=InnoDB;

CREATE TABLE DimWeatherCondition (
    weather_key            INT AUTO_INCREMENT PRIMARY KEY,
    weather_description     VARCHAR(50),
    precipitation_bucket     VARCHAR(20),
    wind_bucket               VARCHAR(20),
    UNIQUE KEY uq_weather (weather_description, precipitation_bucket, wind_bucket)
) ENGINE=InnoDB;

CREATE TABLE DimDate (
    date_key       INT PRIMARY KEY,
    full_date       DATE,
    year             INT,
    quarter           INT,
    month              INT,
    month_name          VARCHAR(15),
    day                   INT,
    day_of_week           VARCHAR(15),
    is_weekend             TINYINT(1)
) ENGINE=InnoDB;

CREATE TABLE FactComplaint (
    complaint_id      VARCHAR(20) PRIMARY KEY,
    model_key          INT,
    date_key             INT,
    component              TEXT,
    summary_text             TEXT,
    is_nvh_related             TINYINT(1) NOT NULL DEFAULT 0,
    crash                        TINYINT(1),
    fire                           TINYINT(1),
    number_of_injuries               INT,
    FOREIGN KEY (model_key) REFERENCES DimVehicleModel(model_key),
    FOREIGN KEY (date_key) REFERENCES DimDate(date_key),
    INDEX idx_model (model_key),
    INDEX idx_date (date_key)
) ENGINE=InnoDB;

CREATE TABLE FactTripTelemetry (
    trip_id           INT PRIMARY KEY,
    model_key           INT,
    date_key               INT,
    weather_key               INT,
    duration_s                  DECIMAL(10,2),
    distance_km                    DECIMAL(10,3),
    avg_speed_kmh                     DECIMAL(6,2),
    avg_grade_pct                        DECIMAL(6,2),
    energy_pct                              DECIMAL(6,2),
    wh_per_km                                  DECIMAL(10,4),
    assist_level                                  INT,
    FOREIGN KEY (model_key) REFERENCES DimVehicleModel(model_key),
    FOREIGN KEY (date_key) REFERENCES DimDate(date_key),
    FOREIGN KEY (weather_key) REFERENCES DimWeatherCondition(weather_key)
) ENGINE=InnoDB;
