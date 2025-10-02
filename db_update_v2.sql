-- ============================================
-- CapitalFusion Platform Database Schema
-- Version 2.0 - Payment Optional
-- Created: October 1, 2025
-- 
-- Description: Investment and entrepreneurship platform database
-- Purpose: Connect investors with entrepreneurs for funding opportunities
-- ============================================

/*
OVERVIEW:
This database schema supports a comprehensive investment platform that facilitates
connections between entrepreneurs seeking funding and investors looking for opportunities.

Key Features:
- User management with role-based access (Investors, Entrepreneurs, Admins)
- KYC (Know Your Customer) verification system
- Business pitch creation and management
- Investment offer and deal tracking
- Secure document management
- Real-time messaging and meetings
- Community features and groups
- AI-powered recommendations
- Comprehensive analytics and reporting
- Optional subscription and payment features (can be enabled later)

STANDARD SQL COMPATIBILITY:
- Uses standard INTEGER, VARCHAR, TEXT, DECIMAL, DATE, TIMESTAMP types
- Compatible with PostgreSQL, MySQL, SQL Server, Oracle
- Custom enum types can be replaced with CHECK constraints if needed
- UUID types can be replaced with VARCHAR(36) if UUID not supported
*/

-- ============================================
-- ENUMERATION TYPES (PostgreSQL specific)
-- ============================================

CREATE TYPE user_role AS ENUM ('investor', 'entrepreneur', 'admin');

CREATE TYPE kyc_status AS ENUM (
    'not_submitted',
    'pending',
    'under_review',
    'approved',
    'rejected',
    'resubmission_required'
);

CREATE TYPE pitch_status AS ENUM (
    'draft',
    'pending_review',
    'approved',
    'rejected',
    'archived',
    'funded',
    'inactive'
);

CREATE TYPE investment_stage AS ENUM (
    'pre_seed',
    'seed',
    'series_a',
    'series_b',
    'series_c',
    'series_d',
    'growth',
    'ipo',
    'debt_financing'
);

CREATE TYPE offer_status AS ENUM (
    'pending',
    'viewed',
    'negotiating',
    'accepted',
    'rejected',
    'withdrawn',
    'expired'
);

-- Deal structure types (Shark Tank inspired)
CREATE TYPE deal_structure AS ENUM (
    'straight_equity',        -- Standard equity investment (most common)
    'royalty_only',          -- Royalty without equity (Kevin O'Leary special)
    'equity_plus_royalty',   -- Combination deal (equity + ongoing royalties)
    'line_of_credit',        -- Loan + equity deal
    'licensing',             -- License product for royalty payments
    'contingent',            -- Conditional on hitting milestones
    'convertible_note',      -- Debt that converts to equity later
    'revenue_share',         -- Percentage of revenue (no equity)
    'syndicate'              -- Multiple investors together
);

CREATE TYPE meeting_status AS ENUM (
    'scheduled',
    'in_progress',
    'completed',
    'cancelled',
    'rescheduled',
    'no_show'
);

CREATE TYPE document_type AS ENUM (
    'cnic_front',
    'cnic_back',
    'passport_front',
    'passport_back',
    'driving_license_front',
    'driving_license_back',
    'selfie_with_id',
    'liveness_video',
    'business_registration',
    'tax_document',
    'pitch_deck',
    'business_plan',
    'financial_projection',
    'legal_agreement',
    'nda',
    'other'
);

CREATE TYPE notification_type AS ENUM (
    'pitch_approved',
    'pitch_rejected',
    'pitch_viewed',
    'pitch_bookmarked',
    'new_offer',
    'offer_accepted',
    'offer_rejected',
    'offer_counter',
    'message_received',
    'meeting_scheduled',
    'meeting_reminder',
    'kyc_approved',
    'kyc_rejected',
    'kyc_resubmission_required',
    'new_pitch_match',
    'document_shared',
    'group_invitation',
    'system_alert'
);

CREATE TYPE account_tier AS ENUM ('free', 'basic', 'premium', 'enterprise');

CREATE TYPE activity_type AS ENUM (
    'login',
    'logout',
    'pitch_created',
    'pitch_viewed',
    'pitch_bookmarked',
    'offer_made',
    'document_uploaded',
    'message_sent',
    'profile_updated',
    'kyc_submitted'
);

-- ============================================
-- CORE USER MANAGEMENT TABLES
-- ============================================

CREATE TABLE profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role user_role NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone_number VARCHAR(20),
    profile_picture_url TEXT,
    bio TEXT,
    city VARCHAR(100),
    province VARCHAR(100),
    country VARCHAR(100) DEFAULT 'Pakistan',
    
    -- Account status and verification
    kyc_status kyc_status DEFAULT 'not_submitted',
    kyc_submitted_at TIMESTAMP WITH TIME ZONE,
    kyc_approved_at TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE,
    is_email_verified BOOLEAN DEFAULT FALSE,
    is_phone_verified BOOLEAN DEFAULT FALSE,
    
    -- Account tier (can be free forever or upgraded later)
    account_tier account_tier DEFAULT 'free',
    tier_upgraded_at TIMESTAMP WITH TIME ZONE,
    tier_expires_at TIMESTAMP WITH TIME ZONE,
    
    -- Activity tracking
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    onboarding_completed BOOLEAN DEFAULT FALSE,
    
    -- Legal compliance
    terms_accepted_at TIMESTAMP WITH TIME ZONE,
    privacy_policy_accepted_at TIMESTAMP WITH TIME ZONE,
    
    -- Audit timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Data validation constraints
    CONSTRAINT phone_format CHECK (
        phone_number IS NULL OR 
        phone_number ~ '^\+?[0-9]{10,15}$'
    ),
    CONSTRAINT email_format CHECK (
        email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
    )
);

-- Entrepreneur-specific profile information
CREATE TABLE entrepreneur_profiles (
    user_id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
    
    -- Company information
    company_name VARCHAR(255),
    industry VARCHAR(100) NOT NULL,
    business_type VARCHAR(100),
    founded_year INTEGER,
    
    -- Online presence
    website_url TEXT,
    linkedin_url TEXT,
    twitter_handle VARCHAR(100),
    
    -- Legal registration
    company_registration_number VARCHAR(100),
    tax_registration_number VARCHAR(100),
    secp_registration VARCHAR(100),
    
    -- Team and experience
    years_of_experience INTEGER,
    team_size INTEGER,
    
    -- Financial information
    current_revenue DECIMAL(15, 2),
    total_funding_raised DECIMAL(15, 2) DEFAULT 0.00,
    total_funding_sought DECIMAL(15, 2) DEFAULT 0.00,
    
    -- Platform statistics
    number_of_pitches INTEGER DEFAULT 0,
    successful_pitches INTEGER DEFAULT 0,
    pitch_views_total INTEGER DEFAULT 0,
    
    -- Audit timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT website_url_format CHECK (
        website_url IS NULL OR 
        website_url ~ '^https?://'
    ),
    CONSTRAINT funding_positive CHECK (
        total_funding_raised >= 0 AND 
        total_funding_sought >= 0
    ),
    CONSTRAINT founded_year_valid CHECK (
        founded_year IS NULL OR 
        (founded_year >= 1900 AND founded_year <= EXTRACT(YEAR FROM CURRENT_DATE))
    ),
    CONSTRAINT team_size_valid CHECK (
        team_size IS NULL OR team_size >= 1
    )
);

-- Investor-specific profile information
CREATE TABLE investor_profiles (
    user_id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
    
    -- Investor classification
    investor_type VARCHAR(50),
    
    -- Investment capacity and preferences
    investment_capacity DECIMAL(15, 2),
    available_capital DECIMAL(15, 2),
    minimum_investment DECIMAL(15, 2) DEFAULT 0.00,
    maximum_investment DECIMAL(15, 2),
    average_check_size DECIMAL(15, 2),
    
    -- Investment preferences
    preferred_industries TEXT,
    preferred_stages TEXT,
    preferred_locations TEXT,
    
    -- Investment history
    total_investments_made DECIMAL(15, 2) DEFAULT 0.00,
    number_of_investments INTEGER DEFAULT 0,
    active_investments INTEGER DEFAULT 0,
    portfolio_size INTEGER DEFAULT 0,
    successful_exits INTEGER DEFAULT 0,
    
    -- Professional information
    linkedin_url TEXT,
    website_url TEXT,
    investment_thesis TEXT,
    
    -- Platform preferences
    ai_recommendations_enabled BOOLEAN DEFAULT TRUE,
    email_notifications BOOLEAN DEFAULT TRUE,
    push_notifications BOOLEAN DEFAULT TRUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT investment_range_valid CHECK (
        maximum_investment IS NULL OR 
        minimum_investment IS NULL OR 
        maximum_investment >= minimum_investment
    ),
    CONSTRAINT investment_positive CHECK (
        investment_capacity IS NULL OR 
        investment_capacity >= 0
    ),
    CONSTRAINT available_capital_valid CHECK (
        available_capital IS NULL OR 
        investment_capacity IS NULL OR 
        available_capital <= investment_capacity
    ),
    CONSTRAINT investor_type_valid CHECK (
        investor_type IN ('angel', 'vc', 'private_equity', 'institutional', 'individual', 'family_office')
    )
);

-- ============================================
-- KYC VERIFICATION SYSTEM
-- ============================================

CREATE TABLE kyc_submissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    
    -- Submission tracking
    submission_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    review_date TIMESTAMP WITH TIME ZONE,
    reviewed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    status kyc_status DEFAULT 'pending',
    
    -- Review results
    rejection_reason TEXT,
    rejection_details TEXT,
    admin_notes TEXT,
    
    -- Personal identification
    full_legal_name VARCHAR(255) NOT NULL,
    date_of_birth DATE NOT NULL,
    nationality VARCHAR(100) DEFAULT 'Pakistani',
    cnic_passport_number VARCHAR(50) NOT NULL,
    
    -- Address information
    address_street TEXT NOT NULL,
    address_city VARCHAR(100) NOT NULL,
    address_province VARCHAR(100) NOT NULL,
    address_postal_code VARCHAR(20),
    address_country VARCHAR(100) DEFAULT 'Pakistan',
    
    -- Document URLs
    cnic_passport_front_url TEXT NOT NULL,
    cnic_passport_back_url TEXT NOT NULL,
    selfie_with_id_url TEXT NOT NULL,
    liveness_video_url TEXT,
    
    -- AI verification
    liveness_check_passed BOOLEAN,
    liveness_confidence_score DECIMAL(3, 2),
    face_match_passed BOOLEAN,
    face_match_confidence_score DECIMAL(3, 2),
    
    -- Business documents
    business_registration_url TEXT,
    tax_document_url TEXT,
    additional_documents TEXT,
    
    -- Resubmission tracking
    submission_count INTEGER DEFAULT 1,
    previous_submission_id UUID REFERENCES kyc_submissions(id) ON DELETE SET NULL,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT age_requirement CHECK (
        date_of_birth <= CURRENT_DATE - INTERVAL '18 years'
    ),
    CONSTRAINT liveness_score_range CHECK (
        liveness_confidence_score IS NULL OR 
        (liveness_confidence_score >= 0 AND liveness_confidence_score <= 1)
    ),
    CONSTRAINT face_match_score_range CHECK (
        face_match_confidence_score IS NULL OR 
        (face_match_confidence_score >= 0 AND face_match_confidence_score <= 1)
    )
);

CREATE UNIQUE INDEX idx_kyc_unique_pending_per_user ON kyc_submissions(user_id) 
WHERE status IN ('pending', 'under_review');

-- KYC document access audit
CREATE TABLE kyc_document_access_log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    kyc_submission_id UUID NOT NULL REFERENCES kyc_submissions(id) ON DELETE CASCADE,
    accessed_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    document_type document_type NOT NULL,
    access_reason TEXT,
    ip_address INET,
    accessed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- BUSINESS PITCH MANAGEMENT
-- ============================================

CREATE TABLE pitches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entrepreneur_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    
    -- Status
    status pitch_status DEFAULT 'draft',
    visibility VARCHAR(20) DEFAULT 'private',
    
    -- Basic info
    business_name VARCHAR(255) NOT NULL,
    slug VARCHAR(255) UNIQUE,
    industry VARCHAR(100) NOT NULL,
    sub_industry VARCHAR(100),
    business_type VARCHAR(100) NOT NULL,
    tagline TEXT,
    elevator_pitch TEXT,
    
    -- Business details
    overview TEXT NOT NULL,
    problem_statement TEXT NOT NULL,
    solution TEXT NOT NULL,
    target_market TEXT NOT NULL,
    market_size TEXT,
    business_model TEXT NOT NULL,
    revenue_streams TEXT,
    competitive_advantage TEXT,
    competitors_analysis TEXT,
    go_to_market_strategy TEXT,
    
    -- Investment requirements
    funding_required DECIMAL(15, 2) NOT NULL,
    equity_offered DECIMAL(5, 2),
    pre_money_valuation DECIMAL(15, 2),
    post_money_valuation DECIMAL(15, 2),
    current_valuation DECIMAL(15, 2),
    investment_stage investment_stage NOT NULL,
    use_of_funds TEXT,
    funding_deadline DATE,
    minimum_investment_amount DECIMAL(15, 2),
    
    -- Financial projections
    revenue_projections TEXT,
    profit_projections TEXT,
    customer_acquisition_cost DECIMAL(10, 2),
    lifetime_value DECIMAL(10, 2),
    burn_rate DECIMAL(12, 2),
    runway_months INTEGER,
    breakeven_timeline TEXT,
    
    -- Current traction
    current_revenue DECIMAL(15, 2) DEFAULT 0,
    monthly_recurring_revenue DECIMAL(15, 2) DEFAULT 0,
    customer_count INTEGER DEFAULT 0,
    user_count INTEGER DEFAULT 0,
    growth_rate DECIMAL(5, 2),
    key_metrics TEXT,
    milestones_achieved TEXT,
    
    -- Team info
    team_info TEXT,
    advisors TEXT,
    
    -- Engagement metrics
    views_count INTEGER DEFAULT 0,
    unique_views_count INTEGER DEFAULT 0,
    bookmarks_count INTEGER DEFAULT 0,
    offers_count INTEGER DEFAULT 0,
    messages_count INTEGER DEFAULT 0,
    shares_count INTEGER DEFAULT 0,
    average_view_duration INTEGER,
    
    -- AI analysis
    ai_quality_score DECIMAL(3, 2),
    ai_completeness_score DECIMAL(3, 2),
    ai_risk_score DECIMAL(3, 2),
    ai_potential_score DECIMAL(3, 2),
    ai_analysis TEXT,
    ai_generated_summary TEXT,
    ai_tags TEXT,
    ai_last_analyzed_at TIMESTAMP WITH TIME ZONE,
    
    -- Media
    logo_url TEXT,
    cover_image_url TEXT,
    pitch_deck_url TEXT,
    business_plan_url TEXT,
    financial_projections_url TEXT,
    product_demo_url TEXT,
    video_pitch_url TEXT,
    gallery_images TEXT,
    additional_documents TEXT,
    
    -- Admin fields
    submitted_for_review_at TIMESTAMP WITH TIME ZONE,
    reviewed_by UUID REFERENCES profiles(id) ON DELETE SET NULL,
    review_date TIMESTAMP WITH TIME ZONE,
    review_notes TEXT,
    rejection_reason TEXT,
    rejection_category VARCHAR(50),
    
    -- Featured content
    featured BOOLEAN DEFAULT FALSE,
    featured_until TIMESTAMP WITH TIME ZONE,
    
    -- SEO
    meta_title VARCHAR(255),
    meta_description TEXT,
    search_keywords TEXT,
    
    -- Public access
    is_publicly_listed BOOLEAN DEFAULT FALSE,
    public_preview_data TEXT,
    
    -- Timestamps
    published_at TIMESTAMP WITH TIME ZONE,
    archived_at TIMESTAMP WITH TIME ZONE,
    funded_at TIMESTAMP WITH TIME ZONE,
    last_modified_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT funding_positive CHECK (funding_required > 0),
    CONSTRAINT equity_range CHECK (
        equity_offered IS NULL OR 
        (equity_offered >= 0 AND equity_offered <= 100)
    ),
    CONSTRAINT visibility_valid CHECK (
        visibility IN ('public', 'private', 'investors_only')
    )
);

-- Pitch edit history
CREATE TABLE pitch_edit_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    edited_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    changes JSONB NOT NULL,
    edit_reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Pitch views
CREATE TABLE pitch_views (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    viewer_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    viewer_role user_role,
    session_id TEXT,
    duration_seconds INTEGER,
    sections_viewed TEXT[],
    documents_accessed TEXT[],
    referrer TEXT,
    device_type TEXT,
    ip_address INET,
    country TEXT,
    city TEXT,
    viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Pitch bookmarks
CREATE TABLE pitch_bookmarks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    folder_name TEXT DEFAULT 'General',
    priority TEXT DEFAULT 'medium',
    notes TEXT,
    tags TEXT[],
    reminder_date DATE,
    is_archived BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT unique_bookmark UNIQUE (pitch_id, investor_id)
);

-- ============================================
-- INVESTMENT OFFERS & DEALS
-- ============================================

CREATE TABLE investment_offers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    entrepreneur_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    offer_number TEXT UNIQUE,
    
    -- Deal structure (SHARK TANK STYLE!)
    deal_structure deal_structure DEFAULT 'straight_equity',
    
    -- Basic offer details
    offer_amount DECIMAL(15, 2) NOT NULL,
    equity_requested DECIMAL(5, 2),  -- Can be NULL for non-equity deals
    valuation_proposed DECIMAL(15, 2),
    pre_money_valuation DECIMAL(15, 2),  -- Company value before investment
    post_money_valuation DECIMAL(15, 2), -- Company value after investment
    
    -- ROYALTY DEAL FIELDS (Kevin O'Leary's favorite!)
    royalty_per_unit DECIMAL(10, 2),              -- Fixed $ amount per unit sold
    royalty_percentage DECIMAL(5, 2),              -- Or % of revenue
    royalty_cap DECIMAL(15, 2),                    -- Maximum total royalty
    royalty_until_recoup BOOLEAN DEFAULT FALSE,    -- Stop after recouping investment?
    perpetual_royalty_amount DECIMAL(10, 2),       -- Ongoing royalty after cap/recoup
    
    -- LINE OF CREDIT FIELDS (Loan + Equity combo)
    is_loan_component BOOLEAN DEFAULT FALSE,
    loan_amount DECIMAL(15, 2),
    interest_rate DECIMAL(5, 2),                   -- Annual interest rate %
    loan_term_months INTEGER,                       -- Repayment period
    monthly_payment DECIMAL(10, 2),
    
    -- LICENSING DEAL FIELDS (Lori Greiner special)
    is_licensing_deal BOOLEAN DEFAULT FALSE,
    licensing_fee DECIMAL(15, 2),                  -- Upfront licensing fee
    licensing_royalty_percentage DECIMAL(5, 2),    -- % of sales
    licensing_territory TEXT,                       -- Geographic rights
    licensing_duration_years INTEGER,               -- License term
    exclusive_license BOOLEAN DEFAULT FALSE,
    
    -- CONTINGENT OFFER FIELDS (Prove yourself first!)
    is_contingent BOOLEAN DEFAULT FALSE,
    contingency_conditions JSONB,                   -- e.g., {"sales_target": 500000, "timeframe_months": 6}
    contingency_deadline DATE,
    contingency_met BOOLEAN,
    contingency_verification_notes TEXT,
    
    -- CONVERTIBLE NOTE FIELDS (For advanced deals)
    is_convertible BOOLEAN DEFAULT FALSE,
    conversion_discount DECIMAL(5, 2),             -- Discount on next funding round
    interest_rate_note DECIMAL(5, 2),              -- Note interest rate
    maturity_date DATE,                             -- When note must convert
    valuation_cap DECIMAL(15, 2),                  -- Maximum conversion valuation
    
    -- MULTIPLE INVESTORS / SYNDICATE (Two sharks team up!)
    is_syndicate BOOLEAN DEFAULT FALSE,
    co_investor_ids UUID[],                        -- Array of co-investor IDs
    lead_investor_id UUID REFERENCES profiles(id),
    investor_split JSONB,                          -- How equity/returns split between sharks
    
    -- ADDITIONAL DEAL TERMS
    board_seat_requested BOOLEAN DEFAULT FALSE,
    advisory_role BOOLEAN DEFAULT FALSE,
    mentor_commitment_hours INTEGER,               -- Hours per month committed
    special_expertise_offered TEXT,                -- What value investor brings
    
    -- Original fields
    investment_type TEXT,
    terms_and_conditions TEXT,
    conditions JSONB,
    special_clauses TEXT,
    
    -- Communication
    initial_message TEXT,
    status offer_status DEFAULT 'pending',
    
    -- Negotiation
    counter_offers_count INTEGER DEFAULT 0,
    current_counter_offer JSONB,
    negotiation_history JSONB,
    previous_offer_id UUID REFERENCES investment_offers(id), -- Track counter offers
    
    -- Timelines
    offer_valid_until TIMESTAMP WITH TIME ZONE,
    due_diligence_period_days INTEGER DEFAULT 30,
    expected_close_date DATE,
    
    -- Status tracking
    viewed_at TIMESTAMP WITH TIME ZONE,
    accepted_at TIMESTAMP WITH TIME ZONE,
    rejected_at TIMESTAMP WITH TIME ZONE,
    rejected_reason TEXT,
    withdrawn_at TIMESTAMP WITH TIME ZONE,
    withdrawn_reason TEXT,
    expired_at TIMESTAMP WITH TIME ZONE,
    
    -- Documents
    term_sheet_url TEXT,
    nda_url TEXT,
    due_diligence_docs JSONB,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT offer_amount_positive CHECK (offer_amount > 0),
    CONSTRAINT equity_range CHECK (equity_requested IS NULL OR (equity_requested >= 0 AND equity_requested <= 100)),
    CONSTRAINT valid_royalty_pct CHECK (royalty_percentage IS NULL OR (royalty_percentage >= 0 AND royalty_percentage <= 100))
);

-- Offer activity log
CREATE TABLE offer_activity_log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_id UUID NOT NULL REFERENCES investment_offers(id) ON DELETE CASCADE,
    actor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    action TEXT NOT NULL,
    details JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Completed investments
CREATE TABLE investments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_id UUID NOT NULL REFERENCES investment_offers(id) ON DELETE CASCADE,
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    entrepreneur_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    deal_number TEXT UNIQUE,
    
    -- Deal structure (from accepted offer)
    deal_structure deal_structure NOT NULL,
    
    -- Core investment terms
    investment_amount DECIMAL(15, 2) NOT NULL,
    equity_acquired DECIMAL(5, 2),  -- NULL for non-equity deals
    agreed_valuation DECIMAL(15, 2),
    investment_type TEXT,
    investment_date DATE NOT NULL DEFAULT CURRENT_DATE,
    closing_date DATE,
    
    -- ROYALTY TRACKING (For royalty deals)
    royalty_per_unit DECIMAL(10, 2),
    royalty_percentage DECIMAL(5, 2),
    total_royalty_paid DECIMAL(15, 2) DEFAULT 0,
    royalty_cap DECIMAL(15, 2),
    royalty_payments_count INTEGER DEFAULT 0,
    last_royalty_payment_date DATE,
    next_royalty_payment_due DATE,
    
    -- LOAN TRACKING (For line of credit deals)
    loan_amount DECIMAL(15, 2),
    interest_rate DECIMAL(5, 2),
    total_interest_paid DECIMAL(15, 2) DEFAULT 0,
    principal_remaining DECIMAL(15, 2),
    loan_status VARCHAR(50), -- 'active', 'paid_off', 'defaulted', 'restructured'
    next_payment_date DATE,
    missed_payments_count INTEGER DEFAULT 0,
    
    -- LICENSING TRACKING (For licensing deals)
    licensing_fee DECIMAL(15, 2),
    licensing_royalty_percentage DECIMAL(5, 2),
    total_licensing_revenue DECIMAL(15, 2) DEFAULT 0,
    license_expiry_date DATE,
    license_status VARCHAR(50), -- 'active', 'expired', 'renewed', 'terminated'
    license_renewed_count INTEGER DEFAULT 0,
    
    -- SYNDICATE INFO (Multiple investors)
    is_syndicate BOOLEAN DEFAULT FALSE,
    co_investor_ids UUID[],
    lead_investor_id UUID,
    my_share_percentage DECIMAL(5, 2), -- This investor's share of the deal
    
    -- Legal documents
    signed_agreement_url TEXT,
    shareholders_agreement_url TEXT,
    board_resolution_url TEXT,
    legal_documents JSONB,
    
    -- Tracking
    status TEXT DEFAULT 'active', -- active, exited, defaulted, converted, bought_back
    current_value DECIMAL(15, 2),
    value_last_updated_at DATE,
    roi_percentage DECIMAL(8, 2),
    exit_value DECIMAL(15, 2),
    exit_date DATE,
    exit_type TEXT, -- acquisition, ipo, buyback, liquidation, etc.
    
    -- Board and mentorship
    board_seat_granted BOOLEAN DEFAULT FALSE,
    advisory_role_active BOOLEAN DEFAULT FALSE,
    mentor_hours_committed INTEGER,
    
    -- Performance
    milestones JSONB,
    performance_updates JSONB,
    
    -- Reporting
    next_reporting_date DATE,
    reporting_frequency TEXT DEFAULT 'quarterly',
    
    -- Notes
    investor_notes TEXT,
    entrepreneur_notes TEXT,
    relationship_manager UUID REFERENCES profiles(id),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT investment_positive CHECK (investment_amount > 0)
);

-- ============================================
-- SHARK TANK STYLE PAYMENT & MILESTONE TRACKING
-- ============================================

-- Royalty payment tracking (for royalty deals)
CREATE TABLE royalty_payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investment_id UUID NOT NULL REFERENCES investments(id) ON DELETE CASCADE,
    payment_period_start DATE NOT NULL,
    payment_period_end DATE NOT NULL,
    
    -- Sales data for period
    units_sold INTEGER,
    gross_revenue DECIMAL(15, 2),
    net_revenue DECIMAL(15, 2),
    
    -- Royalty calculation
    royalty_rate DECIMAL(10, 2), -- per unit or percentage
    royalty_amount DECIMAL(15, 2) NOT NULL,
    
    -- Payment status
    payment_status VARCHAR(50) DEFAULT 'pending', -- pending, paid, overdue, disputed
    due_date DATE, -- When royalty payment is due
    payment_date DATE,
    payment_method VARCHAR(50),
    transaction_reference VARCHAR(100),
    
    -- Supporting documents
    sales_report_document_id UUID,
    payment_receipt_document_id UUID,
    
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT positive_royalty CHECK (royalty_amount >= 0)
);

-- Loan payment tracking (for line of credit deals)
CREATE TABLE loan_payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investment_id UUID NOT NULL REFERENCES investments(id) ON DELETE CASCADE,
    payment_number INTEGER NOT NULL,
    
    -- Payment breakdown
    principal_amount DECIMAL(15, 2) NOT NULL,
    interest_amount DECIMAL(15, 2) NOT NULL,
    total_payment DECIMAL(15, 2) NOT NULL,
    
    -- Payment details
    due_date DATE NOT NULL,
    payment_date DATE,
    payment_status VARCHAR(50) DEFAULT 'scheduled', -- scheduled, paid, late, missed, waived
    days_late INTEGER DEFAULT 0,
    late_fee DECIMAL(10, 2) DEFAULT 0,
    
    -- Payment method
    payment_method VARCHAR(50),
    transaction_reference VARCHAR(100),
    receipt_document_id UUID,
    
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT positive_payment CHECK (total_payment > 0)
);

-- Milestones for contingent deals (prove yourself first!)
CREATE TABLE deal_milestones (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_id UUID REFERENCES investment_offers(id) ON DELETE CASCADE,
    investment_id UUID REFERENCES investments(id) ON DELETE CASCADE,
    
    -- Milestone details
    milestone_title VARCHAR(255) NOT NULL,
    milestone_description TEXT,
    milestone_type VARCHAR(50), -- revenue_target, user_count, product_launch, partnership, etc.
    
    -- Target and actual
    target_value DECIMAL(15, 2),
    target_metric VARCHAR(100), -- e.g., "monthly_revenue", "total_users", "stores_opened"
    actual_value DECIMAL(15, 2),
    
    -- Status
    status VARCHAR(50) DEFAULT 'pending', -- pending, in_progress, achieved, failed, waived
    deadline DATE,
    achieved_at TIMESTAMP WITH TIME ZONE,
    
    -- Consequences
    investment_release_amount DECIMAL(15, 2), -- Money released upon achievement
    equity_adjustment DECIMAL(5, 2), -- Equity change if achieved/failed
    bonus_payment DECIMAL(15, 2), -- Bonus if achieved early
    
    -- Verification
    verified_by UUID REFERENCES profiles(id),
    verification_document_id UUID,
    verification_notes TEXT,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Due diligence checklist (investor verification process)
CREATE TABLE due_diligence_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_id UUID NOT NULL REFERENCES investment_offers(id) ON DELETE CASCADE,
    
    -- Item details
    item_category VARCHAR(100), -- financial, legal, technical, market, team, ip, etc.
    item_title VARCHAR(255) NOT NULL,
    item_description TEXT,
    priority VARCHAR(20) DEFAULT 'medium', -- low, medium, high, critical
    
    -- Status
    status VARCHAR(50) DEFAULT 'pending', -- pending, in_progress, completed, failed, waived
    assigned_to UUID REFERENCES profiles(id),
    
    -- Documentation
    required_documents TEXT[], -- List of required document types
    uploaded_document_ids UUID[],
    
    -- Review
    reviewed_by UUID REFERENCES profiles(id),
    review_notes TEXT,
    approved BOOLEAN,
    red_flag BOOLEAN DEFAULT FALSE, -- Mark critical issues
    
    -- Timeline
    requested_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deadline DATE,
    completed_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Negotiation history (full Shark Tank style conversation trail)
CREATE TABLE negotiation_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    
    -- Participants
    from_user_id UUID NOT NULL REFERENCES profiles(id),
    to_user_id UUID NOT NULL REFERENCES profiles(id),
    
    -- Related offers (tracks counter offers)
    current_offer_id UUID REFERENCES investment_offers(id),
    previous_offer_id UUID REFERENCES investment_offers(id),
    
    -- Message details
    message_type VARCHAR(50), -- initial_offer, counter_offer, question, clarification, acceptance, rejection, deadline
    message_text TEXT NOT NULL,
    
    -- Offer changes (what changed from previous offer)
    offer_changes JSONB, -- e.g., {"amount": "+50000", "equity": "-5%", "added_royalty": "2_per_unit"}
    
    -- Status
    requires_response BOOLEAN DEFAULT FALSE,
    responded BOOLEAN DEFAULT FALSE,
    responded_at TIMESTAMP WITH TIME ZONE,
    
    -- Shark Tank drama tracking
    is_final_offer BOOLEAN DEFAULT FALSE, -- "Take it or leave it!"
    deadline_pressure TIMESTAMP WITH TIME ZONE, -- "You have 24 hours"
    
    -- Attachments
    attachment_document_ids UUID[],
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Investment performance snapshots (track value over time)
CREATE TABLE investment_snapshots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investment_id UUID NOT NULL REFERENCES investments(id) ON DELETE CASCADE,
    
    -- Snapshot date
    snapshot_date DATE NOT NULL,
    snapshot_type VARCHAR(50) DEFAULT 'monthly', -- daily, weekly, monthly, quarterly, annual
    
    -- Company metrics
    company_valuation DECIMAL(15, 2),
    monthly_revenue DECIMAL(15, 2),
    monthly_profit DECIMAL(15, 2),
    customer_count INTEGER,
    employee_count INTEGER,
    burn_rate DECIMAL(15, 2), -- How fast spending money
    runway_months INTEGER, -- Months until out of money
    
    -- Investment performance
    roi_percentage DECIMAL(10, 2),
    paper_value DECIMAL(15, 2), -- Current paper value of investment
    total_returns_to_date DECIMAL(15, 2),
    multiple_on_investment DECIMAL(8, 2), -- e.g., 3.5x
    
    -- Deal-specific tracking
    royalty_paid_this_period DECIMAL(15, 2),
    cumulative_royalty_paid DECIMAL(15, 2),
    loan_principal_remaining DECIMAL(15, 2),
    licensing_revenue_this_period DECIMAL(15, 2),
    
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT unique_snapshot UNIQUE (investment_id, snapshot_date)
);

-- Exit/acquisition tracking (the ultimate goal!)
CREATE TABLE investment_exits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investment_id UUID NOT NULL REFERENCES investments(id) ON DELETE CASCADE,
    
    -- Exit details
    exit_type VARCHAR(50) NOT NULL, -- acquisition, ipo, buyback, liquidation, secondary_sale
    exit_date DATE NOT NULL,
    
    -- Financial details
    exit_valuation DECIMAL(15, 2) NOT NULL,
    investor_payout DECIMAL(15, 2) NOT NULL,
    roi_multiple DECIMAL(8, 2), -- e.g., 10x return
    roi_percentage DECIMAL(10, 2), -- e.g., 900% return
    annualized_return DECIMAL(8, 2), -- IRR
    
    -- Acquirer information (if applicable)
    acquirer_name VARCHAR(255),
    acquirer_industry VARCHAR(100),
    acquisition_type VARCHAR(50), -- cash, stock, mixed
    
    -- IPO information (if applicable)
    ipo_exchange VARCHAR(50), -- NASDAQ, NYSE, PSX, etc.
    ipo_ticker_symbol VARCHAR(10),
    ipo_opening_price DECIMAL(15, 2),
    
    -- Buyback information (if applicable)
    buyback_negotiated_by UUID REFERENCES profiles(id),
    buyback_terms TEXT,
    
    -- Documentation
    exit_agreement_document_id UUID,
    exit_announcement TEXT,
    
    -- Success story
    publicly_shareable BOOLEAN DEFAULT TRUE,
    success_story_highlights TEXT,
    
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- COMMUNICATION (Stream.io Integration)
-- ============================================

CREATE TABLE conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    stream_channel_id TEXT UNIQUE,
    conversation_type TEXT DEFAULT 'direct',
    related_pitch_id UUID REFERENCES pitches(id) ON DELETE SET NULL,
    related_offer_id UUID REFERENCES investment_offers(id) ON DELETE SET NULL,
    title TEXT,
    description TEXT,
    is_archived BOOLEAN DEFAULT FALSE,
    last_message_at TIMESTAMP WITH TIME ZONE,
    message_count INTEGER DEFAULT 0,
    created_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE conversation_participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT DEFAULT 'member',
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_read_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    unread_count INTEGER DEFAULT 0,
    is_muted BOOLEAN DEFAULT FALSE,
    is_pinned BOOLEAN DEFAULT FALSE,
    notification_preferences JSONB DEFAULT '{"all": true}'::jsonb,
    CONSTRAINT unique_participant UNIQUE (conversation_id, user_id)
);

CREATE TABLE messages_metadata (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    stream_message_id TEXT UNIQUE NOT NULL,
    sender_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    message_type TEXT DEFAULT 'text',
    has_attachments BOOLEAN DEFAULT FALSE,
    attachment_count INTEGER DEFAULT 0,
    is_system_message BOOLEAN DEFAULT FALSE,
    is_edited BOOLEAN DEFAULT FALSE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Meetings
CREATE TABLE meetings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    meeting_number TEXT UNIQUE,
    conversation_id UUID REFERENCES conversations(id) ON DELETE SET NULL,
    pitch_id UUID REFERENCES pitches(id) ON DELETE SET NULL,
    offer_id UUID REFERENCES investment_offers(id) ON DELETE SET NULL,
    organizer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    
    title TEXT NOT NULL,
    agenda TEXT,
    meeting_type TEXT DEFAULT 'pitch_discussion',
    scheduled_at TIMESTAMP WITH TIME ZONE NOT NULL,
    scheduled_end_at TIMESTAMP WITH TIME ZONE,
    duration_minutes INTEGER DEFAULT 60,
    timezone TEXT DEFAULT 'Asia/Karachi',
    
    -- Stream.io integration
    stream_call_id TEXT UNIQUE,
    meeting_url TEXT,
    join_code TEXT,
    
    -- Configuration
    is_recording_enabled BOOLEAN DEFAULT FALSE,
    is_waiting_room_enabled BOOLEAN DEFAULT TRUE,
    requires_approval_to_join BOOLEAN DEFAULT FALSE,
    max_participants INTEGER,
    
    -- Status
    status meeting_status DEFAULT 'scheduled',
    actual_start_time TIMESTAMP WITH TIME ZONE,
    actual_end_time TIMESTAMP WITH TIME ZONE,
    actual_duration_minutes INTEGER,
    
    -- Post-meeting
    recording_url TEXT,
    transcript_url TEXT,
    summary TEXT,
    action_items JSONB,
    notes TEXT,
    follow_up_required BOOLEAN DEFAULT FALSE,
    follow_up_date DATE,
    
    -- Reminders
    reminder_sent BOOLEAN DEFAULT FALSE,
    reminder_sent_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE meeting_participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT DEFAULT 'participant',
    attendance_status TEXT DEFAULT 'invited',
    rsvp_at TIMESTAMP WITH TIME ZONE,
    joined_at TIMESTAMP WITH TIME ZONE,
    left_at TIMESTAMP WITH TIME ZONE,
    duration_minutes INTEGER,
    connection_quality TEXT,
    notes TEXT,
    CONSTRAINT unique_meeting_participant UNIQUE (meeting_id, user_id)
);

-- ============================================
-- DOCUMENT MANAGEMENT
-- ============================================

CREATE TABLE secure_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_number TEXT UNIQUE,
    owner_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    related_pitch_id UUID REFERENCES pitches(id) ON DELETE CASCADE,
    related_offer_id UUID REFERENCES investment_offers(id) ON DELETE CASCADE,
    related_investment_id UUID REFERENCES investments(id) ON DELETE CASCADE,
    related_kyc_id UUID REFERENCES kyc_submissions(id) ON DELETE CASCADE,
    
    -- File details
    document_type document_type NOT NULL,
    file_name TEXT NOT NULL,
    original_file_name TEXT,
    file_size_bytes BIGINT,
    mime_type TEXT,
    file_extension TEXT,
    
    -- Storage
    storage_bucket TEXT DEFAULT 'secure-documents',
    storage_path TEXT NOT NULL,
    file_url TEXT NOT NULL,
    signed_url TEXT,
    signed_url_expires_at TIMESTAMP WITH TIME ZONE,
    
    -- Security
    is_encrypted BOOLEAN DEFAULT TRUE,
    encryption_key_id TEXT,
    watermarked BOOLEAN DEFAULT FALSE,
    watermark_text TEXT,
    download_requires_auth BOOLEAN DEFAULT TRUE,
    
    -- Version control
    version_number INTEGER DEFAULT 1,
    previous_version_id UUID REFERENCES secure_documents(id),
    is_latest_version BOOLEAN DEFAULT TRUE,
    
    -- Access control
    visibility TEXT DEFAULT 'private',
    requires_nda BOOLEAN DEFAULT FALSE,
    nda_signed_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    description TEXT,
    tags TEXT[],
    category TEXT,
    uploaded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_accessed_at TIMESTAMP WITH TIME ZONE,
    access_count INTEGER DEFAULT 0,
    download_count INTEGER DEFAULT 0,
    
    -- Virus scanning
    virus_scan_status TEXT DEFAULT 'pending',
    virus_scan_date TIMESTAMP WITH TIME ZONE,
    
    -- Lifecycle
    expires_at TIMESTAMP WITH TIME ZONE,
    is_archived BOOLEAN DEFAULT FALSE,
    archived_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT file_size_positive CHECK (file_size_bytes > 0)
);

CREATE TABLE document_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES secure_documents(id) ON DELETE CASCADE,
    shared_with_user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    shared_by_user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    
    can_view BOOLEAN DEFAULT TRUE,
    can_download BOOLEAN DEFAULT FALSE,
    can_share BOOLEAN DEFAULT FALSE,
    can_edit BOOLEAN DEFAULT FALSE,
    can_delete BOOLEAN DEFAULT FALSE,
    
    access_count INTEGER DEFAULT 0,
    last_accessed_at TIMESTAMP WITH TIME ZONE,
    requires_watermark BOOLEAN DEFAULT TRUE,
    
    granted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE,
    revoked_at TIMESTAMP WITH TIME ZONE,
    revoked_by UUID REFERENCES profiles(id),
    revoke_reason TEXT,
    
    notify_on_access BOOLEAN DEFAULT FALSE,
    notify_on_download BOOLEAN DEFAULT TRUE,
    
    CONSTRAINT unique_permission UNIQUE (document_id, shared_with_user_id)
);

CREATE TABLE document_access_log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES secure_documents(id) ON DELETE CASCADE,
    accessed_by UUID REFERENCES profiles(id) ON DELETE CASCADE,
    access_type TEXT NOT NULL,
    ip_address INET,
    user_agent TEXT,
    device_info JSONB,
    success BOOLEAN DEFAULT TRUE,
    failure_reason TEXT,
    accessed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- COMMUNITY & GROUPS
-- ============================================

CREATE TABLE community_groups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_code TEXT UNIQUE,
    name TEXT NOT NULL,
    description TEXT,
    group_type TEXT DEFAULT 'public',
    category TEXT,
    industry TEXT,
    tags TEXT[],
    cover_image_url TEXT,
    icon_url TEXT,
    rules TEXT,
    welcome_message TEXT,
    
    created_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    is_active BOOLEAN DEFAULT TRUE,
    is_featured BOOLEAN DEFAULT FALSE,
    requires_approval BOOLEAN DEFAULT FALSE,
    
    member_count INTEGER DEFAULT 0,
    post_count INTEGER DEFAULT 0,
    active_members_count INTEGER DEFAULT 0,
    
    allow_member_posts BOOLEAN DEFAULT TRUE,
    allow_member_invites BOOLEAN DEFAULT TRUE,
    moderate_posts BOOLEAN DEFAULT FALSE,
    
    is_searchable BOOLEAN DEFAULT TRUE,
    is_listed BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE group_members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_id UUID NOT NULL REFERENCES community_groups(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT DEFAULT 'member',
    status TEXT DEFAULT 'active',
    
    post_count INTEGER DEFAULT 0,
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    notification_preferences JSONB DEFAULT '{"all_posts": true, "mentions": true}'::jsonb,
    is_muted BOOLEAN DEFAULT FALSE,
    
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    invited_by UUID REFERENCES profiles(id),
    left_at TIMESTAMP WITH TIME ZONE,
    banned_at TIMESTAMP WITH TIME ZONE,
    banned_by UUID REFERENCES profiles(id),
    ban_reason TEXT,
    
    CONSTRAINT unique_membership UNIQUE (group_id, user_id)
);

CREATE TABLE group_posts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_id UUID NOT NULL REFERENCES community_groups(id) ON DELETE CASCADE,
    author_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    
    content TEXT NOT NULL,
    content_html TEXT,
    
    media_urls TEXT[],
    link_url TEXT,
    link_preview JSONB,
    poll_data JSONB,
    
    is_pinned BOOLEAN DEFAULT FALSE,
    pinned_by UUID REFERENCES profiles(id),
    pinned_at TIMESTAMP WITH TIME ZONE,
    is_announcement BOOLEAN DEFAULT FALSE,
    
    status TEXT DEFAULT 'published',
    moderated_by UUID REFERENCES profiles(id),
    moderation_reason TEXT,
    
    likes_count INTEGER DEFAULT 0,
    comments_count INTEGER DEFAULT 0,
    shares_count INTEGER DEFAULT 0,
    views_count INTEGER DEFAULT 0,
    
    published_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    edited_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE post_comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID NOT NULL REFERENCES group_posts(id) ON DELETE CASCADE,
    author_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    parent_comment_id UUID REFERENCES post_comments(id) ON DELETE CASCADE,
    content TEXT NOT NULL,
    likes_count INTEGER DEFAULT 0,
    is_edited BOOLEAN DEFAULT FALSE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE post_reactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID REFERENCES group_posts(id) ON DELETE CASCADE,
    comment_id UUID REFERENCES post_comments(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    reaction_type TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT one_target CHECK (
        (post_id IS NOT NULL AND comment_id IS NULL) OR
        (post_id IS NULL AND comment_id IS NOT NULL)
    ),
    CONSTRAINT unique_reaction UNIQUE (post_id, comment_id, user_id, reaction_type)
);

-- ============================================
-- NOTIFICATIONS SYSTEM
-- ============================================

CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    type notification_type NOT NULL,
    priority TEXT DEFAULT 'normal',
    
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    action_text TEXT,
    action_url TEXT,
    
    related_entity_id UUID,
    related_entity_type TEXT,
    actor_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
    
    channels TEXT[] DEFAULT ARRAY['in_app'],
    email_sent BOOLEAN DEFAULT FALSE,
    email_sent_at TIMESTAMP WITH TIME ZONE,
    sms_sent BOOLEAN DEFAULT FALSE,
    push_sent BOOLEAN DEFAULT FALSE,
    
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE,
    is_archived BOOLEAN DEFAULT FALSE,
    archived_at TIMESTAMP WITH TIME ZONE,
    
    metadata JSONB,
    expires_at TIMESTAMP WITH TIME ZONE,
    
    scheduled_for TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE notification_preferences (
    user_id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
    
    email_enabled BOOLEAN DEFAULT TRUE,
    email_frequency TEXT DEFAULT 'instant',
    
    push_enabled BOOLEAN DEFAULT TRUE,
    sms_enabled BOOLEAN DEFAULT FALSE,
    
    pitch_notifications BOOLEAN DEFAULT TRUE,
    offer_notifications BOOLEAN DEFAULT TRUE,
    message_notifications BOOLEAN DEFAULT TRUE,
    meeting_notifications BOOLEAN DEFAULT TRUE,
    kyc_notifications BOOLEAN DEFAULT TRUE,
    community_notifications BOOLEAN DEFAULT TRUE,
    marketing_notifications BOOLEAN DEFAULT FALSE,
    
    quiet_hours_enabled BOOLEAN DEFAULT FALSE,
    quiet_hours_start TIME,
    quiet_hours_end TIME,
    quiet_hours_timezone TEXT DEFAULT 'Asia/Karachi',
    
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- OPTIONAL: SUBSCRIPTION & PAYMENT FEATURES
-- (Can be enabled when payment integration is decided)
-- ============================================

-- Account tier features configuration
CREATE TABLE account_tier_features (
    tier account_tier PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    features JSONB NOT NULL,
    limits JSONB,
    is_active BOOLEAN DEFAULT TRUE,
    display_order INTEGER,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Optional payment records (for future use)
CREATE TABLE payment_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    payment_reference TEXT UNIQUE,
    amount DECIMAL(10, 2) NOT NULL,
    currency TEXT DEFAULT 'USD',
    payment_method TEXT,
    payment_provider TEXT,
    status TEXT DEFAULT 'pending',
    description TEXT,
    metadata JSONB,
    transaction_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT amount_positive CHECK (amount > 0)
);

-- ============================================
-- AI & RECOMMENDATIONS
-- ============================================

CREATE TABLE ai_recommendations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    
    recommendation_score DECIMAL(3, 2) NOT NULL,
    confidence_level TEXT,
    reasoning JSONB,
    match_factors JSONB,
    
    rank INTEGER,
    recommendation_batch_id UUID,
    
    shown_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    viewed BOOLEAN DEFAULT FALSE,
    viewed_at TIMESTAMP WITH TIME ZONE,
    clicked BOOLEAN DEFAULT FALSE,
    clicked_at TIMESTAMP WITH TIME ZONE,
    bookmarked BOOLEAN DEFAULT FALSE,
    dismissed BOOLEAN DEFAULT FALSE,
    dismissed_at TIMESTAMP WITH TIME ZONE,
    
    user_feedback TEXT,
    feedback_at TIMESTAMP WITH TIME ZONE,
    
    model_version TEXT,
    algorithm_used TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT score_range CHECK (recommendation_score >= 0 AND recommendation_score <= 5)
);

CREATE TABLE investor_preferences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    
    preferred_industries TEXT[],
    preferred_stages investment_stage[],
    preferred_locations TEXT[],
    deal_size_min DECIMAL(15, 2),
    deal_size_max DECIMAL(15, 2),
    risk_tolerance TEXT,
    investment_horizon TEXT,
    
    viewed_pitch_patterns JSONB,
    bookmarked_pitch_patterns JSONB,
    offered_pitch_patterns JSONB,
    avoided_pitch_patterns JSONB,
    
    avg_time_to_decision_days DECIMAL(5, 1),
    typical_due_diligence_depth TEXT,
    communication_frequency_preference TEXT,
    
    preference_vector JSONB,
    last_updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE chatbot_conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    session_id TEXT NOT NULL,
    conversation_title TEXT,
    
    messages JSONB NOT NULL,
    message_count INTEGER DEFAULT 0,
    
    context_type TEXT,
    related_entity_id UUID,
    related_entity_type TEXT,
    
    user_satisfaction TEXT,
    satisfaction_feedback TEXT,
    resolved BOOLEAN DEFAULT FALSE,
    escalated_to_human BOOLEAN DEFAULT FALSE,
    
    user_agent TEXT,
    ip_address INET,
    
    started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_message_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ended_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- ANALYTICS & TRACKING
-- ============================================

CREATE TABLE user_activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    session_id TEXT,
    activity_type activity_type NOT NULL,
    activity_category TEXT,
    
    details JSONB,
    resource_type TEXT,
    resource_id UUID,
    
    page_url TEXT,
    referrer TEXT,
    user_agent TEXT,
    ip_address INET,
    country TEXT,
    city TEXT,
    device_type TEXT,
    browser TEXT,
    os TEXT,
    
    response_time_ms INTEGER,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE platform_statistics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    date DATE NOT NULL UNIQUE,
    
    total_users INTEGER DEFAULT 0,
    active_users INTEGER DEFAULT 0,
    new_registrations INTEGER DEFAULT 0,
    verified_users INTEGER DEFAULT 0,
    total_entrepreneurs INTEGER DEFAULT 0,
    total_investors INTEGER DEFAULT 0,
    
    total_pitches INTEGER DEFAULT 0,
    active_pitches INTEGER DEFAULT 0,
    approved_pitches INTEGER DEFAULT 0,
    pending_pitches INTEGER DEFAULT 0,
    funded_pitches INTEGER DEFAULT 0,
    
    total_investments DECIMAL(15, 2) DEFAULT 0.00,
    total_investment_count INTEGER DEFAULT 0,
    total_offers INTEGER DEFAULT 0,
    accepted_offers INTEGER DEFAULT 0,
    average_deal_size DECIMAL(15, 2),
    
    total_messages INTEGER DEFAULT 0,
    total_meetings INTEGER DEFAULT 0,
    total_documents_shared INTEGER DEFAULT 0,
    
    total_groups INTEGER DEFAULT 0,
    total_group_posts INTEGER DEFAULT 0,
    active_group_members INTEGER DEFAULT 0,
    
    avg_page_load_time_ms INTEGER,
    avg_api_response_time_ms INTEGER,
    uptime_percentage DECIMAL(5, 2),
    error_rate DECIMAL(5, 2),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE system_health_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_name TEXT NOT NULL,
    status TEXT NOT NULL,
    response_time_ms INTEGER,
    error_count INTEGER DEFAULT 0,
    error_details JSONB,
    cpu_usage DECIMAL(5, 2),
    memory_usage DECIMAL(5, 2),
    disk_usage DECIMAL(5, 2),
    active_connections INTEGER,
    metadata JSONB,
    checked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE error_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
    error_type TEXT NOT NULL,
    error_code TEXT,
    error_message TEXT NOT NULL,
    stack_trace TEXT,
    request_url TEXT,
    request_method TEXT,
    request_body JSONB,
    response_status INTEGER,
    ip_address INET,
    user_agent TEXT,
    severity TEXT DEFAULT 'error',
    resolved BOOLEAN DEFAULT FALSE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    resolved_by UUID REFERENCES profiles(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- PERFORMANCE INDEXES
-- ============================================

-- Profile indexes
CREATE INDEX idx_profiles_role ON profiles(role) WHERE is_active = TRUE;
CREATE INDEX idx_profiles_kyc_status ON profiles(kyc_status);
CREATE INDEX idx_profiles_account_tier ON profiles(account_tier);
CREATE INDEX idx_profiles_location ON profiles(city, province, country);
CREATE INDEX idx_profiles_last_active ON profiles(last_active_at DESC);

-- Entrepreneur profile indexes
CREATE INDEX idx_entrepreneur_industry ON entrepreneur_profiles(industry);
CREATE INDEX idx_entrepreneur_funding_raised ON entrepreneur_profiles(total_funding_raised DESC);

-- Investor profile indexes
CREATE INDEX idx_investor_capacity ON investor_profiles(investment_capacity DESC);

-- KYC indexes
CREATE INDEX idx_kyc_user ON kyc_submissions(user_id);
CREATE INDEX idx_kyc_status ON kyc_submissions(status) WHERE status IN ('pending', 'under_review');
CREATE INDEX idx_kyc_submission_date ON kyc_submissions(submission_date DESC);

-- Pitch indexes
CREATE INDEX idx_pitches_entrepreneur ON pitches(entrepreneur_id) WHERE status != 'archived';
CREATE INDEX idx_pitches_status ON pitches(status);
CREATE INDEX idx_pitches_approved ON pitches(status, published_at DESC) WHERE status = 'approved';
CREATE INDEX idx_pitches_industry ON pitches(industry) WHERE status = 'approved';
CREATE INDEX idx_pitches_stage ON pitches(investment_stage) WHERE status = 'approved';
CREATE INDEX idx_pitches_funding ON pitches(funding_required) WHERE status = 'approved';
CREATE INDEX idx_pitches_slug ON pitches(slug) WHERE slug IS NOT NULL;
CREATE INDEX idx_pitches_featured ON pitches(featured, featured_until) WHERE featured = TRUE;

-- View and bookmark indexes
CREATE INDEX idx_pitch_views_pitch ON pitch_views(pitch_id, viewed_at DESC);
CREATE INDEX idx_pitch_views_viewer ON pitch_views(viewer_id, viewed_at DESC);
CREATE INDEX idx_bookmarks_investor ON pitch_bookmarks(investor_id, created_at DESC);
CREATE INDEX idx_bookmarks_pitch ON pitch_bookmarks(pitch_id);

-- Offer and investment indexes
CREATE INDEX idx_offers_pitch ON investment_offers(pitch_id, created_at DESC);
CREATE INDEX idx_offers_investor ON investment_offers(investor_id, created_at DESC);
CREATE INDEX idx_offers_entrepreneur ON investment_offers(entrepreneur_id, status, created_at DESC);
CREATE INDEX idx_offers_deal_structure ON investment_offers(deal_structure) WHERE status != 'expired';
CREATE INDEX idx_offers_contingent ON investment_offers(is_contingent, contingency_deadline) WHERE is_contingent = TRUE;
CREATE INDEX idx_investments_investor ON investments(investor_id, investment_date DESC);
CREATE INDEX idx_investments_entrepreneur ON investments(entrepreneur_id, investment_date DESC);
CREATE INDEX idx_investments_structure ON investments(deal_structure, status);
CREATE INDEX idx_investments_active ON investments(status, investment_date DESC) WHERE status = 'active';

-- Royalty and loan payment indexes
CREATE INDEX idx_royalty_investment ON royalty_payments(investment_id, payment_period_end DESC);
CREATE INDEX idx_royalty_status ON royalty_payments(payment_status, due_date) WHERE payment_status != 'paid';
CREATE INDEX idx_loan_investment ON loan_payments(investment_id, payment_number);
CREATE INDEX idx_loan_overdue ON loan_payments(payment_status, due_date) WHERE payment_status IN ('late', 'missed');

-- Milestone and due diligence indexes
CREATE INDEX idx_milestones_offer ON deal_milestones(offer_id, status);
CREATE INDEX idx_milestones_investment ON deal_milestones(investment_id, deadline);
CREATE INDEX idx_due_diligence_offer ON due_diligence_items(offer_id, status);
CREATE INDEX idx_due_diligence_priority ON due_diligence_items(priority, deadline) WHERE status != 'completed';

-- Negotiation indexes
CREATE INDEX idx_negotiation_pitch ON negotiation_messages(pitch_id, created_at DESC);
CREATE INDEX idx_negotiation_users ON negotiation_messages(from_user_id, to_user_id, created_at DESC);
CREATE INDEX idx_negotiation_pending ON negotiation_messages(to_user_id, requires_response) WHERE requires_response = TRUE;

-- Communication indexes
CREATE INDEX idx_conversations_participant ON conversation_participants(user_id, conversation_id);
CREATE INDEX idx_messages_conversation ON messages_metadata(conversation_id, created_at DESC);
CREATE INDEX idx_meetings_organizer ON meetings(organizer_id, scheduled_at DESC);
CREATE INDEX idx_meetings_upcoming ON meetings(scheduled_at) WHERE status = 'scheduled';

-- Document indexes
CREATE INDEX idx_documents_owner ON secure_documents(owner_id, created_at DESC);
CREATE INDEX idx_documents_pitch ON secure_documents(related_pitch_id) WHERE related_pitch_id IS NOT NULL;
CREATE INDEX idx_documents_type ON secure_documents(document_type);

-- Community indexes
CREATE INDEX idx_groups_category ON community_groups(category) WHERE is_active = TRUE;
CREATE INDEX idx_group_members_user ON group_members(user_id, status) WHERE status = 'active';
CREATE INDEX idx_group_posts_group ON group_posts(group_id, published_at DESC) WHERE status = 'published';

-- Notification indexes
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, created_at DESC) WHERE is_read = FALSE;
CREATE INDEX idx_notifications_type ON notifications(user_id, type, created_at DESC);

-- Activity log indexes
CREATE INDEX idx_activity_user_recent ON user_activity_logs(user_id, created_at DESC);
CREATE INDEX idx_activity_type_date ON user_activity_logs(activity_type, created_at DESC);

-- ============================================
-- AUTOMATED TRIGGERS
-- ============================================

CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

-- Apply to relevant tables
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_entrepreneur_profiles_updated_at BEFORE UPDATE ON entrepreneur_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_investor_profiles_updated_at BEFORE UPDATE ON investor_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_pitches_updated_at BEFORE UPDATE ON pitches
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_pitch_bookmarks_updated_at BEFORE UPDATE ON pitch_bookmarks
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Auto-generate pitch slug
CREATE OR REPLACE FUNCTION generate_pitch_slug()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.slug IS NULL THEN
        NEW.slug = lower(regexp_replace(NEW.business_name, '[^a-zA-Z0-9]+', '-', 'g'));
        WHILE EXISTS (SELECT 1 FROM pitches WHERE slug = NEW.slug AND id != NEW.id) LOOP
            NEW.slug = NEW.slug || '-' || substr(md5(random()::text), 1, 6);
        END LOOP;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER generate_pitch_slug_trigger BEFORE INSERT ON pitches
    FOR EACH ROW EXECUTE FUNCTION generate_pitch_slug();

-- Auto-sync KYC status to profile
CREATE OR REPLACE FUNCTION sync_kyc_status_to_profile()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE profiles 
    SET 
        kyc_status = NEW.status,
        kyc_submitted_at = CASE WHEN NEW.status = 'pending' THEN NEW.submission_date ELSE kyc_submitted_at END,
        kyc_approved_at = CASE WHEN NEW.status = 'approved' THEN NEW.review_date ELSE NULL END
    WHERE id = NEW.user_id;
    RETURN NEW;
END;
$$;

CREATE TRIGGER sync_kyc_status_trigger AFTER INSERT OR UPDATE ON kyc_submissions
    FOR EACH ROW EXECUTE FUNCTION sync_kyc_status_to_profile();

-- ============================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE entrepreneur_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE investor_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE kyc_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE pitches ENABLE ROW LEVEL SECURITY;
ALTER TABLE pitch_views ENABLE ROW LEVEL SECURITY;
ALTER TABLE pitch_bookmarks ENABLE ROW LEVEL SECURITY;
ALTER TABLE investment_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE investments ENABLE ROW LEVEL SECURITY;
ALTER TABLE secure_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE meetings ENABLE ROW LEVEL SECURITY;
ALTER TABLE community_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Users can view their own profile
CREATE POLICY "Users view own profile" ON profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- Authenticated users can view basic profiles
CREATE POLICY "Authenticated users view profiles" ON profiles
    FOR SELECT USING (
        auth.role() = 'authenticated' AND is_active = TRUE
    );

-- Users can view their own KYC
CREATE POLICY "Users view own KYC" ON kyc_submissions
    FOR SELECT USING (auth.uid() = user_id);

-- Approved pitches visible to verified users
CREATE POLICY "KYC investors view pitches" ON pitches
    FOR SELECT USING (
        status = 'approved' AND
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() 
            AND role = 'investor' 
            AND kyc_status = 'approved'
        )
    );

-- Entrepreneurs manage own pitches
CREATE POLICY "Entrepreneurs manage own pitches" ON pitches
    FOR ALL USING (auth.uid() = entrepreneur_id);

-- Investors manage own offers
CREATE POLICY "Investors manage own offers" ON investment_offers
    FOR ALL USING (auth.uid() = investor_id);

-- Entrepreneurs view offers on their pitches
CREATE POLICY "Entrepreneurs view offers" ON investment_offers
    FOR SELECT USING (auth.uid() = entrepreneur_id);

-- Users view own notifications
CREATE POLICY "Users view own notifications" ON notifications
    FOR SELECT USING (auth.uid() = user_id);

-- ============================================
-- HELPER FUNCTIONS
-- ============================================

CREATE OR REPLACE FUNCTION is_kyc_approved(user_uuid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM profiles
        WHERE id = user_uuid AND kyc_status = 'approved'
    );
END;
$$;

CREATE OR REPLACE FUNCTION is_admin(user_uuid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM profiles
        WHERE id = user_uuid AND role = 'admin'
    );
END;
$$;

-- ============================================
-- DATA RETENTION
-- ============================================

CREATE OR REPLACE FUNCTION archive_old_data()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM user_activity_logs
    WHERE created_at < NOW() - INTERVAL '90 days';
    
    DELETE FROM error_logs
    WHERE created_at < NOW() - INTERVAL '90 days' AND resolved = TRUE;
    
    DELETE FROM notifications
    WHERE created_at < NOW() - INTERVAL '6 months' AND is_read = TRUE;
END;
$$;

-- ============================================
-- NOTES
-- ============================================

/*
DEPLOYMENT NOTES:
1. Payment/Subscription features are OPTIONAL and can be enabled later
2. Account tiers work without payment integration (manual tier assignment)
3. All core features (pitches, offers, messaging, KYC) work independently
4. When payment is decided, simply:
   - Choose payment provider (Stripe, Razorpay, local banks)
   - Implement payment gateway integration
   - Enable payment_records table
   - Add subscription management logic

SUPABASE SETUP:
1. Run this schema in Supabase SQL Editor
2. Configure Storage buckets (profile-pictures, pitch-documents, kyc-documents)
3. Set up Supabase Auth providers (Google, GitHub)
4. Enable Realtime for notifications and messages
5. Configure RLS policies (included)
6. Set up Edge Functions for scheduled tasks

FEATURES WITHOUT PAYMENT:
- All users start with 'free' tier
- Admins can manually upgrade users
- No automatic billing or charges
- Focus on core platform functionality
- Payment can be added later without major changes
*/
