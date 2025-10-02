# 🏗️ CapitalFusion Architecture Diagrams - Part 1: Core Architecture

## 📋 Overview
This document contains detailed architecture diagrams for all major modules of the CapitalFusion platform.

---

## 🎯 1. HIGH-LEVEL SYSTEM ARCHITECTURE

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                          CLIENT APPLICATIONS                                  │
│  ┌────────────────────┐  ┌────────────────────┐  ┌────────────────────┐     │
│  │   Web Application  │  │  Mobile App (PWA)  │  │   Admin Dashboard  │     │
│  │    (Next.js 14)    │  │  (Responsive Web)  │  │     (Next.js)      │     │
│  └──────────┬─────────┘  └──────────┬─────────┘  └──────────┬─────────┘     │
│             │                       │                        │                │
└─────────────┼───────────────────────┼────────────────────────┼────────────────┘
              │                       │                        │
              └───────────────────────┴────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                             API GATEWAY LAYER                                 │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │                      Next.js API Routes                                 │  │
│  │  /api/auth/*  │  /api/pitches/*  │  /api/investments/*  │  /api/ai/*  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │                     Middleware & Security                               │  │
│  │  • Authentication (JWT)  • Rate Limiting  • CORS  • Input Validation   │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
              ┌───────────────────────┼───────────────────────┐
              │                       │                       │
              ↓                       ↓                       ↓
┌─────────────────────┐  ┌─────────────────────┐  ┌─────────────────────┐
│  AUTHENTICATION     │  │   BUSINESS LOGIC    │  │   AI/ML SERVICES    │
│     MODULE          │  │      MODULES        │  │                     │
│                     │  │                     │  │                     │
│  • Supabase Auth    │  │  • Pitch Module     │  │  • Google Gemini    │
│  • JWT Tokens       │  │  • Investment Module│  │  • Embeddings       │
│  • Session Mgmt     │  │  • Analytics Module │  │  • Matching Engine  │
│  • Role-based       │  │  • Communication    │  │  • Risk Assessment  │
│    Access Control   │  │  • Documents        │  │  • Recommendations  │
└─────────┬───────────┘  └─────────┬───────────┘  └─────────┬───────────┘
          │                        │                        │
          └────────────────────────┼────────────────────────┘
                                   │
                                   ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                            DATA LAYER                                         │
│  ┌────────────────────┐  ┌────────────────────┐  ┌────────────────────┐     │
│  │  Supabase (PostgreSQL) │  Redis Cache      │  │  Supabase Storage  │     │
│  │                     │  │                     │  │                     │     │
│  │  • Users            │  │  • Session data     │  │  • Documents       │     │
│  │  • Pitches          │  │  • Real-time state  │  │  • Images          │     │
│  │  • Investments      │  │  • Rate limiting    │  │  • Videos          │     │
│  │  • Transactions     │  │  • Temporary data   │  │  • Pitch decks     │     │
│  │  • Messages         │  │  • Cache layer      │  │  • Avatars         │     │
│  │  • Analytics        │  │                     │  │                     │     │
│  └────────────────────┘  └────────────────────┘  └────────────────────┘     │
└──────────────────────────────────────────────────────────────────────────────┘
                                   │
                                   ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                       EXTERNAL SERVICES                                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐             │
│  │  Payment Gateway│  │  Email Service  │  │  SMS Service    │             │
│  │  (Stripe/Razorpay)│ │  (SendGrid)     │  │  (Twilio)       │             │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘             │
│                                                                               │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐             │
│  │  Google Gemini  │  │  Monitoring     │  │  Analytics      │             │
│  │  API            │  │  (Sentry/DataDog)│  │  (Plausible)    │             │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘             │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 🔐 2. AUTHENTICATION & AUTHORIZATION ARCHITECTURE

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                              USER FLOW                                        │
│                                                                               │
│  User Action  →  Login/Signup  →  Authentication  →  Authorization           │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         AUTHENTICATION LAYER                                  │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │                       Supabase Auth Service                             │  │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                 │  │
│  │  │  Email/Pass  │  │  OAuth 2.0   │  │  Magic Link  │                 │  │
│  │  │  Auth        │  │  (Google)    │  │  Auth        │                 │  │
│  │  └──────────────┘  └──────────────┘  └──────────────┘                 │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│                                      ↓                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │                        JWT Token Generation                             │  │
│  │                                                                          │  │
│  │  {                                                                       │  │
│  │    user_id: "uuid",                                                     │  │
│  │    email: "user@example.com",                                           │  │
│  │    role: "entrepreneur" | "investor" | "admin",                         │  │
│  │    permissions: ["read:pitches", "write:pitches"],                      │  │
│  │    exp: timestamp                                                       │  │
│  │  }                                                                       │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         AUTHORIZATION MIDDLEWARE                              │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │                      Role-Based Access Control (RBAC)                   │  │
│  │                                                                          │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  ENTREPRENEUR                                                      │  │  │
│  │  │  • Create/Edit own pitches                                        │  │  │
│  │  │  • View investor profiles                                         │  │  │
│  │  │  • Respond to investment offers                                   │  │  │
│  │  │  • Upload documents                                                │  │  │
│  │  │  • Access analytics (own pitches)                                 │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  │                                                                          │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  INVESTOR                                                          │  │  │
│  │  │  • Browse/Search pitches                                          │  │  │
│  │  │  • Make investment offers                                         │  │  │
│  │  │  • View pitch details & documents                                 │  │  │
│  │  │  • Track investment portfolio                                     │  │  │
│  │  │  • Access AI recommendations                                      │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  │                                                                          │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  ADMIN                                                             │  │  │
│  │  │  • Full system access                                             │  │  │
│  │  │  • User management                                                 │  │  │
│  │  │  • Content moderation                                             │  │  │
│  │  │  • Analytics & reports                                            │  │  │
│  │  │  • System configuration                                           │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         DATABASE SECURITY (RLS)                               │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  Row-Level Security Policies                                           │  │
│  │                                                                          │  │
│  │  SELECT pitches WHERE:                                                  │  │
│  │    - pitch.status = 'published' (public)                               │  │
│  │    - OR pitch.owner_id = auth.uid() (owner)                            │  │
│  │    - OR auth.role() = 'admin' (admin)                                  │  │
│  │                                                                          │  │
│  │  UPDATE pitches WHERE:                                                  │  │
│  │    - pitch.owner_id = auth.uid() (owner only)                          │  │
│  │                                                                          │  │
│  │  INSERT investments WHERE:                                              │  │
│  │    - auth.role() = 'investor' (investors only)                         │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 💼 3. PITCH MODULE ARCHITECTURE

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                         PITCH LIFECYCLE                                       │
│                                                                               │
│  Draft  →  AI Enhancement  →  Review  →  Published  →  Funded/Closed         │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         PITCH CREATION FLOW                                   │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  STEP 1: Basic Information                                             │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  • Title                                                          │  │  │
│  │  │  • Tagline                                                        │  │  │
│  │  │  │  Industry/Category                                            │  │  │
│  │  │  • Founding Date                                                  │  │  │
│  │  │  • Location                                                       │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│                                      ↓                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  STEP 2: Problem & Solution                                            │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  • Problem Statement (AI-assisted)                                │  │  │
│  │  │  • Unique Value Proposition                                       │  │  │
│  │  │  • Target Market                                                  │  │  │
│  │  │  • Solution Description                                           │  │  │
│  │  │                                                                    │  │  │
│  │  │  [AI Enhancement Button]  →  Google Gemini API                    │  │  │
│  │  │  • Improve clarity                                                │  │  │
│  │  │  • Suggest better wording                                         │  │  │
│  │  │  • Identify missing elements                                      │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│                                      ↓                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  STEP 3: Business Model & Financials                                   │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  • Revenue Model                                                  │  │  │
│  │  │  • Current Revenue (if any)                                       │  │  │
│  │  │  • Projected Growth                                               │  │  │
│  │  │  • Cost Structure                                                 │  │  │
│  │  │  • Financial Projections (3-5 years)                              │  │  │
│  │  │                                                                    │  │  │
│  │  │  [Auto-calculate Metrics]                                         │  │  │
│  │  │  • Burn Rate                                                      │  │  │
│  │  │  • Runway                                                         │  │  │
│  │  │  • ROI Projections                                                │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│                                      ↓                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  STEP 4: Funding Requirements                                          │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  • Funding Goal ($)                                               │  │  │
│  │  │  • Minimum Investment                                             │  │  │
│  │  │  • Equity Offered (%)                                             │  │  │
│  │  │  • Use of Funds (breakdown)                                       │  │  │
│  │  │  • Funding Deadline                                               │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│                                      ↓                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  STEP 5: Team & Traction                                               │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  • Founder Profiles                                               │  │  │
│  │  │  • Team Members                                                   │  │  │
│  │  │  • Advisors                                                       │  │  │
│  │  │  • Current Traction (users, revenue, growth)                      │  │  │
│  │  │  • Milestones Achieved                                            │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
│                                      │                                        │
│                                      ↓                                        │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  STEP 6: Documents & Media                                             │  │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │  │
│  │  │  • Pitch Deck (PDF)        →  Supabase Storage                   │  │  │
│  │  │  • Business Plan (PDF)     →  Supabase Storage                   │  │  │
│  │  │  • Financial Statements    →  Supabase Storage                   │  │  │
│  │  │  • Pitch Video (optional)  →  Supabase Storage                   │  │  │
│  │  │  • Logo & Images           →  Supabase Storage                   │  │  │
│  │  └──────────────────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         AI ENHANCEMENT PIPELINE                               │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │                      Google Gemini Pro 1.5                              │  │
│  │                                                                          │  │
│  │  Input: Raw pitch text                                                  │  │
│  │  ↓                                                                       │  │
│  │  [AI Processing]                                                        │  │
│  │  • Grammar & clarity check                                              │  │
│  │  • Industry-specific terminology                                        │  │
│  │  • Persuasive language enhancement                                      │  │
│  │  • Completeness check                                                   │  │
│  │  • Risk identification                                                  │  │
│  │  ↓                                                                       │  │
│  │  Output: Enhanced pitch + suggestions                                   │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         PITCH DATA STORAGE                                    │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  PostgreSQL (Supabase)                                                  │  │
│  │                                                                          │  │
│  │  pitches                                                                 │  │
│  │  ├── id (UUID)                                                          │  │
│  │  ├── entrepreneur_id (FK → users.id)                                   │  │
│  │  ├── title, tagline, description                                        │  │
│  │  ├── industry, category, location                                       │  │
│  │  ├── problem, solution, target_market                                   │  │
│  │  ├── business_model, revenue_model                                      │  │
│  │  ├── funding_goal, equity_offered                                       │  │
│  │  ├── status (draft, published, funded, closed)                          │  │
│  │  ├── ai_score (0-100)                                                   │  │
│  │  ├── embeddings (vector for matching)                                   │  │
│  │  ├── created_at, updated_at                                             │  │
│  │  └── metadata (JSONB)                                                   │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
                                      │
                                      ↓
┌──────────────────────────────────────────────────────────────────────────────┐
│                         PITCH DISCOVERY & SEARCH                              │
│                                                                               │
│  ┌────────────────────────────────────────────────────────────────────────┐  │
│  │  Search Methods                                                         │  │
│  │                                                                          │  │
│  │  1. Full-Text Search (PostgreSQL)                                       │  │
│  │     • Title, description, industry                                      │  │
│  │                                                                          │  │
│  │  2. Filter-Based Search                                                 │  │
│  │     • Industry, funding goal, location                                  │  │
│  │     • Equity range, stage                                               │  │
│  │                                                                          │  │
│  │  3. AI-Powered Semantic Search                                          │  │
│  │     • Vector embeddings (Gemini)                                        │  │
│  │     • Similarity matching                                               │  │
│  │     • Personalized recommendations                                      │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

**Continue to Part 2 for Investment, Communication, and Analytics modules...**

This covers the core architecture! Should I create Part 2 with remaining modules? 🚀