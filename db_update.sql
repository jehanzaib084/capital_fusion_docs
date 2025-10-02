-- ============================================
-- CapitalFusion Platform Database Schema
-- Academic Version - Standard SQL Compatible
-- Created: September 29, 2025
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

STANDARD SQL COMPATIBILITY:
- Uses standard INTEGER, VARCHAR, TEXT, DECIMAL, DATE, TIMESTAMP types
- Compatible with PostgreSQL, MySQL, SQL Server, Oracle
- Custom enum types can be replaced with CHECK constraints if needed
- UUID types can be replaced with VARCHAR(36) if UUID not supported
*/

-- ============================================
-- EXTENSIONS (PostgreSQL specific, optional)
-- ============================================
-- CREATE EXTENSION IF NOT EXISTS "uuid-ossp";  -- For UUID generation
-- CREATE EXTENSION IF NOT EXISTS "pg_trgm";    -- For fuzzy text search

-- ============================================
-- ENUMERATION TYPES (PostgreSQL specific)
-- ============================================
-- Note: For other databases, these can be replaced with VARCHAR + CHECK constraints

CREATE TYPE user_role AS ENUM ('investor', 'entrepreneur', 'admin');

CREATE TYPE kyc_status AS ENUM (
    'not_submitted',        -- Initial state
    'pending',             -- Submitted, awaiting review
    'under_review',        -- Being reviewed by admin
    'approved',            -- Verification completed
    'rejected',            -- Failed verification
    'resubmission_required' -- Needs to resubmit documents
);

CREATE TYPE pitch_status AS ENUM (
    'draft',               -- Being created by entrepreneur
    'pending_review',      -- Submitted for moderation
    'approved',            -- Live and visible to investors
    'rejected',            -- Rejected by moderators
    'archived',            -- Entrepreneur archived
    'funded',              -- Successfully funded
    'inactive'             -- Temporarily inactive
);

CREATE TYPE investment_stage AS ENUM (
    'pre_seed',            -- Very early stage
    'seed',                -- Initial funding round
    'series_a',            -- First major funding round
    'series_b',            -- Second funding round
    'series_c',            -- Third funding round
    'series_d',            -- Later stage funding
    'growth',              -- Growth/expansion stage
    'ipo',                 -- Public offering stage
    'debt_financing'       -- Debt-based funding
);

CREATE TYPE offer_status AS ENUM (
    'pending',             -- Offer sent, awaiting response
    'viewed',              -- Entrepreneur has seen the offer
    'negotiating',         -- In negotiation phase
    'accepted',            -- Offer accepted
    'rejected',            -- Offer declined
    'withdrawn',           -- Investor withdrew offer
    'expired'              -- Offer time limit exceeded
);

CREATE TYPE meeting_status AS ENUM (
    'scheduled',           -- Meeting scheduled
    'in_progress',         -- Currently happening
    'completed',           -- Successfully completed
    'cancelled',           -- Cancelled by either party
    'rescheduled',         -- Moved to different time
    'no_show'              -- Participant(s) didn't attend
);

CREATE TYPE document_type AS ENUM (
    'cnic_front',          -- Pakistani ID front
    'cnic_back',           -- Pakistani ID back
    'passport_front',      -- Passport photo page
    'passport_back',       -- Passport back page
    'driving_license_front', -- Driver's license front
    'driving_license_back',  -- Driver's license back
    'selfie_with_id',      -- Identity verification selfie
    'liveness_video',      -- Video for liveness detection
    'business_registration', -- Company registration document
    'tax_document',        -- Tax registration/returns
    'pitch_deck',          -- Business presentation
    'business_plan',       -- Detailed business plan
    'financial_projection', -- Financial forecasts
    'legal_agreement',     -- Legal contracts
    'nda',                 -- Non-disclosure agreement
    'other'                -- Other document types
);

CREATE TYPE notification_type AS ENUM (
    'pitch_approved',       -- Pitch approved by admin
    'pitch_rejected',       -- Pitch rejected
    'pitch_viewed',         -- Pitch viewed by investor
    'pitch_bookmarked',     -- Pitch bookmarked
    'new_offer',           -- New investment offer received
    'offer_accepted',      -- Investment offer accepted
    'offer_rejected',      -- Investment offer rejected
    'offer_counter',       -- Counter-offer made
    'message_received',    -- New message in conversation
    'meeting_scheduled',   -- Meeting scheduled
    'meeting_reminder',    -- Meeting reminder
    'kyc_approved',        -- KYC verification approved
    'kyc_rejected',        -- KYC verification rejected
    'kyc_resubmission_required', -- KYC needs resubmission
    'new_pitch_match',     -- AI recommended pitch match
    'document_shared',     -- Document shared with user
    'group_invitation',    -- Invited to community group
    'system_alert',        -- System-wide alert
    'subscription_expiring' -- Subscription about to expire
);

CREATE TYPE subscription_tier AS ENUM ('free', 'basic', 'premium', 'enterprise');

CREATE TYPE payment_status AS ENUM ('pending', 'processing', 'completed', 'failed', 'refunded', 'disputed');

CREATE TYPE activity_type AS ENUM (
    'login',               -- User logged in
    'logout',              -- User logged out
    'pitch_created',       -- New pitch created
    'pitch_viewed',        -- Pitch viewed
    'pitch_bookmarked',    -- Pitch bookmarked
    'offer_made',          -- Investment offer made
    'document_uploaded',   -- Document uploaded
    'message_sent',        -- Message sent
    'profile_updated',     -- Profile information updated
    'kyc_submitted'        -- KYC documents submitted
);

-- ============================================
-- CORE USER MANAGEMENT TABLES
-- ============================================

-- Main user profiles table
-- Stores basic user information and account settings
CREATE TABLE profiles (
    id VARCHAR(36) PRIMARY KEY,                    -- UUID as string for compatibility
    role user_role NOT NULL,                      -- User type: investor, entrepreneur, admin
    full_name VARCHAR(255) NOT NULL,              -- User's complete name
    email VARCHAR(255) UNIQUE NOT NULL,           -- Email address (for authentication)
    phone_number VARCHAR(20),                     -- Contact phone number
    profile_picture_url TEXT,                     -- Profile image URL
    bio TEXT,                                     -- User biography/description
    city VARCHAR(100),                            -- City of residence
    province VARCHAR(100),                        -- State/Province
    country VARCHAR(100) DEFAULT 'Pakistan',     -- Country of residence
    
    -- Account status and verification
    kyc_status kyc_status DEFAULT 'not_submitted', -- KYC verification status
    kyc_submitted_at TIMESTAMP,                    -- When KYC was submitted
    kyc_approved_at TIMESTAMP,                     -- When KYC was approved
    is_active BOOLEAN DEFAULT TRUE,                -- Account active status
    is_email_verified BOOLEAN DEFAULT FALSE,       -- Email verification status
    is_phone_verified BOOLEAN DEFAULT FALSE,       -- Phone verification status
    
    -- Subscription information
    subscription_tier subscription_tier DEFAULT 'free', -- Current subscription level
    subscription_expires_at TIMESTAMP,             -- Subscription expiry date
    
    -- Activity tracking
    last_active_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- Last login time
    onboarding_completed BOOLEAN DEFAULT FALSE,    -- Onboarding process completed
    
    -- Legal compliance
    terms_accepted_at TIMESTAMP,                   -- Terms of service acceptance
    privacy_policy_accepted_at TIMESTAMP,          -- Privacy policy acceptance
    
    -- Audit timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- Account creation time
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- Last profile update
    
    -- Data validation constraints
    CONSTRAINT phone_format CHECK (
        phone_number IS NULL OR 
        phone_number ~ '^\+?[0-9]{10,15}$'        -- International phone format
    ),
    CONSTRAINT email_format CHECK (
        email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' -- Valid email format
    )
);

-- Entrepreneur-specific profile information
-- Extended details for users who create and pitch business ideas
CREATE TABLE entrepreneur_profiles (
    user_id VARCHAR(36) PRIMARY KEY,              -- References profiles.id
    
    -- Company information
    company_name VARCHAR(255),                     -- Business/company name
    industry VARCHAR(100) NOT NULL,               -- Primary industry sector
    business_type VARCHAR(100),                    -- Type of business (LLC, Corp, etc.)
    founded_year INTEGER,                          -- Year company was founded
    
    -- Online presence
    website_url TEXT,                              -- Company website
    linkedin_url TEXT,                             -- LinkedIn profile/page
    twitter_handle VARCHAR(100),                   -- Twitter username
    
    -- Legal registration
    company_registration_number VARCHAR(100),      -- Official business registration
    tax_registration_number VARCHAR(100),          -- Tax ID (NTN/FTN for Pakistan)
    secp_registration VARCHAR(100),                -- Securities commission registration
    
    -- Team and experience
    years_of_experience INTEGER,                   -- Entrepreneur's experience in years
    team_size INTEGER,                             -- Current team size
    
    -- Financial information
    current_revenue DECIMAL(15, 2),                -- Current annual revenue
    total_funding_raised DECIMAL(15, 2) DEFAULT 0.00, -- Total funding raised to date
    total_funding_sought DECIMAL(15, 2) DEFAULT 0.00, -- Total funding being sought
    
    -- Platform statistics
    number_of_pitches INTEGER DEFAULT 0,          -- Total pitches created
    successful_pitches INTEGER DEFAULT 0,         -- Number of funded pitches
    pitch_views_total INTEGER DEFAULT 0,          -- Total views across all pitches
    
    -- Audit timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Data validation
    CONSTRAINT website_url_format CHECK (
        website_url IS NULL OR 
        website_url ~ '^https?://'                 -- Must be valid HTTP(S) URL
    ),
    CONSTRAINT funding_positive CHECK (
        total_funding_raised >= 0 AND 
        total_funding_sought >= 0                  -- Funding amounts must be positive
    ),
    CONSTRAINT founded_year_valid CHECK (
        founded_year IS NULL OR 
        (founded_year >= 1900 AND founded_year <= EXTRACT(YEAR FROM CURRENT_DATE))
    ),
    CONSTRAINT team_size_valid CHECK (
        team_size IS NULL OR team_size >= 1       -- Team size must be at least 1
    ),
    
    -- Foreign key relationship
    FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- Investor-specific profile information  
-- Extended details for users who provide funding to entrepreneurs
CREATE TABLE investor_profiles (
    user_id VARCHAR(36) PRIMARY KEY,              -- References profiles.id
    
    -- Investor classification
    investor_type VARCHAR(50),                     -- 'angel', 'vc', 'private_equity', 'institutional', 'individual'
    
    -- Investment capacity and preferences
    investment_capacity DECIMAL(15, 2),            -- Total available investment capital
    available_capital DECIMAL(15, 2),              -- Currently available capital
    minimum_investment DECIMAL(15, 2) DEFAULT 0.00, -- Minimum investment amount
    maximum_investment DECIMAL(15, 2),             -- Maximum single investment
    average_check_size DECIMAL(15, 2),             -- Typical investment size
    
    -- Investment preferences (stored as comma-separated values for compatibility)
    preferred_industries TEXT,                      -- Comma-separated list of preferred industries
    preferred_stages TEXT,                          -- Comma-separated investment stages
    preferred_locations TEXT,                       -- Preferred geographic locations
    
    -- Investment history and statistics
    total_investments_made DECIMAL(15, 2) DEFAULT 0.00, -- Total amount invested
    number_of_investments INTEGER DEFAULT 0,        -- Number of investments made
    active_investments INTEGER DEFAULT 0,           -- Currently active investments
    portfolio_size INTEGER DEFAULT 0,              -- Total portfolio companies
    successful_exits INTEGER DEFAULT 0,            -- Number of successful exits
    
    -- Professional information
    linkedin_url TEXT,                             -- LinkedIn profile URL
    website_url TEXT,                              -- Personal/company website
    investment_thesis TEXT,                        -- Investment strategy and focus
    
    -- Platform preferences
    ai_recommendations_enabled BOOLEAN DEFAULT TRUE, -- Enable AI-powered pitch recommendations
    email_notifications BOOLEAN DEFAULT TRUE,       -- Email notification preferences
    push_notifications BOOLEAN DEFAULT TRUE,        -- Push notification preferences
    
    -- Audit timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Data validation constraints
    CONSTRAINT investment_range_valid CHECK (
        maximum_investment IS NULL OR 
        minimum_investment IS NULL OR 
        maximum_investment >= minimum_investment    -- Max must be >= Min
    ),
    CONSTRAINT investment_positive CHECK (
        investment_capacity IS NULL OR 
        investment_capacity >= 0                    -- Capacity must be positive
    ),
    CONSTRAINT available_capital_valid CHECK (
        available_capital IS NULL OR 
        investment_capacity IS NULL OR 
        available_capital <= investment_capacity    -- Available <= Total capacity
    ),
    CONSTRAINT investor_type_valid CHECK (
        investor_type IN ('angel', 'vc', 'private_equity', 'institutional', 'individual', 'family_office')
    ),
    
    -- Foreign key relationship
    FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- ============================================
-- KNOW YOUR CUSTOMER (KYC) VERIFICATION SYSTEM
-- ============================================

-- KYC document submissions and verification tracking
-- Manages identity verification for regulatory compliance
CREATE TABLE kyc_submissions (
    id VARCHAR(36) PRIMARY KEY,                    -- Unique submission ID
    user_id VARCHAR(36) NOT NULL,                 -- User submitting KYC
    
    -- Submission tracking
    submission_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- When submitted
    review_date TIMESTAMP,                         -- When reviewed by admin
    reviewed_by VARCHAR(36),                       -- Admin who reviewed
    status kyc_status DEFAULT 'pending',          -- Current verification status
    
    -- Review results
    rejection_reason TEXT,                         -- Reason for rejection (if applicable)
    rejection_details TEXT,                        -- Detailed rejection explanation
    admin_notes TEXT,                              -- Internal admin notes
    
    -- Personal identification information
    full_legal_name VARCHAR(255) NOT NULL,        -- Full legal name as on ID
    date_of_birth DATE NOT NULL,                  -- Date of birth
    nationality VARCHAR(100) DEFAULT 'Pakistani', -- Nationality
    cnic_passport_number VARCHAR(50) NOT NULL,    -- ID/Passport number
    
    -- Address information  
    address_street TEXT NOT NULL,                  -- Street address
    address_city VARCHAR(100) NOT NULL,           -- City
    address_province VARCHAR(100) NOT NULL,       -- Province/State
    address_postal_code VARCHAR(20),              -- Postal/ZIP code
    address_country VARCHAR(100) DEFAULT 'Pakistan', -- Country
    
    -- Document file URLs (stored in secure file storage)
    cnic_passport_front_url TEXT NOT NULL,        -- Front of ID document
    cnic_passport_back_url TEXT NOT NULL,         -- Back of ID document  
    selfie_with_id_url TEXT NOT NULL,             -- Selfie holding ID
    liveness_video_url TEXT,                      -- Video for liveness detection
    
    -- AI verification results
    liveness_check_passed BOOLEAN,                -- Did liveness detection pass
    liveness_confidence_score DECIMAL(3, 2),      -- Liveness confidence (0.00-1.00)
    face_match_passed BOOLEAN,                    -- Did face match ID photo
    face_match_confidence_score DECIMAL(3, 2),    -- Face match confidence (0.00-1.00)
    
    -- Third-party verification tracking
    verification_provider VARCHAR(100) DEFAULT 'internal', -- External verification service
    verification_session_id VARCHAR(100),         -- External session reference
    
    -- Business documents (for entrepreneurs)
    business_registration_url TEXT,                -- Business registration certificate
    tax_document_url TEXT,                        -- Tax registration documents
    additional_documents TEXT,                     -- Other supporting documents (JSON format)
    
    -- Document management
    documents_uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- Upload timestamp
    signed_urls_expire_at TIMESTAMP,              -- When download URLs expire
    
    -- Resubmission tracking
    submission_count INTEGER DEFAULT 1,           -- Number of submission attempts
    previous_submission_id VARCHAR(36),           -- Previous submission reference
    
    -- Audit timestamps
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- Data validation constraints
    CONSTRAINT age_requirement CHECK (
        date_of_birth <= CURRENT_DATE - INTERVAL '18 years' -- Must be 18+ years old
    ),
    CONSTRAINT liveness_score_range CHECK (
        liveness_confidence_score IS NULL OR 
        (liveness_confidence_score >= 0 AND liveness_confidence_score <= 1)
    ),
    CONSTRAINT face_match_score_range CHECK (
        face_match_confidence_score IS NULL OR 
        (face_match_confidence_score >= 0 AND face_match_confidence_score <= 1)
    ),
    CONSTRAINT submission_count_positive CHECK (submission_count >= 1),
    
    -- Foreign key relationships
    FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE,
    FOREIGN KEY (reviewed_by) REFERENCES profiles(id) ON DELETE SET NULL,
    FOREIGN KEY (previous_submission_id) REFERENCES kyc_submissions(id) ON DELETE SET NULL
);

-- Ensure only one active KYC submission per user
CREATE UNIQUE INDEX idx_kyc_unique_pending_per_user ON kyc_submissions(user_id) 
WHERE status IN ('pending', 'under_review');

-- KYC document access audit trail
-- Tracks who accessed sensitive KYC documents for compliance
CREATE TABLE kyc_document_access_log (
    id VARCHAR(36) PRIMARY KEY,                   -- Unique access log ID
    kyc_submission_id VARCHAR(36) NOT NULL,      -- KYC submission accessed
    accessed_by VARCHAR(36) NOT NULL,            -- User who accessed document
    document_type document_type NOT NULL,        -- Type of document accessed
    access_reason TEXT,                          -- Reason for accessing
    ip_address VARCHAR(45),                      -- IP address of accessor
    accessed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- When accessed
    
    -- Foreign key relationships
    FOREIGN KEY (kyc_submission_id) REFERENCES kyc_submissions(id) ON DELETE CASCADE,
    FOREIGN KEY (accessed_by) REFERENCES profiles(id) ON DELETE CASCADE
);

-- ============================================
-- BUSINESS PITCH MANAGEMENT SYSTEM
-- ============================================

-- Main pitches table - stores all business pitch information
-- This is the core table for entrepreneurs to present their business ideas
CREATE TABLE pitches (
    id VARCHAR(36) PRIMARY KEY,                   -- Unique pitch identifier
    entrepreneur_id VARCHAR(36) NOT NULL,        -- User who created the pitch
    
    -- Pitch status and visibility
    status pitch_status DEFAULT 'draft',         -- Current status in review workflow
    visibility VARCHAR(20) DEFAULT 'private',    -- 'public', 'private', 'investors_only'
    
    -- Basic business information
    business_name VARCHAR(255) NOT NULL,         -- Name of the business
    slug VARCHAR(255) UNIQUE,                    -- URL-friendly name (auto-generated)
    industry VARCHAR(100) NOT NULL,              -- Primary industry sector
    sub_industry VARCHAR(100),                   -- Specific industry subsector
    business_type VARCHAR(100) NOT NULL,         -- Type of business structure
    tagline TEXT,                                -- Short memorable slogan
    elevator_pitch TEXT,                         -- 1-2 sentence summary
    
    -- Business concept details
    overview TEXT NOT NULL,                      -- Detailed business description
    problem_statement TEXT NOT NULL,             -- Problem being solved
    solution TEXT NOT NULL,                      -- How business solves the problem
    target_market TEXT NOT NULL,                 -- Target customer segments
    market_size TEXT,                            -- Market opportunity (TAM, SAM, SOM)
    business_model TEXT NOT NULL,                -- How the business makes money
    revenue_streams TEXT,                        -- Multiple revenue sources (JSON format)
    competitive_advantage TEXT,                  -- What makes business unique
    competitors_analysis TEXT,                   -- Analysis of competition (JSON format)
    go_to_market_strategy TEXT,                  -- Marketing and sales strategy
    
    -- Investment and financial requirements
    funding_required DECIMAL(15, 2) NOT NULL,     -- Total funding amount sought
    equity_offered DECIMAL(5, 2),                 -- Percentage of equity offered
    pre_money_valuation DECIMAL(15, 2),           -- Company value before investment
    post_money_valuation DECIMAL(15, 2),          -- Company value after investment
    current_valuation DECIMAL(15, 2),             -- Current estimated company value
    investment_stage investment_stage NOT NULL,   -- Stage of investment sought
    use_of_funds TEXT,                            -- How funds will be used (JSON format)
    funding_deadline DATE,                        -- Deadline for raising funds
    minimum_investment_amount DECIMAL(15, 2),     -- Minimum individual investment
    
    -- Financial projections and metrics
    revenue_projections TEXT,                     -- Future revenue forecasts (JSON format)
    profit_projections TEXT,                      -- Future profit forecasts (JSON format)
    customer_acquisition_cost DECIMAL(10, 2),    -- Cost to acquire one customer
    lifetime_value DECIMAL(10, 2),               -- Average customer lifetime value
    burn_rate DECIMAL(12, 2),                    -- Monthly cash burn rate
    runway_months INTEGER,                        -- Months of funding remaining
    breakeven_timeline TEXT,                      -- When business expects profitability
    
    -- Current business traction and performance
    current_revenue DECIMAL(15, 2) DEFAULT 0,    -- Current annual revenue
    monthly_recurring_revenue DECIMAL(15, 2) DEFAULT 0, -- MRR for subscription businesses
    customer_count INTEGER DEFAULT 0,            -- Total number of customers
    user_count INTEGER DEFAULT 0,                -- Total number of users/accounts
    growth_rate DECIMAL(5, 2),                   -- Monthly growth percentage
    key_metrics TEXT,                            -- Important KPIs (JSON format)
    milestones_achieved TEXT,                    -- Key achievements (JSON format)
    
    -- Team and advisory information
    team_info TEXT,                              -- Team member details (JSON format)
    advisors TEXT,                               -- Advisor information (JSON format)
    
    -- Engagement and performance metrics
    views_count INTEGER DEFAULT 0,               -- Total number of views
    unique_views_count INTEGER DEFAULT 0,        -- Unique viewer count
    bookmarks_count INTEGER DEFAULT 0,           -- Number of times bookmarked
    offers_count INTEGER DEFAULT 0,              -- Number of investment offers received
    messages_count INTEGER DEFAULT 0,            -- Number of messages received
    shares_count INTEGER DEFAULT 0,              -- Number of times shared
    average_view_duration INTEGER,               -- Average viewing time in seconds
    
    -- AI analysis and scoring
    ai_quality_score DECIMAL(3, 2),              -- AI-assessed pitch quality (0-5)
    ai_completeness_score DECIMAL(3, 2),         -- How complete is the pitch (0-5)
    ai_risk_score DECIMAL(3, 2),                 -- Risk assessment score (0-5)
    ai_potential_score DECIMAL(3, 2),            -- Growth potential score (0-5)
    ai_analysis TEXT,                            -- AI analysis results (JSON format)
    ai_generated_summary TEXT,                   -- AI-generated pitch summary
    ai_tags TEXT,                                -- AI-generated tags (comma-separated)
    ai_last_analyzed_at TIMESTAMP,               -- When AI analysis was last run
    
    -- Media and document attachments
    logo_url TEXT,                               -- Company logo image
    cover_image_url TEXT,                        -- Pitch cover/hero image
    pitch_deck_url TEXT,                         -- Pitch deck presentation file
    business_plan_url TEXT,                      -- Detailed business plan document
    financial_projections_url TEXT,              -- Financial projections spreadsheet
    product_demo_url TEXT,                       -- Product demonstration video/link
    video_pitch_url TEXT,                        -- Video pitch presentation
    gallery_images TEXT,                         -- Additional images (comma-separated URLs)
    additional_documents TEXT,                   -- Other supporting documents (JSON format)
    
    -- Administrative and moderation fields
    submitted_for_review_at TIMESTAMP,            -- When submitted for admin review
    reviewed_by VARCHAR(36),                      -- Admin who reviewed the pitch
    review_date TIMESTAMP,                        -- When admin review was completed
    review_notes TEXT,                            -- Internal admin review notes
    rejection_reason TEXT,                        -- Reason for rejection (if applicable)
    rejection_category VARCHAR(50),               -- Category of rejection (incomplete, inappropriate, etc.)
    moderation_flags TEXT,                        -- Issues flagged during review (JSON format)
    approval_conditions TEXT,                     -- Conditions that must be met for approval
    
    -- Featured content management
    featured BOOLEAN DEFAULT FALSE,               -- Is this pitch featured on homepage
    featured_until TIMESTAMP,                     -- When featured status expires
    
    -- Search engine optimization
    meta_title VARCHAR(255),                      -- SEO title for public pages
    meta_description TEXT,                        -- SEO description
    search_keywords TEXT,                         -- Keywords for search (comma-separated)
    
    -- Public access control
    is_publicly_listed BOOLEAN DEFAULT FALSE,    -- Can non-users view this pitch
    public_preview_data TEXT,                     -- Limited data for public viewers (JSON format)
    
    -- Important timestamps
    published_at TIMESTAMP,                       -- When pitch was made public
    archived_at TIMESTAMP,                        -- When pitch was archived
    funded_at TIMESTAMP,                          -- When funding goal was reached
    last_modified_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, -- Last content modification
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,       -- Pitch creation time
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,       -- Last update time
    
    -- Data validation constraints
    CONSTRAINT funding_positive CHECK (funding_required > 0),
    CONSTRAINT equity_range CHECK (
        equity_offered IS NULL OR 
        (equity_offered >= 0 AND equity_offered <= 100)
    ),
    CONSTRAINT ai_score_range CHECK (
        (ai_quality_score IS NULL OR (ai_quality_score >= 0 AND ai_quality_score <= 5)) AND
        (ai_risk_score IS NULL OR (ai_risk_score >= 0 AND ai_risk_score <= 5)) AND
        (ai_potential_score IS NULL OR (ai_potential_score >= 0 AND ai_potential_score <= 5))
    ),
    CONSTRAINT visibility_valid CHECK (
        visibility IN ('public', 'private', 'investors_only')
    ),
    CONSTRAINT rejection_category_valid CHECK (
        rejection_category IS NULL OR 
        rejection_category IN ('incomplete', 'inappropriate', 'duplicate', 'quality', 'compliance')
    ),
    
    -- Foreign key relationships
    FOREIGN KEY (entrepreneur_id) REFERENCES profiles(id) ON DELETE CASCADE,
    FOREIGN KEY (reviewed_by) REFERENCES profiles(id) ON DELETE SET NULL
);

-- Pitch Edit History (NEW: Track changes for FR03-11)
CREATE TABLE pitch_edit_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    edited_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    changes JSONB NOT NULL, -- {"field": "business_name", "old_value": "...", "new_value": "..."}
    edit_reason TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Pitch View Tracking (Enhanced for analytics)
CREATE TABLE pitch_views (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    viewer_id UUID REFERENCES profiles(id) ON DELETE CASCADE, -- NULL for public viewers
    viewer_role user_role,
    session_id TEXT, -- For anonymous tracking
    duration_seconds INTEGER,
    sections_viewed TEXT[], -- Which sections they viewed
    documents_accessed TEXT[],
    referrer TEXT,
    device_type TEXT, -- 'desktop', 'mobile', 'tablet'
    ip_address INET,
    country TEXT,
    city TEXT,
    viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Pitch Bookmarks (Enhanced for FR04-08, FR04-11)
CREATE TABLE pitch_bookmarks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    folder_name TEXT DEFAULT 'General', -- Organize bookmarks
    priority TEXT DEFAULT 'medium', -- 'high', 'medium', 'low'
    notes TEXT,
    tags TEXT[],
    reminder_date DATE,
    is_archived BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT unique_bookmark UNIQUE (pitch_id, investor_id)
);

-- ============================================
-- INVESTMENT OFFERS & DEALS (Enhanced)
-- ============================================

CREATE TABLE investment_offers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    entrepreneur_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    offer_number TEXT UNIQUE, -- Human-readable: OFF-2025-001234
    -- Offer Details
    offer_amount NUMERIC(15, 2) NOT NULL,
    equity_requested NUMERIC(5, 2),
    valuation_proposed NUMERIC(15, 2),
    investment_type TEXT, -- 'equity', 'convertible_note', 'safe', 'debt'
    terms_and_conditions TEXT,
    conditions JSONB, -- Structured conditions
    special_clauses TEXT,
    -- Communication
    initial_message TEXT,
    status offer_status DEFAULT 'pending',
    -- Negotiation Tracking
    counter_offers_count INTEGER DEFAULT 0,
    current_counter_offer JSONB, -- Latest counter-offer details
    negotiation_history JSONB, -- Array of offer/counter-offer exchanges
    -- Timelines
    offer_valid_until TIMESTAMP WITH TIME ZONE,
    due_diligence_period_days INTEGER DEFAULT 30,
    expected_close_date DATE,
    -- Status Tracking
    viewed_at TIMESTAMP WITH TIME ZONE,
    accepted_at TIMESTAMP WITH TIME ZONE,
    rejected_at TIMESTAMP WITH TIME ZONE,
    rejected_reason TEXT,
    withdrawn_at TIMESTAMP WITH TIME ZONE,
    withdrawn_reason TEXT,
    expired_at TIMESTAMP WITH TIME ZONE,
    -- Related Documents
    term_sheet_url TEXT,
    nda_url TEXT,
    due_diligence_docs JSONB,
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT offer_amount_positive CHECK (offer_amount > 0),
    CONSTRAINT equity_range CHECK (equity_requested >= 0 AND equity_requested <= 100),
    CONSTRAINT offer_number_format CHECK (offer_number ~ '^OFF-[0-9]{4}-[0-9]{6}$')
);

-- Offer Activity Log
CREATE TABLE offer_activity_log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_id UUID NOT NULL REFERENCES investment_offers(id) ON DELETE CASCADE,
    actor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    action TEXT NOT NULL, -- 'created', 'viewed', 'countered', 'accepted', 'rejected'
    details JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Completed Investments/Deals
CREATE TABLE investments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_id UUID NOT NULL REFERENCES investment_offers(id) ON DELETE CASCADE,
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    entrepreneur_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    deal_number TEXT UNIQUE, -- INV-2025-001234
    -- Investment Terms
    investment_amount NUMERIC(15, 2) NOT NULL,
    equity_acquired NUMERIC(5, 2) NOT NULL,
    agreed_valuation NUMERIC(15, 2),
    investment_type TEXT,
    investment_date DATE NOT NULL DEFAULT CURRENT_DATE,
    closing_date DATE,
    -- Legal Documents
    signed_agreement_url TEXT,
    shareholders_agreement_url TEXT,
    board_resolution_url TEXT,
    legal_documents JSONB,
    -- Investment Tracking
    status TEXT DEFAULT 'active', -- 'active', 'exited', 'written_off', 'ipo'
    current_value NUMERIC(15, 2),
    value_last_updated_at DATE,
    roi_percentage NUMERIC(8, 2),
    exit_value NUMERIC(15, 2),
    exit_date DATE,
    exit_type TEXT, -- 'acquisition', 'ipo', 'secondary_sale', 'buyback'
    -- Performance Metrics
    milestones JSONB, -- Track agreed milestones
    performance_updates JSONB, -- Quarterly/annual updates
    -- Reporting
    next_reporting_date DATE,
    reporting_frequency TEXT DEFAULT 'quarterly',
    -- Notes & Communication
    investor_notes TEXT,
    entrepreneur_notes TEXT,
    relationship_manager UUID REFERENCES profiles(id),
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT investment_positive CHECK (investment_amount > 0),
    CONSTRAINT deal_number_format CHECK (deal_number ~ '^INV-[0-9]{4}-[0-9]{6}$')
);

-- ============================================
-- COMMUNICATION TABLES (Stream.io Integration)
-- ============================================

-- Conversations (Enhanced for FR06)
CREATE TABLE conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    stream_channel_id TEXT UNIQUE, -- Stream.io channel reference
    conversation_type TEXT DEFAULT 'direct', -- 'direct', 'group', 'pitch_discussion'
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

-- Conversation Participants (Enhanced for FR06-06, FR06-07)
CREATE TABLE conversation_participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT DEFAULT 'member', -- 'admin', 'member'
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_read_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    unread_count INTEGER DEFAULT 0,
    is_muted BOOLEAN DEFAULT FALSE,
    is_pinned BOOLEAN DEFAULT FALSE,
    notification_preferences JSONB DEFAULT '{"all": true}'::jsonb,
    CONSTRAINT unique_participant UNIQUE (conversation_id, user_id)
);

-- Message Metadata (Stream.io handles actual messages)
CREATE TABLE messages_metadata (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
    stream_message_id TEXT UNIQUE NOT NULL, -- Reference to Stream.io message
    sender_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    message_type TEXT DEFAULT 'text', -- 'text', 'file', 'image', 'video', 'pitch_share'
    has_attachments BOOLEAN DEFAULT FALSE,
    attachment_count INTEGER DEFAULT 0,
    is_system_message BOOLEAN DEFAULT FALSE,
    is_edited BOOLEAN DEFAULT FALSE,
    is_deleted BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Meetings (Enhanced for FR06-02, FR06-03, FR06-04)
CREATE TABLE meetings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    meeting_number TEXT UNIQUE, -- MTG-2025-001234
    conversation_id UUID REFERENCES conversations(id) ON DELETE SET NULL,
    pitch_id UUID REFERENCES pitches(id) ON DELETE SET NULL,
    offer_id UUID REFERENCES investment_offers(id) ON DELETE SET NULL,
    organizer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    -- Meeting Details
    title TEXT NOT NULL,
    agenda TEXT,
    meeting_type TEXT DEFAULT 'pitch_discussion', -- 'pitch_discussion', 'due_diligence', 'negotiation', 'general'
    scheduled_at TIMESTAMP WITH TIME ZONE NOT NULL,
    scheduled_end_at TIMESTAMP WITH TIME ZONE,
    duration_minutes INTEGER DEFAULT 60,
    timezone TEXT DEFAULT 'Asia/Karachi',
    -- Stream.io Integration
    stream_call_id TEXT UNIQUE,
    meeting_url TEXT,
    join_code TEXT,
    -- Meeting Configuration
    is_recording_enabled BOOLEAN DEFAULT FALSE,
    is_waiting_room_enabled BOOLEAN DEFAULT TRUE,
    requires_approval_to_join BOOLEAN DEFAULT FALSE,
    max_participants INTEGER,
    -- Status & Tracking
    status meeting_status DEFAULT 'scheduled',
    actual_start_time TIMESTAMP WITH TIME ZONE,
    actual_end_time TIMESTAMP WITH TIME ZONE,
    actual_duration_minutes INTEGER,
    -- Post-Meeting
    recording_url TEXT,
    transcript_url TEXT,
    summary TEXT,
    action_items JSONB, -- [{"task": "...", "assigned_to": "...", "due_date": "..."}]
    notes TEXT,
    follow_up_required BOOLEAN DEFAULT FALSE,
    follow_up_date DATE,
    -- Reminders (NEW: For NFR08-02)
    reminder_sent BOOLEAN DEFAULT FALSE,
    reminder_sent_at TIMESTAMP WITH TIME ZONE,
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT future_meeting CHECK (scheduled_at >= NOW() OR status != 'scheduled'),
    CONSTRAINT meeting_number_format CHECK (meeting_number ~ '^MTG-[0-9]{4}-[0-9]{6}$')
);

-- Meeting Participants (Enhanced)
CREATE TABLE meeting_participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT DEFAULT 'participant', -- 'host', 'co-host', 'participant'
    attendance_status TEXT DEFAULT 'invited', -- 'invited', 'confirmed', 'declined', 'tentative', 'attended', 'no_show'
    rsvp_at TIMESTAMP WITH TIME ZONE,
    joined_at TIMESTAMP WITH TIME ZONE,
    left_at TIMESTAMP WITH TIME ZONE,
    duration_minutes INTEGER,
    connection_quality TEXT, -- 'excellent', 'good', 'poor'
    notes TEXT, -- Participant's private notes
    CONSTRAINT unique_meeting_participant UNIQUE (meeting_id, user_id)
);

-- ============================================
-- DOCUMENT MANAGEMENT (Enhanced for FR07, NFR04-06)
-- ============================================

CREATE TABLE secure_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_number TEXT UNIQUE, -- DOC-2025-001234
    owner_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    related_pitch_id UUID REFERENCES pitches(id) ON DELETE CASCADE,
    related_offer_id UUID REFERENCES investment_offers(id) ON DELETE CASCADE,
    related_investment_id UUID REFERENCES investments(id) ON DELETE CASCADE,
    related_kyc_id UUID REFERENCES kyc_submissions(id) ON DELETE CASCADE,
    -- File Details
    document_type document_type NOT NULL,
    file_name TEXT NOT NULL,
    original_file_name TEXT,
    file_size_bytes BIGINT,
    mime_type TEXT,
    file_extension TEXT,
    -- Storage Details (Supabase Storage)
    storage_bucket TEXT DEFAULT 'secure-documents',
    storage_path TEXT NOT NULL, -- Full path in storage bucket
    file_url TEXT NOT NULL, -- Base URL
    signed_url TEXT, -- Current signed URL
    signed_url_expires_at TIMESTAMP WITH TIME ZONE, -- NEW: For NFR04-06 (15 min expiry)
    -- Security
    is_encrypted BOOLEAN DEFAULT TRUE,
    encryption_key_id TEXT, -- Reference to encryption key
    watermarked BOOLEAN DEFAULT FALSE,
    watermark_text TEXT,
    download_requires_auth BOOLEAN DEFAULT TRUE,
    -- Version Control
    version_number INTEGER DEFAULT 1,
    previous_version_id UUID REFERENCES secure_documents(id),
    is_latest_version BOOLEAN DEFAULT TRUE,
    -- Access Control
    visibility TEXT DEFAULT 'private', -- 'private', 'shared', 'public'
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
    -- Virus Scanning
    virus_scan_status TEXT DEFAULT 'pending', -- 'pending', 'clean', 'infected', 'error'
    virus_scan_date TIMESTAMP WITH TIME ZONE,
    -- Lifecycle
    expires_at TIMESTAMP WITH TIME ZONE,
    is_archived BOOLEAN DEFAULT FALSE,
    archived_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT document_number_format CHECK (document_number ~ '^DOC-[0-9]{4}-[0-9]{6}$'),
    CONSTRAINT file_size_positive CHECK (file_size_bytes > 0)
);

-- Document Sharing Permissions (Enhanced for FR07-02, FR07-03, FR07-04)
CREATE TABLE document_permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES secure_documents(id) ON DELETE CASCADE,
    shared_with_user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    shared_by_user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    -- Permissions
    can_view BOOLEAN DEFAULT TRUE,
    can_download BOOLEAN DEFAULT FALSE,
    can_share BOOLEAN DEFAULT FALSE,
    can_edit BOOLEAN DEFAULT FALSE,
    can_delete BOOLEAN DEFAULT FALSE,
    -- Access Control
    access_count INTEGER DEFAULT 0,
    last_accessed_at TIMESTAMP WITH TIME ZONE,
    requires_watermark BOOLEAN DEFAULT TRUE,
    -- Lifecycle
    granted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE,
    revoked_at TIMESTAMP WITH TIME ZONE,
    revoked_by UUID REFERENCES profiles(id),
    revoke_reason TEXT,
    -- Notifications
    notify_on_access BOOLEAN DEFAULT FALSE,
    notify_on_download BOOLEAN DEFAULT TRUE,
    CONSTRAINT unique_permission UNIQUE (document_id, shared_with_user_id),
    CONSTRAINT valid_expiry CHECK (expires_at IS NULL OR expires_at > granted_at)
);

-- Document Access Log (Enhanced for FR07, audit trail)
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
-- COMMUNITY & GROUPS (Enhanced for FR08)
-- ============================================

CREATE TABLE community_groups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_code TEXT UNIQUE, -- Human-readable: GRP-fintech-pakistan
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
    -- Management
    created_by UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    is_active BOOLEAN DEFAULT TRUE,
    is_featured BOOLEAN DEFAULT FALSE,
    requires_approval BOOLEAN DEFAULT FALSE,
    -- Statistics
    member_count INTEGER DEFAULT 0,
    post_count INTEGER DEFAULT 0,
    active_members_count INTEGER DEFAULT 0, -- Members active in last 30 days
    -- Settings
    allow_member_posts BOOLEAN DEFAULT TRUE,
    allow_member_invites BOOLEAN DEFAULT TRUE,
    moderate_posts BOOLEAN DEFAULT FALSE,
    -- Discovery
    is_searchable BOOLEAN DEFAULT TRUE,
    is_listed BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT group_code_format CHECK (group_code ~ '^GRP-[a-z0-9-]+$')
);

-- Group Memberships (Enhanced for FR08-01, FR08-02, FR08-03)
CREATE TABLE group_members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_id UUID NOT NULL REFERENCES community_groups(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    role TEXT DEFAULT 'member', -- 'owner', 'admin', 'moderator', 'member'
    status TEXT DEFAULT 'active', -- 'active', 'banned', 'left'
    -- Activity Tracking
    post_count INTEGER DEFAULT 0,
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    -- Notifications
    notification_preferences JSONB DEFAULT '{"all_posts": true, "mentions": true}'::jsonb,
    is_muted BOOLEAN DEFAULT FALSE,
    -- Membership Info
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    invited_by UUID REFERENCES profiles(id),
    left_at TIMESTAMP WITH TIME ZONE,
    banned_at TIMESTAMP WITH TIME ZONE,
    banned_by UUID REFERENCES profiles(id),
    ban_reason TEXT,
    CONSTRAINT unique_membership UNIQUE (group_id, user_id)
);

-- Group Posts (Enhanced for FR08-05, FR08-06, FR08-07)
CREATE TABLE group_posts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    group_id UUID NOT NULL REFERENCES community_groups(id) ON DELETE CASCADE,
    author_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    -- Content
    content TEXT NOT NULL,
    content_html TEXT, -- Rendered HTML version
    -- Media
    media_urls TEXT[], -- Images, videos
    link_url TEXT,
    link_preview JSONB, -- Metadata for shared links
    poll_data JSONB, -- If post contains a poll
    -- Organization
    is_pinned BOOLEAN DEFAULT FALSE,
    pinned_by UUID REFERENCES profiles(id),
    pinned_at TIMESTAMP WITH TIME ZONE,
    is_announcement BOOLEAN DEFAULT FALSE,
    -- Moderation
    status TEXT DEFAULT 'published', -- 'draft', 'pending', 'published', 'removed'
    moderated_by UUID REFERENCES profiles(id),
    moderation_reason TEXT,
    -- Engagement
    likes_count INTEGER DEFAULT 0,
    comments_count INTEGER DEFAULT 0,
    shares_count INTEGER DEFAULT 0,
    views_count INTEGER DEFAULT 0,
    -- Timestamps
    published_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    edited_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Post Comments (Enhanced)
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

-- Post/Comment Reactions
CREATE TABLE post_reactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    post_id UUID REFERENCES group_posts(id) ON DELETE CASCADE,
    comment_id UUID REFERENCES post_comments(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    reaction_type TEXT NOT NULL, -- 'like', 'love', 'insightful', 'celebrate'
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT one_target CHECK (
        (post_id IS NOT NULL AND comment_id IS NULL) OR
        (post_id IS NULL AND comment_id IS NOT NULL)
    ),
    CONSTRAINT unique_reaction UNIQUE (post_id, comment_id, user_id, reaction_type)
);

-- ============================================
-- NOTIFICATIONS SYSTEM (Enhanced for FR11, NFR08-02)
-- ============================================

CREATE TABLE notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    type notification_type NOT NULL,
    priority TEXT DEFAULT 'normal', -- 'low', 'normal', 'high', 'urgent'
    -- Content
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    action_text TEXT, -- "View Pitch", "Review Offer"
    action_url TEXT,
    -- Related Entities
    related_entity_id UUID,
    related_entity_type TEXT, -- 'pitch', 'offer', 'message', 'meeting', 'kyc'
    actor_id UUID REFERENCES profiles(id) ON DELETE SET NULL, -- Who triggered it
    -- Delivery
    channels TEXT[] DEFAULT ARRAY['in_app'], -- 'in_app', 'email', 'sms', 'push'
    email_sent BOOLEAN DEFAULT FALSE,
    email_sent_at TIMESTAMP WITH TIME ZONE,
    sms_sent BOOLEAN DEFAULT FALSE,
    push_sent BOOLEAN DEFAULT FALSE,
    -- Status
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP WITH TIME ZONE,
    is_archived BOOLEAN DEFAULT FALSE,
    archived_at TIMESTAMP WITH TIME ZONE,
    -- Metadata
    metadata JSONB, -- Additional context
    expires_at TIMESTAMP WITH TIME ZONE,
    -- Timestamps
    scheduled_for TIMESTAMP WITH TIME ZONE, -- For scheduled notifications
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Notification Preferences (NEW: User-level notification settings)
CREATE TABLE notification_preferences (
    user_id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
    -- Email Preferences
    email_enabled BOOLEAN DEFAULT TRUE,
    email_frequency TEXT DEFAULT 'instant', -- 'instant', 'daily_digest', 'weekly_digest', 'never'
    -- Push Preferences
    push_enabled BOOLEAN DEFAULT TRUE,
    -- SMS Preferences
    sms_enabled BOOLEAN DEFAULT FALSE,
    -- Category Preferences
    pitch_notifications BOOLEAN DEFAULT TRUE,
    offer_notifications BOOLEAN DEFAULT TRUE,
    message_notifications BOOLEAN DEFAULT TRUE,
    meeting_notifications BOOLEAN DEFAULT TRUE,
    kyc_notifications BOOLEAN DEFAULT TRUE,
    community_notifications BOOLEAN DEFAULT TRUE,
    marketing_notifications BOOLEAN DEFAULT FALSE,
    -- Quiet Hours
    quiet_hours_enabled BOOLEAN DEFAULT FALSE,
    quiet_hours_start TIME,
    quiet_hours_end TIME,
    quiet_hours_timezone TEXT DEFAULT 'Asia/Karachi',
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- SUBSCRIPTION & BILLING (Enhanced)
-- ============================================

CREATE TABLE subscription_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    tier subscription_tier NOT NULL UNIQUE,
    name TEXT NOT NULL,
    description TEXT,
    -- Pricing
    monthly_price NUMERIC(10, 2) NOT NULL,
    yearly_price NUMERIC(10, 2),
    currency TEXT DEFAULT 'USD',
    -- Features (JSONB for flexibility)
    features JSONB NOT NULL, -- {"pitches_limit": 5, "ai_analysis": true, ...}
    limits JSONB, -- Resource limits
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    is_popular BOOLEAN DEFAULT FALSE,
    display_order INTEGER,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE subscriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    subscription_number TEXT UNIQUE, -- SUB-2025-001234
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    plan_id UUID NOT NULL REFERENCES subscription_plans(id),
    tier subscription_tier NOT NULL,
    -- Pricing
    price_paid NUMERIC(10, 2) NOT NULL,
    currency TEXT DEFAULT 'USD',
    billing_cycle TEXT DEFAULT 'monthly', -- 'monthly', 'yearly', 'lifetime'
    -- Timeline
    start_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE NOT NULL,
    trial_end_date DATE,
    is_trial BOOLEAN DEFAULT FALSE,
    -- Status
    status TEXT DEFAULT 'active', -- 'active', 'cancelled', 'expired', 'suspended'
    is_active BOOLEAN DEFAULT TRUE,
    auto_renew BOOLEAN DEFAULT TRUE,
    cancel_at_period_end BOOLEAN DEFAULT FALSE,
    cancelled_at TIMESTAMP WITH TIME ZONE,
    cancellation_reason TEXT,
    -- Payment Provider Integration
    stripe_subscription_id TEXT,
    stripe_customer_id TEXT,
    payment_method_id TEXT,
    -- Usage Tracking
    usage_data JSONB, -- Track feature usage against limits
    last_usage_reset_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT subscription_number_format CHECK (subscription_number ~ '^SUB-[0-9]{4}-[0-9]{6}$'),
    CONSTRAINT end_after_start CHECK (end_date > start_date)
);

CREATE TABLE payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_number TEXT UNIQUE, -- PAY-2025-001234
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    subscription_id UUID REFERENCES subscriptions(id) ON DELETE SET NULL,
    -- Payment Details
    amount NUMERIC(10, 2) NOT NULL,
    currency TEXT DEFAULT 'USD',
    payment_method TEXT, -- 'card', 'bank_transfer', 'paypal'
    payment_provider TEXT DEFAULT 'stripe',
    -- Status
    status payment_status DEFAULT 'pending',
    failure_reason TEXT,
    failure_code TEXT,
    -- Provider References
    stripe_payment_intent_id TEXT,
    stripe_charge_id TEXT,
    provider_transaction_id TEXT,
    -- Metadata
    description TEXT,
    metadata JSONB,
    receipt_url TEXT,
    invoice_url TEXT,
    -- Timestamps
    transaction_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    failed_at TIMESTAMP WITH TIME ZONE,
    refunded_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT payment_number_format CHECK (payment_number ~ '^PAY-[0-9]{4}-[0-9]{6}$'),
    CONSTRAINT amount_positive CHECK (amount > 0)
);

-- ============================================
-- AI & RECOMMENDATIONS (Enhanced for FR05-04)
-- ============================================

CREATE TABLE ai_recommendations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    pitch_id UUID NOT NULL REFERENCES pitches(id) ON DELETE CASCADE,
    -- Recommendation Details
    recommendation_score NUMERIC(3, 2) NOT NULL, -- 0.00 to 5.00
    confidence_level TEXT, -- 'high', 'medium', 'low'
    reasoning JSONB, -- {"match_reasons": [], "risk_factors": [], "fit_score": {...}}
    match_factors JSONB, -- Detailed breakdown of why it's recommended
    -- Ranking
    rank INTEGER, -- Position in recommendation list
    recommendation_batch_id UUID, -- Group recommendations generated together
    -- User Interaction
    shown_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    viewed BOOLEAN DEFAULT FALSE,
    viewed_at TIMESTAMP WITH TIME ZONE,
    clicked BOOLEAN DEFAULT FALSE,
    clicked_at TIMESTAMP WITH TIME ZONE,
    bookmarked BOOLEAN DEFAULT FALSE,
    dismissed BOOLEAN DEFAULT FALSE,
    dismissed_at TIMESTAMP WITH TIME ZONE,
    -- Feedback
    user_feedback TEXT, -- 'relevant', 'not_relevant', 'already_seen'
    feedback_at TIMESTAMP WITH TIME ZONE,
    -- Model Info
    model_version TEXT,
    algorithm_used TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    CONSTRAINT score_range CHECK (recommendation_score >= 0 AND recommendation_score <= 5)
);

-- Investor Preference Learning (NEW: For better AI recommendations)
CREATE TABLE investor_preferences (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    investor_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    -- Explicit Preferences (user-defined)
    preferred_industries TEXT[],
    preferred_stages investment_stage[],
    preferred_locations TEXT[],
    deal_size_min NUMERIC(15, 2),
    deal_size_max NUMERIC(15, 2),
    risk_tolerance TEXT, -- 'conservative', 'moderate', 'aggressive'
    investment_horizon TEXT, -- 'short_term', 'medium_term', 'long_term'
    -- Implicit Preferences (learned from behavior)
    viewed_pitch_patterns JSONB, -- What they tend to view
    bookmarked_pitch_patterns JSONB,
    offered_pitch_patterns JSONB,
    avoided_pitch_patterns JSONB, -- What they dismiss/ignore
    -- Engagement Patterns
    avg_time_to_decision_days NUMERIC(5, 1),
    typical_due_diligence_depth TEXT,
    communication_frequency_preference TEXT,
    -- AI Learning Data
    preference_vector JSONB, -- Encoded preference vector for ML
    last_updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- AI Chatbot Conversations (Enhanced for FR05-05)
CREATE TABLE chatbot_conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE, -- NULL for anonymous
    session_id TEXT NOT NULL,
    conversation_title TEXT,
    -- Messages
    messages JSONB NOT NULL, -- [{"role": "user"|"assistant", "content": "...", "timestamp": "..."}]
    message_count INTEGER DEFAULT 0,
    -- Context
    context_type TEXT, -- 'general', 'pitch_help', 'tax_guide', 'kyc_help'
    related_entity_id UUID,
    related_entity_type TEXT,
    -- Analytics
    user_satisfaction TEXT, -- 'satisfied', 'neutral', 'unsatisfied'
    satisfaction_feedback TEXT,
    resolved BOOLEAN DEFAULT FALSE,
    escalated_to_human BOOLEAN DEFAULT FALSE,
    -- Metadata
    user_agent TEXT,
    ip_address INET,
    -- Timestamps
    started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_message_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ended_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- ANALYTICS & TRACKING (Enhanced for NFR06-04)
-- ============================================

CREATE TABLE user_activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    session_id TEXT,
    activity_type activity_type NOT NULL,
    activity_category TEXT, -- Group activities: 'authentication', 'pitch', 'investment', etc.
    -- Details
    details JSONB,
    resource_type TEXT, -- 'pitch', 'offer', 'document'
    resource_id UUID,
    -- Context
    page_url TEXT,
    referrer TEXT,
    user_agent TEXT,
    ip_address INET,
    country TEXT,
    city TEXT,
    device_type TEXT,
    browser TEXT,
    os TEXT,
    -- Performance (NEW: For NFR01)
    response_time_ms INTEGER, -- Track API response times
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Platform-wide Statistics (Enhanced for FR10-06)
CREATE TABLE platform_statistics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    date DATE NOT NULL UNIQUE,
    -- User Metrics
    total_users INTEGER DEFAULT 0,
    active_users INTEGER DEFAULT 0, -- Active in last 30 days
    new_registrations INTEGER DEFAULT 0,
    verified_users INTEGER DEFAULT 0, -- KYC approved
    total_entrepreneurs INTEGER DEFAULT 0,
    total_investors INTEGER DEFAULT 0,
    -- Pitch Metrics
    total_pitches INTEGER DEFAULT 0,
    active_pitches INTEGER DEFAULT 0,
    approved_pitches INTEGER DEFAULT 0,
    pending_pitches INTEGER DEFAULT 0,
    funded_pitches INTEGER DEFAULT 0,
    -- Investment Metrics
    total_investments NUMERIC(15, 2) DEFAULT 0.00,
    total_investment_count INTEGER DEFAULT 0,
    total_offers INTEGER DEFAULT 0,
    accepted_offers INTEGER DEFAULT 0,
    average_deal_size NUMERIC(15, 2),
    -- Engagement Metrics
    total_messages INTEGER DEFAULT 0,
    total_meetings INTEGER DEFAULT 0,
    total_documents_shared INTEGER DEFAULT 0,
    -- Community Metrics
    total_groups INTEGER DEFAULT 0,
    total_group_posts INTEGER DEFAULT 0,
    active_group_members INTEGER DEFAULT 0,
    -- Performance Metrics (NEW: For NFR monitoring)
    avg_page_load_time_ms INTEGER,
    avg_api_response_time_ms INTEGER,
    uptime_percentage NUMERIC(5, 2),
    error_rate NUMERIC(5, 2),
    -- Revenue Metrics
    subscription_revenue NUMERIC(15, 2) DEFAULT 0.00,
    total_subscribers INTEGER DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- System Health Metrics (NEW: For NFR02 reliability monitoring)
CREATE TABLE system_health_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_name TEXT NOT NULL, -- 'api', 'database', 'storage', 'stream.io'
    status TEXT NOT NULL, -- 'healthy', 'degraded', 'down'
    response_time_ms INTEGER,
    error_count INTEGER DEFAULT 0,
    error_details JSONB,
    cpu_usage NUMERIC(5, 2),
    memory_usage NUMERIC(5, 2),
    disk_usage NUMERIC(5, 2),
    active_connections INTEGER,
    metadata JSONB,
    checked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Error Logs (NEW: For NFR02-04 error handling)
CREATE TABLE error_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
    error_type TEXT NOT NULL, -- 'validation', 'authentication', 'server', 'client'
    error_code TEXT,
    error_message TEXT NOT NULL,
    stack_trace TEXT,
    request_url TEXT,
    request_method TEXT,
    request_body JSONB,
    response_status INTEGER,
    ip_address INET,
    user_agent TEXT,
    severity TEXT DEFAULT 'error', -- 'warning', 'error', 'critical'
    resolved BOOLEAN DEFAULT FALSE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    resolved_by UUID REFERENCES profiles(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================
-- INDEXES FOR PERFORMANCE (Comprehensive)
-- ============================================

-- Profile indexes
CREATE INDEX idx_profiles_role ON profiles(role) WHERE is_active = TRUE;
CREATE INDEX idx_profiles_kyc_status ON profiles(kyc_status);
CREATE INDEX idx_profiles_subscription ON profiles(subscription_tier);
CREATE INDEX idx_profiles_location ON profiles(city, province, country);
CREATE INDEX idx_profiles_last_active ON profiles(last_active_at DESC);

-- Entrepreneur profile indexes
CREATE INDEX idx_entrepreneur_industry ON entrepreneur_profiles(industry);
CREATE INDEX idx_entrepreneur_funding_raised ON entrepreneur_profiles(total_funding_raised DESC);

-- Investor profile indexes
CREATE INDEX idx_investor_industries ON investor_profiles USING GIN(preferred_industries);
CREATE INDEX idx_investor_stages ON investor_profiles USING GIN(preferred_stages);
CREATE INDEX idx_investor_capacity ON investor_profiles(investment_capacity DESC);

-- KYC indexes
CREATE INDEX idx_kyc_user ON kyc_submissions(user_id);
CREATE INDEX idx_kyc_status ON kyc_submissions(status) WHERE status IN ('pending', 'under_review');
CREATE INDEX idx_kyc_submission_date ON kyc_submissions(submission_date DESC);
CREATE INDEX idx_kyc_liveness ON kyc_submissions(liveness_check_passed, face_match_passed);

-- Pitch indexes (Critical for performance)
CREATE INDEX idx_pitches_entrepreneur ON pitches(entrepreneur_id) WHERE status != 'archived';
CREATE INDEX idx_pitches_status ON pitches(status);
CREATE INDEX idx_pitches_approved ON pitches(status, published_at DESC) WHERE status = 'approved';
CREATE INDEX idx_pitches_public ON pitches(is_publicly_listed, status) WHERE is_publicly_listed = TRUE;
CREATE INDEX idx_pitches_industry ON pitches(industry) WHERE status = 'approved';
CREATE INDEX idx_pitches_stage ON pitches(investment_stage) WHERE status = 'approved';
CREATE INDEX idx_pitches_funding ON pitches(funding_required) WHERE status = 'approved';
CREATE INDEX idx_pitches_ai_score ON pitches(ai_quality_score DESC NULLS LAST) WHERE status = 'approved';
CREATE INDEX idx_pitches_slug ON pitches(slug) WHERE slug IS NOT NULL;
CREATE INDEX idx_pitches_featured ON pitches(featured, featured_until) WHERE featured = TRUE;
CREATE INDEX idx_pitches_search_keywords ON pitches USING GIN(search_keywords);
CREATE INDEX idx_pitches_ai_tags ON pitches USING GIN(ai_tags);
CREATE INDEX idx_pitches_full_text ON pitches USING GIN(to_tsvector('english', business_name || ' ' || COALESCE(tagline, '') || ' ' || overview));

-- Pitch view indexes
CREATE INDEX idx_pitch_views_pitch ON pitch_views(pitch_id, viewed_at DESC);
CREATE INDEX idx_pitch_views_viewer ON pitch_views(viewer_id, viewed_at DESC);
CREATE INDEX idx_pitch_views_session ON pitch_views(session_id);

-- Bookmark indexes
CREATE INDEX idx_bookmarks_investor ON pitch_bookmarks(investor_id, created_at DESC);
CREATE INDEX idx_bookmarks_pitch ON pitch_bookmarks(pitch_id);
CREATE INDEX idx_bookmarks_priority ON pitch_bookmarks(investor_id, priority) WHERE is_archived = FALSE;

-- Offer indexes
CREATE INDEX idx_offers_pitch ON investment_offers(pitch_id, created_at DESC);
CREATE INDEX idx_offers_investor ON investment_offers(investor_id, created_at DESC);
CREATE INDEX idx_offers_entrepreneur ON investment_offers(entrepreneur_id, status, created_at DESC);
CREATE INDEX idx_offers_status ON investment_offers(status);
CREATE INDEX idx_offers_pending ON investment_offers(entrepreneur_id) WHERE status = 'pending';

-- Investment indexes
CREATE INDEX idx_investments_investor ON investments(investor_id, investment_date DESC);
CREATE INDEX idx_investments_entrepreneur ON investments(entrepreneur_id, investment_date DESC);
CREATE INDEX idx_investments_pitch ON investments(pitch_id);
CREATE INDEX idx_investments_status ON investments(status) WHERE status = 'active';

-- Conversation indexes
CREATE INDEX idx_conversations_participant ON conversation_participants(user_id, conversation_id);
CREATE INDEX idx_conversations_unread ON conversation_participants(user_id, unread_count) WHERE unread_count > 0;
CREATE INDEX idx_conversations_pitch ON conversations(related_pitch_id);

-- Message indexes
CREATE INDEX idx_messages_conversation ON messages_metadata(conversation_id, created_at DESC);
CREATE INDEX idx_messages_sender ON messages_metadata(sender_id, created_at DESC);
CREATE INDEX idx_messages_stream ON messages_metadata(stream_message_id);

-- Meeting indexes
CREATE INDEX idx_meetings_organizer ON meetings(organizer_id, scheduled_at DESC);
CREATE INDEX idx_meetings_upcoming ON meetings(scheduled_at)
WHERE status = 'scheduled' AND scheduled_at IS NOT NULL;
CREATE INDEX idx_meetings_pitch ON meetings(pitch_id);
CREATE INDEX idx_meeting_participants_user ON meeting_participants(user_id, meeting_id);

-- Document indexes
CREATE INDEX idx_documents_owner ON secure_documents(owner_id, created_at DESC);
CREATE INDEX idx_documents_pitch ON secure_documents(related_pitch_id) WHERE related_pitch_id IS NOT NULL;
CREATE INDEX idx_documents_type ON secure_documents(document_type);
CREATE INDEX idx_documents_expiry ON secure_documents(expires_at) WHERE expires_at IS NOT NULL;
CREATE INDEX idx_documents_signed_url_expiry ON secure_documents(signed_url_expires_at) WHERE signed_url_expires_at IS NOT NULL;
CREATE INDEX idx_document_permissions_user ON document_permissions(shared_with_user_id) WHERE revoked_at IS NULL;

-- Community indexes
CREATE INDEX idx_groups_category ON community_groups(category) WHERE is_active = TRUE;
CREATE INDEX idx_groups_featured ON community_groups(is_featured, member_count DESC) WHERE is_featured = TRUE;
CREATE INDEX idx_group_members_user ON group_members(user_id, status) WHERE status = 'active';
CREATE INDEX idx_group_members_group ON group_members(group_id, role) WHERE status = 'active';
CREATE INDEX idx_group_posts_group ON group_posts(group_id, published_at DESC) WHERE status = 'published';
CREATE INDEX idx_group_posts_author ON group_posts(author_id, published_at DESC);
CREATE INDEX idx_group_posts_pinned ON group_posts(group_id, is_pinned) WHERE is_pinned = TRUE;

-- Notification indexes
CREATE INDEX idx_notifications_user_unread ON notifications(user_id, created_at DESC) WHERE is_read = FALSE;
CREATE INDEX idx_notifications_type ON notifications(user_id, type, created_at DESC);
CREATE INDEX idx_notifications_scheduled ON notifications(scheduled_for) WHERE scheduled_for IS NOT NULL AND is_read = FALSE;
CREATE INDEX idx_notifications_priority ON notifications(user_id, priority) WHERE is_read = FALSE AND priority IN ('high', 'urgent');

-- Subscription indexes
CREATE INDEX idx_subscriptions_user ON subscriptions(user_id, status);
CREATE INDEX idx_subscriptions_expiring ON subscriptions(end_date)
WHERE status = 'active' AND end_date IS NOT NULL;
CREATE INDEX idx_subscriptions_stripe ON subscriptions(stripe_subscription_id) WHERE stripe_subscription_id IS NOT NULL;

-- Payment indexes
CREATE INDEX idx_payments_user ON payments(user_id, transaction_date DESC);
CREATE INDEX idx_payments_subscription ON payments(subscription_id);
CREATE INDEX idx_payments_status ON payments(status, transaction_date DESC);
CREATE INDEX idx_payments_stripe ON payments(stripe_payment_intent_id) WHERE stripe_payment_intent_id IS NOT NULL;

-- AI Recommendation indexes
CREATE INDEX idx_ai_recs_user ON ai_recommendations(user_id, shown_at DESC);
CREATE INDEX idx_ai_recs_pitch ON ai_recommendations(pitch_id, recommendation_score DESC);
CREATE INDEX idx_ai_recs_unviewed ON ai_recommendations(user_id) WHERE viewed = FALSE;
CREATE INDEX idx_ai_recs_score ON ai_recommendations(user_id, recommendation_score DESC) WHERE viewed = FALSE;

-- Activity log indexes
CREATE INDEX idx_activity_user_recent ON user_activity_logs(user_id, created_at DESC);
CREATE INDEX idx_activity_type_date ON user_activity_logs(activity_type, created_at DESC);
CREATE INDEX idx_activity_resource ON user_activity_logs(resource_type, resource_id);
CREATE INDEX idx_activity_session ON user_activity_logs(session_id, created_at DESC);
CREATE INDEX idx_activity_performance ON user_activity_logs(response_time_ms) WHERE response_time_ms > 3000; -- Slow requests

-- Error log indexes
CREATE INDEX idx_errors_severity ON error_logs(severity, created_at DESC) WHERE resolved = FALSE;
CREATE INDEX idx_errors_user ON error_logs(user_id, created_at DESC);
CREATE INDEX idx_errors_type ON error_logs(error_type, created_at DESC);

-- ============================================
-- TRIGGERS FOR AUTOMATED UPDATES
-- ============================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$function$;

-- Apply to all relevant tables
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_entrepreneur_profiles_updated_at BEFORE UPDATE ON entrepreneur_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_investor_profiles_updated_at BEFORE UPDATE ON investor_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_kyc_submissions_updated_at BEFORE UPDATE ON kyc_submissions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_pitches_updated_at BEFORE UPDATE ON pitches
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_pitch_bookmarks_updated_at BEFORE UPDATE ON pitch_bookmarks
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_offers_updated_at BEFORE UPDATE ON investment_offers
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_investments_updated_at BEFORE UPDATE ON investments
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_conversations_updated_at BEFORE UPDATE ON conversations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_meetings_updated_at BEFORE UPDATE ON meetings
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_documents_updated_at BEFORE UPDATE ON secure_documents
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_groups_updated_at BEFORE UPDATE ON community_groups
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_subscriptions_updated_at BEFORE UPDATE ON subscriptions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_chatbot_updated_at BEFORE UPDATE ON chatbot_conversations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Auto-update last_modified_at for pitches
CREATE OR REPLACE FUNCTION update_pitch_last_modified()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    NEW.last_modified_at = NOW();
    RETURN NEW;
END;
$function$;

CREATE TRIGGER update_pitch_last_modified BEFORE UPDATE ON pitches
    FOR EACH ROW EXECUTE FUNCTION update_pitch_last_modified();

-- Auto-increment pitch view counter
CREATE OR REPLACE FUNCTION increment_pitch_views()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    UPDATE pitches 
    SET views_count = views_count + 1
    WHERE id = NEW.pitch_id;
    RETURN NEW;
END;
$function$;

CREATE TRIGGER increment_pitch_views_trigger AFTER INSERT ON pitch_views
    FOR EACH ROW EXECUTE FUNCTION increment_pitch_views();

-- Auto-increment bookmark counter
CREATE OR REPLACE FUNCTION update_pitch_bookmark_count()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE pitches SET bookmarks_count = bookmarks_count + 1 WHERE id = NEW.pitch_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE pitches SET bookmarks_count = bookmarks_count - 1 WHERE id = OLD.pitch_id;
    END IF;
    RETURN NULL;
END;
$function$;

CREATE TRIGGER update_pitch_bookmark_count_trigger 
AFTER INSERT OR DELETE ON pitch_bookmarks
    FOR EACH ROW EXECUTE FUNCTION update_pitch_bookmark_count();

-- Auto-update group member count
CREATE OR REPLACE FUNCTION update_group_member_count()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE community_groups SET member_count = member_count + 1 WHERE id = NEW.group_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE community_groups SET member_count = member_count - 1 WHERE id = OLD.group_id;
    END IF;
    RETURN NULL;
END;
$function$;

CREATE TRIGGER update_group_member_count_trigger 
AFTER INSERT OR DELETE ON group_members
    FOR EACH ROW EXECUTE FUNCTION update_group_member_count();

-- Auto-generate slug for pitches
CREATE OR REPLACE FUNCTION generate_pitch_slug()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.slug IS NULL THEN
        NEW.slug = lower(regexp_replace(NEW.business_name, '[^a-zA-Z0-9]+', '-', 'g'));
        -- Ensure uniqueness
        WHILE EXISTS (SELECT 1 FROM pitches WHERE slug = NEW.slug AND id != NEW.id) LOOP
            NEW.slug = NEW.slug || '-' || substr(md5(random()::text), 1, 6);
        END LOOP;
    END IF;
    RETURN NEW;
END;
$function$;

CREATE TRIGGER generate_pitch_slug_trigger BEFORE INSERT ON pitches
    FOR EACH ROW EXECUTE FUNCTION generate_pitch_slug();

-- Auto-generate unique reference numbers
CREATE OR REPLACE FUNCTION generate_reference_number(prefix TEXT, table_name TEXT)
RETURNS TEXT
LANGUAGE plpgsql
AS $function$
DECLARE
    year TEXT;
    sequence_num TEXT;
    ref_number TEXT;
BEGIN
    year := TO_CHAR(CURRENT_DATE, 'YYYY');
    sequence_num := LPAD((RANDOM() * 999999)::INTEGER::TEXT, 6, '0');
    ref_number := prefix || '-' || year || '-' || sequence_num;
    RETURN ref_number;
END;
$function$;

-- Trigger for offer numbers
CREATE OR REPLACE FUNCTION set_offer_number()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.offer_number IS NULL THEN
        NEW.offer_number := generate_reference_number('OFF', 'investment_offers');
    END IF;
    RETURN NEW;
END;
$function$;

CREATE TRIGGER set_offer_number_trigger BEFORE INSERT ON investment_offers
    FOR EACH ROW EXECUTE FUNCTION set_offer_number();

-- Trigger for deal numbers
CREATE OR REPLACE FUNCTION set_deal_number()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.deal_number IS NULL THEN
        NEW.deal_number := generate_reference_number('INV', 'investments');
    END IF;
    RETURN NEW;
END;
$function$;

CREATE TRIGGER set_deal_number_trigger BEFORE INSERT ON investments
    FOR EACH ROW EXECUTE FUNCTION set_deal_number();

-- Trigger for meeting numbers
CREATE OR REPLACE FUNCTION set_meeting_number()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.meeting_number IS NULL THEN
        NEW.meeting_number := generate_reference_number('MTG', 'meetings');
    END IF;
    RETURN NEW;
END;
$function$;

CREATE TRIGGER set_meeting_number_trigger BEFORE INSERT ON meetings
    FOR EACH ROW EXECUTE FUNCTION set_meeting_number();

-- Auto-sync KYC status to profile
CREATE OR REPLACE FUNCTION sync_kyc_status_to_profile()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $function$
BEGIN
    UPDATE profiles 
    SET 
        kyc_status = NEW.status,
        kyc_submitted_at = CASE WHEN NEW.status = 'pending' THEN NEW.submission_date ELSE kyc_submitted_at END,
        kyc_approved_at = CASE WHEN NEW.status = 'approved' THEN NEW.review_date ELSE NULL END
    WHERE id = NEW.user_id;
    RETURN NEW;
END;
$function$;

CREATE TRIGGER sync_kyc_status_trigger AFTER INSERT OR UPDATE ON kyc_submissions
    FOR EACH ROW EXECUTE FUNCTION sync_kyc_status_to_profile();

-- ============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS on all tables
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
ALTER TABLE document_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE meetings ENABLE ROW LEVEL SECURITY;
ALTER TABLE meeting_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE community_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE ai_recommendations ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_activity_logs ENABLE ROW LEVEL SECURITY;

-- ============================================
-- RLS POLICIES: PROFILES
-- ============================================

-- Users can view their own profile
CREATE POLICY "Users view own profile" ON profiles
    FOR SELECT USING (auth.uid() = id);

-- Users can update their own profile
CREATE POLICY "Users update own profile" ON profiles
    FOR UPDATE USING (auth.uid() = id);

-- All authenticated users can view basic profiles (for discovery)
CREATE POLICY "Authenticated users view profiles" ON profiles
    FOR SELECT USING (
        auth.role() = 'authenticated' AND is_active = TRUE
    );

-- Admins can view all profiles
CREATE POLICY "Admins view all profiles" ON profiles
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- ============================================
-- RLS POLICIES: KYC
-- ============================================

-- Users can view their own KYC submissions
CREATE POLICY "Users view own KYC" ON kyc_submissions
    FOR SELECT USING (auth.uid() = user_id);

-- Users can insert their own KYC
CREATE POLICY "Users submit own KYC" ON kyc_submissions
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Admins can view and update all KYC submissions
CREATE POLICY "Admins manage KYC" ON kyc_submissions
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- ============================================
-- RLS POLICIES: PITCHES
-- ============================================

-- Public users can view approved public pitches (limited info - FR04-01)
CREATE POLICY "Public view approved pitches" ON pitches
    FOR SELECT USING (
        status = 'approved' AND is_publicly_listed = TRUE
    );

-- Authenticated KYC-approved investors can view all approved pitches (FR04-02)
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

-- Entrepreneurs can view and manage their own pitches (FR03-10, FR03-11)
CREATE POLICY "Entrepreneurs manage own pitches" ON pitches
    FOR ALL USING (auth.uid() = entrepreneur_id);

-- Admins can view and manage all pitches (FR10-04, FR10-05)
CREATE POLICY "Admins manage all pitches" ON pitches
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- ============================================
-- RLS POLICIES: INVESTMENT OFFERS
-- ============================================

-- Investors can view and create their own offers
CREATE POLICY "Investors manage own offers" ON investment_offers
    FOR ALL USING (auth.uid() = investor_id);

-- Entrepreneurs can view offers on their pitches
CREATE POLICY "Entrepreneurs view offers" ON investment_offers
    FOR SELECT USING (auth.uid() = entrepreneur_id);

-- Entrepreneurs can update offer status (accept/reject)
CREATE POLICY "Entrepreneurs respond to offers" ON investment_offers
    FOR UPDATE USING (auth.uid() = entrepreneur_id);

-- ============================================
-- RLS POLICIES: DOCUMENTS (FR07, NFR04-06)
-- ============================================

-- Document owners can manage their documents
CREATE POLICY "Owners manage documents" ON secure_documents
    FOR ALL USING (auth.uid() = owner_id);

-- Users with permissions can view documents (FR07-03)
CREATE POLICY "Permitted users view documents" ON secure_documents
    FOR SELECT USING (
        owner_id = auth.uid() OR
        EXISTS (
            SELECT 1 FROM document_permissions
            WHERE document_id = secure_documents.id
            AND shared_with_user_id = auth.uid()
            AND can_view = TRUE
            AND (expires_at IS NULL OR expires_at > NOW())
            AND revoked_at IS NULL
        )
    );

-- Admins can view KYC documents
CREATE POLICY "Admins view KYC documents" ON secure_documents
    FOR SELECT USING (
        related_kyc_id IS NOT NULL AND
        EXISTS (
            SELECT 1 FROM profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- ============================================
-- RLS POLICIES: CONVERSATIONS & MESSAGES (FR06)
-- ============================================

-- Users can view conversations they're part of
CREATE POLICY "Participants view conversations" ON conversations
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM conversation_participants
            WHERE conversation_id = conversations.id
            AND user_id = auth.uid()
        )
    );

-- Users can view messages in their conversations
CREATE POLICY "Participants view messages" ON messages_metadata
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM conversation_participants
            WHERE conversation_id = messages_metadata.conversation_id
            AND user_id = auth.uid()
        )
    );

-- ============================================
-- RLS POLICIES: MEETINGS (FR06-04)
-- ============================================

-- Meeting participants can view meetings
CREATE POLICY "Participants view meetings" ON meetings
    FOR SELECT USING (
        organizer_id = auth.uid() OR
        EXISTS (
            SELECT 1 FROM meeting_participants
            WHERE meeting_id = meetings.id
            AND user_id = auth.uid()
        )
    );

-- ============================================
-- RLS POLICIES: COMMUNITY (FR08)
-- ============================================

-- All authenticated users can view public groups
CREATE POLICY "Users view public groups" ON community_groups
    FOR SELECT USING (
        group_type = 'public' AND is_active = TRUE
    );

-- Group members can view private groups
CREATE POLICY "Members view groups" ON community_groups
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM group_members
            WHERE group_id = community_groups.id
            AND user_id = auth.uid()
            AND status = 'active'
        )
    );

-- Group members can view posts
CREATE POLICY "Members view posts" ON group_posts
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM group_members
            WHERE group_id = group_posts.group_id
            AND user_id = auth.uid()
            AND status = 'active'
        )
    );

-- ============================================
-- RLS POLICIES: NOTIFICATIONS (FR11)
-- ============================================

-- Users can only view their own notifications
CREATE POLICY "Users view own notifications" ON notifications
    FOR SELECT USING (auth.uid() = user_id);

-- Users can update their own notifications (mark as read)
CREATE POLICY "Users update own notifications" ON notifications
    FOR UPDATE USING (auth.uid() = user_id);

-- ============================================
-- RLS POLICIES: AI RECOMMENDATIONS (FR05-04)
-- ============================================

-- Users can view their own recommendations
CREATE POLICY "Users view own recommendations" ON ai_recommendations
    FOR SELECT USING (auth.uid() = user_id);

-- Users can update their own recommendations (feedback)
CREATE POLICY "Users update own recommendations" ON ai_recommendations
    FOR UPDATE USING (auth.uid() = user_id);

-- ============================================
-- RLS POLICIES: SUBSCRIPTIONS & PAYMENTS
-- ============================================

-- Users can view their own subscriptions
CREATE POLICY "Users view own subscriptions" ON subscriptions
    FOR SELECT USING (auth.uid() = user_id);

-- Users can view their own payments
CREATE POLICY "Users view own payments" ON payments
    FOR SELECT USING (auth.uid() = user_id);

-- ============================================
-- HELPER FUNCTIONS
-- ============================================

-- Function to check if user is KYC approved
CREATE OR REPLACE FUNCTION is_kyc_approved(user_uuid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM profiles
        WHERE id = user_uuid AND kyc_status = 'approved'
    );
END;
$function$;

-- Function to check if user is admin
CREATE OR REPLACE FUNCTION is_admin(user_uuid UUID)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM profiles
        WHERE id = user_uuid AND role = 'admin'
    );
END;
$function$;

-- Function to generate signed URL with expiry (NFR04-06: 15 minutes)
CREATE OR REPLACE FUNCTION generate_signed_document_url(doc_id UUID)
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
DECLARE
    base_url TEXT;
    expiry_time TIMESTAMP WITH TIME ZONE;
BEGIN
    SELECT file_url INTO base_url
    FROM secure_documents
    WHERE id = doc_id;
    
    expiry_time := NOW() + INTERVAL '15 minutes';
    
    -- Update the document record with new signed URL expiry
    UPDATE secure_documents
    SET signed_url_expires_at = expiry_time
    WHERE id = doc_id;
    
    -- In production, this would call Supabase Storage API to generate actual signed URL
    RETURN base_url || '?expires=' || EXTRACT(EPOCH FROM expiry_time)::TEXT;
END;
$function$;

-- ============================================
-- VIEWS FOR COMMON QUERIES
-- ============================================

-- View for active pitches with entrepreneur info
CREATE VIEW active_pitches_view AS
SELECT 
    p.*,
    prof.full_name as entrepreneur_name,
    prof.profile_picture_url as entrepreneur_picture,
    ep.company_name,
    ep.industry as entrepreneur_industry
FROM pitches p
JOIN profiles prof ON p.entrepreneur_id = prof.id
JOIN entrepreneur_profiles ep ON p.entrepreneur_id = ep.user_id
WHERE p.status = 'approved' AND prof.is_active = TRUE;

-- View for investor portfolio
CREATE VIEW investor_portfolio_view AS
SELECT 
    i.*,
    p.business_name,
    p.industry,
    p.logo_url,
    prof.full_name as entrepreneur_name
FROM investments i
JOIN pitches p ON i.pitch_id = p.id
JOIN profiles prof ON i.entrepreneur_id = prof.id
WHERE i.status = 'active';

-- View for pending KYC reviews (admin dashboard)
CREATE VIEW pending_kyc_view AS
SELECT 
    k.*,
    prof.full_name,
    au.email,
    prof.role,
    prof.phone_number
FROM kyc_submissions k
JOIN profiles prof ON k.user_id = prof.id
LEFT JOIN auth.users au ON au.id = prof.id
WHERE k.status IN ('pending', 'under_review')
ORDER BY k.submission_date ASC;

-- ============================================
-- PERFORMANCE OPTIMIZATION
-- ============================================

-- Partitioning for activity logs (by month)
-- Uncomment when data volume grows
/*
CREATE TABLE user_activity_logs_template (LIKE user_activity_logs INCLUDING ALL);
ALTER TABLE user_activity_logs_template ADD CONSTRAINT activity_logs_created_at_check 
    CHECK (created_at >= DATE '2025-01-01' AND created_at < DATE '2025-02-01');
*/

-- ============================================
-- DATA RETENTION POLICIES
-- ============================================

-- Function to archive old data (run periodically)
CREATE OR REPLACE FUNCTION archive_old_data()
RETURNS void
LANGUAGE plpgsql
AS $function$
BEGIN
    -- Archive activity logs older than 90 days (NFR06-04)
    DELETE FROM user_activity_logs
    WHERE created_at < NOW() - INTERVAL '90 days';
    
    -- Archive error logs older than 90 days
    DELETE FROM error_logs
    WHERE created_at < NOW() - INTERVAL '90 days' AND resolved = TRUE;
    
    -- Archive old notifications (older than 6 months)
    DELETE FROM notifications
    WHERE created_at < NOW() - INTERVAL '6 months' AND is_read = TRUE;
END;
$function$;

-- ============================================
-- NOTES & BEST PRACTICES
-- ============================================

/*
SUPABASE DEPLOYMENT CHECKLIST:
1. Run this schema in Supabase SQL Editor (copy-paste sections)
2. Enable required extensions in Supabase Dashboard > Database > Extensions:
   - pg_trgm (for fuzzy text search)
3. Configure Supabase Storage buckets in Dashboard > Storage:
   - 'profile-pictures' (public access)
   - 'pitch-documents' (private, RLS enabled)
   - 'kyc-documents' (private, admin-only)
   - 'secure-documents' (private, RLS enabled)
4. Set up Supabase Auth providers in Dashboard > Authentication > Providers:
   - Google OAuth
   - GitHub OAuth (optional)
5. Configure email templates in Dashboard > Authentication > Email Templates:
   - Verification email
   - Password reset
   - Custom templates for KYC status updates
6. Set up Supabase Edge Functions for scheduled jobs:
   - Regenerate signed URLs every 14 minutes (NFR04-06)
   - Run archive_old_data() daily
   - Update platform_statistics daily
   - Check system_health_logs every 5 minutes (NFR02)
7. Configure Row Level Security (RLS) - already included in schema
8. Enable Supabase Realtime in Dashboard > Database > Replication:
   - notifications table
   - messages_metadata table
   - pitch_views table (for live view counts)
9. Set up monitoring alerts in Dashboard > Settings > Billing:
   - Database usage > 80%
   - API requests > rate limits
   - Storage usage > 80%
10. Configure backup retention (automatic in Supabase Pro)

SECURITY CONSIDERATIONS:
1. All file uploads go through virus scanning before storage
2. Signed URLs expire after 15 minutes (NFR04-06)
3. KYC documents accessible only by admins
4. All passwords hashed with bcrypt cost 10+ (NFR04-04)
5. Implement rate limiting on API routes
6. Enable HTTPS/TLS 1.2+ for all connections (NFR04-02)
7. Regular security audits for OWASP Top 10 (NFR04-03)

PERFORMANCE OPTIMIZATIONS:
1. Use pg_stat_statements for query analysis
2. Monitor slow queries (> 3s) via activity logs
3. Implement caching layer (Redis) for:
   - Active pitches list
   - User profiles
   - Platform statistics
4. Use CDN for static assets
5. Enable connection pooling (PgBouncer)
6. Consider read replicas for heavy read operations

COMPLIANCE & PRIVACY:
1. GDPR compliance: Add user data export functionality
2. Right to be forgotten: Implement cascade deletes
3. Audit logs for sensitive operations (KYC access)
4. Data encryption at rest (Supabase default)
5. Regular backups with encryption

FR/NFR MAPPING:
- FR02-03: Liveness detection → kyc_submissions.liveness_check_passed
- FR04-01: Public access → pitches.is_publicly_listed + RLS
- FR05-04: AI recommendations → ai_recommendations + investor_preferences
- FR07: Secure documents → secure_documents + document_permissions + RLS
- FR11: Notifications → notifications + notification_preferences
- NFR01: Performance → Indexed queries, response_time_ms tracking
- NFR02: Reliability → system_health_logs, error_logs
- NFR04-06: Signed URL expiry → signed_url_expires_at (15 min)
- NFR06-04: Logging → 90-day retention in activity logs
*/