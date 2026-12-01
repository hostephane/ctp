-- CTP 4 - Exercise 4: Erasure of customer 10423 (and duplicate account 11233) for DSAR-2026-014
-- Executed in a single transaction with audit logging in governance.erasure_log (NO PII in log).

CREATE SCHEMA IF NOT EXISTS governance;

CREATE TABLE IF NOT EXISTS governance.erasure_log (
    log_id         BIGSERIAL PRIMARY KEY,
    dsar_ref       TEXT NOT NULL,
    target_scope   TEXT NOT NULL,
    target_table   TEXT NOT NULL,
    action_taken   TEXT NOT NULL,
    legal_basis    TEXT NOT NULL,
    rows_affected  INTEGER NOT NULL,
    executed_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    executed_by    TEXT NOT NULL DEFAULT current_user
);

BEGIN;

-- 1. Delete from marketing export
WITH del_mkt AS (
    DELETE FROM raw.marketing_campaign_export
    WHERE lower(trim(email)) = 'camille.rousseau@orange.fr'
    RETURNING 1
)
INSERT INTO governance.erasure_log (dsar_ref, target_scope, target_table, action_taken, legal_basis, rows_affected)
SELECT 'DSAR-2026-014', 'subject_10423_and_11233', 'raw.marketing_campaign_export', 'DELETE',
       'GDPR art. 17(1) & art. 21(2) - erasure and marketing opt-out', count(*)::int
FROM del_mkt;

-- 2. Anonymise / redact PII in support tickets for 10423 / 11233 (keep non-PII ticket metadata & accounting/service context)
WITH upd_tickets AS (
    UPDATE raw.support_tickets
    SET message = regexp_replace(
                    regexp_replace(
                      regexp_replace(
                        regexp_replace(message, 'camille\.rousseau@orange\.fr', '[EMAIL_REDACTED]', 'gi'),
                        '\+33\s*6(\s*\d{2}){4}', '[PHONE_REDACTED]', 'g'
                      ),
                      '14\s+rue\s+Paul\s+Bert,\s*69003\s+Lyon', '[ADDRESS_REDACTED]', 'gi'
                    ),
                    '(^|[^[:alnum:]_])Camille(?:\s+Rousseau)?([^[:alnum:]_]|$)', '\1[PERSON_REDACTED]\2', 'gi'
                  ),
        agent_notes = CASE
                        WHEN agent_notes IS NULL OR btrim(agent_notes) = '' THEN agent_notes
                        ELSE regexp_replace(
                               agent_notes,
                               '(^|[^[:alnum:]_])\d{4}-\d{2}-\d{2}([^[:alnum:]_]|$)',
                               '\1[DATE_REDACTED]\2',
                               'g'
                             )
                      END
    WHERE customer_id IN ('10423', '11233')
    RETURNING 1
)
INSERT INTO governance.erasure_log (dsar_ref, target_scope, target_table, action_taken, legal_basis, rows_affected)
SELECT 'DSAR-2026-014', 'subject_10423_and_11233', 'raw.support_tickets', 'ANONYMISE',
       'GDPR art. 17(1) - PII redacted from free text; service record retained', count(*)::int
FROM upd_tickets;

-- 3. Delete customer profiles from raw.customers
WITH del_raw_cust AS (
    DELETE FROM raw.customers
    WHERE customer_id IN ('10423', '11233')
    RETURNING 1
)
INSERT INTO governance.erasure_log (dsar_ref, target_scope, target_table, action_taken, legal_basis, rows_affected)
SELECT 'DSAR-2026-014', 'subject_10423_and_11233', 'raw.customers', 'DELETE',
       'GDPR art. 17(1) - direct customer profile erased', count(*)::int
FROM del_raw_cust;

-- 4. Delete customer rows from analytics.customers (if present)
DO $$
BEGIN
    IF to_regclass('analytics.customers') IS NOT NULL THEN
        WITH del_ana_cust AS (
            DELETE FROM analytics.customers
            WHERE customer_id IN (10423, 11233)
            RETURNING 1
        )
        INSERT INTO governance.erasure_log (dsar_ref, target_scope, target_table, action_taken, legal_basis, rows_affected)
        SELECT 'DSAR-2026-014', 'subject_10423_and_11233', 'analytics.customers', 'DELETE',
               'GDPR art. 17(1) - downstream analytics customer record removed', count(*)::int
        FROM del_ana_cust;
    END IF;
END $$;

-- 5. Log intentional retention of orders and payments (10-year accounting/invoice obligation)
INSERT INTO governance.erasure_log (dsar_ref, target_scope, target_table, action_taken, legal_basis, rows_affected)
SELECT 'DSAR-2026-014', 'subject_10423_and_11233', 'raw.orders', 'KEEP',
       'GDPR art. 17(3)(b) & French Commercial Code art. L123-22 (10-year retention)',
       (SELECT count(*)::int FROM raw.orders WHERE customer_id IN ('10423', '11233'));

INSERT INTO governance.erasure_log (dsar_ref, target_scope, target_table, action_taken, legal_basis, rows_affected)
SELECT 'DSAR-2026-014', 'subject_10423_and_11233', 'raw.payments', 'KEEP',
       'GDPR art. 17(3)(b) & French Commercial Code art. L123-22 (10-year retention)',
       (SELECT count(*)::int FROM raw.payments p JOIN raw.orders o ON p.order_id = o.order_id WHERE o.customer_id IN ('10423', '11233'));

COMMIT;

SELECT * FROM governance.erasure_log WHERE dsar_ref = 'DSAR-2026-014' ORDER BY log_id;