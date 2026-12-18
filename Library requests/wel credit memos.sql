/*
Jeremy Goldstein
Minuteman Library Network
Matches up credit memos with the invoices they are crediting for Wellesley
*/

WITH credit AS (
  SELECT 
    i.invoice_date_gmt::DATE AS credit_invoice_date,
    i.invoice_number_text AS credit_invoice_number,
    i.grand_total_amt::MONEY AS credit_amt,
    TRIM(SPLIT_PART(lower(il.note),'credit ','2')) AS original_invoice,
    rm.record_type_code||rm.record_num||'a' AS credit_record_number

  FROM sierra_view.invoice_record i 
  JOIN sierra_view.invoice_record_line il
    ON i.id = il.invoice_record_id
  JOIN sierra_view.record_metadata rm
    ON i.id = rm.id
  
  WHERE i.accounting_unit_code_num = '35'
    AND LOWER(il.note) ~ '^credit\s?\d'
    AND i.invoice_date_gmt >= '2026-07-01'
)

SELECT
  i.invoice_number_text AS invoice_number,
  rm.record_type_code||rm.record_num||'a' AS invoice_record_number,
  i.grand_total_amt::MONEY AS invoice_total,
  i.invoice_date_gmt::DATE AS invoice_date,
  c.credit_invoice_number,
  c.credit_record_number,
  c.credit_amt,
  c.credit_invoice_date
  
FROM sierra_view.invoice_record i
JOIN credit c
  ON i.invoice_number_text = c.original_invoice
JOIN sierra_view.record_metadata rm
  ON i.id = rm.id
  
WHERE i.accounting_unit_code_num = '35'