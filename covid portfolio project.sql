-- select data that will be used

SELECT *
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != ''
ORDER BY 3,4


SELECT Location, date, total_cases, new_cases, total_deaths, population
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != ''
ORDER BY 1,2

-- total cases vs total deaths check

SELECT Location, date, total_cases,  total_deaths, (total_deaths/total_cases)*100 AS death_rate
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != '' AND location LIKE '%Poland%' 
ORDER BY 3,4

-- total cases vs population

SELECT Location, date, total_cases, population, (total_cases/population)*100 AS cases_vs_population
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != ''  AND location like '%Poland%'
ORDER BY 3,4

-- highest infection rate - COUNTRY VS POPULATION

SELECT Location, MAX(total_cases) AS highest_infection, MAX((total_cases/population))*100 AS cases_vs_population
FROM project_portfolio.covid_deaths
WHERE continent is not null
GROUP BY Location, population
ORDER BY cases_vs_population DESC

-- Countries highest death count vs population

SELECT 
  Location, 
  population, 
  MAX(CAST(total_deaths AS UNSIGNED)) AS total_deaths_count
FROM project_portfolio.covid_deaths
WHERE continent IS NULL OR continent = '';
GROUP BY Location, population
ORDER BY total_deaths_count DESC;

-- Details per Continent

SELECT 
continent,
  MAX(CAST(total_deaths AS UNSIGNED)) AS total_deaths_count
FROM project_portfolio.covid_deaths
GROUP BY   continent

SELECT
  continent,
  MAX(CAST(total_deaths AS UNSIGNED)) AS total_deaths_count
FROM project_portfolio.covid_deaths
WHERE location != 'Africa'
  AND continent IS NOT NULL
  AND continent != ''
GROUP BY continent

-- Global results

SELECT
  location,
  MAX(CAST(total_deaths AS UNSIGNED)) AS total_deaths_count
FROM project_portfolio.covid_deaths
WHERE continent is null
OR continent = '' 
GROUP BY location
ORDER BY total_deaths_count desc

SELECT
  CASE
    WHEN continent = 'Asia' OR location = 'Asia' THEN 'Asia'
    ELSE location
  END AS region,
  MAX(CAST(total_deaths AS UNSIGNED)) AS total_deaths_count
FROM project_portfolio.covid_deaths
WHERE continent IS NULL
   OR continent = ''
   OR continent = 'Asia'
   OR location = 'Asia'
GROUP BY region
ORDER BY total_deaths_count DESC

SELECT  
  date,  
  SUM(CAST(total_cases AS UNSIGNED)) AS total_cases,  
  SUM(CAST(total_deaths AS UNSIGNED)) AS total_deaths,  
  (SUM(CAST(total_deaths AS UNSIGNED)) / SUM(CAST(total_cases AS UNSIGNED))) * 100 AS death_rate
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != '' 
GROUP BY date
ORDER BY death_rate DESC;

SELECT  
  date,  
  SUM(CAST(new_cases AS UNSIGNED)) AS new_cases,
 SUM(CAST(total_cases AS UNSIGNED)) AS total_cases,  
  SUM(CAST(new_deaths AS UNSIGNED)) AS new_deaths,
  SUM(new_deaths)/SUM(new_cases)*100 AS Death_Rate
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != '' 
GROUP BY date

SELECT  
   SUM(CAST(new_cases AS UNSIGNED)) AS new_cases,
 SUM(CAST(total_cases AS UNSIGNED)) AS total_cases,  
  SUM(CAST(new_deaths AS UNSIGNED)) AS new_deaths,
  SUM(new_deaths)/SUM(new_cases)*100 AS Death_Rate
FROM project_portfolio.covid_deaths
WHERE continent IS NOT NULL AND continent != '' 

SELECT *
FROM project_portfolio.covid_deaths dea
JOIN project_portfolio.covid_vacc vac
	ON dea.location = vac.location
    AND dea.date = vac.date

-- total population vs vaccination

SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
SUM(CAST(vac.new_vaccinations AS UNSIGNED)) OVER (PARTITION BY dea.location ORDER BY dea.location, dea.date) AS vacc_acc,
(vacc_acc/population)*100 AS vacc_rate
FROM project_portfolio.covid_deaths dea
JOIN project_portfolio.covid_vacc vac
	ON dea.location = vac.location
    AND dea.date = vac.date
    ORDER BY 1,2,3
    
    -- USE CTE

WITH PopvsVac (continent, location, date, population, new_vaccinations, vacc_acc)
AS (
    SELECT 
        dea.continent, 
        dea.location, 
        dea.date, 
        dea.population, 
        vac.new_vaccinations,
        SUM(CAST(vac.new_vaccinations AS UNSIGNED)) OVER (
            PARTITION BY dea.location 
            ORDER BY dea.location, dea.date
        ) AS vacc_acc
    FROM project_portfolio.covid_deaths dea
    JOIN project_portfolio.covid_vacc vac
        ON dea.location = vac.location
        AND dea.date = vac.date
)

SELECT *, (vacc_acc/population)*100 AS vacc_rate
FROM PopvsVac;


-- TEMP TABLE
DROP TABLE IF EXISTS Percent_Pop_Vaccination


CREATE TEMPORARY TABLE Percent_Pop_Vaccination (
    continent VARCHAR(255),
    location VARCHAR(255),
    date DATE,
    population DECIMAL(20,2),
    new_vaccinations DECIMAL(20,2),
    vacc_acc DECIMAL(20,2)
);

-- Step 2: Insert cleaned data
INSERT INTO Percent_Pop_Vaccination
SELECT 
    dea.continent, 
    dea.location, 
    dea.date, 
    dea.population, 
    -- Clean new_vaccinations: convert '' to NULL, then to 0 if needed
    CASE 
        WHEN vac.new_vaccinations = '' THEN NULL
        ELSE CAST(vac.new_vaccinations AS DECIMAL(20,2))
    END AS new_vaccinations,
    
    -- Cumulative sum with cleaned values
    SUM(
        CASE 
            WHEN vac.new_vaccinations = '' THEN NULL
            ELSE CAST(vac.new_vaccinations AS UNSIGNED)
        END
    ) OVER (
        PARTITION BY dea.location 
        ORDER BY dea.location, dea.date
    ) AS vacc_acc

FROM project_portfolio.covid_deaths dea
JOIN project_portfolio.covid_vacc vac
    ON dea.location = vac.location
    AND dea.date = vac.date;

-- Step 3: Query with vaccination rate
SELECT 
    *, 
    ROUND((vacc_acc / population) * 100, 2) AS vacc_rate
FROM Percent_Pop_Vaccination;


-- creating view for data viz

CREATE VIEW Percent_Pop_Vaccination AS
SELECT 
        dea.continent, 
        dea.location, 
        dea.date, 
        dea.population, 
        vac.new_vaccinations,
        SUM(CAST(vac.new_vaccinations AS UNSIGNED)) OVER (
            PARTITION BY dea.location 
            ORDER BY dea.location, dea.date
        ) AS vacc_acc
    FROM project_portfolio.covid_deaths dea
    JOIN project_portfolio.covid_vacc vac
        ON dea.location = vac.location
        AND dea.date = vac.date

