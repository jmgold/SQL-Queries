SELECT
b.publish_year,
s.content AS "260",
CASE
        -- valid 4-digit year
	    WHEN b.publish_year BETWEEN 1000 AND 2099 THEN b.publish_year
        -- possible corrupted YYYYMMDD → try first 2 digits as year
		WHEN b.publish_year BETWEEN 10000000 AND 99999999 THEN LEFT(b.publish_year::TEXT, 4)::INTEGER
        -- possible truncated YYMM like 2603 → interpret as 2026
		WHEN b.publish_year BETWEEN 0 AND 9999 AND LENGTH(b.publish_year::text) = 4
		  THEN 2000 + LEFT(b.publish_year::text, 2)::INTEGER
		ELSE NULL
	  END AS publication_year_fixed

FROM sierra_view.bib_record_property b
JOIN sierra_view.phrase_entry p
  ON b.bib_record_id = p.record_id
  AND p.index_tag = 'o'
JOIN sierra_view.subfield s
  ON b.bib_record_id = s.record_id
  AND s.field_type_code = 'p'
  AND s.tag = 'c'

WHERE p.index_entry ~ '^in'
LIMIT 100