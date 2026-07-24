-- FULL DATABASE SETUP FOR TIFFYNZ ERP
-- Run this script in your Supabase SQL Editor to initialize all necessary tables.

-- ==========================================
-- 1. USER PROFILES & STATS
-- ==========================================

CREATE TABLE IF NOT EXISTS public.user_profiles (
    uid TEXT PRIMARY KEY,
    phone_number TEXT NOT NULL,
    name TEXT NOT NULL,
    address TEXT,
    college_workplace TEXT,
    gender TEXT,
    dob DATE,
    hostel_pg TEXT,
    room_number TEXT,
    cluster_active BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.user_stats (
    uid TEXT PRIMARY KEY REFERENCES public.user_profiles(uid) ON DELETE CASCADE,
    meals_ordered INTEGER DEFAULT 0,
    wallet_balance DECIMAL(10,2) DEFAULT 0.00,
    meals_skipped INTEGER DEFAULT 0,
    plan_type TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.riders (
    id TEXT PRIMARY KEY,
    uid TEXT REFERENCES public.user_profiles(uid) ON DELETE CASCADE,
    name TEXT NOT NULL,
    phone TEXT NOT NULL,
    vehicle TEXT,
    verification_status TEXT DEFAULT 'pending',
    license_status TEXT DEFAULT 'Pending',
    aadhaar_status TEXT DEFAULT 'Pending',
    selfie_status TEXT DEFAULT 'Pending',
    document_url TEXT,
    is_online BOOLEAN DEFAULT false,
    deliveries_today INTEGER DEFAULT 0,
    total_deliveries INTEGER DEFAULT 0,
    delayed_deliveries INTEGER DEFAULT 0,
    avg_delivery_minutes INTEGER DEFAULT 0,
    rating DECIMAL(3,2) DEFAULT 5.00,
    earnings DECIMAL(10,2) DEFAULT 0.00,
    total_settled DECIMAL(10,2) DEFAULT 0.00,
    total_pending DECIMAL(10,2) DEFAULT 0.00,
    bank_name TEXT,
    account_holder TEXT,
    account_number TEXT,
    ifsc_code TEXT,
    auto_settlement BOOLEAN DEFAULT true,
    settlement_schedule TEXT DEFAULT 'Daily',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

-- ==========================================
-- 2. MENU & MEAL MANAGEMENT
-- ==========================================

CREATE TABLE IF NOT EXISTS public.menus (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    title TEXT NOT NULL,
    menutype TEXT NOT NULL, -- 'Lunch' or 'Dinner'
    items TEXT[] NOT NULL DEFAULT '{}',
    price INTEGER NOT NULL DEFAULT 0,
    addons TEXT[] NOT NULL DEFAULT '{}',
    is_veg BOOLEAN NOT NULL DEFAULT true,
    is_special BOOLEAN NOT NULL DEFAULT false,
    scheduled_date TIMESTAMP WITH TIME ZONE NOT NULL,
    start_time TEXT NOT NULL DEFAULT '07:00',
    end_time TEXT NOT NULL DEFAULT '08:30',
    image_url TEXT,
    kitchen_id TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

-- ==========================================
-- 3. ORDERS & TRANSACTIONS
-- ==========================================

CREATE TABLE IF NOT EXISTS public.orders (
    id TEXT PRIMARY KEY, -- Using ORD-XXXX format
    uid TEXT REFERENCES public.user_profiles(uid) ON DELETE CASCADE,
    meal_name TEXT NOT NULL,
    description TEXT,
    location TEXT,
    time_slot TEXT,
    status TEXT NOT NULL DEFAULT 'Preparing', -- 'Preparing', 'On The Way', 'Delivered'
    is_skipped BOOLEAN DEFAULT false,
    price TEXT DEFAULT '₹0',
    kitchen_id TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

-- ==========================================
-- 4. OFFERS & SUBSCRIPTIONS
-- ==========================================

CREATE TABLE IF NOT EXISTS public.special_offers (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    subtitle TEXT,
    description TEXT,
    image_url TEXT,
    discount_amount DECIMAL(10,2) DEFAULT 0.00,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.subscription_plans (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    price TEXT NOT NULL,
    features TEXT[] DEFAULT '{}',
    is_popular BOOLEAN DEFAULT false,
    period TEXT NOT NULL -- 'Monthly', '3 Months', etc.
);

CREATE TABLE IF NOT EXISTS public.extra_items (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    subtitle TEXT,
    price INTEGER NOT NULL,
    image TEXT
);

-- ==========================================
-- 5. CUSTOMER QUERIES
-- ==========================================

CREATE TABLE IF NOT EXISTS public.queries (
    id TEXT PRIMARY KEY,
    uid TEXT REFERENCES public.user_profiles(uid) ON DELETE CASCADE,
    description TEXT NOT NULL,
    priority TEXT DEFAULT 'NORMAL', -- 'LOW', 'MEDIUM', 'HIGH PRIORITY'
    status TEXT DEFAULT 'Open', -- 'Open', 'Resolved', 'Closed'
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

-- ==========================================
-- 6. SECURITY (Enable RLS & Policies)
-- ==========================================

-- Enable RLS on all tables
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.menus ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.special_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.extra_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.queries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.riders ENABLE ROW LEVEL SECURITY;

-- Create broad policies for Admin Access (Authenticated Users)
DO $$ 
DECLARE
    t text;
BEGIN
    FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' 
    LOOP
        EXECUTE format('DROP POLICY IF EXISTS "Admin All Access" ON public.%I', t);
        EXECUTE format('CREATE POLICY "Admin All Access" ON public.%I FOR ALL USING (true)', t);
    END LOOP;
END $$;

-- ==========================================
-- 7. TRIGGERS FOR UPDATED_AT
-- ==========================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

DO $$ 
DECLARE
    t text;
BEGIN
    FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename IN ('user_profiles', 'user_stats', 'menus', 'orders', 'special_offers', 'riders')
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS update_%I_updated_at ON public.%I', t, t);
        EXECUTE format('CREATE TRIGGER update_%I_updated_at BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column()', t, t);
    END LOOP;
END $$;

-- ==========================================
-- 8. PATCH: Add missing columns to riders (safe for existing deployments)
-- ==========================================

ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS total_settled DECIMAL(10,2) DEFAULT 0.00;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS total_pending DECIMAL(10,2) DEFAULT 0.00;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS uid TEXT;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS bank_name TEXT;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS account_holder TEXT;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS account_number TEXT;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS ifsc_code TEXT;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS auto_settlement BOOLEAN DEFAULT true;
ALTER TABLE public.riders ADD COLUMN IF NOT EXISTS settlement_schedule TEXT DEFAULT 'Daily';
