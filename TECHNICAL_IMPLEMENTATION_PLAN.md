# 🚀 CapitalFusion - Complete Technical Implementation Plan

## 📋 Project Overview

**Platform:** Investment & Entrepreneurship Marketplace  
**Tech Stack:** Next.js 14 (App Router), TypeScript, Node.js, Express, Supabase, PostgreSQL  
**Timeline:** 12 months (Agile Methodology)  
**Team:** 3 developers

---

## 🎯 Core Technology Decisions

### Frontend Stack
- **Framework:** Next.js 14 (App Router)
- **Language:** TypeScript
- **Styling:** Tailwind CSS + shadcn/ui
- **State Management:** Zustand + React Query (TanStack Query)
- **Form Handling:** React Hook Form + Zod validation
- **Real-time UI:** Socket.io Client

### Backend Stack
- **API:** Next.js API Routes + Express.js (for complex operations)
- **Database:** Supabase (PostgreSQL)
- **Authentication:** Supabase Auth
- **Storage:** Supabase Storage (documents) + Cloudinary (images)
- **Real-time:** Supabase Realtime + Socket.io

### AI/ML Stack
- **LLM Provider:** Google Gemini Pro (via Google AI SDK)
- **Text Generation:** Gemini Pro 1.5 for pitch creation
- **Embeddings:** text-embedding-004 (for semantic search)
- **Vector Database:** Supabase pgvector extension
- **ML Framework:** TensorFlow.js (for client-side predictions)

### Communication Stack
- **Messaging:** Stream Chat API
- **Video/Audio:** Stream Video SDK (WebRTC-based)
- **Alternative:** Agora.io (if Stream is expensive)

### Deployment
- **Frontend:** Vercel
- **Backend:** Vercel Serverless Functions + AWS Lambda (heavy tasks)
- **Database:** Supabase Cloud
- **CDN:** Cloudinary + Vercel Edge Network

---

# 📦 PHASE 1: PROJECT SETUP & FOUNDATION (Month 1)

## Week 1-2: Project Initialization

### Step 1.1: Repository Setup
```bash
# Initialize Next.js with TypeScript
npx create-next-app@latest capitalfusion --typescript --tailwind --app --use-npm

# Project structure
capitalfusion/
├── app/
│   ├── (auth)/
│   │   ├── login/
│   │   ├── register/
│   │   └── verify/
│   ├── (dashboard)/
│   │   ├── investor/
│   │   ├── entrepreneur/
│   │   └── admin/
│   ├── api/
│   │   ├── auth/
│   │   ├── pitches/
│   │   ├── investments/
│   │   ├── ai/
│   │   └── communications/
│   ├── layout.tsx
│   └── page.tsx
├── components/
│   ├── ui/ (shadcn components)
│   ├── forms/
│   ├── dashboard/
│   └── shared/
├── lib/
│   ├── supabase/
│   ├── ai/
│   ├── validators/
│   └── utils/
├── types/
├── hooks/
├── services/
└── public/
```

### Step 1.2: Install Core Dependencies
```bash
# Core dependencies
npm install @supabase/supabase-js @supabase/auth-helpers-nextjs
npm install zod react-hook-form @hookform/resolvers
npm install @tanstack/react-query zustand
npm install axios
npm install date-fns
npm install lucide-react

# UI dependencies
npm install tailwindcss @tailwindcss/typography
npm install class-variance-authority clsx tailwind-merge
npm install @radix-ui/react-dropdown-menu @radix-ui/react-dialog
npm install @radix-ui/react-select @radix-ui/react-tabs

# AI dependencies
npm install @google/generative-ai
npm install openai (for embeddings if needed)

# Communication dependencies
npm install stream-chat stream-chat-react
npm install @stream-io/video-react-sdk
npm install socket.io-client

# Dev dependencies
npm install -D @types/node @types/react
npm install -D eslint prettier
npm install -D @typescript-eslint/parser
```

### Step 1.3: Environment Configuration
```env
# .env.local

# Supabase
NEXT_PUBLIC_SUPABASE_URL=your_supabase_url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your_anon_key
SUPABASE_SERVICE_ROLE_KEY=your_service_role_key

# Google Gemini AI
GOOGLE_GEMINI_API_KEY=your_gemini_api_key

# Stream (Chat & Video)
NEXT_PUBLIC_STREAM_API_KEY=your_stream_api_key
STREAM_API_SECRET=your_stream_secret

# Cloudinary
NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_API_KEY=your_api_key
CLOUDINARY_API_SECRET=your_api_secret

# App Config
NEXT_PUBLIC_APP_URL=http://localhost:3000
NODE_ENV=development
```

### Step 1.4: Supabase Database Setup
```bash
# Install Supabase CLI
npm install -g supabase

# Initialize Supabase locally
supabase init

# Link to your project
supabase link --project-ref your-project-ref

# Push db_update_v2.sql to Supabase
supabase db push
```

### Step 1.5: Configure Supabase Client
```typescript
// lib/supabase/client.ts
import { createClientComponentClient } from '@supabase/auth-helpers-nextjs'
import { Database } from '@/types/database.types'

export const createClient = () => createClientComponentClient<Database>()

// lib/supabase/server.ts
import { createServerComponentClient } from '@supabase/auth-helpers-nextjs'
import { cookies } from 'next/headers'
import { Database } from '@/types/database.types'

export const createServerClient = () => {
  const cookieStore = cookies()
  return createServerComponentClient<Database>({ cookies: () => cookieStore })
}

// lib/supabase/middleware.ts
import { createMiddlewareClient } from '@supabase/auth-helpers-nextjs'
import { NextResponse } from 'next/server'
import type { NextRequest } from 'next/server'

export async function middleware(req: NextRequest) {
  const res = NextResponse.next()
  const supabase = createMiddlewareClient({ req, res })
  await supabase.auth.getSession()
  return res
}
```

---

## Week 3-4: Core Infrastructure

### Step 1.6: TypeScript Types Generation
```bash
# Generate TypeScript types from Supabase
supabase gen types typescript --project-id your-project-id > types/database.types.ts
```

### Step 1.7: Zod Validation Schemas
```typescript
// lib/validators/auth.ts
import { z } from 'zod'

export const signUpSchema = z.object({
  email: z.string().email('Invalid email address'),
  password: z.string().min(8, 'Password must be at least 8 characters'),
  full_name: z.string().min(2, 'Name must be at least 2 characters'),
  role: z.enum(['investor', 'entrepreneur']),
  phone_number: z.string().regex(/^\+92[0-9]{10}$/, 'Invalid Pakistani phone number'),
})

export const loginSchema = z.object({
  email: z.string().email('Invalid email address'),
  password: z.string().min(1, 'Password is required'),
})

// lib/validators/pitch.ts
export const pitchSchema = z.object({
  title: z.string().min(10, 'Title must be at least 10 characters'),
  elevator_pitch: z.string().min(50, 'Elevator pitch must be at least 50 characters'),
  problem_statement: z.string().min(100),
  solution_description: z.string().min(100),
  target_market: z.string().min(50),
  business_model: z.string().min(50),
  funding_goal: z.number().min(100000, 'Minimum funding goal is Rs. 100,000'),
  equity_offered: z.number().min(1).max(49, 'Equity must be between 1% and 49%'),
  use_of_funds: z.object({
    category: z.string(),
    amount: z.number(),
    percentage: z.number(),
  }).array(),
})

// lib/validators/investment.ts
export const investmentOfferSchema = z.object({
  pitch_id: z.string().uuid(),
  deal_structure: z.enum([
    'straight_equity',
    'royalty_only',
    'equity_plus_royalty',
    'line_of_credit',
    'licensing',
    'contingent',
    'convertible_note',
    'revenue_share',
    'syndicate',
  ]),
  investment_amount: z.number().positive(),
  equity_requested: z.number().min(0).max(100).nullable(),
  terms_conditions: z.string().min(50),
  // Deal-specific validations
}).refine((data) => {
  // Custom validation logic based on deal_structure
  if (data.deal_structure === 'straight_equity') {
    return data.equity_requested !== null
  }
  return true
}, {
  message: 'Equity is required for straight equity deals'
})
```

### Step 1.8: API Response Utilities
```typescript
// lib/utils/api-response.ts
import { NextResponse } from 'next/server'

export class ApiResponse {
  static success<T>(data: T, message?: string, status = 200) {
    return NextResponse.json({
      success: true,
      message,
      data,
      timestamp: new Date().toISOString(),
    }, { status })
  }

  static error(message: string, status = 400, errors?: any) {
    return NextResponse.json({
      success: false,
      message,
      errors,
      timestamp: new Date().toISOString(),
    }, { status })
  }

  static unauthorized(message = 'Unauthorized') {
    return this.error(message, 401)
  }

  static forbidden(message = 'Forbidden') {
    return this.error(message, 403)
  }

  static notFound(message = 'Resource not found') {
    return this.error(message, 404)
  }
}
```

### Step 1.9: Error Handling Middleware
```typescript
// lib/utils/error-handler.ts
export class AppError extends Error {
  constructor(
    public message: string,
    public statusCode: number = 400,
    public isOperational: boolean = true
  ) {
    super(message)
    Object.setPrototypeOf(this, AppError.prototype)
  }
}

export const asyncHandler = (fn: Function) => {
  return async (...args: any[]) => {
    try {
      return await fn(...args)
    } catch (error) {
      if (error instanceof AppError) {
        return ApiResponse.error(error.message, error.statusCode)
      }
      console.error('Unhandled error:', error)
      return ApiResponse.error('Internal server error', 500)
    }
  }
}
```

---

# 📦 PHASE 2: AUTHENTICATION & USER MANAGEMENT (Month 2)

## Week 1: Authentication System

### Step 2.1: Supabase Auth Configuration
```typescript
// app/api/auth/signup/route.ts
import { createClient } from '@/lib/supabase/server'
import { signUpSchema } from '@/lib/validators/auth'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const body = await req.json()
    const validatedData = signUpSchema.parse(body)

    const supabase = createClient()

    // Create auth user
    const { data: authData, error: authError } = await supabase.auth.signUp({
      email: validatedData.email,
      password: validatedData.password,
      options: {
        data: {
          full_name: validatedData.full_name,
          role: validatedData.role,
        },
      },
    })

    if (authError) {
      return ApiResponse.error(authError.message, 400)
    }

    // Create profile
    const { error: profileError } = await supabase
      .from('profiles')
      .insert({
        id: authData.user!.id,
        email: validatedData.email,
        full_name: validatedData.full_name,
        role: validatedData.role,
        phone_number: validatedData.phone_number,
      })

    if (profileError) {
      return ApiResponse.error('Failed to create profile', 500)
    }

    return ApiResponse.success(
      { user: authData.user },
      'Account created successfully. Please check your email to verify.'
    )
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Signup failed', 400)
  }
}
```

### Step 2.2: Login API
```typescript
// app/api/auth/login/route.ts
import { createClient } from '@/lib/supabase/server'
import { loginSchema } from '@/lib/validators/auth'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const body = await req.json()
    const validatedData = loginSchema.parse(body)

    const supabase = createClient()

    const { data, error } = await supabase.auth.signInWithPassword({
      email: validatedData.email,
      password: validatedData.password,
    })

    if (error) {
      return ApiResponse.error('Invalid credentials', 401)
    }

    // Get user profile
    const { data: profile } = await supabase
      .from('profiles')
      .select('*, entrepreneur_profiles(*), investor_profiles(*)')
      .eq('id', data.user.id)
      .single()

    return ApiResponse.success({
      user: data.user,
      session: data.session,
      profile,
    }, 'Login successful')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Login failed', 400)
  }
}
```

### Step 2.3: OAuth Providers Setup
```typescript
// app/api/auth/oauth/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const { provider } = await req.json()
    const supabase = createClient()

    const { data, error } = await supabase.auth.signInWithOAuth({
      provider: provider as 'google' | 'github',
      options: {
        redirectTo: `${process.env.NEXT_PUBLIC_APP_URL}/auth/callback`,
      },
    })

    if (error) {
      return ApiResponse.error(error.message, 400)
    }

    return ApiResponse.success({ url: data.url })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'OAuth failed', 400)
  }
}
```

### Step 2.4: Auth Middleware
```typescript
// middleware.ts
import { createMiddlewareClient } from '@supabase/auth-helpers-nextjs'
import { NextResponse } from 'next/server'
import type { NextRequest } from 'next/server'

export async function middleware(req: NextRequest) {
  const res = NextResponse.next()
  const supabase = createMiddlewareClient({ req, res })

  const {
    data: { session },
  } = await supabase.auth.getSession()

  // Protect dashboard routes
  if (req.nextUrl.pathname.startsWith('/dashboard')) {
    if (!session) {
      return NextResponse.redirect(new URL('/login', req.url))
    }
  }

  // Redirect authenticated users from auth pages
  if (req.nextUrl.pathname.startsWith('/login') || 
      req.nextUrl.pathname.startsWith('/register')) {
    if (session) {
      return NextResponse.redirect(new URL('/dashboard', req.url))
    }
  }

  return res
}

export const config = {
  matcher: ['/dashboard/:path*', '/login', '/register'],
}
```

## Week 2: User Profile Management

### Step 2.5: Profile Completion Flow
```typescript
// app/api/profiles/complete/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const body = await req.json()

    // Update main profile
    const { error: profileError } = await supabase
      .from('profiles')
      .update({
        bio: body.bio,
        location: body.location,
        linkedin_url: body.linkedin_url,
        twitter_url: body.twitter_url,
        website_url: body.website_url,
      })
      .eq('id', user.id)

    if (profileError) {
      return ApiResponse.error('Failed to update profile', 500)
    }

    // Update role-specific profile
    if (body.role === 'entrepreneur') {
      const { error } = await supabase
        .from('entrepreneur_profiles')
        .upsert({
          user_id: user.id,
          company_name: body.company_name,
          company_website: body.company_website,
          industry: body.industry,
          founding_date: body.founding_date,
          team_size: body.team_size,
          previous_funding: body.previous_funding,
        })

      if (error) {
        return ApiResponse.error('Failed to update entrepreneur profile', 500)
      }
    } else if (body.role === 'investor') {
      const { error } = await supabase
        .from('investor_profiles')
        .upsert({
          user_id: user.id,
          investor_type: body.investor_type,
          investment_range_min: body.investment_range_min,
          investment_range_max: body.investment_range_max,
          preferred_industries: body.preferred_industries,
          preferred_stages: body.preferred_stages,
          portfolio_size: body.portfolio_size,
        })

      if (error) {
        return ApiResponse.error('Failed to update investor profile', 500)
      }
    }

    return ApiResponse.success(null, 'Profile completed successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Profile update failed', 400)
  }
}
```

### Step 2.6: Profile Picture Upload
```typescript
// lib/services/cloudinary.ts
import { v2 as cloudinary } from 'cloudinary'

cloudinary.config({
  cloud_name: process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
})

export async function uploadImage(
  file: File,
  folder: string
): Promise<string> {
  const arrayBuffer = await file.arrayBuffer()
  const buffer = Buffer.from(arrayBuffer)

  return new Promise((resolve, reject) => {
    cloudinary.uploader.upload_stream(
      {
        folder: `capitalfusion/${folder}`,
        transformation: [
          { width: 500, height: 500, crop: 'fill' },
          { quality: 'auto' },
        ],
      },
      (error, result) => {
        if (error) reject(error)
        else resolve(result!.secure_url)
      }
    ).end(buffer)
  })
}

// app/api/upload/avatar/route.ts
import { createClient } from '@/lib/supabase/server'
import { uploadImage } from '@/lib/services/cloudinary'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const formData = await req.formData()
    const file = formData.get('avatar') as File

    if (!file) {
      return ApiResponse.error('No file provided', 400)
    }

    // Upload to Cloudinary
    const imageUrl = await uploadImage(file, 'avatars')

    // Update profile
    const { error } = await supabase
      .from('profiles')
      .update({ avatar_url: imageUrl })
      .eq('id', user.id)

    if (error) {
      return ApiResponse.error('Failed to update avatar', 500)
    }

    return ApiResponse.success({ avatar_url: imageUrl })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Upload failed', 400)
  }
}
```

## Week 3-4: KYC Verification System

### Step 2.7: KYC Submission API
```typescript
// app/api/kyc/submit/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const formData = await req.formData()
    
    // Upload documents to Supabase Storage (encrypted)
    const cnicFront = formData.get('cnic_front') as File
    const cnicBack = formData.get('cnic_back') as File

    const { data: frontData, error: frontError } = await supabase.storage
      .from('kyc-documents')
      .upload(`${user.id}/cnic_front_${Date.now()}.jpg`, cnicFront, {
        cacheControl: '3600',
        upsert: false,
      })

    if (frontError) {
      return ApiResponse.error('Failed to upload CNIC front', 500)
    }

    const { data: backData, error: backError } = await supabase.storage
      .from('kyc-documents')
      .upload(`${user.id}/cnic_back_${Date.now()}.jpg`, cnicBack, {
        cacheControl: '3600',
        upsert: false,
      })

    if (backError) {
      return ApiResponse.error('Failed to upload CNIC back', 500)
    }

    // Create KYC submission
    const { data, error } = await supabase
      .from('kyc_submissions')
      .insert({
        user_id: user.id,
        id_type: formData.get('id_type') as string,
        id_number: formData.get('id_number') as string,
        document_front_url: frontData.path,
        document_back_url: backData.path,
        status: 'pending',
      })
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to submit KYC', 500)
    }

    return ApiResponse.success(data, 'KYC submitted successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'KYC submission failed', 400)
  }
}
```

### Step 2.8: Admin KYC Review API
```typescript
// app/api/admin/kyc/review/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    // Check if user is admin
    const { data: profile } = await supabase
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single()

    if (profile?.role !== 'admin') {
      return ApiResponse.forbidden('Admin access required')
    }

    const body = await req.json()
    const { submission_id, action, rejection_reason } = body

    const { error } = await supabase
      .from('kyc_submissions')
      .update({
        status: action === 'approve' ? 'approved' : 'rejected',
        reviewed_by: user.id,
        reviewed_at: new Date().toISOString(),
        rejection_reason: rejection_reason || null,
      })
      .eq('id', submission_id)

    if (error) {
      return ApiResponse.error('Failed to review KYC', 500)
    }

    // Update profile KYC status
    if (action === 'approve') {
      const { data: submission } = await supabase
        .from('kyc_submissions')
        .select('user_id')
        .eq('id', submission_id)
        .single()

      await supabase
        .from('profiles')
        .update({ kyc_verified: true })
        .eq('id', submission.user_id)
    }

    return ApiResponse.success(null, `KYC ${action}d successfully`)
  } catch (error: any) {
    return ApiResponse.error(error.message || 'KYC review failed', 400)
  }
}
```

---

# 📦 PHASE 3: AI INTEGRATION (Month 3-4)

## Week 1-2: Gemini AI Setup

### Step 3.1: Gemini AI Service
```typescript
// lib/ai/gemini.ts
import { GoogleGenerativeAI } from '@google/generative-ai'

const genAI = new GoogleGenerativeAI(process.env.GOOGLE_GEMINI_API_KEY!)

export class GeminiService {
  private model = genAI.getGenerativeModel({ model: 'gemini-pro' })

  async generatePitchContent(prompt: string): Promise<string> {
    try {
      const result = await this.model.generateContent(prompt)
      const response = await result.response
      return response.text()
    } catch (error) {
      console.error('Gemini API error:', error)
      throw new Error('Failed to generate content')
    }
  }

  async analyzePitch(pitchData: any): Promise<{
    strengths: string[]
    weaknesses: string[]
    suggestions: string[]
    score: number
  }> {
    const prompt = `
You are an expert investment analyst. Analyze this business pitch and provide:
1. Key strengths (3-5 points)
2. Weaknesses or concerns (3-5 points)
3. Improvement suggestions (3-5 points)
4. Overall score out of 100

Pitch Details:
Title: ${pitchData.title}
Problem: ${pitchData.problem_statement}
Solution: ${pitchData.solution_description}
Target Market: ${pitchData.target_market}
Business Model: ${pitchData.business_model}
Funding Goal: Rs. ${pitchData.funding_goal}
Equity Offered: ${pitchData.equity_offered}%

Provide response in JSON format:
{
  "strengths": ["strength1", "strength2", ...],
  "weaknesses": ["weakness1", "weakness2", ...],
  "suggestions": ["suggestion1", "suggestion2", ...],
  "score": 85
}
`

    const result = await this.generatePitchContent(prompt)
    return JSON.parse(result)
  }

  async generateElevatorPitch(businessIdea: string): Promise<string> {
    const prompt = `
You are a business pitch expert. Create a compelling 50-word elevator pitch for this business idea:

"${businessIdea}"

The elevator pitch should:
- Be exactly 50 words
- Clearly state the problem being solved
- Explain the solution
- Highlight the unique value proposition
- Create excitement

Generate ONLY the elevator pitch text, nothing else.
`

    return await this.generatePitchContent(prompt)
  }

  async improvePitchSection(
    sectionName: string,
    currentContent: string,
    context: any
  ): Promise<string> {
    const prompt = `
You are a business pitch writing expert. Improve the following section of a business pitch:

Section: ${sectionName}
Current Content: ${currentContent}
Business Context: ${JSON.stringify(context)}

Requirements:
- Make it more compelling and professional
- Use concrete data and examples
- Be specific and actionable
- Keep it concise but impactful
- Maintain professional tone

Generate the improved version:
`

    return await this.generatePitchContent(prompt)
  }

  async generateFinancialProjections(businessData: any): Promise<any> {
    const prompt = `
You are a financial analyst. Generate realistic 3-year financial projections for this business:

Business Type: ${businessData.industry}
Initial Investment: Rs. ${businessData.funding_goal}
Target Market Size: ${businessData.target_market}
Business Model: ${businessData.business_model}

Generate projections in JSON format:
{
  "year1": {
    "revenue": 0,
    "expenses": 0,
    "profit": 0,
    "growth_rate": 0
  },
  "year2": {...},
  "year3": {...}
}

Be realistic based on the industry and market.
`

    const result = await this.generatePitchContent(prompt)
    return JSON.parse(result)
  }
}

export const geminiService = new GeminiService()
```

### Step 3.2: AI Pitch Assistant API
```typescript
// app/api/ai/pitch/generate/route.ts
import { createClient } from '@/lib/supabase/server'
import { geminiService } from '@/lib/ai/gemini'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const body = await req.json()
    const { section, data } = body

    let result

    switch (section) {
      case 'elevator_pitch':
        result = await geminiService.generateElevatorPitch(data.business_idea)
        break

      case 'problem_statement':
        result = await geminiService.improvePitchSection(
          'Problem Statement',
          data.current_content,
          data.context
        )
        break

      case 'solution':
        result = await geminiService.improvePitchSection(
          'Solution Description',
          data.current_content,
          data.context
        )
        break

      case 'financial_projections':
        result = await geminiService.generateFinancialProjections(data)
        break

      default:
        return ApiResponse.error('Invalid section', 400)
    }

    return ApiResponse.success({ content: result })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'AI generation failed', 400)
  }
}
```

### Step 3.3: AI Pitch Analysis API
```typescript
// app/api/ai/pitch/analyze/route.ts
import { createClient } from '@/lib/supabase/server'
import { geminiService } from '@/lib/ai/gemini'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const body = await req.json()
    const { pitch_id } = body

    // Get pitch details
    const { data: pitch, error } = await supabase
      .from('pitches')
      .select('*')
      .eq('id', pitch_id)
      .single()

    if (error || !pitch) {
      return ApiResponse.notFound('Pitch not found')
    }

    // Analyze with Gemini
    const analysis = await geminiService.analyzePitch(pitch)

    // Store analysis
    await supabase
      .from('pitch_ai_analysis')
      .upsert({
        pitch_id,
        analysis_data: analysis,
        analyzed_at: new Date().toISOString(),
      })

    return ApiResponse.success(analysis)
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Analysis failed', 400)
  }
}
```

## Week 3-4: AI Recommendations & Matching

### Step 3.4: Vector Embeddings Setup
```sql
-- Add to db_update_v3.sql
-- Enable pgvector extension
CREATE EXTENSION IF NOT EXISTS vector;

-- Add embedding columns
ALTER TABLE pitches 
ADD COLUMN IF NOT EXISTS embedding vector(768);

ALTER TABLE investor_profiles 
ADD COLUMN IF NOT EXISTS preference_embedding vector(768);

-- Create index for similarity search
CREATE INDEX ON pitches USING ivfflat (embedding vector_cosine_ops)
WITH (lists = 100);

CREATE INDEX ON investor_profiles USING ivfflat (preference_embedding vector_cosine_ops)
WITH (lists = 100);
```

### Step 3.5: Embedding Generation Service
```typescript
// lib/ai/embeddings.ts
import { GoogleGenerativeAI } from '@google/generative-ai'

const genAI = new GoogleGenerativeAI(process.env.GOOGLE_GEMINI_API_KEY!)

export class EmbeddingService {
  private model = genAI.getGenerativeModel({ model: 'embedding-001' })

  async generateEmbedding(text: string): Promise<number[]> {
    try {
      const result = await this.model.embedContent(text)
      return result.embedding.values
    } catch (error) {
      console.error('Embedding generation error:', error)
      throw new Error('Failed to generate embedding')
    }
  }

  async generatePitchEmbedding(pitch: any): Promise<number[]> {
    const text = `
Title: ${pitch.title}
Industry: ${pitch.industry}
Problem: ${pitch.problem_statement}
Solution: ${pitch.solution_description}
Target Market: ${pitch.target_market}
Stage: ${pitch.stage}
Funding Goal: ${pitch.funding_goal}
`
    return await this.generateEmbedding(text)
  }

  async generateInvestorEmbedding(investor: any): Promise<number[]> {
    const text = `
Investor Type: ${investor.investor_type}
Industries: ${investor.preferred_industries.join(', ')}
Stages: ${investor.preferred_stages.join(', ')}
Investment Range: ${investor.investment_range_min} - ${investor.investment_range_max}
`
    return await this.generateEmbedding(text)
  }
}

export const embeddingService = new EmbeddingService()
```

### Step 3.6: AI Recommendation Engine
```typescript
// lib/ai/recommendations.ts
import { createClient } from '@/lib/supabase/server'

export class RecommendationEngine {
  async getRecommendedPitches(investorId: string, limit = 10) {
    const supabase = createClient()

    // Get investor embedding
    const { data: investor } = await supabase
      .from('investor_profiles')
      .select('preference_embedding')
      .eq('user_id', investorId)
      .single()

    if (!investor?.preference_embedding) {
      // Fallback to basic filtering
      return this.getBasicRecommendations(investorId, limit)
    }

    // Vector similarity search
    const { data: pitches } = await supabase.rpc('match_pitches', {
      query_embedding: investor.preference_embedding,
      match_threshold: 0.7,
      match_count: limit,
    })

    return pitches
  }

  async getBasicRecommendations(investorId: string, limit = 10) {
    const supabase = createClient()

    // Get investor preferences
    const { data: investor } = await supabase
      .from('investor_profiles')
      .select('*')
      .eq('user_id', investorId)
      .single()

    // Filter pitches
    const { data: pitches } = await supabase
      .from('pitches')
      .select('*, entrepreneur_profiles(*)')
      .in('industry', investor.preferred_industries)
      .in('stage', investor.preferred_stages)
      .gte('funding_goal', investor.investment_range_min)
      .lte('funding_goal', investor.investment_range_max)
      .eq('status', 'approved')
      .order('created_at', { ascending: false })
      .limit(limit)

    return pitches
  }

  async getSimilarPitches(pitchId: string, limit = 5) {
    const supabase = createClient()

    const { data: pitch } = await supabase
      .from('pitches')
      .select('embedding')
      .eq('id', pitchId)
      .single()

    if (!pitch?.embedding) {
      return []
    }

    const { data: similarPitches } = await supabase.rpc('match_pitches', {
      query_embedding: pitch.embedding,
      match_threshold: 0.75,
      match_count: limit + 1, // +1 to exclude self
    })

    return similarPitches?.filter((p: any) => p.id !== pitchId) || []
  }
}

export const recommendationEngine = new RecommendationEngine()
```

### Step 3.7: AI Recommendation API
```typescript
// app/api/ai/recommendations/pitches/route.ts
import { createClient } from '@/lib/supabase/server'
import { recommendationEngine } from '@/lib/ai/recommendations'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function GET(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const { searchParams } = new URL(req.url)
    const limit = parseInt(searchParams.get('limit') || '10')

    const recommendations = await recommendationEngine.getRecommendedPitches(
      user.id,
      limit
    )

    return ApiResponse.success({ pitches: recommendations })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Failed to get recommendations', 400)
  }
}
```

### Step 3.8: AI Chatbot Assistant
```typescript
// lib/ai/chatbot.ts
import { GoogleGenerativeAI } from '@google/generative-ai'

const genAI = new GoogleGenerativeAI(process.env.GOOGLE_GEMINI_API_KEY!)

export class ChatbotService {
  private model = genAI.getGenerativeModel({ model: 'gemini-pro' })
  private conversationHistory: any[] = []

  async chat(userMessage: string, context?: any): Promise<string> {
    const systemPrompt = `
You are CapitalBot, an AI assistant for the CapitalFusion investment platform. 
You help entrepreneurs and investors with:
- Platform navigation
- Business pitch creation
- Investment process
- KYC verification
- Tax registration guidance
- General platform questions

Be helpful, professional, and concise. If you don't know something, direct users to contact support.

${context ? `User Context: ${JSON.stringify(context)}` : ''}
`

    this.conversationHistory.push({
      role: 'user',
      parts: [{ text: userMessage }],
    })

    const chat = this.model.startChat({
      history: [
        {
          role: 'user',
          parts: [{ text: systemPrompt }],
        },
        {
          role: 'model',
          parts: [{ text: 'Hello! I\'m CapitalBot, your AI assistant for CapitalFusion. How can I help you today?' }],
        },
        ...this.conversationHistory,
      ],
    })

    const result = await chat.sendMessage(userMessage)
    const response = await result.response
    const botMessage = response.text()

    this.conversationHistory.push({
      role: 'model',
      parts: [{ text: botMessage }],
    })

    return botMessage
  }

  clearHistory() {
    this.conversationHistory = []
  }
}

// app/api/ai/chatbot/route.ts
import { ChatbotService } from '@/lib/ai/chatbot'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

const chatbotSessions = new Map<string, ChatbotService>()

export async function POST(req: NextRequest) {
  try {
    const body = await req.json()
    const { message, session_id, context } = body

    let chatbot = chatbotSessions.get(session_id)
    if (!chatbot) {
      chatbot = new ChatbotService()
      chatbotSessions.set(session_id, chatbot)
    }

    const response = await chatbot.chat(message, context)

    return ApiResponse.success({ response })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Chatbot failed', 400)
  }
}
```

---

# 📦 PHASE 4: BUSINESS PITCH MODULE (Month 5)

## Week 1-2: Pitch Creation

### Step 4.1: Pitch Creation API
```typescript
// app/api/pitches/create/route.ts
import { createClient } from '@/lib/supabase/server'
import { pitchSchema } from '@/lib/validators/pitch'
import { embeddingService } from '@/lib/ai/embeddings'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const body = await req.json()
    const validatedData = pitchSchema.parse(body)

    // Generate embedding
    const embedding = await embeddingService.generatePitchEmbedding(validatedData)

    // Create pitch
    const { data: pitch, error } = await supabase
      .from('pitches')
      .insert({
        ...validatedData,
        entrepreneur_id: user.id,
        status: 'draft',
        embedding,
      })
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to create pitch', 500)
    }

    return ApiResponse.success(pitch, 'Pitch created successfully', 201)
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Pitch creation failed', 400)
  }
}
```

### Step 4.2: Pitch Update API
```typescript
// app/api/pitches/[id]/update/route.ts
import { createClient } from '@/lib/supabase/server'
import { embeddingService } from '@/lib/ai/embeddings'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function PATCH(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const body = await req.json()

    // Check ownership
    const { data: pitch } = await supabase
      .from('pitches')
      .select('entrepreneur_id')
      .eq('id', params.id)
      .single()

    if (!pitch || pitch.entrepreneur_id !== user.id) {
      return ApiResponse.forbidden('You can only edit your own pitches')
    }

    // Save edit history
    await supabase
      .from('pitch_edit_history')
      .insert({
        pitch_id: params.id,
        edited_fields: Object.keys(body),
        changes: body,
      })

    // Regenerate embedding if content changed
    let embedding
    if (body.title || body.problem_statement || body.solution_description) {
      const { data: fullPitch } = await supabase
        .from('pitches')
        .select('*')
        .eq('id', params.id)
        .single()

      embedding = await embeddingService.generatePitchEmbedding({
        ...fullPitch,
        ...body,
      })
    }

    // Update pitch
    const { data, error } = await supabase
      .from('pitches')
      .update({
        ...body,
        ...(embedding && { embedding }),
        updated_at: new Date().toISOString(),
      })
      .eq('id', params.id)
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to update pitch', 500)
    }

    return ApiResponse.success(data, 'Pitch updated successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Pitch update failed', 400)
  }
}
```

### Step 4.3: Pitch Submit for Review
```typescript
// app/api/pitches/[id]/submit/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    // Validate pitch is complete
    const { data: pitch } = await supabase
      .from('pitches')
      .select('*')
      .eq('id', params.id)
      .eq('entrepreneur_id', user.id)
      .single()

    if (!pitch) {
      return ApiResponse.notFound('Pitch not found')
    }

    if (pitch.status !== 'draft') {
      return ApiResponse.error('Pitch already submitted', 400)
    }

    // Check required fields
    const requiredFields = [
      'title',
      'elevator_pitch',
      'problem_statement',
      'solution_description',
      'target_market',
      'business_model',
      'funding_goal',
      'equity_offered',
    ]

    const missingFields = requiredFields.filter((field) => !pitch[field])

    if (missingFields.length > 0) {
      return ApiResponse.error(
        `Missing required fields: ${missingFields.join(', ')}`,
        400
      )
    }

    // Update status
    const { error } = await supabase
      .from('pitches')
      .update({
        status: 'pending_review',
        submitted_at: new Date().toISOString(),
      })
      .eq('id', params.id)

    if (error) {
      return ApiResponse.error('Failed to submit pitch', 500)
    }

    // Notify admins
    await supabase
      .from('notifications')
      .insert({
        user_id: user.id, // Will be sent to all admins via RLS
        type: 'pitch_submitted',
        title: 'New pitch submitted for review',
        message: `${pitch.title} by ${user.email}`,
        related_id: params.id,
      })

    return ApiResponse.success(null, 'Pitch submitted for review')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Submission failed', 400)
  }
}
```

## Week 3-4: Pitch Discovery & Search

### Step 4.4: Pitch List/Search API
```typescript
// app/api/pitches/search/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function GET(req: NextRequest) {
  try {
    const supabase = createClient()
    const { searchParams } = new URL(req.url)

    const industry = searchParams.get('industry')
    const stage = searchParams.get('stage')
    const minFunding = searchParams.get('min_funding')
    const maxFunding = searchParams.get('max_funding')
    const search = searchParams.get('search')
    const page = parseInt(searchParams.get('page') || '1')
    const limit = parseInt(searchParams.get('limit') || '10')
    const offset = (page - 1) * limit

    let query = supabase
      .from('pitches')
      .select('*, entrepreneur_profiles(*), profiles(*)', { count: 'exact' })
      .eq('status', 'approved')

    // Apply filters
    if (industry) {
      query = query.eq('industry', industry)
    }

    if (stage) {
      query = query.eq('stage', stage)
    }

    if (minFunding) {
      query = query.gte('funding_goal', parseInt(minFunding))
    }

    if (maxFunding) {
      query = query.lte('funding_goal', parseInt(maxFunding))
    }

    if (search) {
      query = query.or(
        `title.ilike.%${search}%,elevator_pitch.ilike.%${search}%,tags.cs.{${search}}`
      )
    }

    const { data, error, count } = await query
      .order('created_at', { ascending: false })
      .range(offset, offset + limit - 1)

    if (error) {
      return ApiResponse.error('Failed to fetch pitches', 500)
    }

    return ApiResponse.success({
      pitches: data,
      pagination: {
        page,
        limit,
        total: count,
        pages: Math.ceil((count || 0) / limit),
      },
    })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Search failed', 400)
  }
}
```

### Step 4.5: Pitch View Tracking
```typescript
// app/api/pitches/[id]/view/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    // Track view
    await supabase
      .from('pitch_views')
      .insert({
        pitch_id: params.id,
        viewer_id: user?.id || null,
        viewer_ip: req.headers.get('x-forwarded-for') || req.ip,
      })

    // Increment view count
    await supabase.rpc('increment_pitch_views', { pitch_id: params.id })

    return ApiResponse.success(null, 'View tracked')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Failed to track view', 400)
  }
}
```

### Step 4.6: Pitch Bookmark API
```typescript
// app/api/pitches/[id]/bookmark/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const { data, error } = await supabase
      .from('pitch_bookmarks')
      .insert({
        pitch_id: params.id,
        investor_id: user.id,
      })
      .select()
      .single()

    if (error) {
      if (error.code === '23505') {
        // Already bookmarked
        return ApiResponse.error('Pitch already bookmarked', 400)
      }
      return ApiResponse.error('Failed to bookmark pitch', 500)
    }

    return ApiResponse.success(data, 'Pitch bookmarked successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Bookmark failed', 400)
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const { error } = await supabase
      .from('pitch_bookmarks')
      .delete()
      .eq('pitch_id', params.id)
      .eq('investor_id', user.id)

    if (error) {
      return ApiResponse.error('Failed to remove bookmark', 500)
    }

    return ApiResponse.success(null, 'Bookmark removed successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Remove bookmark failed', 400)
  }
}
```

---

**Continue to next message for PHASE 5-10...**

This is getting quite long! Should I:
1. Continue with the remaining phases (Investments, Communication, Admin, Testing, Deployment)?
2. Create this as a separate file for each phase?
3. Focus on specific parts you want detailed first?

Let me know and I'll continue! 🚀