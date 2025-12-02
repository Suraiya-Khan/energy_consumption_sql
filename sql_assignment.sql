create database Energy_consumption;
use Energy_consumption;

CREATE TABLE country (
    CID VARCHAR(10) PRIMARY KEY,
    Country VARCHAR(100) UNIQUE

);

SELECT * FROM COUNTRY;
-- 1. emission
CREATE TABLE emission_3 (
    country VARCHAR(100),
    energy_type VARCHAR(50),
    year INT,
    emission INT,
    per_capita_emission DOUBLE,
    FOREIGN KEY (country) REFERENCES country(Country)
);

SELECT * FROM EMISSION_3;

-- 3. population table

CREATE TABLE population (
    countries VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (countries) REFERENCES country(Country)
);

SELECT * FROM POPULATION;

-- 4. production table

CREATE TABLE production (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    production INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);

SELECT * FROM PRODUCTION;

-- 5. gdp_3 table

CREATE TABLE gdp_3 (
    Country VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (Country) REFERENCES country(Country)
);

SELECT * FROM GDP_3;

-- 6. consumption table

CREATE TABLE consumption (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    consumption INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);

select * from consumption;

-- 1. Total emission per country for the most recent year
SELECT country, SUM(emission) AS total_emission
FROM emission_3
WHERE year = (SELECT MAX(year) FROM emission_3)
GROUP BY country
ORDER BY total_emission DESC;

-- 2. Top 5 countries by GDP in the most recent year
SELECT country, Value AS gdp
FROM gdp_3
WHERE year = (SELECT MAX(year) FROM gdp_3)
ORDER BY gdp DESC
LIMIT 5;

-- 3. Compare energy production and consumption by country and year
SELECT p.country,p.year,p.production,c.consumption,(p.production - c.consumption) AS net_energy_balance
FROM production p JOIN consumption c ON p.country = c.country AND p.year = c.year
ORDER BY p.year, p.country;

-- 4. Which energy types contribute most to emissions across all countries
SELECT energy_type, SUM(emission) AS total_emissions
FROM emission_3
GROUP BY energy_type
ORDER BY total_emissions DESC;

-- 5. Global emissions year over year
SELECT year, SUM(emission) AS total_global_emissions
FROM emission_3
GROUP BY year
ORDER BY year ASC;

-- 6. GDP trend for each country
SELECT country, year, Value AS gdp
FROM gdp_3
ORDER BY country, year;

-- 7. Population growth vs total emissions
SELECT 
    p.countries AS country,
    p.year,
    p.Value AS population,
    e.emission AS total_emission
FROM 
    population p
JOIN 
    emission_3 e 
ON 
    p.countries = e.country AND p.year = e.year
ORDER BY 
    p.year, p.countries;


-- 8. Energy consumption trend for major economies
SELECT country, year, consumption
FROM consumption
WHERE country IN ('USA', 'China', 'India', 'Germany', 'Japan')
ORDER BY country, year;

-- 9. Average yearly change in emissions per capita
SELECT country,year,per_capita_emission,LAG(per_capita_emission) OVER (PARTITION BY country ORDER BY year) AS previous_year_emission,
    (per_capita_emission - LAG(per_capita_emission) OVER (PARTITION BY country ORDER BY year)) AS yearly_change
FROM emission_3
ORDER BY country, year;

-- 10. Emission-to-GDP ratio by country and year
SELECT e.country,e.year,SUM(e.emission) AS total_emission,g.Value AS gdp,
SUM(e.emission) / g.Value AS emission_to_gdp_ratio
FROM emission_3 e
JOIN gdp_3 g 
ON e.country = g.country AND e.year = g.year
GROUP BY e.country, e.year, g.Value
ORDER BY e.country, e.year;

-- 11. Energy consumption per capita over last decade
SELECT 
    c.country,
    c.year,
    c.consumption,
    p.Value AS population,
    c.consumption / p.Value AS consumption_per_capita
FROM 
    consumption c
JOIN 
    population p 
ON 
    c.country = p.countries AND c.year = p.year
WHERE 
    c.year >= (SELECT MAX(year) FROM consumption) - 10
ORDER BY 
    c.country, c.year;

-- 12. Energy production per capita across countries
SELECT 
    p.country,
    p.year,
    p.production,
    pop.Value AS population,
    ROUND(p.production / pop.Value, 2) AS production_per_capita
FROM 
    production p
JOIN 
    population pop 
ON 
    p.country = pop.countries AND p.year = pop.year
ORDER BY 
    p.country, p.year;

-- 13. Highest energy consumption relative to GDP
SELECT 
    c.country,
    c.year,
    c.consumption,
    g.Value AS gdp,
    ROUND(c.consumption / g.Value, 4) AS consumption_to_gdp_ratio
FROM 
    consumption c
JOIN 
    gdp_3 g 
ON 
    c.country = g.country AND c.year = g.year
WHERE 
    g.Value > 0  -- Avoid division by zero
ORDER BY 
    consumption_to_gdp_ratio DESC;

-- 14. Correlation between GDP growth and energy production growth
WITH gdp_growth AS (
    SELECT 
        country,
        year,
        Value AS gdp,
        LAG(Value) OVER (PARTITION BY country ORDER BY year) AS prev_gdp,
        ROUND((Value - LAG(Value) OVER (PARTITION BY country ORDER BY year)) / LAG(Value) OVER 
        (PARTITION BY country ORDER BY year) * 100, 2) AS gdp_growth_percent
    FROM 
        gdp_3
),
production_growth AS (
    SELECT 
        country,
        year,
        production,
        LAG(production) OVER (PARTITION BY country ORDER BY year) AS prev_production,
        ROUND((production - LAG(production) OVER (PARTITION BY country ORDER BY year)) / LAG(production) OVER (PARTITION BY country ORDER BY year) * 100, 2) AS production_growth_percent
    FROM 
        production
)

SELECT g.country,g.year,g.gdp_growth_percent,p.production_growth_percent
FROM gdp_growth g
JOIN production_growth p 
ON g.country = p.country AND g.year = p.year
WHERE g.gdp_growth_percent IS NOT NULL AND p.production_growth_percent IS NOT NULL
ORDER BY g.country, g.year;

-- 15. Top 10 countries by population and their emissions
WITH latest_year AS (
    SELECT MAX(year) AS max_year FROM population
)

SELECT 
    p.countries AS country,
    p.Value AS population,
    SUM(e.emission) AS total_emission
FROM 
    population p
JOIN 
    emission_3 e 
ON 
    p.countries = e.country AND p.year = e.year
JOIN 
    latest_year y 
ON 
    p.year = y.max_year
GROUP BY 
    p.countries, p.Value
ORDER BY 
    p.Value DESC
LIMIT 10;

-- 16. Countries that reduced per capita emissions most over last decade
WITH recent_year AS (
    SELECT MAX(year) AS max_year FROM emission_3
),
emission_change AS (
    SELECT 
        e1.country,
        e1.per_capita_emission AS recent_emission,
        e2.per_capita_emission AS past_emission,
        e2.per_capita_emission - e1.per_capita_emission AS reduction
    FROM 
        emission_3 e1
    JOIN 
        emission_3 e2 
    ON 
        e1.country = e2.country
    JOIN 
        recent_year r 
    ON 
        e1.year = r.max_year AND e2.year = r.max_year - 10
)

SELECT 
    country,
    recent_emission,
    past_emission,
    reduction
FROM 
    emission_change
WHERE 
    reduction > 0
ORDER BY 
    reduction DESC
LIMIT 10;

-- 17. Global share of emissions by country
SELECT country,
       SUM(emission) / (SELECT SUM(emission) FROM emission_3) * 100 AS emission_share
FROM emission_3
GROUP BY country
ORDER BY emission_share DESC;

-- 18. Global average GDP, emissions, and population by year
SELECT 
    g.year,
    ROUND(AVG(g.Value), 2) AS avg_gdp,
    ROUND(AVG(e.emission), 2) AS avg_emission,
    ROUND(AVG(p.Value), 2) AS avg_population
FROM 
    gdp_3 g
JOIN 
    emission_3 e ON g.country = e.country AND g.year = e.year
JOIN 
    population p ON g.country = p.countries AND g.year = p.year
GROUP BY 
    g.year
ORDER BY 
    g.year;


















