WITH bib_list AS (
  SELECT 
    l.bib_record_id

  FROM sierra_view.item_record i
  JOIN sierra_view.record_metadata rmi
    ON i.id = rmi.id
  JOIN sierra_view.bib_record_item_record_link l
    ON i.id = l.item_record_id
  
  WHERE i.location_code ~ '^nee[a-z]n'
    AND i.icode1 NOT IN ('160','166')

  GROUP BY 1
  HAVING MIN(DATE_TRUNC('MONTH', rmi.creation_date_gmt)) = (DATE_TRUNC('MONTH',CURRENT_DATE) - INTERVAL '6 months')
)

SELECT
  rmi.record_type_code||rmi.record_num||
    COALESCE(
      CAST(
        NULLIF(
          (
            ( rmi.record_num % 10 ) * 2 +
            ( rmi.record_num / 10 % 10 ) * 3 +
            ( rmi.record_num / 100 % 10 ) * 4 +
            ( rmi.record_num / 1000 % 10 ) * 5 +
            ( rmi.record_num / 10000 % 10 ) * 6 +
            ( rmi.record_num / 100000 % 10 ) * 7 +
            ( rmi.record_num / 1000000 % 10 ) * 8 +
            ( rmi.record_num / 10000000 ) * 9
           ) % 11,
         10)
      AS CHAR(1)
    ),
  'x') AS item_number,
  ip.barcode,
  TRIM(REPLACE(ip.call_number,'|a','')) AS call_number,
  bp.best_title AS title,
  bp.best_author AS author,
  rmi.creation_date_gmt::DATE AS created_date,
  CASE
  	  WHEN o.id IS NOT NULL THEN 'CHECKED OUT'
	  ELSE st.name
  END AS item_status,
  rmi.record_num AS item_id,
  i.location_code
  
  

FROM bib_list b
JOIN sierra_view.bib_record_item_record_link l
  ON b.bib_record_id = l.bib_record_id
JOIN sierra_view.item_record i
  ON l.item_record_id = i.id
JOIN sierra_view.record_metadata rmi
  ON i.id = rmi.id
JOIN sierra_view.item_record_property ip
  ON i.id = ip.item_record_id
JOIN sierra_view.item_status_property_myuser st
  ON i.item_status_code = st.code
JOIN sierra_view.bib_record_property bp
  ON l.bib_record_id = bp.bib_record_id
LEFT JOIN sierra_view.checkout o
  ON i.id = o.item_record_id

WHERE i.location_code ~ '^nee[a-z]n'
  AND i.icode1 NOT IN ('160','166')
  AND DATE_TRUNC('MONTH', rmi.creation_date_gmt) >= (DATE_TRUNC('MONTH',CURRENT_DATE) - INTERVAL '6 months') 


