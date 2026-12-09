# Warehouse Inventory System — Database Design

This document defines the Project 14 relational design and the naming/data contract for schema work. It covers the three required operational tables and the required shipment audit table. Oracle identifiers are unquoted, so the uppercase names shown here are the names stored by Oracle even if scripts use lowercase.

## Scope and workflow

The system records inbound shipments from suppliers. `ITEMS` and `SUPPLIERS` hold reference data; `SHIPMENTS` records each delivery and is the transaction table. `SHIPMENTS_LOG` records inserts and updates made to shipments.

Create reference tables first, then `SHIPMENTS`, and then `SHIPMENTS_LOG` and its trigger. Load at least five items and five suppliers before entering at least five valid historical shipments as `USER2`. Only after those historical rows are loaded should one item be marked discontinued. A new shipment for that item must be rejected by `REGISTER_SHIPMENT` with `-20001`.

## Entity relationship diagram

![Entity relationship diagram for the Warehouse Inventory System](ERD.png)

Each shipment must reference exactly one existing item and one existing supplier. An item or supplier may have no shipments yet, or many shipments. The audit table records a shipment identifier for each audit event; the project requires that identifier but does not require an enforced foreign key, which allows audit history to survive if transaction retention rules change.

## Tables

### `ITEMS` — reference entity

| Column | Oracle type | Null/default | Constraints and purpose |
|---|---|---|---|
| `ITEMID` | `NUMBER(10)` | Not null | Primary key; generated from `SEQ_ITEMS`. |
| `NAME` | `VARCHAR2(100)` | Not null | Human-readable item name. |
| `CATEGORY` | `VARCHAR2(50)` | Not null | Item category used by analytical functions and summary views. |
| `UNITCOST` | `NUMBER(10,2)` | Not null, default `0.00` | Current unit cost; `CHECK (UNITCOST >= 0)`. |
| `STOCKQUANTITY` | `NUMBER(10)` | Not null, default `0` | Current inventory; `CHECK (STOCKQUANTITY >= 0)`. Increased by `REGISTER_SHIPMENT`. |
| `ISDISCONTINUED` | `NUMBER(1)` | Not null, default `0` | `CHECK (ISDISCONTINUED IN (0,1))`; `1` means new shipments are prohibited. |

### `SUPPLIERS` — reference entity

| Column | Oracle type | Null/default | Constraints and purpose |
|---|---|---|---|
| `SUPPLIERID` | `NUMBER(10)` | Not null | Primary key; generated from `SEQ_SUPPLIERS`. |
| `NAME` | `VARCHAR2(100)` | Not null | Supplier's display name. |
| `PHONE` | `VARCHAR2(20)` | Not null | Unique supplier contact number. |

### `SHIPMENTS` — transaction entity

| Column | Oracle type | Null/default | Constraints and purpose |
|---|---|---|---|
| `SHIPMENTID` | `NUMBER(10)` | Not null | Primary key; generated from `SEQ_SHIPMENTS`. |
| `ITEMID` | `NUMBER(10)` | Not null | Foreign key to `ITEMS.ITEMID`; identifies the received item. |
| `SUPPLIERID` | `NUMBER(10)` | Not null | Foreign key to `SUPPLIERS.SUPPLIERID`; identifies the sender. |
| `SHIPDATE` | `DATE` | Not null, default `SYSDATE` | Shipment date and time. |
| `QUANTITY` | `NUMBER(10)` | Not null | `CHECK (QUANTITY > 0)`. |
| `TOTALCOST` | `NUMBER(12,2)` | Not null | `CHECK (TOTALCOST >= 0)`; equals `QUANTITY * UNITCOST` at registration time. |

`TOTALCOST` cannot be protected by a normal row-level `CHECK` constraint against `ITEMS.UNITCOST`, because a check constraint cannot read another table. `REGISTER_SHIPMENT` calculates the amount, and seed data must use the same formula. Direct historical inserts should be checked against that formula during data review.

### `SHIPMENTS_LOG` — audit entity

| Column | Oracle type | Null/default | Constraints and purpose |
|---|---|---|---|
| `LOGID` | `NUMBER(10)` | Not null | Primary key; generated from `SEQ_SHIPMENTS_LOG`. |
| `SHIPMENTID` | `NUMBER(10)` | Not null | Identifier of the shipment that caused the audit event. |
| `ACTIONTYPE` | `VARCHAR2(10)` | Not null | `CHECK (ACTIONTYPE IN ('INSERT','UPDATE'))`. |
| `ACTIONTIME` | `TIMESTAMP` | Not null, default `SYSTIMESTAMP` | Time the row trigger recorded the change. |

An `AFTER INSERT OR UPDATE FOR EACH ROW` trigger on `SHIPMENTS` writes one audit row per affected shipment row, using `INSERTING` and `UPDATING` to set `ACTIONTYPE`. The trigger is owned by the schema owner; `USER2` does not need direct privileges on `SHIPMENTS_LOG`.

## Relationships and cardinality

| Parent | Child | Cardinality | Enforcement |
|---|---|---|---|
| `ITEMS` | `SHIPMENTS` | One item to zero or many shipments; every shipment has exactly one item. | `SHIPMENTS.ITEMID NOT NULL` and FK to `ITEMS.ITEMID`. |
| `SUPPLIERS` | `SHIPMENTS` | One supplier to zero or many shipments; every shipment has exactly one supplier. | `SHIPMENTS.SUPPLIERID NOT NULL` and FK to `SUPPLIERS.SUPPLIERID`. |
| `SHIPMENTS` | `SHIPMENTS_LOG` | One shipment to zero or many audit events; each audit row carries one shipment ID. | Logical audit association; no FK is required by Project 14. |

## Sequences, constraints, and indexes

| Sequence | Used for | Start value |
|---|---|---:|
| `SEQ_ITEMS` | `ITEMS.ITEMID` | 101 |
| `SEQ_SUPPLIERS` | `SUPPLIERS.SUPPLIERID` | 201 |
| `SEQ_SHIPMENTS` | `SHIPMENTS.SHIPMENTID` | 1001 |
| `SEQ_SHIPMENTS_LOG` | `SHIPMENTS_LOG.LOGID` | 1 |

The DDL constraint names are the naming contract for downstream work:

| Table | Constraint names |
|---|---|
| `ITEMS` | `PK_ITEMS`, `CHK_ITEMS_COST`, `CHK_ITEMS_STOCK`, `CHK_ITEMS_DISCONTINUED` |
| `SUPPLIERS` | `PK_SUPPLIERS`, `UQ_SUPPLIERS_PHONE` |
| `SHIPMENTS` | `PK_SHIPMENTS`, `FK_SHIPMENTS_ITEM`, `FK_SHIPMENTS_SUPPLIER`, `CHK_SHIPMENTS_QTY`, `CHK_SHIPMENTS_COST` |
| `SHIPMENTS_LOG` | `PK_SHIPMENTS_LOG`, `CHK_LOG_ACTION` |

Oracle stores these unquoted names in uppercase. Index both shipment foreign keys; primary keys are indexed by Oracle. An index on `ITEMS.CATEGORY` is useful for category-filtered analysis, but it is not required for integrity.

## Data contract and implementation alignment

- Keep the required table and column names from Project 14. In particular, the canonical supplier contact column is `PHONE` and the canonical transaction date column is `SHIPDATE`.
- Keep `UNITCOST` as `NUMBER(10,2)`. `SHIPMENTS.TOTALCOST` is a pending team-lead decision: DB-03 says `NUMBER(12,2)`, while General Rules Section 3 and the project's acceptance check require money columns to use `NUMBER(10,2)`. The current DDL and ERD still show `NUMBER(12,2)` from DB-03; do not treat either size as approved or merge until the lead decides and the document, ERD, DDL, and DB-08 card are updated together.
- Use `DATE` for `SHIPDATE`, `NUMBER(1)` plus a `CHECK` for the discontinued flag, and `VARCHAR2` for phone values.
- `PHONE VARCHAR2(20)` is canonical per DB-03 and General Rules Section 3. The DDL at the PR base used `VARCHAR2(25)`; DB-08 is being aligned to `VARCHAR2(20)` in this change. The five seeded phone values are 16 characters long.
- The current DDL matches this design's table and column set, uses `SHIPDATE`, and restricts audit actions to `INSERT` and `UPDATE`. Do not add columns or tables unless a requirement needs them. DB-13 and DB-15 use the canonical `SHIPDATE` and `PHONE` names.
- The DDL defaults are part of the contract: `UNITCOST` defaults to `0.00`, `STOCKQUANTITY` to `0`, `ISDISCONTINUED` to `0`, `SHIPDATE` to `SYSDATE`, and `ACTIONTIME` to `SYSTIMESTAMP`.

## DB-03 completion checklist

- [x] Define the three required operational entities and their columns.
- [x] Define primary keys, foreign keys, nullability, defaults, checks, and unique supplier phone.
- [x] Define the audit table and four ID sequences.
- [x] Show one-to-many relationships and the transaction-table role.
- [x] Record the resolved phone-length discrepancy and the pending `TOTALCOST` type decision.
- [ ] Lead review and approval before subsequent DDL work.
