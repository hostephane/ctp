# ShopFast — Data Quality Policy (1 page)

**Version** 0.1 · **Owner** Data Governance Lead / CDO · **Approved by the Data Council on** 2026-12-02 · **Review** every 12 months

## 1. Purpose
Following the payment cents incident—where amounts were shipped in cents instead of euros and distorted reporting—ShopFast requires explicit quality rules and contracts before data reaches consumers. This policy sets clear expectations so data defects are prevented or caught early rather than discovered in dashboards[cite: 3, 14].

## 2. Scope
In Year 1, this policy covers **Gold** datasets and **Silver** curated datasets feeding critical reporting, finance, and core operational pipelines (such as `payments` and `orders`). Bronze raw landing zones and experimental sandboxes are excluded from mandatory enforcement in Year 1 unless explicitly promoted.

## 3. Principles (policy = WHAT, not HOW)
- Prevent breaking changes and unit/format mismatches before publication
- Assign a clear owner to every in-scope dataset
- Keep field semantics, units, and allowed values explicit and versioned
- Apply controls proportionally to business impact and data tier
- Surface quality failures and incidents transparently with clear accountability[cite: 3, 4, 10, 14]

## 4. Standards (measurable rules that apply everywhere)
| Dimension | Standard | Threshold |
|---|---|---|
| Completeness | Mandatory fields populated (non-null / non-empty) | >= 99.5% (0% missing on required keys/amounts) |
| Uniqueness | Primary / business keys have no duplicates | 100% unique (0 duplicates) |
| Validity | Allowed values, formats (YYYY-MM-DD), and EUR units respected | 0 invalid rows |
| Timeliness | Scheduled daily batches delivered before cut-off | Before 06:00 Europe/Paris (<= 24h latency) |[cite: 7, 13, 14]

## 5. Roles (RACI)
| Activity | Owner | Steward | Custodian | Data Council |
|---|---|---|---|---|
| Define & maintain data contracts and schema | A / R | C | C | I |
| Run automated quality checks and CI gates | C | I | A / R | I |
| Approve breaking schema / semantic changes | R | C | C | A |
| Triage and resolve data quality incidents | A | C | R | I |
| Review quality KPIs and policy compliance | C | R | C | A |[cite: 4, 10, 12, 14]

## 6. Incident handling
Severity levels, on-call alert routing, and response/resolution SLAs follow the CTP 2 severity table (`../ctp2/severity_table.md` — *update path to match your repo*). Critical/high-severity incidents block or quarantine affected outputs until resolved and communicated to consumers[cite: 14, 18].

## 7. Procedures (HOW — links)
- Data contracts: `contracts/payments.yaml` (and `contracts/**`)[cite: 7, 18]
- CI validation workflow: `.github/workflows/data-contracts.yml` (`lint`, `test`, `breaking`)[cite: 10]
- Quality suites & runbooks: see CTP 2 / CTP 3 quality suites and incident runbooks in the repo[cite: 3, 13, 18]

## 8. Exceptions and review
Temporary exceptions require written approval from the Data Steward and Data Council for a fixed duration (max 30 days in Year 1) with a remediation plan. This policy is reviewed every 12 months (or after any major data incident)[cite: 14].