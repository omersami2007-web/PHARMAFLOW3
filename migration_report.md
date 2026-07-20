# PharmaFlow Enterprise Database Architecture Report (Final Production)

This report outlines the finalized database design and security enforcement applied to your live Supabase database project (**`mmggkdsmrbhayysfjlqg`**). 

The schema is built for high-performance native multi-tenant operations (Kotlin Android & Swift iOS), maintaining absolute compatibility with Room and SQLite offline-first sync architectures. All Dart/Flutter references have been removed.

---

## 1. Final Production Refinements

### 1.1 Supabase Auth Synchronization Triggers
We implemented automatic synchronization between Supabase Auth (`auth.users`) and the application profile table (`public.users`) via PL/pgSQL database triggers. This guarantees that signing up, updating emails/metadata, or deleting user accounts remains completely synchronized at the database level:

1. **`on_auth_user_created`**: Fires `AFTER INSERT` on `auth.users`. Automatically extracts raw user signup metadata (like `company_id`, `role_id`, first and last name) and inserts a corresponding record in `public.users`.
   * *Robustness fallback*: If no tenant `company_id` is supplied in raw metadata (such as during manual dashboard creations), it automatically falls back to a seeded Default Tenant UUID (`00000000-0000-0000-0000-000000000000`), preventing FK errors and blocking signups.
2. **`on_auth_user_updated`**: Fires `AFTER UPDATE` on `auth.users`. Synchronizes email updates and user metadata revisions to the profile.
3. **`on_auth_user_deleted`**: Fires `BEFORE DELETE` on `auth.users`. Automatically triggers a soft deletion (setting `deleted_at = now()` and suspending the account status) on the public profile rather than executing a hard profile deletion.

### 1.2 Dedicated User Devices Table (`user_devices`)
Device tracking has been normalized and extracted from the main `users` table into a dedicated `user_devices` table, supporting multiple active devices per account (e.g. tablet and mobile phone):
* **Fields**: `id`, `user_id`, `device_id`, `device_name`, `device_os`, `app_version`, `push_token`, `last_login`, `last_seen`, `is_active`.
* **RLS Protection**: Access is restricted strictly to the user owning the device (or their supervisors) using the centralized `can_access_user(user_id)` helper function.

### 1.3 Normalized Roles Table & Product Hierarchy
* Roles lookup is normalized via `roles` table.
* Product organization is strictly structured: **Category → Brand → Product**.

### 1.4 Assignments and Workflow History
* **Doctor Assignments**: Tracks transfer history of doctors across Team Leaders via the `doctor_assignments` table, managed automatically by inserts and update triggers on `doctors`.
* **Visit Status History**: Tracks workflow stage edits (`draft`, `submitted`, `approved`, `rejected`) using status change logs.
* **GPS Tracking Logs**: Captures accurate coordinates (`gps_logs`) linked to doctor visits.
* **Notification Reads**: Tracks opening logs for multi-recipient notifications.

---

## 2. Entity-Relationship Diagram

```mermaid
erDiagram
    COMPANIES ||--o{ USERS : "contains"
    COMPANIES ||--o{ ORGANIZATION_TREE : "houses"
    COMPANIES ||--o{ BRANDS : "owns"
    COMPANIES ||--o{ PRODUCTS : "owns"
    COMPANIES ||--o{ DOCTORS : "manages"
    COMPANIES ||--o{ VISITS : "tracks"
    COMPANIES ||--o{ TASKS : "tracks"
    COMPANIES ||--o{ FILES : "hosts files for"
    
    USERS ||--o{ USER_DEVICES : "registers"
    ORGANIZATION_TREE }|--|| USERS : "user entry"
    ROLES ||--o{ USERS : "defines role"
    
    PRODUCT_CATEGORIES ||--o{ BRANDS : "groups"
    BRANDS ||--o{ PRODUCTS : "groups"
    
    DOCTORS ||--o{ DOCTOR_ASSIGNMENTS : "tracks TL transfers"
    USERS ||--o{ DOCTOR_ASSIGNMENTS : "handles TL assignment"
    DOCTORS ||--o{ DOCTOR_NOTES : "has"
    DOCTORS ||--o{ VISITS : "receives"
    
    VISITS ||--o{ VISIT_STATUS_HISTORY : "logs status transitions"
    VISITS ||--o{ GPS_LOGS : "logs locations"
    VISITS ||--o{ VISIT_PRODUCTS : "details"
    VISITS ||--o| VISIT_FEEDBACK : "has feedback"
    
    TASKS ||--o{ TASK_COMMENTS : "has"
    NOTIFICATIONS ||--o{ NOTIFICATION_READS : "tracks user opens"
```

---

## 3. Centralized Row Level Security (RLS) Helper Functions

Data isolation is managed by two primary definer functions, making security policy audits centralized and highly maintainable:

1. **`can_access_company(target_company_id UUID) RETURNS BOOLEAN`**
   - True if the session matches the company ID or if the user role is `admin`.
2. **`can_access_user(target_user_id UUID) RETURNS BOOLEAN`**
   - True if the target user matches `auth.uid()`, or the user is an `admin`, or the user is a `manager`/`supervisor` and the target user reports recursively below them in the `organization_tree`.

### Reusable SQL Code:
```sql
CREATE POLICY company_isolation_policy ON public.companies
    FOR ALL USING (can_access_company(id) AND deleted_at IS NULL);

CREATE POLICY user_isolation_policy ON public.users
    FOR ALL USING (can_access_user(id) AND deleted_at IS NULL);

CREATE POLICY user_devices_policy ON public.user_devices
    FOR ALL USING (can_access_user(user_id));
```

---

## 4. Index Optimization

Created indexed mappings for native mobile synchronization queries:
* **Devices indices**: `idx_user_devices_uid` and `idx_user_devices_did` for push notification lookups.
* **Composite path index**: `idx_org_tree_path` on `organization_tree(path)` for hierarchical RLS matches.
* **History indexes**: `idx_doctor_assignments_doc`, `idx_visit_status_history_visit`, and `idx_gps_logs_visit` to prevent table scans during transfers and status queries.
* **Audit index**: `idx_audit_logs_record` on `(company_id, table_name, record_id)` for audit tracing.
* **Sync index**: `idx_sync_queue_status` on `(company_id, status)` for polling pending synchronization queues.
