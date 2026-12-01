# Bilan CTP 4 — Privacy, Security & Access Control (ShopFast)

## Exercice 1A — Classify Every Personal Column

### Réponses
1. **Donnée personnelle (`Y` / `N`) et catégorie (`identifier`, `contact`, `demographic`, `financial`, `free text`) :** Chaque colonne de `customers`, `payments` et `support_tickets` est qualifiée selon qu'elle identifie ou rend identifiable une personne physique (`Y` ou `N`) et associée à sa catégorie principale (`identifier`, `contact`, `demographic`, `financial`, `free text`).
2. **Niveau de classification (`public`, `internal`, `confidential`, `restricted`) et justification :** Défini selon le risque et l'impact d'une divulgation (`public` sans PII ni risque, `internal` usage opérationnel interne, `confidential` données personnelles ou financières à protéger, `restricted` identifiants/données sensibles ou champs texte libre à fort risque de PII).
3. **Accès en clair et règle de masquage :** Indique les rôles autorisés en clair et la transformation appliquée aux autres (`hide` / masquage total, `initial`, `c***@domain`, généralisation en `decade`, hachage salé).
4. **Quasi-identifiants :** Identifie les colonnes anodines seules mais discriminantes croisées (ex. code postal + année de naissance + segment/tier).

### Fichiers modifiés
* `04_CTP4/classification_matrix_template.csv` (16 colonnes, mis à jour après l'analyse Presidio)

### Comment on a fait
* Inventaire des 16 colonnes des tables `customers`, `payments` et `support_tickets`.
* Affectation du statut PII (`Y`/`N`), de la catégorie, du niveau de classification et de la règle de masquage (spécification pour l'Exercice 2).
* Repérage des quasi-identifiants et mise à jour des champs texte libre `message` et `agent_notes` après scan Presidio.

### Choses à faire attention
* Les champs texte libre (`message`, `agent_notes`) peuvent contenir des PII non structurées.
* Maintenir exactement 16 colonnes dans le CSV et garder la cohérence entre classification, masquage et vues SQL.
* Surveiller le croisement des quasi-identifiants.

### Conclusion
La matrice pose la base de classification, de minimisation et de masquage utilisée pour les rôles/vues PostgreSQL et l'évaluation de l'anonymisation.

---

## Exercice 1B — Scan the Support Tickets

### Réponses
1. **Scan initial (`presidio_scan_starter.py`) :** Exécution sur les 422 tickets de `support_tickets.csv` et export des détections vers `pii_findings.csv`.
2. **Téléphones BE & ES (`PhoneRecognizer`) :** Ajout des régions belge (`BE`) et espagnole (`ES`) à la détection téléphonique.
3. **Précision sur 20 `DATE_TIME` et 20 `PERSON` :** Vérification manuelle de 20 résultats par type pour calculer la précision (`vrais positifs / 20`) et repérer le bruit (notamment les numéros de commande détectés comme `DATE_TIME`).
4. **Réglage par colonne (`message` vs `agent_notes`) :** Ajustement des entités et paramètres selon la colonne avant relance.
5. **Anonymisation (`Anonymizer`) :** Génération de `support_tickets_redacted.csv` avec masquage des entités retenues.
6. **Mise à jour de la matrice :** Ajustement des lignes `message` et `agent_notes` dans la matrice de classification.

### Fichiers modifiés
* `04_CTP4/presidio_scan_starter.py`
* `pii_findings.csv`
* `support_tickets_redacted.csv`
* `presidio_precision_note.txt` (3 lignes)
* `classification_matrix_template.csv`

### Comment on a fait
* Lancement du script initial, ajout de `PhoneRecognizer` (`BE` et `ES`), revue manuelle de 20 détections `DATE_TIME` et 20 `PERSON`, réglage par colonne, anonymisation via Presidio et mise à jour de la matrice.

### Choses à faire attention
* Les faux positifs `DATE_TIME` sur des numéros de commande créent du bruit s'ils ne sont pas filtrés.
* Respecter la contrainte d'une note de précision en 3 lignes.

### Conclusion
Le réglage par colonne réduit le bruit des détections automatiques, fiabilise `support_tickets_redacted.csv` et affine la classification des champs texte libre.

---

## Exercice 2 — Build the ShopFast Access Policy in PostgreSQL

### Réponses
1. **Chargement (`00_setup_analytics.sql`) :** Préparation des tables analytiques et des utilisateurs de test (`ana`, `mkt`, `ds`, `sup_fr`).
2. **Premier test (`test_access.py`) :** Échec de la majorité des tests en l'absence de droits ou politiques configurés.
3. **Complétion de `rbac_starter.sql` (TODO 2–6) :** Révocation des accès bruts directs, création de la vue masquée pour les analystes, de la vue consentie pour le marketing, de la vue à hachage salé pour la data science, et activation de la RLS pour `support_fr` restreinte aux clients français.
4. **Application et tests :** Rechargement de `rbac_starter.sql` et relance de `test_access.py` jusqu'à réussite de tous les tests.
5. **Consultation de Camille (`10423`) sous `ana` :** L'analyste n'a accès qu'aux colonnes/valeurs masquées ou prévues par la vue analytique, sans accès direct aux données brutes ni aux informations masquées.

### Fichiers modifiés
* `rbac_starter.sql` (ou `rbac.sql`)
* `test_access_output.txt`

### Comment on a fait
* Chargement de `00_setup_analytics.sql`, exécution initiale de `test_access.py`, écriture des révocations/vues/politiques RLS dans `rbac_starter.sql`, réapplication et validation complète des tests, puis contrôle sous `ana` pour le client `10423`.

### Choses à faire attention
* Toujours attribuer les permissions aux rôles (jamais à des utilisateurs nominatifs) et vérifier la révocation des accès directs.
* Vérifier le filtrage des lignes par la politique RLS sur `support_fr`.

### Conclusion
Le dispositif RBAC, vues masquées/filtrées et RLS applique le moindre privilège, la séparation des finalités et la restriction géographique.

---

## Exercice 3 — Break the Hash, Then Measure k

### Réponses
1. **SHA-256 face aux 600 emails divulgués (Partie A) :** Un attaquant disposant de la liste des 600 emails marketing peut hacher la liste en SHA-256 et retrouver les correspondances exactes.
2. **HMAC avec clé secrète (TODO A1–A2) :** L'attaque échoue car l'attaquant ne connaît pas la clé secrète nécessaire pour reproduire le HMAC.
3. **Taux d'uniques `k = 1` (Partie B) :** Sur l'export initial (`postal_code` + `birth_year` + `loyalty_tier`), **91,1 %** des lignes sont uniques (`k = 1`).
4. **Généralisation (TODO B1) :** La généralisation (département et décennie) regroupe les individus dans des classes plus larges et diminue la part de `k = 1`.
5. **Généralisation poussée et suppression `k < 5` (TODO B2–B3) :** Après généralisation supplémentaire et suppression des groupes de taille inférieure à 5, **12,1 %** des lignes sont perdues.
6. **Seuil d'anonymisation suffisant (3 lignes) :** Un export est suffisamment anonyme lorsque les identifiants directs sont supprimés ou protégés par HMAC/anonymisation, que les quasi-identifiants respectent un seuil minimal (ex. $k \ge 5$) avec suppression des petits groupes, et qu'un contrôle couvre les risques de recoupement et d'homogénéité.

### Fichiers modifiés
* `pseudo_kanon_starter.py` (ou `pseudo_kanon.py`)
* `pseudo_kanon_output.txt`
* `kanon_threshold_note.txt` (3 lignes)

### Comment on a fait
* Exécution de l'attaque SHA-256, passage au HMAC avec clé secrète, calcul du taux de `k = 1`, généralisation puis suppression des groupes `k < 5` avec mesure de la perte de lignes, et rédaction de la note en 3 lignes.

### Choses à faire attention
* Un hash simple sans secret reste vulnérable à une attaque par liste connue ou dictionnaire.
* Équilibrer $k$-anonymat, suppression (`k < 5`) et utilité analytique des données conservées.

### Conclusion
Le HMAC protège contre la ré-identification par liste divulguée, et la généralisation avec suppression des groupes `k < 5` limite l'identification par quasi-identifiants.

---

## Exercice 4 — Erase Customer 10423 — With Proof

### Réponses
1. **Rôles (`DSAR-2026-014`) :** Attribution des rôles **Owner** (décision), **DPO** (conformité légale), **Custodian** (exécution SQL) et **Steward** (inventaire).
2. **Inventaire Steward (section 2 du runbook) :** Identification des comptes `10423` et `11233`, des 9 commandes (`raw.orders`), 9 paiements (`raw.payments`), 2 tickets (`30421` et `30422` dans `raw.support_tickets`), de la ligne dans `raw.marketing_campaign_export`, des lignes dans `analytics.customers`, ainsi que des copies/exports locaux, sauvegardes et logs.
3. **Décisions DPO et bases légales :** `DELETE` sur les profils (`raw.customers`, `analytics.customers`), l'export marketing (`raw.marketing_campaign_export` — RGPD art. 17(1) et 21(2)) et les copies locales ; `ANONYMISE` sur les tickets (`raw.support_tickets` — retrait des PII dans `message` et `agent_notes`) ; `KEEP` pendant **10 ans** sur les commandes et paiements (`raw.orders`, `raw.payments` — obligation comptable/factures, Code de commerce art. L123-22 et RGPD art. 17(3)(b)).
4. **Transaction SQL et audit (`erase_10423.sql`) :** Exécution en une transaction (`BEGIN ... COMMIT`) avec journalisation sans PII dans `governance.erasure_log`.
5. **Preuves (requêtes SQL + re-scan Presidio) :** Contrôle post-commit (`0` ligne restante pour les comptes et le marketing, 6 lignes dans `governance.erasure_log`) et re-scan Presidio renvoyant `[]` sur `message` et `agent_notes` des tickets `30421` et `30422` après correction du motif `Rousseau`.
6. **Réponse en 5 lignes à Camille et RoPA :** Rédaction des 5 lignes expliquant suppressions, masquages, conservation légale de 10 ans et rotation/audit, et complétion des 2 lignes RoPA (`Customer support ticket handling` et `Marketing email campaigns`).

### Fichiers modifiés
* `erase_10423.sql`
* `erasure_runbook_10423.md`
* `ropa_completed.csv` (ou lignes RoPA)
* `erasure_10423_proof.txt`

### Comment on a fait
* Recherche des comptes et tables liées à Camille, décisions par table, écriture de la transaction avec journal d'audit, réinitialisation et rejeu de la base, correction du regex sur `Rousseau`, requêtes de vérification + re-scan Presidio, rédaction de la réponse en 5 lignes et remplissage des 2 lignes RoPA.

### Choses à faire attention
* Inclure les deux comptes (`10423` et `11233`).
* N'écrire aucune donnée personnelle dans `governance.erasure_log`.
* Vérifier qu'aucun résidu de nom (`Rousseau`) ne reste dans les tickets après masquage.

### Conclusion
L'effacement et le masquage sont vérifiés et tracés sans PII, tandis que les données soumises à l'obligation comptable de 10 ans sont conservées et justifiées.

---

## Exercice 5 — Write the Retention Policy

### Réponses
1. **Calendrier de rétention (6 catégories) :** Renseignement pour chaque catégorie (`Customer account`, `Orders & invoices`, `Support tickets`, `Marketing lists`, `Analytics aggregates`, `Logs & backups`) de la période, de l'événement de départ, du motif légal/métier et de l'action en fin de période (`delete`, `anonymise`, `archive`).
2. **Règle de *legal hold* :** Suspension des suppressions/anonymisations en cas de litige, audit ou réquisition, décidée par le **DPO** / **Legal Counsel** (avec le Data Governance Lead) et enregistrée dans un journal/table dédié (`governance.legal_hold`) vérifié avant purge.
3. **RACI :** Définition des responsabilités (**R**, **A**, **C**, **I**) pour définir, approuver, exécuter et vérifier les purges.

### Fichiers modifiés
* `retention_policy.md`

### Comment on a fait
* Renseignement du périmètre (RGPD art. 5(1)(e)), des 6 catégories du calendrier, de la règle de *legal hold*, du RACI et des preuves d'application (`governance.erasure_log`, vérifications SQL et scans Presidio).

### Choses à faire attention
* Respecter la durée légale de 10 ans sur les pièces comptables/factures et bloquer toute purge sur un périmètre en *legal hold*.

### Conclusion
La politique de rétention formalise la limitation de durée de conservation, encadre les suspensions légales, précise les rôles et garantit la traçabilité.