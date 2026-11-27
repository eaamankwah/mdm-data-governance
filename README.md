# SneakerPark — Enterprise Data Management Program
### Phase 1: Data Governance Foundation

[![Data Governance](https://img.shields.io/badge/Phase-1%20%E2%80%94%20Foundation-2C5F8A?style=flat-square)](.)
[![MDM Style](https://img.shields.io/badge/MDM-Consolidation-8B0000?style=flat-square)](.)
[![Tables](https://img.shields.io/badge/Tables%20Catalogued-8-2A6A2A?style=flat-square)](.)
[![DQ Issues](https://img.shields.io/badge/DQ%20Issues%20Found-5-F97316?style=flat-square)](.)
[![SQL Rules](https://img.shields.io/badge/MDM%20Matching%20Rules-4-9B6400?style=flat-square)](.)

---

## Table of Contents

1. [Business Background](#1-business-background)
2. [Motivation & Objectives](#2-motivation--objectives)
3. [Project Deliverables](#3-project-deliverables)
4. [Repository Structure](#4-repository-structure)
5. [Architecture](#5-architecture)
6. [Step 1 — Enterprise Data Model](#6-step-1--enterprise-data-model)
7. [Step 2 — Enterprise Data Catalog](#7-step-2--enterprise-data-catalog)
8. [Step 3 — Data Quality Profiling & Cleansing](#8-step-3--data-quality-profiling--cleansing)
9. [Step 4 — Data Quality Monitoring Dashboard](#9-step-4--data-quality-monitoring-dashboard)
10. [Step 5 — MDM Architecture](#10-step-5--mdm-architecture)
11. [Step 6 — MDM Matching Rules & Golden Record](#11-step-6--mdm-matching-rules--golden-record)
12. [Step 7 — Data Governance Roles & Responsibilities](#12-step-7--data-governance-roles--responsibilities)
13. [Standout Additions](#13-standout-additions)
14. [Data Schema Reference](#14-data-schema-reference)
15. [Key Findings Summary](#15-key-findings-summary)
16. [File Index](#16-file-index)

---

## 1. Business Background

**SneakerPark** is a US-based online marketplace for new and pre-owned sneakers. Buyers can purchase items at a fixed price or compete in auctions; sellers set prices or accept the highest bid.

### How it works

```
Seller ships item → SneakerPark authenticates → Seller lists item → Buyer purchases
                          ↓ fails                                          ↓
                    Return to seller                          SneakerPark ships to buyer
                    + shipping invoice                        Seller credited (price − fee)
```

**Key rules:**
- Every buyer and seller must hold an active registered account
- Items not listed within **45 days** of warehouse receipt are returned at the seller's shipping cost
- Items failing authentication are returned at the seller's cost
- SneakerPark operates within the **United States only**

### Source Systems

| System | Schema | SLA | Primary Data |
|--------|--------|-----|-------------|
| User Service | `usr` | **99.999%** | Users, Credit Cards |
| Listing Service | `li` | **99.99%** | Listings |
| Order Processing Service | `op` | **99.999%** | Orders, Order Items, Shipments |
| Inventory Management System | `im` | 99% | Physical item inventory |
| Customer Service Application | `cs` | **99.999%** | Support requests |

> **Integration note:** The Inventory Management System and CS Application are largely isolated from the other three systems, exchanging data only via **nightly batch exports**. The remaining three systems have partial direct integration but still exhibit inconsistencies.

---

## 2. Motivation & Objectives

Rapid growth triggered compounding data quality problems — mischarges, lost revenue, and frustrated customers arising from discrepancies between systems. SneakerPark launched a formal **Enterprise Data Management (EDM) program** to address this.

**Phase 1 objectives:**

- Document all data systems in a searchable Enterprise Data Catalog
- Identify and remediate critical data quality issues
- Establish a Master Data Management architecture that unifies customer and item records across systems
- Define the governance roles, rules, and responsibilities needed to sustain these improvements

**Phase 2** (separate initiative, not in scope): Replace the legacy data warehouse, MS Access databases, and Excel reports with a unified Enterprise Data Warehouse.

---

## 3. Project Deliverables

| # | Deliverable | Format |
|---|-------------|--------|
| 1 | Enterprise Conceptual Data Model | PPTX slide + SVG |
| 2 | Enterprise Data Catalog (Data Dictionary + Business Metadata) | Excel |
| 3 | Data Quality Issues Register | Excel |
| 4 | Data Quality Monitoring Dashboard | PPTX slide + HTML |
| 5 | MDM Architecture Diagram + Explanation | PPTX slides + SVG |
| 6 | MDM Matching Rules (4 rules + SQL scripts) | PPTX slide + SQL |
| 7 | Governance Roles & Responsibilities | PPTX slide |
| S1 | Business Glossary (14 terms) | Excel |
| S2 | Naming Conventions (current + proposed) | Excel |
| S3 | SQL Matching Rule Scripts with audit queries | SQL |

---

## 4. Repository Structure

mdm-data-governance/
├── catalog/
│   └── sneakerpark-enterprise-data-catalog.xlsx   # Fixed spelling: sneakerpark & catalog
├── reports/
│   ├── SneakerPark_EDM_Report.pdf
│   └── sneakerpark-data-governance.pdf
├── sql/
│   └── mdm_matching_rules.sql                     # Matches README filename
├── .gitignore                                     # Ignore .DS_Store
└── README.md                                      # Sync Section 15 File Index & file links


## 5. Architecture

### Data Science / Data Governance Flow

The diagram below shows the end-to-end flow from raw source systems through data governance layers to business consumption, with every node group coloured by domain.

```mermaid
flowchart TD
    %% ── SOURCE SYSTEMS (blue) ──────────────────────────────────
    subgraph SRC["🗄️  Source Systems"]
        direction TB
        US["User Service\n99.999% SLA"]
        LS["Listing Service\n99.99% SLA"]
        OP["Order Processing\n99.999% SLA"]
        IM["Inventory Mgmt\n99% SLA\n(nightly batch)"]
        CS["CS Application\n99.999% SLA\n(nightly batch)"]
    end

    %% ── INGESTION LAYER (teal) ──────────────────────────────────
    subgraph ING["⬇️  Ingestion Layer"]
        direction TB
        RTF["Near-Real-Time Feed\nUSR · LI · OP"]
        BAT["Nightly Batch Export\nIM · CS"]
    end

    %% ── DATA QUALITY (orange) ───────────────────────────────────
    subgraph DQM["🔍  Data Quality Management"]
        direction TB
        PRO["Data Profiling\n5 issues found"]
        RUL["DQ Rules Engine\nBrand · ShoeType · Status\nTotalAmount · CS Names"]
        MON["DQ Dashboard\n6 metrics monitored"]
        REM["Remediation Backlog\nNOT NULL · canonical tables\nSOUNDEX validation"]
    end

    %% ── MDM HUB (dark navy) ─────────────────────────────────────
    subgraph HUB["⭐  MDM Hub — Consolidation Style"]
        direction TB
        STD["Standardisation Engine\nBrand · Gender · Condition"]
        MAT["Matching & Dedup Engine\nRules I-1 · I-2 · C-1 · C-2"]
        GR["Golden Record Store\nCustomer Master · Item Master"]
        STE["Stewardship UI\nReview · Approve · Reject"]
        PUB["Publish API\nRead-only endpoint"]
    end

    %% ── METADATA (purple) ───────────────────────────────────────
    subgraph CAT["📚  Enterprise Data Catalog"]
        direction TB
        DD["Data Dictionary\n62 columns · 8 tables"]
        BM["Business Metadata\nDomain · Criticality\nRetention · Security"]
        GL["Business Glossary\n14 canonical terms"]
        NC["Naming Conventions\nCurrent + Proposed"]
    end

    %% ── GOVERNANCE (green) ──────────────────────────────────────
    subgraph GOV["🏛️  Data Governance"]
        direction TB
        DQA["Data Quality Analyst\n(new hire / promoted BA)"]
        MDS["MDM Steward\n(new hire — urgent)"]
        DCO["Data Catalog Owner\n(Jake + Jessica shared)"]
        DGL["Data Governance Lead\n(fractional / contract)"]
    end

    %% ── DOWNSTREAM (olive/yellow) ───────────────────────────────
    subgraph OUT["📊  Downstream Consumers"]
        direction TB
        BI["Analytics / BI\nDashboards · Reports"]
        EDW["Future EDW (Phase 2)\nReplaces Access · Excel"]
        OPS["Reporting & Ops\nSeller payouts · KPIs"]
    end

    %% ── EDGES ───────────────────────────────────────────────────
    US & LS & OP --> RTF
    IM & CS --> BAT
    RTF & BAT --> PRO
    PRO --> RUL --> MON
    RUL --> REM
    RTF & BAT --> STD
    STD --> MAT --> GR --> PUB
    GR --> STE --> MAT
    GR --> DD & BM
    GL & NC --> CAT
    DQA --> RUL & MON
    MDS --> STE
    DCO --> DD & BM & GL
    DGL --> GOV
    PUB --> BI & EDW & OPS

    %% ── COLOURS ─────────────────────────────────────────────────
    classDef srcStyle    fill:#D6E4F7,stroke:#2C5F8A,color:#1A3A5C,font-weight:bold
    classDef ingStyle    fill:#E1F5EE,stroke:#0F6E56,color:#04342C,font-weight:bold
    classDef dqStyle     fill:#FFF3CD,stroke:#9B6400,color:#4A3000,font-weight:bold
    classDef hubStyle    fill:#EDE4F7,stroke:#4B2C8A,color:#2A1050,font-weight:bold
    classDef catStyle    fill:#FDDEDE,stroke:#8B0000,color:#500000,font-weight:bold
    classDef govStyle    fill:#ECF6EC,stroke:#2A6A2A,color:#1A4A1A,font-weight:bold
    classDef outStyle    fill:#FEF9EC,stroke:#C8960C,color:#7A5C00,font-weight:bold

    class US,LS,OP,IM,CS srcStyle
    class RTF,BAT ingStyle
    class PRO,RUL,MON,REM dqStyle
    class STD,MAT,GR,STE,PUB hubStyle
    class DD,BM,GL,NC catStyle
    class DQA,MDS,DCO,DGL govStyle
    class BI,EDW,OPS outStyle
```

### MDM Architecture — Consolidation Style

The chosen MDM style is **Consolidation**. Five source systems feed the hub; the hub is **read-only** from the source perspective (never writes back), ensuring zero disruption to systems with 99.999% uptime SLAs.

```
User Service ─────────────────────────────────────────┐
Listing Service ──────────────────────────────────────┤   near-real-time
Order Processing ─────────────────────────────────────┤
                                                       ▼
Inventory Mgmt ──── (nightly batch) ─────────► MDM HUB ──► Golden Record ──► Analytics / BI
CS Application ──── (nightly batch) ─────────►   │                         ──► Future EDW
                                               ▼                            ──► Reporting
                                           Steward UI
                                           (MDM Steward)
```

**Why not other styles?**

| Style | Why rejected |
|-------|-------------|
| **Centralized** | Requires hub to originate master data — source systems must accept writes, violating 99.999% SLA requirement |
| **Coexistence** | Requires bidirectional sync — same SLA risk plus complex conflict resolution |
| **Registry** | Only stores pointers; cannot cleanse data. Stale results inevitable across nightly-batch systems |
| **Consolidation ✓** | Reads from all sources; never writes back; cleanses and deduplicates at rest; safe for high-SLA systems |

---

## 6. Step 1 — Enterprise Data Model

A conceptual ERD covering all five source systems in Crow's Foot / IE Notation with both **cardinality** and **optionality** specified.

### Entities & Subject Areas

| Entity | Subject Area | Source System | Notes |
|--------|-------------|---------------|-------|
| `USER` | Customers | User Service | Central entity — acts as buyer, seller, or both |
| `CREDIT CARD` | Customers | User Service | A user may have zero-or-many cards |
| `ITEM` | Inventory | Inventory Mgmt | Physical shoe received at warehouse |
| `LISTING` | Listings | Listing Service | Marketplace offer created by seller after item approved |
| `ORDER` | Orders | Order Processing | Buyer's purchase transaction |
| `ORDER ITEM` | Orders | Order Processing | Junction: resolves Listing ↔ Order many-to-many |
| `ORDER SHIPMENT` | Orders | Order Processing | Carrier + tracking for a fulfilled order |
| `CS REQUEST` | Customers | CS Application | Support interaction; isolated from other systems |

### Key Relationships

| Relationship | Cardinality | Type |
|-------------|-------------|------|
| User → Credit Card | 1 to 0..N | Mandatory one, optional many |
| User → Item (as seller) | 1 to 0..N | Mandatory one, optional many |
| User → Listing (as seller) | 1 to 0..N | Cross-system, optional |
| User → Order (as buyer) | 1 to 0..N | Mandatory one, optional many |
| User → CS Request | 1 to 0..N | Cross-system, optional |
| Credit Card → Order | 1 to 0..N | Cross-system (used in) |
| Item → Listing (via ProductID) | 1 to 1..N | Mandatory both ends |
| Order → Order Item | 1 to 1..N | Mandatory — order must have ≥1 item |
| Listing → Order Item | 1 to 0..N | Optional many |
| Order → Order Shipment | 1 to 0..1 | Optional one — not all orders shipped yet |

---

## 7. Step 2 — Enterprise Data Catalog

### Data Dictionary Summary

Documented in `sp_sheet_completed_final.xlsx` — **Data Dictionary** tab.

| Table | Schema | Columns | Source System | Domain | Security |
|-------|--------|---------|---------------|--------|----------|
| `users` | `usr` | 6 | User Service | Customers | **Confidential** |
| `creditcards` | `usr` | 4 | User Service | Customers | **Confidential** |
| `items` | `im` | 11 | Inventory Mgmt | Inventory | Internal |
| `listings` | `li` | 13 | Listing Service | Listings | Internal |
| `orders` | `op` | 10 | Order Processing | Orders | **Confidential** |
| `orderitems` | `op` | 3 | Order Processing | Orders | **Confidential** |
| `ordershipments` | `op` | 5 | Order Processing | Orders | Internal |
| `customerservicerequests` | `cs` | 10 | CS Application | Customers | **Confidential** |

**Total: 62 columns catalogued across 8 tables / 5 schemas**

### Business Metadata Highlights

| Table | Criticality | Retention Policy |
|-------|------------|-----------------|
| `usr.users` / `usr.creditcards` | High | 7 years or upon customer deletion request |
| `op.orders` / `op.orderitems` | High | 7 years or upon customer deletion request |
| `cs.customerservicerequests` | High | 7 years or upon customer deletion request |
| `li.listings` | Medium | 2 years post-expiration (aggregated metrics kept indefinitely) |
| `im.items` | Medium | Current only — no historical tracking |

---

## 8. Step 3 — Data Quality Profiling & Cleansing

All issues are documented in `sp_sheet_completed_final.xlsx` — **Data Quality Issues** tab.

### Existing Issues (found in data)

#### Issue 1 — Inconsistent Brand Names
- **Table / Column:** `li.listings.Brand`
- **Dimension:** Consistency
- **Evidence:** `Addidas` (22), `Reeboke` (16), `Berlutti` (6), `UnderArmor` (3), `nike` (case), `NewBalance` (spacing)
- **DQ Rule:** All listing brand names must match an approved canonical brand reference list
- **Metric:** Count of `li.listings` records where `Brand NOT IN (SELECT brand_name FROM brand_reference)`
- **Resolution:** Create a canonical `brand_reference` table; apply a CHECK constraint or FK at data entry; run a one-time cleanup to consolidate all variants

#### Issue 2 — NULL ShoeType in Listings
- **Table / Column:** `li.listings.ShoeType`
- **Dimension:** Completeness
- **Evidence:** 108 of 543 listings (19.9%) have `ShoeType IS NULL`
- **DQ Rule:** All listings must have a non-NULL ShoeType value from the approved list (Sneakers, Boots, Sandals or Flip Flops, Dress Shoes)
- **Metric:** Count of `li.listings` where `ShoeType IS NULL`
- **Resolution:** Set `ShoeType NOT NULL`; backfill using `im.items.Type` via `ProductID` link

#### Issue 3 — NULL ItemStatus in Inventory
- **Table / Column:** `im.items.ItemStatus`
- **Dimension:** Completeness
- **Evidence:** 62 of 610 items (10.2%) have `ItemStatus IS NULL`
- **DQ Rule:** Every item must have an ItemStatus from the approved set: pending, approved, listed, sold, returned
- **Metric:** Count of `im.items` where `ItemStatus IS NULL`
- **Resolution:** Set `ItemStatus NOT NULL DEFAULT 'pending'`; audit NULLs against listing and order records to assign correct statuses

#### Issue 4 — Orders with TotalAmount = $0.00
- **Table / Column:** `op.orders.TotalAmount`
- **Dimension:** Accuracy
- **Evidence:** 6 of 95 orders (6.3%) have `TotalAmount = 0.00` despite non-zero `ShippingCost`
- **DQ Rule:** An order's TotalAmount must be greater than zero if it has at least one associated OrderItem with a non-NULL ListingSoldPrice
- **Metric:** Count of `op.orders` where `TotalAmount = 0.00` and ∃ at least one OrderItem with `ListingSoldPrice IS NOT NULL`
- **Resolution:** Add validation to prevent saving an order with zero total when items exist; retroactively recalculate totals from `ListingSoldPrice + ShippingCost + tax`

#### Issue 5 — CS Request Name Typos
- **Table / Column:** `cs.customerservicerequests.FirstName`, `.LastName`
- **Dimension:** Accuracy
- **Evidence:** 12 of 29 CS requests (41.4%) have names that do not phonetically match `usr.users` for the same `UserID` (e.g. `Vamderheydem` vs `Vanderheyden`, `Sdasia Kazavi` vs `Stasia Kazabi`)
- **DQ Rule:** The FirstName and LastName in a CS request must match the corresponding fields in `usr.users` for the same UserID
- **Metric:** Count of CS records where `SOUNDEX(cs.FirstName) ≠ SOUNDEX(usr.FirstName)` OR `SOUNDEX(cs.LastName) ≠ SOUNDEX(usr.LastName)`
- **Resolution:** Auto-populate CS name fields from `usr.users` at request creation time; flag mismatches for agent review

### Foreseeable Future Issue

#### Issue 6 — NULL ListingSoldPrice on Completed Orders
- **Table / Column:** `op.orderitems.ListingSoldPrice`
- **Dimension:** Completeness
- **Evidence (current):** 8 OrderItems with `NULL ListingSoldPrice` on orders with `Status = 'Paid'`; 0 on Shipped orders
- **DQ Rule:** For every OrderItem associated with an order in Paid or Shipped status, ListingSoldPrice must be non-NULL and greater than zero
- **Metric:** Count of `op.orderitems` with `NULL ListingSoldPrice` where associated order `Status IN ('Paid', 'Shipped')`
- **Resolution:** Add a database constraint preventing `NULL ListingSoldPrice` when an order moves to Paid/Shipped status; implement an alert for existing violations

---

## 9. Step 4 — Data Quality Monitoring Dashboard

The dashboard monitors all six DQ metrics defined above. Available as:
- `sneakerpark_dq_dashboard.html` — standalone HTML, open in any browser
- Slide 14 of `sneakerpark_project_complete.pptx`

### Dashboard Panels

| Panel | Metric | Current | Target | Status |
|-------|--------|---------|--------|--------|
| Brand Inconsistencies | Count with invalid brand | **47** | 0 | ⚠ FAIL |
| NULL ShoeType | Count with NULL ShoeType | **108** (19.9%) | 0 | ⛔ CRITICAL |
| NULL ItemStatus | Count with NULL status | **62** (10.2%) | 0 | ⚠ FAIL |
| Zero TotalAmount | Count with $0.00 total | **6** (6.3%) | 0 | ⛔ CRITICAL |
| CS Name Mismatch | Count name ≠ usr.users | **12** (41.4%) | 0 | ⛔ CRITICAL |
| NULL SoldPrice (Shipped) | Shipped orders with NULL price | **0** | 0 | ✅ PASS |

**Overall compliance score: 1 of 6 metrics passing (17%) — immediate remediation required**

---

## 10. Step 5 — MDM Architecture

### Chosen Style: Consolidation MDM

The MDM Hub ingests data from all five source systems (read-only), applies standardisation and matching, and publishes a Golden Record to downstream consumers. The hub **never writes back** to source systems.

### Hub Internal Components

```
┌─────────────────────────────────────────────────────────┐
│                        MDM HUB                          │
│  ┌──────────────────────────────────────────────────┐   │
│  │ ① Ingestion Layer       near-real-time + batch   │   │
│  │ ② Standardisation Engine   brand · gender · cond │   │
│  │ ③ Matching & Dedup Engine  I-1 · I-2 · C-1 · C-2│   │
│  │ ④ Golden Record Store ★  Customer + Item master  │   │
│  │ ⑤ Stewardship UI        review · approve · reject│   │
│  │ ⑥ Publish API           read-only endpoint       │   │
│  └──────────────────────────────────────────────────┘   │
│          HUB IS READ-ONLY FROM SOURCE SYSTEMS           │
└─────────────────────────────────────────────────────────┘
```

### Architecture Justification

SneakerPark's three highest-criticality systems (User Service, Order Processing, CS Application) operate at **99.999% uptime** — just 26 seconds of acceptable downtime per month. Any MDM style that writes back to these systems or introduces synchronous coupling risks catastrophic disruption.

The Inventory Management System and CS Application communicate only via nightly batch exports, making real-time federated queries (as required by Registry MDM) impractical and prone to stale results.

Consolidation MDM is the only style that satisfies all constraints: it reads from all sources, cleanses data at rest, and publishes standardised master data downstream without touching any source system.

---

## 11. Step 6 — MDM Matching Rules & Golden Record

### Item Matching Rules

#### Rule I-2 (Primary) — System ID Link Match
```sql
-- im.items.ItemID = li.listings.ProductID
INSERT INTO mdm_hub.item_match_candidates
SELECT i.ItemID, l.ListingID, 'I-2: ItemID=ProductID', 1.00, FALSE
FROM im.items i
JOIN li.listings l ON l.ProductID = i.ItemID;
```
**Confidence:** 100% — direct system-assigned identifier link. Run first.

#### Rule I-1 (Fallback) — 5-Attribute Normalised Match
```sql
-- Seller + UPPER(Brand) + UPPER(Type) + Size + LOWER(Color)
INSERT INTO mdm_hub.item_match_candidates
SELECT i.ItemID, l.ListingID, 'I-1: Seller+Brand+Type+Size+Color', 0.92, FALSE
FROM im.items i
JOIN li.listings l
  ON  l.SellerID = i.SellerID
  AND UPPER(TRIM(l.Brand))    = UPPER(TRIM(i.BrandName))
  AND UPPER(TRIM(l.ShoeType)) = UPPER(TRIM(i.Type))
  AND TRIM(l.Size)            = TRIM(i.Size)
  AND LOWER(TRIM(l.Color))    = LOWER(TRIM(i.Color))
WHERE l.ListingID NOT IN (SELECT item_id_listing FROM mdm_hub.item_match_candidates
                          WHERE match_rule = 'I-2: ItemID=ProductID');
```
**Confidence:** 92% — accounts for brand spelling/casing inconsistencies (Nike vs. nike, Adidas vs. Addidas). Ambiguous matches escalated for stewardship review.

### Customer Matching Rules

#### Rule C-1 (Primary) — Canonical Email Match
```sql
-- LOWER(TRIM(email)) match between usr.users and cs.customerservicerequests
INSERT INTO mdm_hub.customer_match_candidates
SELECT u.UserID, cs.ID, 'C-1: Normalised Email', 0.98, FALSE
FROM usr.users u
JOIN cs.CustomerServiceRequests cs
  ON cs.Email IS NOT NULL
 AND LOWER(TRIM(cs.Email)) = LOWER(TRIM(u.Email));
```
**Confidence:** 98% — email is unique at registration. Normalisation handles agent data-entry casing differences.

#### Rule C-2 (Confirmation) — UserID + SOUNDEX Name Check
```sql
-- UserID match + phonetic name verification (catches typos)
INSERT INTO mdm_hub.customer_match_candidates
SELECT u.UserID, cs.ID, 'C-2: UserID+SOUNDEX Name',
  CASE WHEN SOUNDEX(cs.FirstName) = SOUNDEX(u.FirstName)
        AND SOUNDEX(cs.LastName)  = SOUNDEX(u.LastName)  THEN 0.93
       WHEN SOUNDEX(cs.FirstName) = SOUNDEX(u.FirstName)
         OR SOUNDEX(cs.LastName)  = SOUNDEX(u.LastName)  THEN 0.60
       ELSE 0.30 END,
  CASE WHEN SOUNDEX(cs.FirstName) <> SOUNDEX(u.FirstName)
         OR SOUNDEX(cs.LastName)  <> SOUNDEX(u.LastName) THEN TRUE
       ELSE FALSE END
FROM cs.CustomerServiceRequests cs
JOIN usr.users u ON u.UserID = cs.UserID;
```
**Confidence:** 93% (both names match phonetically) — catches known agent typos (Vamderheydem → Vanderheyden). Mismatches flagged for manual stewardship review.

> Full SQL with staging tables, ambiguity escalation logic, and 4 audit/diagnostic queries: see `mdm_matching_rules.sql`

---

## 12. Step 7 — Data Governance Roles & Responsibilities

SneakerPark's EDM program requires formalised governance across five aspects of data management. The table below summarises the required roles, their primary responsibilities, and the hiring recommendation.

| Role | DG Aspect | Key Responsibilities | Hire vs. Retain |
|------|-----------|---------------------|-----------------|
| **Data Quality Analyst** | Data Quality Management | Define and monitor DQ rules; own issue backlog; coordinate remediation with engineering; produce quality scorecards | New hire or promote internal BA (Jessica's scope must expand to full-time, dedicated DQ) |
| **Data Catalog Owner / Metadata Steward** | Metadata Management | Keep Enterprise Data Catalog current as schemas evolve; ensure business definitions are agreed; maintain retention and sensitivity labels | **Shared:** Jake owns technical metadata; Jessica (or a future hire) owns business metadata |
| **MDM Steward** | Master Data Management | Operate the Stewardship UI; review and approve/reject golden records; maintain canonical reference lists (brands, shoe types, conditions) | **New hire — most urgent gap.** This role does not exist at SneakerPark today. |
| **Data Governance Lead** | Policy & Strategy | Set data governance policy; adjudicate cross-system disputes; provide executive sponsorship | Fractional/contract DGL in the near term while the team matures |
| **Database Administrator (Jake)** | Data Engineering | Keep source systems running; implement schema changes (constraints, NOT NULL, FK additions) required by DQ remediation | Retain — Jake's existing role; formalise DQ remediation as part of his remit |

**Summary:** Jake and Jessica provide a strong foundation of technical and domain knowledge, but the programme cannot scale on informal effort alone. SneakerPark should make **at least two targeted new hires** — a Data Quality Analyst and an MDM Steward — and assign a formal Data Governance Lead for executive sponsorship and long-term accountability.

---

## 13. Standout Additions

### Standout 1 — Business Glossary

14 canonical terms defined in `sp_sheet_completed_final.xlsx` — **Business Glossary** tab, including formal definitions and synonyms for:

`Item` · `Listing` · `Order` · `Order Item` · `Buyer` · `Seller` · `User` · `Golden Record` · `MDM Hub` · `Condition` · `ItemStatus` · `ListingType` · `Service Fee` · `Authentication`

**Key cross-system inconsistency flagged:**
- `im.items.Sex` uses full-word values (`Male` / `Female`) while `li.listings.Gender` uses single-character (`M` / `F`)
- The MDM Hub canonical model should standardise on `gender` with values `'M'` and `'F'` across all systems
- Brand names are inconsistent across systems — the canonical brand reference list should become the single authoritative source, enforced at data entry in both the Inventory and Listing systems

### Standout 2 — Naming Conventions

20 rows documented in `sp_sheet_completed_final.xlsx` — **Standard Naming Conventions** tab.

| Element | Current State | Proposed Standard |
|---------|--------------|-------------------|
| Schemas | `usr`, `li`, `op`, `im`, `cs` (inconsistent length) | snake_case abbreviations (existing acceptable) |
| Tables | PascalCase / camelCase mix | snake_case plural nouns: `users`, `credit_cards`, `order_items` |
| Columns | PascalCase (`UserID`, `FirstName`) | snake_case: `user_id`, `first_name`, `listing_create_date` |
| PKs | `EntityNameID` | `entity_name_id` (snake_case + `_id` suffix) |
| Dates | Mixed (`Date` suffix, `TIMESTAMP` mixed in) | Dates: `_date`; Timestamps: `_at` (e.g. `order_placed_at`) |
| Gender | Two systems, two encodings | Canonical: `gender CHAR(1) CHECK (gender IN ('M','F'))` |
| Brand | Free-text, no validation | FK to `brand_reference(brand_id)` or CHECK constraint |
| Booleans | No boolean columns exist | `is_` or `has_` prefix; stored as `BOOLEAN` type |
| Status enums | VARCHAR, no constraints | `CHECK (item_status IN ('pending','approved','listed','sold','returned'))` |

### Standout 3 — SQL Matching Rule Scripts

Full production-ready implementation in `mdm_matching_rules.sql`:

- **Rule I-2** — Primary item match (ItemID = ProductID): confidence 1.00
- **Rule I-1** — Fallback item match (5-attribute normalised): confidence 0.92; ambiguous matches auto-escalated to stewardship with confidence 0.70
- **Rule C-1** — Primary customer match (normalised email): confidence 0.98
- **Rule C-2** — Confirmation customer match (UserID + SOUNDEX names): confidence 0.93 / 0.60 / 0.30 by match quality; mismatches flagged for manual review
- **Diagnostic queries** — orphan items, orphan listings, unresolved CS customers, overall match coverage summary

---

## 14. Data Schema Reference

### `usr.users`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| UserID | INT | ✓ PK | Unique user identifier |
| FirstName | VARCHAR(50) | ✓ | |
| LastName | VARCHAR(50) | ✓ | |
| Email | VARCHAR(50) | ✓ | Unique at registration |
| Address | VARCHAR(50) | ✓ | |
| ZipCode | VARCHAR(10) | ✓ | US ZIP code |

### `usr.creditcards`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| CreditCardID | INT | ✓ PK | |
| CreditCardNumber | VARCHAR(50) | ✓ | |
| CreditCardExpirationDate | DATE | ✓ | |
| UserID | INT | ✓ FK | → `usr.users.UserID` |

### `im.items`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| ItemID | INT | ✓ PK | Referenced as `ProductID` in `li.listings` |
| ItemName | VARCHAR(100) | ✓ | Internal warehouse label |
| SellerID | INT | ✓ FK | → `usr.users.UserID` |
| Type | VARCHAR(50) | ✓ | Shoe category |
| BrandName | VARCHAR(100) | ✓ | ⚠ Inconsistencies vs `li.listings.Brand` |
| Color | VARCHAR(15) | ✓ | |
| Size | VARCHAR(4) | ✓ | |
| Sex | VARCHAR(10) | ✓ | ⚠ `Male`/`Female` — inconsistent with `li.listings.Gender` |
| Condition | VARCHAR(50) | ✓ | new / like new / used |
| ItemStatus | VARCHAR(50) | — | ⚠ 10.2% NULL — DQ Issue 3 |
| ArrivalDate | DATE | — | |

### `li.listings`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| ListingID | INT | ✓ PK | |
| SellerID | INT | ✓ FK | → `usr.users.UserID` |
| ProductID | INT | ✓ | References `im.items.ItemID` |
| ShoeType | VARCHAR(50) | — | ⚠ 19.9% NULL — DQ Issue 2 |
| Brand | VARCHAR(50) | — | ⚠ 8.7% non-canonical — DQ Issue 1 |
| Color | VARCHAR(15) | — | |
| Gender | CHAR(1) | ✓ | `M` / `F` — ⚠ inconsistent with `im.items.Sex` |
| Size | VARCHAR(4) | ✓ | |
| Condition | VARCHAR(50) | ✓ | New / Open Box / Used |
| ListingPrice | DECIMAL(8,2) | ✓ | |
| ListingType | VARCHAR(20) | ✓ | Fixed / Auction |
| ListingCreateDate | DATE | ✓ | |
| ListingEndDate | DATE | — | NULL = open-ended |

### `op.orders`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| OrderID | INT | ✓ PK | |
| BuyerID | INT | ✓ FK | → `usr.users.UserID` |
| CreditCardID | INT | ✓ FK | → `usr.creditcards.CreditCardID` |
| ShippingCost | DECIMAL(5,2) | ✓ | |
| TaxRatePercent | SMALLINT | ✓ | |
| TotalAmount | DECIMAL(8,2) | ✓ | ⚠ 6.3% are $0.00 — DQ Issue 4 |
| ShippingAddress | VARCHAR(100) | — | NULL until order confirmed |
| ShippingZipCode | VARCHAR(10) | ✓ | |
| OrderDate | TIMESTAMP | ✓ | |
| Status | VARCHAR(50) | — | Placed / Paid / Shipped |

### `op.orderitems`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| OrderID | INT | ✓ PK+FK | → `op.orders.OrderID` |
| ListingID | INT | ✓ PK+FK | → `li.listings.ListingID` |
| ListingSoldPrice | DECIMAL(8,2) | — | ⚠ NULL for incomplete orders — future DQ Issue 6 |

### `op.ordershipments`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| ShipmentID | INT | ✓ PK | |
| OrderID | INT | ✓ FK | → `op.orders.OrderID` |
| Carrier | VARCHAR(50) | ✓ | USPS / UPS / FedEx / DHL |
| TrackingNumber | VARCHAR(30) | — | NULL until assigned |
| OrderShipDate | DATE | ✓ | |

### `cs.customerservicerequests`
| Column | Type | Required | Notes |
|--------|------|----------|-------|
| ID | INT | ✓ PK | |
| UserID | INT | ✓ FK | → `usr.users.UserID` |
| FirstName | VARCHAR(50) | ✓ | ⚠ 41.4% mismatch vs usr.users — DQ Issue 5 |
| LastName | VARCHAR(50) | ✓ | ⚠ Same |
| ContactReason | VARCHAR(50) | ✓ | Return / Mischarge / Shipping Delay / Technical Support |
| Email | VARCHAR(50) | — | NULL if not provided |
| Phone | VARCHAR(50) | — | NULL if not provided |
| OrderID | INT | — | NULL for general enquiries |
| Resolution | VARCHAR(50) | ✓ | Provided Information / Issued Refund / Created Return / Opened Case |
| ContactMethod | VARCHAR(50) | ✓ | Phone / Email |

---

## 15. Key Findings Summary

### Data Quality

| Finding | Severity | Impact |
|---------|----------|--------|
| 47 listings with non-canonical brand names | ⚠ High | Filtering, search, analytics broken |
| 108 listings (19.9%) with NULL ShoeType | ⛔ Critical | Buyers cannot filter by category |
| 62 items (10.2%) with NULL ItemStatus | ⚠ High | Warehouse lifecycle tracking broken |
| 6 orders (6.3%) with $0.00 TotalAmount | ⛔ Critical | Revenue leakage, mischarges |
| 12 CS records (41.4%) with name mismatches | ⛔ Critical | Customer identity confusion |
| 8 OrderItems with NULL sold price on Paid orders | ⚠ Monitor | Seller payout errors (will grow) |

### MDM Matching Coverage (estimated)

| Match | Rule | Expected Coverage |
|-------|------|------------------|
| Items: strong | I-2 (ItemID = ProductID) | ~80% of items |
| Items: fallback | I-1 (5-attribute) | ~15% additional |
| Customers: primary | C-1 (email) | ~90% of CS requests |
| Customers: confirmation | C-2 (UserID + SOUNDEX) | ~95% total after both rules |

### Staffing Gaps

| Role | Urgency | Gap |
|------|---------|-----|
| MDM Steward | 🔴 Immediate | Does not exist at SneakerPark today |
| Data Quality Analyst | 🔴 Immediate | Jessica performs this informally at ~20% of her time |
| Data Governance Lead | 🟡 Near-term | No executive DG sponsorship currently |
| Metadata Steward (business layer) | 🟡 Near-term | Jake covers technical only |

---

## 16. File Index

```
sneakerpark-edm-phase1/
│
├── sneakerpark_project_complete.pptx   # Full 23-slide project presentation
├── sp_sheet_completed_final.xlsx       # Enterprise Data Catalog + DQ Issues
│                                       # + Business Glossary + Naming Conventions
├── mdm_matching_rules.sql              # Production-ready MDM matching rule scripts
├── sneakerpark_dq_dashboard.html       # Standalone DQ monitoring dashboard
│
├── erd_no_attributes.svg               # ERD — entities + relationships only
├── erd_diagram.svg                     # ERD — full with attributes
├── mdm_light_hub.svg                   # MDM architecture — white/light hub
├── mdm_architecture.svg                # MDM architecture — dark hub
└── dashboard.svg                       # DQ dashboard vector
```

A full write-up of the methodology, results framing and business value is available in [MDM Data Management Report](reports/SneakerPark_EDM_Report.pdf).

A summary presentation of this project is available in [MDM Data Management Presentation](reports/sneakerpark-data-governance.pdf).

### Quick Reference — Excel Tabs

| Tab | Contents |
|-----|----------|
| Data Dictionary | 62 columns, 8 tables — full technical metadata |
| Business Metadata | 8 rows — domain, criticality, retention, security, steward |
| Data Quality Issues | 6 rows — 5 existing + 1 future, all columns filled |
| Business Glossary | 14 canonical SneakerPark business terms |
| Standard Naming Conventions | 20 rows — current state + proposed improvements |

---

*SneakerPark Enterprise Data Management Program — Phase 1 | Data Governance Foundation*
