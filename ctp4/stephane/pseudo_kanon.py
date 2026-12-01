"""CTP 4 - Exercise 3 STARTER: pseudonymisation is not anonymisation.
Part A: an UNSALTED hash of an email can be reversed by anyone who has a list of emails.
Part B: k-anonymity of a 'harmless' export (postal code + birth year + tier).
"""
import hashlib, hmac, os, re
import pandas as pd

c = pd.read_csv("../shopfast-kit/data/customers.csv", dtype=str).drop_duplicates()
c["email"] = c["email"].str.strip().str.lower()
c = c[c["email"].notna()]

# ---------- Part A ----------
c["email_sha256"] = c["email"].map(lambda e: hashlib.sha256(e.encode()).hexdigest())

# TODO A1: create c["email_hmac"] with hmac.new(SECRET, email, hashlib.sha256) - SECRET is a key kept outside Git
SECRET = os.environ.get("SHOPFAST_HMAC_SECRET", "shopfast-secret-key-not-in-git").encode()
c["email_hmac"] = c["email"].map(lambda e: hmac.new(SECRET, e.encode(), hashlib.sha256).hexdigest())

leaked = pd.read_csv("../shopfast-kit/data/marketing_campaign_export.csv", dtype=str)
lookup = {hashlib.sha256(e.strip().lower().encode()).hexdigest(): e for e in leaked["email"].dropna()}
reid_plain = c["email_sha256"].map(lookup).notna().sum()
print(f"Part A - re-identified with a list of {len(lookup)} emails: plain SHA-256 = {reid_plain}")

# TODO A2: try the same attack on email_hmac. How many people can the attacker re-identify now? Why?
reid_hmac = c["email_hmac"].map(lookup).notna().sum()
print(f"Part A (TODO A2) - re-identified with HMAC (unknown secret): {reid_hmac}")

# ---------- Part B ----------
c["birth_year"] = c["birth_date"].map(
    lambda v: int(re.search(r"(\d{4})", str(v)).group(1)) if re.search(r"(\d{4})", str(v)) else None
)
# Normalize country and loyalty_tier so messy formatting doesn't artificially split groups
c["country_clean"] = c["country"].str.strip().str.upper().replace({
    "FRANCE": "FR", "FRA": "FR",
    "GERMANY": "DE", "ALLEMAGNE": "DE", "DEU": "DE",
    "SPAIN": "ES", "ESPAGNE": "ES",
    "BELGIUM": "BE", "BELGIQUE": "BE", "BEL": "BE"
})
c["tier_clean"] = c["loyalty_tier"].str.strip().str.lower().replace({"platinium": "platinum"})

qi = ["postal_code", "birth_year", "loyalty_tier"]
k = c.groupby(qi)["customer_id"].transform("count")
print(f"Part B - {int((k == 1).sum())} of {len(c)} rows ({(k == 1).mean()*100:.1f}%) are unique (k=1) on {qi}")

# TODO B1: generalise - postal code -> 2-digit department, birth year -> decade. Recompute k. Enough?
c["department"] = c["postal_code"].str.strip().str[:2]
c["decade"] = (c["birth_year"] // 10 * 10).astype("Int64").astype(str) + "s"
qi_b1 = ["department", "decade", "tier_clean"]
k_b1 = c.groupby(qi_b1)["customer_id"].transform("count")
print(f"Part B (TODO B1) - unique (k=1): {int((k_b1 == 1).sum())}, small groups (k<5): {int((k_b1 < 5).sum())} of {len(c)} on {qi_b1}")

# TODO B2: generalise more (country instead of department) until k >= 5 for most rows
qi_b2 = ["country_clean", "decade", "tier_clean"]
k_b2 = c.groupby(qi_b2)["customer_id"].transform("count")
print(f"Part B (TODO B2) - unique (k=1): {int((k_b2 == 1).sum())}, small groups (k<5): {int((k_b2 < 5).sum())} of {len(c)} on {qi_b2}")

# TODO B3: suppress (remove) the remaining rows with k < 5. How many rows did you lose? Is the export still useful?
c_anon = c[k_b2 >= 5].copy()
lost_rows = len(c) - len(c_anon)
print(f"Part B (TODO B3) - kept {len(c_anon)} of {len(c)} rows (suppressed {lost_rows} rows, {lost_rows/len(c)*100:.1f}% lost)")