/*
Jeremy Goldstein
Minuteman Library Network

Export MARC to DACS archival data from specified records for migration to Archivera
*/

SELECT
  --i.id,
  identifier.index_entry AS identifier,
  bp.best_title AS title,
  bp.best_author AS creator,
  bp.publish_year AS date_expression,
  STRING_AGG(DISTINCT extent.content,' ') AS extent,
  b.language_code AS language,
  repo.content AS repository,
  '' AS abstract,
  STRING_AGG(DISTINCT REPLACE(bio.field_content,'|a',''),'; ') AS administrative_biographical_history,
  STRING_AGG(DISTINCT REPLACE(scope.field_content,'|a',''),'; ') AS scope_and_content,
  STRING_AGG(DISTINCT REPLACE(arrangement.field_content,'|a',''),'; ') AS arrangement,
  STRING_AGG(DISTINCT REPLACE(subject.field_content,'|a',''),'; ') AS subject_access_terms,
  STRING_AGG(DISTINCT REPLACE(name.field_content,'|a',''),'; ') AS name_access_terms,
  '' AS genre_form_access_terms,
  STRING_AGG(DISTINCT REPLACE(acq.field_content,'|a',''),'; ') AS immediate_source_of_acquisition,
  STRING_AGG(DISTINCT REPLACE(proc.field_content,'|a',''),'; ') AS processing_information,
  STRING_AGG(DISTINCT REPLACE(access.field_content,'|a',''),'; ') AS conditions_governing_access,
  STRING_AGG(DISTINCT REPLACE(reproduction.field_content,'|a',''),'; ') AS conditions_governing_reproduction_use,
  STRING_AGG(DISTINCT REPLACE(citation.field_content,'|a',''),'; ') AS preferred_citation,
  STRING_AGG(DISTINCT REPLACE(related.field_content,'|a',''),'; ') AS related_materials
  
  
FROM sierra_view.item_record i
JOIN sierra_view.item_record_property ip
  ON i.id = ip.item_record_id
JOIN sierra_view.bib_record_item_record_link l
  ON i.id = l.item_record_id
JOIN sierra_view.bib_record_property bp
  ON l.bib_record_id = bp.bib_record_id
JOIN sierra_view.bib_record b
  ON bp.bib_record_id = b.id
LEFT JOIN sierra_view.phrase_entry identifier
  ON l.bib_record_id = identifier.record_id
  AND identifier.index_tag = 'o'
LEFT JOIN sierra_view.subfield extent
  ON l.bib_record_id = extent.record_id
  AND extent.marc_tag = '300'
  AND extent.tag = 'a'
LEFT JOIN sierra_view.subfield repo
  ON l.bib_record_id = repo.record_id
  AND repo.marc_tag = '040'
  AND repo.tag = 'a'
LEFT JOIN sierra_view.varfield bio
  ON l.bib_record_id = bio.record_id
  AND bio.marc_tag = '545'
LEFT JOIN sierra_view.varfield scope
  ON l.bib_record_id = scope.record_id
  AND scope.marc_tag = '520'
LEFT JOIN sierra_view.varfield arrangement
  ON l.bib_record_id = arrangement.record_id
  AND arrangement.marc_tag = '351'
LEFT JOIN sierra_view.varfield subject
  ON l.bib_record_id = subject.record_id
  AND subject.varfield_type_code = 'd'
LEFT JOIN sierra_view.varfield name
  ON l.bib_record_id = name.record_id
  AND name.varfield_type_code IN ('a','b')
LEFT JOIN sierra_view.varfield acq
  ON l.bib_record_id = acq.record_id
  AND acq.marc_tag = '541'
LEFT JOIN sierra_view.varfield proc
  ON l.bib_record_id = proc.record_id
  AND proc.marc_tag = '583'
LEFT JOIN sierra_view.varfield access
  ON l.bib_record_id = access.record_id
  AND access.marc_tag = '506'
LEFT JOIN sierra_view.varfield reproduction
  ON l.bib_record_id = reproduction.record_id
  AND reproduction.marc_tag = '540'
LEFT JOIN sierra_view.varfield citation
  ON l.bib_record_id = citation.record_id
  AND citation.marc_tag = '524'
LEFT JOIN sierra_view.varfield related
  ON l.bib_record_id = related.record_id
  AND related.marc_tag IN ('530','533','535','544')

WHERE i.location_code ~ '^co'
  AND REPLACE(LOWER(ip.call_number),'|a','') ~ 'spec coll vault'
  AND bp.material_code IN ('p','t')

GROUP BY 1,2,3,4,6,7,8,14