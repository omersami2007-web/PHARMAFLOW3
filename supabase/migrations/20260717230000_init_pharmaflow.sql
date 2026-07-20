-- PharmaFlow Enterprise Database Migration Script (Phase 3 Final)
-- Target: Supabase / PostgreSQL (15+)
-- Description: Consolidated schema, auth synchronization triggers, multi-device tracking, history tables, GPS logging, and RLS helpers.

-- Drop existing functions/triggers first to prevent signature mismatches
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users CASCADE;
DROP TRIGGER IF EXISTS on_auth_user_updated ON auth.users CASCADE;
DROP TRIGGER IF EXISTS on_auth_user_deleted ON auth.users CASCADE;

DROP FUNCTION IF EXISTS public.handle_new_auth_user() CASCADE;
DROP FUNCTION IF EXISTS public.handle_update_auth_user() CASCADE;
DROP FUNCTION IF EXISTS public.handle_delete_auth_user() CASCADE;
DROP FUNCTION IF EXISTS public.get_auth_company_id() CASCADE;
DROP FUNCTION IF EXISTS public.get_auth_role() CASCADE;
DROP FUNCTION IF EXISTS public.is_under_parent(UUID, UUID) CASCADE;
DROP FUNCTION IF EXISTS public.can_access_company(UUID) CASCADE;
DROP FUNCTION IF EXISTS public.can_access_user(UUID) CASCADE;
DROP FUNCTION IF EXISTS public.calculate_org_tree_path() CASCADE;
DROP FUNCTION IF EXISTS public.log_doctor_assignment_change() CASCADE;
DROP FUNCTION IF EXISTS public.log_doctor_initial_assignment() CASCADE;
DROP FUNCTION IF EXISTS public.log_visit_status_change() CASCADE;
DROP FUNCTION IF EXISTS public.update_updated_at_column() CASCADE;

-- Drop existing tables to ensure clean rebuild
DROP TABLE IF EXISTS public.audit_logs CASCADE;
DROP TABLE IF EXISTS public.activity_logs CASCADE;
DROP TABLE IF EXISTS public.sync_logs CASCADE;
DROP TABLE IF EXISTS public.sync_queue CASCADE;
DROP TABLE IF EXISTS public.attachments CASCADE;
DROP TABLE IF EXISTS public.doctor_files CASCADE;
DROP TABLE IF EXISTS public.files CASCADE;
DROP TABLE IF EXISTS public.import_history CASCADE;
DROP TABLE IF EXISTS public.google_sheet_connections CASCADE;
DROP TABLE IF EXISTS public.excel_imports CASCADE;
DROP TABLE IF EXISTS public.dashboard_widgets CASCADE;
DROP TABLE IF EXISTS public.reports CASCADE;
DROP TABLE IF EXISTS public.notification_reads CASCADE;
DROP TABLE IF EXISTS public.notifications CASCADE;
DROP TABLE IF EXISTS public.notification_templates CASCADE;
DROP TABLE IF EXISTS public.task_comments CASCADE;
DROP TABLE IF EXISTS public.tasks CASCADE;
DROP TABLE IF EXISTS public.visit_products CASCADE;
DROP TABLE IF EXISTS public.visit_feedback CASCADE;
DROP TABLE IF EXISTS public.gps_logs CASCADE;
DROP TABLE IF EXISTS public.visit_status_history CASCADE;
DROP TABLE IF EXISTS public.visits CASCADE;
DROP TABLE IF EXISTS public.products CASCADE;
DROP TABLE IF EXISTS public.product_categories CASCADE;
DROP TABLE IF EXISTS public.brands CASCADE;
DROP TABLE IF EXISTS public.doctor_assignments CASCADE;
DROP TABLE IF EXISTS public.doctor_notes CASCADE;
DROP TABLE IF EXISTS public.doctors CASCADE;
DROP TABLE IF EXISTS public.doctor_classifications CASCADE;
DROP TABLE IF EXISTS public.doctor_specialties CASCADE;
DROP TABLE IF EXISTS public.subscriptions CASCADE;
DROP TABLE IF EXISTS public.company_settings CASCADE;
DROP TABLE IF EXISTS public.organization_tree CASCADE;
DROP TABLE IF EXISTS public.user_devices CASCADE;
DROP TABLE IF EXISTS public.users CASCADE;
DROP TABLE IF EXISTS public.permissions CASCADE;
DROP TABLE IF EXISTS public.roles CASCADE;
DROP TABLE IF EXISTS public.companies CASCADE;

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================================
-- 1. CORE TABLES
-- ============================================================================

-- Companies (Tenant Isolation)
CREATE TABLE public.companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    license_key TEXT,
    country TEXT,
    timezone TEXT,
    currency TEXT,
    logo_url TEXT,
    created_by UUID,
    updated_by UUID,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- Seed default company to prevent FK violations during direct dashboard signups
INSERT INTO public.companies (id, name, slug) VALUES
('00000000-0000-0000-0000-000000000000'::uuid, 'Default Tenant', 'default-tenant')
ON CONFLICT (id) DO NOTHING;

-- Roles Normalized Definition Table
CREATE TABLE public.roles (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Seed static roles
INSERT INTO public.roles (id, name, description) VALUES
('admin', 'Administrator', 'Full system-wide administrative capabilities'),
('manager', 'Manager', 'Manages users and records under their tree hierarchy'),
('supervisor', 'Supervisor', 'Oversees and reviews team leader activities'),
('team_leader', 'Team Leader', 'Coordinates activities, smart alerts, and doctors');

-- Core Users Table (Linked to Supabase Auth)
CREATE TABLE public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    role_id VARCHAR(50) REFERENCES public.roles(id) NOT NULL,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    account_status VARCHAR(50) DEFAULT 'Active' CHECK (account_status IN ('Active', 'Suspended')),
    is_online BOOLEAN DEFAULT false,
    last_login TIMESTAMPTZ,
    last_sync TIMESTAMPTZ,
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    created_by UUID,
    updated_by UUID,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- Dedicated User Devices Table (Multi-Device Support)
CREATE TABLE public.user_devices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    device_id TEXT NOT NULL,
    device_name TEXT,
    device_os TEXT,
    app_version TEXT,
    push_token TEXT,
    last_login TIMESTAMPTZ,
    last_seen TIMESTAMPTZ DEFAULT now() NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    UNIQUE(user_id, device_id)
);

-- Organization Hierarchy Tree Table
CREATE TABLE public.organization_tree (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE UNIQUE NOT NULL,
    parent_user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    depth INTEGER DEFAULT 0 NOT NULL,
    path TEXT,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Company Configuration Settings
CREATE TABLE public.company_settings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE UNIQUE NOT NULL,
    settings JSONB DEFAULT '{}'::jsonb NOT NULL,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Subscription Status and Plans
CREATE TABLE public.subscriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE UNIQUE NOT NULL,
    plan_name VARCHAR(100) NOT NULL DEFAULT 'Standard',
    status VARCHAR(50) NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Past Due', 'Unpaid', 'Cancelled')),
    expires_at TIMESTAMPTZ NOT NULL,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- ============================================================================
-- 2. DOCTORS TABLES
-- ============================================================================

CREATE TABLE public.doctor_specialties (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    description TEXT
);

CREATE TABLE public.doctor_classifications (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT
);

-- Doctors Main Table
CREATE TABLE public.doctors (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    team_leader_id UUID REFERENCES public.users(id) ON DELETE RESTRICT,
    name VARCHAR(255) NOT NULL,
    specialty_id INT REFERENCES public.doctor_specialties(id),
    classification_id INT REFERENCES public.doctor_classifications(id),
    email VARCHAR(255),
    phone VARCHAR(50),
    area VARCHAR(100),
    priority VARCHAR(50) DEFAULT 'Medium' CHECK (priority IN ('High', 'Medium', 'Low')),
    tags TEXT[],
    google_sheet_row_id TEXT,
    excel_row_id TEXT,
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- Doctor Transfer / Assignment History Table
CREATE TABLE public.doctor_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_id UUID REFERENCES public.doctors(id) ON DELETE CASCADE NOT NULL,
    team_leader_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    assigned_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
    assigned_from TIMESTAMPTZ DEFAULT now() NOT NULL,
    assigned_to TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Doctor Notes / Appraisals
CREATE TABLE public.doctor_notes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    doctor_id UUID REFERENCES public.doctors(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    created_by UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- ============================================================================
-- 3. BRANDS & PRODUCTS TABLES
-- ============================================================================

CREATE TABLE public.product_categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    description TEXT
);

-- Brands Table (Category -> Brand)
CREATE TABLE public.brands (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    category_id INT REFERENCES public.product_categories(id) ON DELETE SET NULL,
    brand_name TEXT NOT NULL,
    active BOOLEAN DEFAULT true,
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- Products Table (Brand -> Product)
CREATE TABLE public.products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    brand_id UUID REFERENCES public.brands(id) ON DELETE CASCADE NOT NULL,
    name VARCHAR(255) NOT NULL,
    sku VARCHAR(100) NOT NULL,
    price NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    category_id INT REFERENCES public.product_categories(id) ON DELETE SET NULL,
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID,
    UNIQUE (company_id, sku)
);

-- ============================================================================
-- 4. VISITS TABLES
-- ============================================================================

-- Medical detail visits
CREATE TABLE public.visits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    doctor_id UUID REFERENCES public.doctors(id) ON DELETE CASCADE NOT NULL,
    conducted_by UUID REFERENCES public.users(id) ON DELETE RESTRICT NOT NULL,
    visit_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status TEXT DEFAULT 'draft' CHECK (status IN ('draft', 'submitted', 'approved', 'rejected')),
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- Visit Status Workflow History
CREATE TABLE public.visit_status_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    visit_id UUID REFERENCES public.visits(id) ON DELETE CASCADE NOT NULL,
    previous_status TEXT,
    new_status TEXT NOT NULL,
    changed_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
    changed_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- GPS Tracking Log Table
CREATE TABLE public.gps_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    visit_id UUID REFERENCES public.visits(id) ON DELETE CASCADE NOT NULL,
    latitude NUMERIC(9, 6) NOT NULL,
    longitude NUMERIC(9, 6) NOT NULL,
    accuracy NUMERIC(6, 2),
    timestamp TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Relational table linking products detailed during a specific visit
CREATE TABLE public.visit_products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    visit_id UUID REFERENCES public.visits(id) ON DELETE CASCADE NOT NULL,
    product_id UUID REFERENCES public.products(id) ON DELETE RESTRICT NOT NULL,
    UNIQUE(visit_id, product_id)
);

-- Quality feedback on visit
CREATE TABLE public.visit_feedback (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    visit_id UUID REFERENCES public.visits(id) ON DELETE CASCADE UNIQUE NOT NULL,
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comments TEXT,
    prescription_qty INT DEFAULT 0,
    support_activity VARCHAR(255),
    quick_notes TEXT,
    follow_up_required BOOLEAN DEFAULT FALSE,
    follow_up_notes TEXT
);

-- ============================================================================
-- 5. TASKS TABLES
-- ============================================================================

CREATE TABLE public.tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    assigned_to UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    created_by UUID REFERENCES public.users(id) ON DELETE RESTRICT NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    due_date TIMESTAMPTZ NOT NULL,
    status VARCHAR(50) DEFAULT 'Pending' CHECK (status IN ('Pending', 'In Progress', 'Completed', 'Archived')),
    completed_at TIMESTAMPTZ,
    sync_version BIGINT DEFAULT 1 NOT NULL,
    last_synced_at TIMESTAMPTZ,
    updated_by_device TEXT,
    conflict_state TEXT,
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

CREATE TABLE public.task_comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID REFERENCES public.tasks(id) ON DELETE CASCADE NOT NULL,
    author_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    comment TEXT NOT NULL,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- ============================================================================
-- 6. NOTIFICATIONS TABLES
-- ============================================================================

CREATE TABLE public.notification_templates (
    id SERIAL PRIMARY KEY,
    title_template VARCHAR(255) NOT NULL,
    body_template TEXT NOT NULL,
    type VARCHAR(100) NOT NULL
);

CREATE TABLE public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    recipient_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- Notification Read Logs for multi-user delivery support
CREATE TABLE public.notification_reads (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    notification_id UUID REFERENCES public.notifications(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    read_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- ============================================================================
-- 7. REPORTS TABLES
-- ============================================================================

CREATE TABLE public.reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    created_by UUID REFERENCES public.users(id) ON DELETE RESTRICT NOT NULL,
    name VARCHAR(255) NOT NULL,
    filters JSONB DEFAULT '{}'::jsonb NOT NULL,
    data JSONB NOT NULL,
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

CREATE TABLE public.dashboard_widgets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    widget_type VARCHAR(100) NOT NULL,
    layout_config JSONB DEFAULT '{}'::jsonb NOT NULL
);

-- ============================================================================
-- 8. IMPORT TABLES
-- ============================================================================

CREATE TABLE public.excel_imports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    imported_by UUID REFERENCES public.users(id) ON DELETE RESTRICT NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    status VARCHAR(50) DEFAULT 'Processing' CHECK (status IN ('Processing', 'Completed', 'Failed')),
    records_count INT DEFAULT 0,
    errors JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE public.google_sheet_connections (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    spreadsheet_id TEXT NOT NULL,
    sheet_name VARCHAR(100) NOT NULL,
    sync_interval_minutes INT DEFAULT 60,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE public.import_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    import_type VARCHAR(50) NOT NULL, -- 'EXCEL', 'GOOGLE_SHEETS'
    connection_or_file_ref TEXT NOT NULL,
    status VARCHAR(50) NOT NULL,
    processed_rows INTEGER DEFAULT 0 NOT NULL,
    inserted_rows INTEGER DEFAULT 0 NOT NULL,
    updated_rows INTEGER DEFAULT 0 NOT NULL,
    failed_rows INTEGER DEFAULT 0 NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- ============================================================================
-- 9. SINGLE FILES TABLE (Consolidated Attachment / Storage Reference)
-- ============================================================================

CREATE TABLE public.files (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    entity_type TEXT NOT NULL CHECK (entity_type IN ('doctor', 'visit', 'report', 'task', 'notification')),
    entity_id UUID NOT NULL,
    file_type TEXT NOT NULL,
    file_name TEXT,
    file_url TEXT NOT NULL,
    mime_type TEXT,
    file_size BIGINT,
    checksum TEXT,
    uploaded_by UUID REFERENCES public.users(id) ON DELETE CASCADE,
    created_by UUID REFERENCES public.users(id),
    updated_by UUID REFERENCES public.users(id),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    deleted_at TIMESTAMPTZ,
    deleted_by UUID
);

-- ============================================================================
-- 10. SYNCHRONIZATION TABLES
-- ============================================================================

CREATE TABLE public.sync_queue (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    operation VARCHAR(50) NOT NULL CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
    table_name VARCHAR(100) NOT NULL,
    record_id UUID NOT NULL,
    payload JSONB NOT NULL,
    attempts INT DEFAULT 0,
    status VARCHAR(50) DEFAULT 'Pending' CHECK (status IN ('Pending', 'Failed', 'Synced')),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE public.sync_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    queue_id UUID REFERENCES public.sync_queue(id) ON DELETE SET NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    status VARCHAR(50) NOT NULL,
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- ============================================================================
-- 11. AUDIT LOGS
-- ============================================================================

CREATE TABLE public.audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES public.companies(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    table_name VARCHAR(100) NOT NULL,
    record_id UUID NOT NULL,
    action TEXT NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE', 'LOGIN', 'LOGOUT', 'IMPORT', 'EXPORT', 'SYNC')),
    action_description TEXT NOT NULL,
    old_data JSONB,
    new_data JSONB,
    device TEXT,
    ip_address VARCHAR(45),
    timestamp TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- ============================================================================
-- INDEXES & PERFORMANCE OPTIMIZATION
-- ============================================================================

-- Core indexes
CREATE INDEX idx_users_company ON public.users(company_id);
CREATE INDEX idx_users_role_id ON public.users(role_id);
CREATE INDEX idx_user_devices_uid ON public.user_devices(user_id);
CREATE INDEX idx_user_devices_did ON public.user_devices(device_id);
CREATE INDEX idx_org_tree_company ON public.organization_tree(company_id);
CREATE INDEX idx_org_tree_parents ON public.organization_tree(user_id, parent_user_id);
CREATE INDEX idx_org_tree_path ON public.organization_tree(path);

-- Doctors indexes
CREATE INDEX idx_doctors_company ON public.doctors(company_id);
CREATE INDEX idx_doctors_team_leader ON public.doctors(team_leader_id);
CREATE INDEX idx_doctor_assignments_doc ON public.doctor_assignments(doctor_id);
CREATE INDEX idx_doctor_assignments_tl ON public.doctor_assignments(team_leader_id);

-- Products & Brands indexes
CREATE INDEX idx_brands_company ON public.brands(company_id);
CREATE INDEX idx_products_company ON public.products(company_id);
CREATE INDEX idx_products_brand ON public.products(brand_id);

-- Visits indexes
CREATE INDEX idx_visits_company ON public.visits(company_id);
CREATE INDEX idx_visits_doctor ON public.visits(doctor_id);
CREATE INDEX idx_visits_conducted_by ON public.visits(conducted_by);
CREATE INDEX idx_visit_status_history_visit ON public.visit_status_history(visit_id);
CREATE INDEX idx_gps_logs_visit ON public.gps_logs(visit_id);

-- Tasks indexes
CREATE INDEX idx_tasks_company ON public.tasks(company_id);
CREATE INDEX idx_tasks_assigned ON public.tasks(assigned_to);

-- Files & Reads indexes
CREATE INDEX idx_files_entity ON public.files(entity_type, entity_id);
CREATE INDEX idx_files_company ON public.files(company_id);
CREATE INDEX idx_notification_reads_notif ON public.notification_reads(notification_id);
CREATE INDEX idx_notification_reads_user ON public.notification_reads(user_id);

-- Sync and audit indexes
CREATE INDEX idx_sync_queue_status ON public.sync_queue(company_id, status);
CREATE INDEX idx_audit_logs_record ON public.audit_logs(company_id, table_name, record_id);
CREATE INDEX idx_audit_logs_timestamp ON public.audit_logs(timestamp DESC);

-- ============================================================================
-- HELPER FUNCTIONS FOR HIERARCHY PATHS & SECURITY RULES (RLS)
-- ============================================================================

-- Get company_id of the currently logged-in auth user
CREATE OR REPLACE FUNCTION public.get_auth_company_id()
RETURNS UUID AS $$
    SELECT company_id FROM public.users WHERE id = auth.uid() AND deleted_at IS NULL;
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Get role_id of the currently logged-in auth user
CREATE OR REPLACE FUNCTION public.get_auth_role()
RETURNS text AS $$
    SELECT role_id FROM public.users WHERE id = auth.uid() AND deleted_at IS NULL;
$$ LANGUAGE sql STABLE SECURITY DEFINER;

-- Checks if a target user lies under a parent user in the hierarchy path strictly
CREATE OR REPLACE FUNCTION public.is_under_parent(target_id UUID, parent_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    parent_path TEXT;
    target_path TEXT;
BEGIN
    IF target_id = parent_id THEN
        RETURN FALSE;
    END IF;

    SELECT path INTO parent_path FROM public.organization_tree WHERE user_id = parent_id;
    SELECT path INTO target_path FROM public.organization_tree WHERE user_id = target_id;

    IF parent_path IS NULL OR target_path IS NULL THEN
        RETURN FALSE;
    END IF;

    -- Return true if target's path starts with parent's path followed by '/'
    RETURN target_path LIKE parent_path || '/%';
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

-- ============================================================================
-- CENTRALIZED RLS HELPER VALIDATORS
-- ============================================================================

-- Evaluates if the authenticated user has access to a target company
CREATE OR REPLACE FUNCTION public.can_access_company(target_company_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    auth_role text;
    auth_company_id UUID;
BEGIN
    IF auth.uid() IS NULL THEN
        RETURN FALSE;
    END IF;
    
    SELECT role_id, company_id INTO auth_role, auth_company_id FROM public.users WHERE id = auth.uid() AND deleted_at IS NULL;
    
    IF auth_role = 'admin' THEN
        RETURN TRUE;
    END IF;
    
    RETURN target_company_id = auth_company_id;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

-- Evaluates if the authenticated user has access to a target user profile under the hierarchy rules
CREATE OR REPLACE FUNCTION public.can_access_user(target_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    auth_user_id UUID;
    auth_role text;
    auth_company_id UUID;
    target_company_id UUID;
BEGIN
    auth_user_id := auth.uid();
    IF auth_user_id IS NULL THEN
        RETURN FALSE;
    END IF;

    SELECT role_id, company_id INTO auth_role, auth_company_id FROM public.users WHERE id = auth_user_id AND deleted_at IS NULL;
    IF auth_role = 'admin' THEN
        RETURN TRUE;
    END IF;

    SELECT company_id INTO target_company_id FROM public.users WHERE id = target_user_id AND deleted_at IS NULL;
    IF target_company_id IS NULL OR target_company_id <> auth_company_id THEN
        RETURN FALSE;
    END IF;

    IF auth_user_id = target_user_id THEN
        RETURN TRUE;
    END IF;

    IF auth_role IN ('manager', 'supervisor') THEN
        RETURN public.is_under_parent(target_user_id, auth_user_id);
    END IF;

    RETURN FALSE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- SUPABASE AUTH SYNCHRONIZATION TRIGGERS
-- ============================================================================

-- Insert trigger to automatically sync auth.users with public.users
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.users (
        id,
        company_id,
        email,
        role_id,
        first_name,
        last_name,
        created_at,
        updated_at
    ) VALUES (
        NEW.id,
        COALESCE((NEW.raw_user_meta_data->>'company_id')::uuid, '00000000-0000-0000-0000-000000000000'::uuid),
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'role_id', 'team_leader'),
        NEW.raw_user_meta_data->>'first_name',
        NEW.raw_user_meta_data->>'last_name',
        COALESCE(NEW.created_at, now()),
        COALESCE(NEW.updated_at, now())
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_auth_user();

-- Update trigger to automatically sync email, raw metadata, and soft deletion flags
CREATE OR REPLACE FUNCTION public.handle_update_auth_user()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE public.users
    SET 
        email = NEW.email,
        first_name = COALESCE(NEW.raw_user_meta_data->>'first_name', first_name),
        last_name = COALESCE(NEW.raw_user_meta_data->>'last_name', last_name),
        deleted_at = COALESCE((NEW.raw_user_meta_data->>'deleted_at')::timestamptz, deleted_at),
        account_status = COALESCE(NEW.raw_user_meta_data->>'account_status', account_status),
        updated_at = now()
    WHERE id = NEW.id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_updated
AFTER UPDATE ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_update_auth_user();

-- Delete trigger to automatically apply soft deletion in public profile
CREATE OR REPLACE FUNCTION public.handle_delete_auth_user()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE public.users
    SET 
        deleted_at = now(),
        account_status = 'Suspended'
    WHERE id = OLD.id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_deleted
BEFORE DELETE ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_delete_auth_user();

-- ============================================================================
-- TRIGGERS TO AUTOMATE PATH & DEPTH CALCULATION IN THE HIERARCHY TREE
-- ============================================================================

CREATE OR REPLACE FUNCTION public.calculate_org_tree_path()
RETURNS TRIGGER AS $$
DECLARE
    parent_path TEXT;
    parent_depth INT;
BEGIN
    IF NEW.parent_user_id IS NULL THEN
        NEW.depth := 0;
        NEW.path := NEW.user_id::text;
    ELSE
        SELECT path, depth INTO parent_path, parent_depth
        FROM public.organization_tree
        WHERE user_id = NEW.parent_user_id;
        
        IF FOUND THEN
            NEW.depth := parent_depth + 1;
            NEW.path := parent_path || '/' || NEW.user_id::text;
        ELSE
            NEW.depth := 1;
            NEW.path := NEW.parent_user_id::text || '/' || NEW.user_id::text;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_org_tree_path
BEFORE INSERT OR UPDATE OF parent_user_id, user_id ON public.organization_tree
FOR EACH ROW EXECUTE FUNCTION public.calculate_org_tree_path();

-- ============================================================================
-- TRIGGERS FOR ASSIGNMENT & STATUS WORKFLOW HISTORY LOGS
-- ============================================================================

-- Logs Doctor assignments changes
CREATE OR REPLACE FUNCTION public.log_doctor_assignment_change()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.team_leader_id IS DISTINCT FROM NEW.team_leader_id THEN
        UPDATE public.doctor_assignments
        SET assigned_to = now()
        WHERE doctor_id = NEW.id AND team_leader_id = OLD.team_leader_id AND assigned_to IS NULL;
        
        INSERT INTO public.doctor_assignments (doctor_id, team_leader_id, assigned_by, assigned_from)
        VALUES (NEW.id, NEW.team_leader_id, NEW.updated_by, now());
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_doctor_assignment_history
AFTER UPDATE OF team_leader_id ON public.doctors
FOR EACH ROW EXECUTE FUNCTION public.log_doctor_assignment_change();

-- Logs initial doctor assignment
CREATE OR REPLACE FUNCTION public.log_doctor_initial_assignment()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.team_leader_id IS NOT NULL THEN
        INSERT INTO public.doctor_assignments (doctor_id, team_leader_id, assigned_by, assigned_from)
        VALUES (NEW.id, NEW.team_leader_id, NEW.created_by, now());
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_doctor_initial_assignment
AFTER INSERT ON public.doctors
FOR EACH ROW EXECUTE FUNCTION public.log_doctor_initial_assignment();

-- Logs Visit Status Changes
CREATE OR REPLACE FUNCTION public.log_visit_status_change()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO public.visit_status_history (visit_id, previous_status, new_status, changed_by)
        VALUES (NEW.id, OLD.status, NEW.status, NEW.updated_by);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_visit_status_history
AFTER UPDATE OF status ON public.visits
FOR EACH ROW EXECUTE FUNCTION public.log_visit_status_change();

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.organization_tree ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.company_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctor_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctor_specialties ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctor_classifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.doctor_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.brands ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.visits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.visit_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.gps_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.visit_products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.visit_feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.task_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dashboard_widgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.excel_imports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.google_sheet_connections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.import_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.files ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sync_queue ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sync_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- RLS POLICIES USING CENTRALIZED ACCESS HELPERS
-- ----------------------------------------------------------------------------

CREATE POLICY company_isolation_policy ON public.companies
    FOR ALL USING (can_access_company(id) AND deleted_at IS NULL);

CREATE POLICY user_isolation_policy ON public.users
    FOR ALL USING (can_access_user(id) AND deleted_at IS NULL);

CREATE POLICY user_devices_policy ON public.user_devices
    FOR ALL USING (can_access_user(user_id));

CREATE POLICY org_tree_isolation_policy ON public.organization_tree
    FOR ALL USING (can_access_user(user_id) OR (parent_user_id IS NOT NULL AND can_access_user(parent_user_id)));

CREATE POLICY company_settings_policy ON public.company_settings
    FOR ALL USING (can_access_company(company_id) AND get_auth_role() = 'manager');

CREATE POLICY subscription_policy ON public.subscriptions
    FOR SELECT USING (can_access_company(company_id));

CREATE POLICY doctor_isolation_policy ON public.doctors
    FOR ALL USING (can_access_company(company_id) AND can_access_user(team_leader_id) AND deleted_at IS NULL);

CREATE POLICY doctor_assignments_policy ON public.doctor_assignments
    FOR SELECT USING (can_access_user(team_leader_id));

CREATE POLICY doctor_specialties_policy ON public.doctor_specialties FOR SELECT USING (true);
CREATE POLICY doctor_classifications_policy ON public.doctor_classifications FOR SELECT USING (true);

CREATE POLICY doctor_notes_policy ON public.doctor_notes
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.doctors d
            WHERE d.id = doctor_id
              AND d.deleted_at IS NULL
              AND can_access_company(d.company_id)
              AND can_access_user(d.team_leader_id)
        ) AND deleted_at IS NULL
    );

CREATE POLICY brands_isolation_policy ON public.brands
    FOR ALL USING (can_access_company(company_id) AND deleted_at IS NULL);

CREATE POLICY products_isolation_policy ON public.products
    FOR ALL USING (can_access_company(company_id) AND deleted_at IS NULL);

CREATE POLICY categories_policy ON public.product_categories FOR SELECT USING (true);

CREATE POLICY visits_isolation_policy ON public.visits
    FOR ALL USING (can_access_company(company_id) AND can_access_user(conducted_by) AND deleted_at IS NULL);

CREATE POLICY visit_status_history_policy ON public.visit_status_history
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.visits v
            WHERE v.id = visit_id
              AND v.deleted_at IS NULL
              AND can_access_company(v.company_id)
              AND can_access_user(v.conducted_by)
        )
    );

CREATE POLICY gps_logs_policy ON public.gps_logs
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.visits v
            WHERE v.id = visit_id
              AND v.deleted_at IS NULL
              AND can_access_company(v.company_id)
              AND can_access_user(v.conducted_by)
        )
    );

CREATE POLICY visit_products_policy ON public.visit_products
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.visits v
            WHERE v.id = visit_id
              AND v.deleted_at IS NULL
              AND can_access_company(v.company_id)
              AND can_access_user(v.conducted_by)
        )
    );

CREATE POLICY visit_feedback_policy ON public.visit_feedback
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.visits v
            WHERE v.id = visit_id
              AND v.deleted_at IS NULL
              AND can_access_company(v.company_id)
              AND can_access_user(v.conducted_by)
        )
    );

CREATE POLICY tasks_isolation_policy ON public.tasks
    FOR ALL USING (can_access_company(company_id) AND (can_access_user(assigned_to) OR can_access_user(created_by)) AND deleted_at IS NULL);

CREATE POLICY task_comments_policy ON public.task_comments
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.tasks t
            WHERE t.id = task_id
              AND t.deleted_at IS NULL
              AND can_access_company(t.company_id)
              AND (can_access_user(t.assigned_to) OR can_access_user(t.created_by))
        ) AND deleted_at IS NULL
    );

CREATE POLICY notifications_isolation_policy ON public.notifications
    FOR ALL USING (can_access_company(company_id) AND can_access_user(recipient_id) AND deleted_at IS NULL);

CREATE POLICY notification_templates_policy ON public.notification_templates FOR SELECT USING (true);

CREATE POLICY notification_reads_policy ON public.notification_reads
    FOR ALL USING (can_access_user(user_id));

CREATE POLICY reports_isolation_policy ON public.reports
    FOR ALL USING (can_access_company(company_id) AND can_access_user(created_by) AND deleted_at IS NULL);

CREATE POLICY widgets_policy ON public.dashboard_widgets
    FOR ALL USING (user_id = auth.uid());

CREATE POLICY excel_imports_policy ON public.excel_imports
    FOR ALL USING (can_access_company(company_id) AND can_access_user(imported_by));

CREATE POLICY google_sheet_connections_policy ON public.google_sheet_connections
    FOR ALL USING (can_access_company(company_id) AND can_access_user(user_id));

CREATE POLICY import_history_policy ON public.import_history
    FOR SELECT USING (can_access_company(company_id));

CREATE POLICY files_isolation_policy ON public.files
    FOR ALL USING (
        can_access_company(company_id)
        AND deleted_at IS NULL
        AND (
            (entity_type = 'doctor' AND EXISTS (SELECT 1 FROM public.doctors d WHERE d.id = entity_id AND d.deleted_at IS NULL AND can_access_user(d.team_leader_id)))
            OR (entity_type = 'visit' AND EXISTS (SELECT 1 FROM public.visits v WHERE v.id = entity_id AND v.deleted_at IS NULL AND can_access_user(v.conducted_by)))
            OR (entity_type = 'task' AND EXISTS (SELECT 1 FROM public.tasks t WHERE t.id = entity_id AND t.deleted_at IS NULL AND (can_access_user(t.assigned_to) OR can_access_user(t.created_by))))
            OR (entity_type = 'report' AND EXISTS (SELECT 1 FROM public.reports r WHERE r.id = entity_id AND r.deleted_at IS NULL AND can_access_user(r.created_by)))
            OR (entity_type = 'notification' AND EXISTS (SELECT 1 FROM public.notifications n WHERE n.id = entity_id AND n.deleted_at IS NULL AND can_access_user(n.recipient_id)))
        )
    );

CREATE POLICY sync_queue_isolation_policy ON public.sync_queue
    FOR ALL USING (can_access_company(company_id) AND can_access_user(user_id));

CREATE POLICY sync_logs_isolation_policy ON public.sync_logs
    FOR ALL USING (can_access_user(user_id));

CREATE POLICY audit_logs_isolation_policy ON public.audit_logs
    FOR SELECT USING (can_access_company(company_id) AND can_access_user(user_id));

-- ============================================================================
-- TRADING / MODIFICATION TRIGGERS FOR TIMESTAMPS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_companies BEFORE UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_users BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_user_devices BEFORE UPDATE ON public.user_devices FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_organization_tree BEFORE UPDATE ON public.organization_tree FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_company_settings BEFORE UPDATE ON public.company_settings FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_subscriptions BEFORE UPDATE ON public.subscriptions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_doctors BEFORE UPDATE ON public.doctors FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_doctor_notes BEFORE UPDATE ON public.doctor_notes FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_brands BEFORE UPDATE ON public.brands FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_products BEFORE UPDATE ON public.products FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_visits BEFORE UPDATE ON public.visits FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_tasks BEFORE UPDATE ON public.tasks FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_task_comments BEFORE UPDATE ON public.task_comments FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_notifications BEFORE UPDATE ON public.notifications FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_reports BEFORE UPDATE ON public.reports FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
CREATE TRIGGER trigger_update_files BEFORE UPDATE ON public.files FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
