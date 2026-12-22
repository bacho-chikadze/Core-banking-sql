# Core Banking SQL Project (PostgreSQL / Neon)

Relational Core Banking database schema built and verified in PostgreSQL (Neon) via DataGrip. Includes 7 tables, soft deletes, a read-only view (`v_active_customer_accounts`), atomic fund transfer logic, audit logs, and verification queries.

## ERD
![Entity Relationship Diagram](Diagram.png)

## Files
- `core_banking.sql` — Schema (DDL), seed data, view, transaction logic, and checks.
- `Diagram.png` — Entity Relationship Diagram exported from DataGrip.
