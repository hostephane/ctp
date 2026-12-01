# ShopFast — Data Retention Policy (draft)

**Version:** 0.1 · **Owner:** Data Governance / Privacy Lead · **Approved by DPO on:** 2026-12-01 · **Review:** every 12 months

## 1. Purpose and scope
This policy enforces GDPR Article 5(1)(e) (storage limitation) so personal data is not kept longer than needed for its stated purpose or legal duty. It covers ShopFast PostgreSQL schemas (`raw`, `analytics`, `governance`), marketing exports, support ticket data, derived analytics marts/views, and system backups/logs.

## 2. Retention schedule
| Data category | Example tables | Retention period | Starts from | Legal or business reason | Action at the end (delete / anonymise / archive) |
|---|---|---|---|---|---|
| Customer account | raw.customers | 3 years after last activity or account closure (or immediate erasure upon valid GDPR art. 17 request) | Last customer interaction / account closure (or valid erasure request) | Active service continuity; GDPR art. 5(1)(e) storage limitation & art. 17(1) erasure right | delete |
| Orders & invoices | raw.orders, raw.payments | 10 years | End of the accounting fiscal year of the order/invoice | Legal obligation under French Commercial Code art. L123-22 & tax/accounting rules (GDPR art. 6(1)(c) & art. 17(3)(b)) | anonymise (or archive/delete once legal period & holds end) |
| Support tickets | raw.support_tickets | 2 years after closure (direct PII redacted immediately upon erasure request) | Ticket closure date (or erasure request date for PII) | Legitimate interest (GDPR art. 6(1)(f)) for support follow-up, disputes, and legal defense | anonymise (redact free text/notes, then delete expired records) |
| Marketing lists | raw.marketing_campaign_export | Until consent withdrawal / opt-out or 13 months of inactivity | Consent date or last engagement (immediate stop on opt-out/DSAR) | Consent (GDPR art. 6(1)(a)) & opt-out right (GDPR art. 21(2)) | delete |
| Analytics aggregates | marts | 24 months for granular/pseudonymised marts; non-identifiable aggregates may stay longer | Mart build or event timestamp | Legitimate interest (GDPR art. 6(1)(f)) & data minimisation for product analytics | anonymise (keep aggregated non-personal metrics or delete expired rows) |
| Logs & backups | governance.erasure_log, DB backups | Backups: 30–90 days rotation; governance.erasure_log: 5 years (no PII) | Backup snapshot or erasure execution timestamp | Backup recovery/security (GDPR art. 32) & GDPR art. 5(2) accountability | delete (backups overwritten on rotation; audit log deleted after 5 years) |

## 3. Legal hold
Deletion and anonymisation are suspended whenever a legal hold applies—such as an active dispute or litigation, regulatory/tax audit, fraud check, or police/judicial request. Only the **DPO** or **Legal Counsel** (with the Data Governance Lead) can place or lift a legal hold; the hold (`hold_id`, `case_ref`, scope, reason, approver, timestamps, and `ACTIVE`/`RELEASED` status) is recorded in a restricted governance log/table (`governance.legal_hold`) and checked before any purge or DSAR deletion runs.

## 4. Roles (RACI)
| Activity | Data Governance / Privacy Lead | DPO / Legal | Data Engineer / Custodian | Data Steward / QA |
|---|---|---|---|---|
| Defines retention rules & schedules | A | C | C | R |
| Approves policy, exceptions & legal holds | A | R | I | I |
| Runs purge jobs & DSAR scripts | I | I | R / A | C |
| Checks post-purge results & PII redaction | A | C | C | R |

## 5. Evidence
Every execution and verification is recorded without personal data in `governance.erasure_log` (`dsar_ref`, `target_scope`, `target_table`, `action_taken`, `legal_basis`, `rows_affected`, `executed_at`, `executed_by`), paired with post-run row-count verification queries and Presidio scan outputs confirming PII redaction.