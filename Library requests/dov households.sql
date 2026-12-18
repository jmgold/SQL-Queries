/*
Jeremy Goldstein
Minuteman Library Network

Gathers information on card registration by household in Dover
*/

SELECT
  ROW_NUMBER() OVER (ORDER BY household) AS household_id,
  total_patrons,
  last_active,
  first_registered,
  last_registered,
  total_circ
FROM (  
  SELECT
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REGEXP_REPLACE(REGEXP_REPLACE(LOWER(TRIM(REGEXP_REPLACE(a.addr1||COALESCE(a.addr2,''),'[[:punct:]]','','g'))),'((unit)|(apt))','','g'),'\s{2,}',' '),'street','st'),'drive','dr'),'road','rd'),'lane','ln'),'avenue','ave'),'terrace','ter'),'circle','cir')
      ||INITCAP(a.city)||SUBSTRING(a.postal_code,1,5) AS household,
    COUNT(DISTINCT p.id) AS total_patrons,
    MAX(p.activity_gmt::DATE) AS last_active,
    MIN(rm.creation_date_gmt::DATE) AS first_registered,
    MAX(rm.creation_date_gmt::DATE) AS last_registered,
    SUM(p.checkout_total + p.renewal_total) AS total_circ
  
  FROM sierra_view.patron_record p
  JOIN sierra_view.patron_record_address a
    ON p.id = a.patron_record_id
  JOIN sierra_view.record_metadata rm
    ON p.id = rm.id
  
  WHERE a.patron_record_address_type_id = 1
    AND a.addr1 ~ '^\d'
    AND SUBSTRING(a.postal_code,1,5) = '02030'

  GROUP BY 1
  ORDER BY 1
)inner_query