/*
Jeremy Goldstein
Minuteman Library Network

Provides comparative metrics for libraries in our network to help identify similar institutions
Libraries may be grouped into Quantiles by a choice of metric.

*/

--pulls together item based metrics by owning location
WITH item_data AS (
  SELECT
    SUBSTRING(i.location_code,1,2) AS item_location,
    COUNT(i.id) AS total_items,
    COUNT(i.id) FILTER(WHERE SUBSTRING(i.location_code,4,1) = 'y' OR i.itype_code_num BETWEEN '100' AND '133') AS total_ya_items,
    COUNT(i.id) FILTER(WHERE (SUBSTRING(i.location_code,4,1) = 'j' OR i.itype_code_num BETWEEN '150' AND '189') AND i.itype_code_num NOT BETWEEN '100' AND '133') AS total_childrens_items,
    COUNT(i.id) FILTER(WHERE SUBSTRING(i.location_code,4,1) !~ 'y|j' AND i.itype_code_num NOT BETWEEN '100' AND '189') AS total_adult_items,
    COUNT(i.id) FILTER(WHERE rm.creation_date_gmt >= CURRENT_DATE - INTERVAL '1 year') AS total_new_items,
    SUM(i.year_to_date_checkout_total) AS ytd_checkout_total,
    COALESCE(SUM(i.year_to_date_checkout_total) FILTER(WHERE SUBSTRING(i.location_code,4,1) = 'y' OR i.itype_code_num BETWEEN '100' AND '133'),0) AS ytd_ya_checkout_total,
    COALESCE(SUM(i.year_to_date_checkout_total) FILTER(WHERE (SUBSTRING(i.location_code,4,1) = 'j' OR i.itype_code_num BETWEEN '150' AND '189') AND i.itype_code_num NOT BETWEEN '100' AND '133'),0) AS ytd_childrens_checkout_total,
    SUM(i.year_to_date_checkout_total) FILTER(WHERE SUBSTRING(i.location_code,4,1) !~ 'y|j' AND i.itype_code_num NOT BETWEEN '100' AND '189') AS ytd_adult_checkout_total
    
  FROM sierra_view.item_record i
  JOIN sierra_view.record_metadata rm
    ON i.id = rm.id
  
  GROUP BY 1
),

--Pulls together patron based metrics by the branch associated with a patron's ptype
patron_data AS (
  SELECT
    SUBSTRING(l.code,1,2) AS patron_branch,
    COUNT(p.id) AS total_patrons,
    COUNT(p.id) FILTER(WHERE rmp.creation_date_gmt >= CURRENT_DATE - INTERVAL '1 year') AS total_new_patrons,
    COUNT(p.id) FILTER(WHERE p.activity_gmt >= CURRENT_DATE - INTERVAL '1 year') AS total_active_patrons,
    ROUND(100.0 * CAST(COUNT(p.id) FILTER(WHERE p.activity_gmt >= CURRENT_DATE - INTERVAL '1 year') AS NUMERIC(12,2)) / CAST(COUNT(p.id) AS NUMERIC(12,2)),4) AS pct_active_patrons
  
  FROM sierra_view.patron_record p
  JOIN sierra_view.ptype_property_myuser pt
    ON p.ptype_code = pt.value
  --location join accounts for colleges in Minuteman with differing location and ptype naming conventions from publics  
  LEFT JOIN sierra_view.location_myuser l
    ON UPPER(REGEXP_REPLACE(REGEXP_REPLACE(pt.name,'Fram State|Fram. State','Framingham STATE'),' (eCard|Exempt|Faculty|Student|Teacher|Homebound|CrossReg Student)','')) = REGEXP_REPLACE(l.name,' (COLLEGE|UNIVERSITY)','')
  JOIN sierra_view.record_metadata rmp
    ON p.id = rmp.id
    
  GROUP BY 1
),

--Creates a table of each municipalities estimated population, filled in from the Census Bureau's ACS 5 year estimates
population_data (location, estimated_population) AS (
  VALUES
    ('ACTON',24155),
    ('ARLINGTON',46350),
    ('ASHLAND',18873),
    ('BEDFORD',14727),
    ('BELMONT',27175),
    ('BROOKLINE',63266),
    ('CAMBRIDGE',118796),
    ('CONCORD',18223),
    ('DEDHAM',25237),
    ('DOVER',5930),
    ('FRAMINGHAM',72399),
    ('FRANKLIN',33154),
    ('HOLLISTON',15094),
    ('LEXINGTON',34295),
    ('LINCOLN',6948),
    ('MAYNARD',10712),
    ('MEDFIELD',13068),
    ('MEDFORD',59354),
    ('MEDWAY',13436),
    ('MILLIS',8888),
    ('NATICK',36873),
    ('NEEDHAM',32459),
    ('NEWTON',89044),
    ('NORWOOD',31542),
    ('SHERBORN',4427),
    ('SOMERVILLE',81036),
    ('STOW',7165),
    ('SUDBURY',19270),
    ('WALTHAM',64902),
    ('WATERTOWN',35543),
    ('WAYLAND',13950),
    ('WELLESLEY',30347),
    ('WESTON',11579),
    ('WESTWOOD',16318),
    ('WINCHESTER',23406),
    ('WOBURN',41939)
)

SELECT
  *,
  '' AS "LIBRARY COMPARISON",
  '' AS "https://sic.minlib.net/reports/121"

FROM (
  SELECT
    CASE
      WHEN pop.estimated_population IS NOT NULL THEN
        NTILE({{ntile_number}})
        --ntile_number must be an integer to define the number of location groupings to be created
		    OVER(
		      PARTITION BY pop.estimated_population IS NOT NULL
		      ORDER BY {{ntile_field}}
		      --options are any single selection of the values available as a columns parameter as seen below
		    )
      ELSE 0
    END AS ntile,
	l.name AS location,
	id.total_items,
   id.total_new_items,
   id.total_adult_items,
   id.total_childrens_items,
   id.total_ya_items,
   id.ytd_checkout_total,
   id.ytd_adult_checkout_total,
   id.ytd_childrens_checkout_total,
   id.ytd_ya_checkout_total,
   pd.total_patrons,
   pd.total_new_patrons,
   pd.total_active_patrons,
   pd.pct_active_patrons||'%' AS pct_active_patrons,
   COALESCE(pop.estimated_population,0) AS estimated_population,
   CASE
     WHEN l.code IN ('dea','oln','reg','las','fst') THEN 0::TEST
	  ELSE ROUND(100.0 * CAST(pd.total_patrons AS NUMERIC(12,2)) / CAST(pop.estimated_population AS NUMERIC(12,2)),2)||'%'
   END AS cardholder_pct,
   CASE
     WHEN l.code IN ('dea','oln','reg','las','fst') THEN 0
	  ELSE ROUND(CAST(id.ytd_checkout_total AS NUMERIC(12,2)) / CAST(pop.estimated_population AS NUMERIC(12,2)),2)
   END AS ytd_circ_per_capita

  FROM item_data id
  JOIN sierra_view.location_myuser l
    ON id.item_location = SUBSTRING(l.code,1,2)
    AND l.code ~ '^[a-z]{3}$'
    AND l.code != 'mls'
  LEFT JOIN patron_data pd
    ON id.item_location = pd.patron_branch
  LEFT JOIN population_data pop
    ON l.name = pop.location

  WHERE pd.total_patrons IS NOT NULL
  ORDER BY 1 DESC, {{ntile_field}} DESC
)a