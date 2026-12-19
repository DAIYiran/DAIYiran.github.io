-- 01_create_tables.sql
-- LSGI3245 Final Project - create the three core tables (HK_Admin, census, Facilities)
-- Re-runnable: drops and recreates everything except hk_admin_raw (the imported shapefile).

CREATE EXTENSION IF NOT EXISTS postgis;

DROP VIEW  IF EXISTS facility_district CASCADE;
DROP TABLE IF EXISTS facilities CASCADE;
DROP TABLE IF EXISTS facilities_raw CASCADE;
DROP TABLE IF EXISTS census CASCADE;
DROP TABLE IF EXISTS hk_admin CASCADE;

-- 18 District Council districts (from the teacher's shapefile)
CREATE TABLE hk_admin (
    district_name VARCHAR(30) PRIMARY KEY,          -- e.g. 'CENTRAL AND WESTERN', 'SHA TIN'
    district_name_tc VARCHAR(12),                   -- Chinese name kept for map labels only
    geom geometry(MultiPolygon, 4326) NOT NULL
);

-- 2016 Population By-census by district (no geometry column, as required)
CREATE TABLE census (
    district_name VARCHAR(30) PRIMARY KEY
        REFERENCES hk_admin(district_name) ON UPDATE CASCADE,
    population INTEGER NOT NULL CHECK (population > 0),
    pct NUMERIC(5,2) NOT NULL                       -- % of HK land population
);

-- All 8 types of sports / outdoor facilities in one table
CREATE TABLE facilities (
    id INTEGER PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    facility_type VARCHAR(30) NOT NULL CHECK (facility_type IN (
        'Badminton Court','Basketball Court','Tennis Court','Country Park',
        'Fitness Room','Park','Sports Ground','Swimming Pool')),
    address VARCHAR(300),
    geom geometry(Point, 4326) NOT NULL
);

-- Staging copy of the cleaned CSV (keeps the source district text for QA only)
CREATE TABLE facilities_raw (
    id INTEGER PRIMARY KEY,
    name TEXT, facility_type TEXT, district TEXT, address TEXT,
    lon DOUBLE PRECISION, lat DOUBLE PRECISION
);

CREATE INDEX hk_admin_geom_gix   ON hk_admin   USING GIST (geom);
CREATE INDEX facilities_geom_gix ON facilities USING GIST (geom);
CREATE INDEX facilities_type_idx ON facilities (facility_type);
