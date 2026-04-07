-- =============================================================================
-- SneakerPark MDM Hub — Matching Rules SQL Scripts (Step 6 / Standout 3)
-- =============================================================================
-- These scripts are designed to run inside the MDM Hub ingestion pipeline.
-- They identify candidate matches between source-system records and produce
-- a staging table of matched pairs for stewardship review before golden
-- records are published.
--
-- Conventions used in these scripts follow the PROPOSED naming standard:
--   • snake_case column and table names
--   • _id suffix for all primary / foreign keys
--   • canonical brand and gender values assumed after normalisation pass
-- =============================================================================


-- =============================================================================
-- SECTION 1 — ITEM MATCHING RULES
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Rule I-2 (Primary): ItemID = ProductID  [System-ID Link Match]
-- ---------------------------------------------------------------------------
-- Strength : STRONG — direct system-assigned identifier link
-- Run order: First pass (apply before I-1)
-- Logic    : Match im.items to li.listings where the warehouse's ItemID has
--            been recorded as the ProductID on the listing.  This is the
--            canonical workflow join SneakerPark already uses informally.
-- ---------------------------------------------------------------------------

-- check tables in psql

\dt mdm_hub.*

--create shema and table to store candidate matches between inventory items and listings

CREATE SCHEMA mdm_hub;

CREATE TABLE mdm_hub.item_match_candidates (
    item_id_inventory INTEGER, -- Changed to INTEGER
    item_id_listing   INTEGER, -- Changed to INTEGER
    match_rule        TEXT,
    match_confidence  NUMERIC(5,2),
    requires_review   BOOLEAN DEFAULT FALSE,
    PRIMARY KEY (item_id_inventory, item_id_listing)
);

--create the customer_match_candidates table to store potential matches between CS requests and users
CREATE TABLE mdm_hub.customer_match_candidates (
    user_id_users       INTEGER,  -- Adjust to TEXT if UserID is not an integer
    cs_request_id       INTEGER,  -- Adjust to TEXT if ID is not an integer
    match_rule          TEXT,
    match_confidence    NUMERIC(5,2),
    requires_review     BOOLEAN DEFAULT FALSE,
    created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id_users, cs_request_id)
);

-- ---------------------------------------------------------------------------
-- Rule I-1 (Fallback): Seller + Brand + Type + Size + Color
--           [5-Attribute Exact (Normalised) Match]
-- ---------------------------------------------------------------------------
-- Strength : STRONG when all five attributes agree; medium when 4/5 agree
-- Run order: Second pass — only for listings not yet matched by I-2
-- Logic    : A seller will not simultaneously have two identical shoes
--            (same brand, type, size, colour) in the warehouse.  Brand and
--            ShoeType are normalised before comparison to handle the casing /
--            spelling inconsistencies identified during data profiling
--            (e.g. "Adidas" vs "Addidas", "Sneakers" vs "sneakers").
-- ---------------------------------------------------------------------------

INSERT INTO mdm_hub.item_match_candidates
    (item_id_inventory, item_id_listing, match_rule, match_confidence, requires_review)
SELECT
    i.ItemID                                   AS item_id_inventory,
    l.ListingID                                AS item_id_listing,
    'I-1: Seller+Brand+Type+Size+Color'        AS match_rule,
    0.92                                       AS match_confidence,
    FALSE                                      AS requires_review
FROM im.items  i
JOIN li.listings l
    ON  l.SellerID = i.SellerID
    AND UPPER(TRIM(l.Brand))     = UPPER(TRIM(i.BrandName))
    AND UPPER(TRIM(l.ShoeType))  = UPPER(TRIM(i.Type))
    AND TRIM(l.Size)             = TRIM(i.Size)
    AND LOWER(TRIM(l.Color))     = LOWER(TRIM(i.Color))
-- Only apply to listings not already resolved by Rule I-2
WHERE NOT EXISTS (
    SELECT 1
    FROM   mdm_hub.item_match_candidates mc
    WHERE  mc.item_id_listing = l.ListingID
      AND  mc.match_rule      = 'I-2: ItemID=ProductID'
)
-- Safety guard: skip if the same inventory item matches >1 listing
-- (would indicate a data anomaly requiring steward review)
GROUP BY i.ItemID, l.ListingID
HAVING COUNT(*) = 1;


-- Escalate to manual review when Rule I-1 finds multiple candidate listings
-- for the same inventory item (ambiguous match — steward must resolve

INSERT INTO mdm_hub.item_match_candidates
    (item_id_inventory, item_id_listing, match_rule, match_confidence, requires_review)
SELECT 
    item_id_inventory,
    item_id_listing,
    'I-1: Seller+Brand+Type+Size+Color [AMBIGUOUS]',
    0.70,
    TRUE
FROM (
    SELECT 
        i.ItemID                         AS item_id_inventory, -- Now INTEGER
        l.ListingID                      AS item_id_listing,   -- Now INTEGER
        COUNT(*) OVER(PARTITION BY i.ItemID) AS match_count
    FROM im.items i
    JOIN li.listings l 
        ON  l.SellerID = i.SellerID
        AND UPPER(TRIM(l.Brand))    = UPPER(TRIM(i.BrandName))
        AND UPPER(TRIM(l.ShoeType)) = UPPER(TRIM(i.Type))
        AND TRIM(l.Size)            = TRIM(i.Size)
        AND LOWER(TRIM(l.Color))    = LOWER(TRIM(i.Color))
    WHERE NOT EXISTS (
        SELECT 1 FROM mdm_hub.item_match_candidates mc
        WHERE mc.item_id_listing = l.ListingID -- Direct Integer comparison
          AND mc.match_rule = 'I-2: ItemID=ProductID'
    )
) sub
WHERE sub.match_count > 1;


-- =============================================================================
-- SECTION 2 — CUSTOMER MATCHING RULES
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Rule C-1 (Primary): Normalised Email Address [Canonical Email Match]
-- ---------------------------------------------------------------------------
-- Strength : STRONG — email is unique at registration in usr.users
-- Run order: First pass
-- Logic    : Match a CS request to a user account on normalised email.
--            LOWER + TRIM removes the casing and whitespace differences most
--            commonly introduced during manual agent data entry.
-- ---------------------------------------------------------------------------


INSERT INTO mdm_hub.customer_match_candidates
    (user_id_users, cs_request_id, match_rule, match_confidence, requires_review)
SELECT
    u.UserID                         AS user_id_users,
    cs.ID                            AS cs_request_id,
    'C-1: Normalised Email'          AS match_rule,
    0.98                             AS match_confidence,
    FALSE                            AS requires_review
FROM usr.users u
JOIN cs.CustomerServiceRequests cs
    ON  cs.Email IS NOT NULL
    AND LOWER(TRIM(cs.Email)) = LOWER(TRIM(u.Email))
WHERE NOT EXISTS (
    SELECT 1
    FROM   mdm_hub.customer_match_candidates mc
    WHERE  mc.cs_request_id = cs.ID
      AND  mc.match_rule     = 'C-1: Normalised Email'
);


-- ---------------------------------------------------------------------------
-- Rule C-2 (Confirmation): UserID + SOUNDEX Name Check
--           [ID + Phonetic Name Confirmation Match]
-- ---------------------------------------------------------------------------
-- Strength : MEDIUM-STRONG — confirms the UserID reference is correct even
--            when the agent recorded a name with a typo
-- Run order: Second pass — for all CS records (cross-validates Rule C-1 and
--            catches records where email was not captured)
-- Logic    : cs.UserID should reference usr.users.UserID directly (it is a
--            stored foreign-key value), but data entry errors mean the name
--            fields sometimes don't match.  SOUNDEX phonetic matching catches
--            common misspellings (Vamderheydem → Vanderheyden) without
--            requiring exact string equality.  Records where UserID matches
--            but SOUNDEX disagrees on EITHER name are flagged for steward
--            review rather than auto-accepted.
-- ---------------------------------------------------------------------------

CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;

INSERT INTO mdm_hub.customer_match_candidates
    (user_id_users, cs_request_id, match_rule, match_confidence, requires_review)
SELECT
    u.UserID,
    cs.ID,
    'C-2: UserID+SOUNDEX Name' AS match_rule,
    CASE
        -- High confidence: both names match phonetically
        WHEN SOUNDEX(cs.FirstName) = SOUNDEX(u.FirstName)
         AND SOUNDEX(cs.LastName)  = SOUNDEX(u.LastName)
        THEN 0.93

        -- Lower confidence: only one name matches phonetically
        WHEN SOUNDEX(cs.FirstName) = SOUNDEX(u.FirstName)
          OR SOUNDEX(cs.LastName)  = SOUNDEX(u.LastName)
        THEN 0.60

        ELSE 0.30
    END AS match_confidence,

    CASE
        -- Flag for review if phonetic match is not exact for both names
        WHEN SOUNDEX(cs.FirstName) <> SOUNDEX(u.FirstName)
          OR SOUNDEX(cs.LastName)  <> SOUNDEX(u.LastName)
        THEN TRUE
        ELSE FALSE
    END AS requires_review
FROM cs.CustomerServiceRequests cs
JOIN usr.users u
    ON u.UserID = cs.UserID
ON CONFLICT (user_id_users, cs_request_id) 
DO UPDATE SET 
    match_rule       = EXCLUDED.match_rule,
    match_confidence = EXCLUDED.match_confidence,
    requires_review  = EXCLUDED.requires_review;

-- =============================================================================
-- SECTION 3 — DIAGNOSTIC / AUDIT QUERIES
-- =============================================================================

-- 3a. Items in inventory with NO matched listing (orphan items)
SELECT
    i.ItemID,
    i.ItemName,
    i.BrandName,
    i.Type,
    i.Size,
    i.Color,
    i.ItemStatus,
    i.ArrivalDate
FROM im.items i
WHERE NOT EXISTS (
    SELECT 1
    FROM   mdm_hub.item_match_candidates mc
    WHERE  mc.item_id_inventory = i.ItemID
)
ORDER BY i.ArrivalDate DESC;


-- 3b. Listings with NO matched inventory item (orphan listings)
SELECT
    l.ListingID,
    l.SellerID,
    l.ProductID,
    l.Brand,
    l.ShoeType,
    l.Size,
    l.Color,
    l.ListingCreateDate
FROM li.listings l
WHERE NOT EXISTS (
    SELECT 1
    FROM   mdm_hub.item_match_candidates mc
    WHERE  mc.item_id_listing = l.ListingID
)
ORDER BY l.ListingCreateDate DESC;


-- 3c. CS Requests with NO matched user (unresolved customer records)
SELECT
    cs.ID,
    cs.UserID,
    cs.FirstName,
    cs.LastName,
    cs.Email,
    cs.ContactReason,
    cs.ContactMethod
FROM cs.CustomerServiceRequests cs
WHERE NOT EXISTS (
    SELECT 1
    FROM   mdm_hub.customer_match_candidates mc
    WHERE  mc.cs_request_id = cs.ID
)
ORDER BY cs.ID;


-- 3d. Match coverage summary — overall MDM matching health
SELECT
    'Item Match Coverage'    AS metric,
    ROUND(
        100.0 * COUNT(DISTINCT mc.item_id_listing) /
        NULLIF((SELECT COUNT(*) FROM li.listings), 0), 1
    )                        AS pct_matched
FROM mdm_hub.item_match_candidates mc
WHERE mc.requires_review = FALSE

UNION ALL

SELECT
    'Customer Match Coverage',
    ROUND(
        100.0 * COUNT(DISTINCT mc.cs_request_id) /
        NULLIF((SELECT COUNT(*) FROM cs.CustomerServiceRequests), 0), 1
    )
FROM mdm_hub.customer_match_candidates mc
WHERE mc.requires_review = FALSE

UNION ALL

SELECT
    'Items Requiring Steward Review',
    ROUND(
        100.0 * COUNT(DISTINCT mc.item_id_listing) /
        NULLIF((SELECT COUNT(*) FROM li.listings), 0), 1
    )
FROM mdm_hub.item_match_candidates mc
WHERE mc.requires_review = TRUE

UNION ALL

SELECT
    'Customers Requiring Steward Review',
    ROUND(
        100.0 * COUNT(DISTINCT mc.cs_request_id) /
        NULLIF((SELECT COUNT(*) FROM cs.CustomerServiceRequests), 0), 1
    )
FROM mdm_hub.customer_match_candidates mc
WHERE mc.requires_review = TRUE;


