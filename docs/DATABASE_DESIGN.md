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
| `UNITCOST` | `NUMBER(10,2)` | Not null | Current unit cost; `CHECK (UNITCOST >= 0)`. |
| `STOCKQUANTITY` | `NUMBER(10)` | Not null | Current inventory; `CHECK (STOCKQUANTITY >= 0)`. Increased by `REGISTER_SHIPMENT`. |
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

| Sequence | Used for |
|---|---|
| `SEQ_ITEMS` | `ITEMS.ITEMID` |
| `SEQ_SUPPLIERS` | `SUPPLIERS.SUPPLIERID` |
| `SEQ_SHIPMENTS` | `SHIPMENTS.SHIPMENTID` |
| `SEQ_SHIPMENTS_LOG` | `SHIPMENTS_LOG.LOGID` |

Use named primary and foreign key constraints (`PK_ITEMS`, `PK_SUPPLIERS`, `PK_SHIPMENTS`, `PK_SHIPMENTS_LOG`, `FK_SHIPMENTS_ITEMS`, and `FK_SHIPMENTS_SUPPLIERS`) and named checks for nonnegative costs/stock, the discontinued flag domain, positive shipment quantity, nonnegative total cost, and the two audit action values. Index both shipment foreign keys; primary keys are indexed by Oracle. An index on `ITEMS.CATEGORY` is useful for category-filtered analysis, but it is not required for integrity.

## Data contract and implementation alignment

- Keep the required table and column names from Project 14. In particular, the canonical supplier contact column is `PHONE` and the canonical transaction date column is `SHIPDATE`.
- Keep monetary values as `NUMBER(10,2)` except `SHIPMENTS.TOTALCOST`, which DB-03 explicitly specifies as `NUMBER(12,2)`; this follows the card's field-level definition and the current schema implementation.
- Use `DATE` for `SHIPDATE`, `NUMBER(1)` plus a `CHECK` for the discontinued flag, and `VARCHAR2` for phone values.
- Do not add columns or tables unless a requirement needs them. The current starter DDL also has `SUPPLIERS.CONTACTNUMBER`, `EMAIL`, `ADDRESS`, `CREATED_AT`, `ITEMS.CREATED_AT`, and `SHIPMENTS_LOG.PERFORMED_BY`; these are not part of this canonical design. The existing DDL uses `SHIPMENTDATE` instead of `SHIPDATE` and permits a `DELETE` audit action although the required trigger covers only inserts and updates. Reconcile these differences in the schema implementation before relying on this design as the deployed contract.
- The general rules describe money columns as `NUMBER(10,2)`, while DB-03 specifies `TOTALCOST NUMBER(12,2)`. This design follows the more specific DB-03 field definition and records the discrepancy for lead review.

## DB-03 completion checklist

- [x] Define the three required operational entities and their columns.
- [x] Define primary keys, foreign keys, nullability, defaults, checks, and unique contact number.
- [x] Define the audit table and four ID sequences.
- [x] Show one-to-many relationships and the transaction-table role.
- [x] Record discrepancies that need reconciliation before DDL is treated as canonical.
- [ ] Lead review and approval before subsequent DDL work.
