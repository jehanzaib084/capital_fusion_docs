# 🚀 CapitalFusion - Technical Implementation Plan (Part 2)

**Continuation from Part 1...**

---

# 📦 PHASE 5: INVESTMENT OFFERS & DEAL MANAGEMENT (Month 6)

## Week 1-2: Investment Offer System

### Step 5.1: Create Investment Offer API
```typescript
// app/api/investments/offers/create/route.ts
import { createClient } from '@/lib/supabase/server'
import { investmentOfferSchema } from '@/lib/validators/investment'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    // Verify user is an investor
    const { data: profile } = await supabase
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .single()

    if (profile?.role !== 'investor') {
      return ApiResponse.forbidden('Only investors can make offers')
    }

    const body = await req.json()
    const validatedData = investmentOfferSchema.parse(body)

    // Create offer
    const { data: offer, error } = await supabase
      .from('investment_offers')
      .insert({
        ...validatedData,
        investor_id: user.id,
        status: 'pending',
      })
      .select('*, pitches(*), profiles(*)')
      .single()

    if (error) {
      return ApiResponse.error('Failed to create offer', 500)
    }

    // Log activity
    await supabase
      .from('offer_activity_log')
      .insert({
        offer_id: offer.id,
        action_type: 'created',
      })

    // Notify entrepreneur
    await supabase
      .from('notifications')
      .insert({
        user_id: offer.entrepreneur_id,
        type: 'offer_received',
        title: 'New investment offer received',
        message: `You received an offer of Rs. ${offer.investment_amount} for ${offer.equity_requested}% equity`,
        related_id: offer.id,
      })

    return ApiResponse.success(offer, 'Offer created successfully', 201)
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Offer creation failed', 400)
  }
}
```

### Step 5.2: Counter Offer API
```typescript
// app/api/investments/offers/[id]/counter/route.ts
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

    const body = await req.json()

    // Get original offer
    const { data: originalOffer } = await supabase
      .from('investment_offers')
      .select('*')
      .eq('id', params.id)
      .single()

    if (!originalOffer) {
      return ApiResponse.notFound('Offer not found')
    }

    // Verify user can counter (either investor or entrepreneur)
    if (
      originalOffer.investor_id !== user.id &&
      originalOffer.entrepreneur_id !== user.id
    ) {
      return ApiResponse.forbidden('You cannot counter this offer')
    }

    // Create counter offer
    const { data: counterOffer, error } = await supabase
      .from('investment_offers')
      .insert({
        ...originalOffer,
        id: undefined, // Generate new ID
        previous_offer_id: params.id,
        investment_amount: body.investment_amount || originalOffer.investment_amount,
        equity_requested: body.equity_requested || originalOffer.equity_requested,
        terms_conditions: body.terms_conditions || originalOffer.terms_conditions,
        // Update deal-specific fields
        ...body,
        status: 'pending',
        counter_offer_count: (originalOffer.counter_offer_count || 0) + 1,
      })
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to create counter offer', 500)
    }

    // Update original offer status
    await supabase
      .from('investment_offers')
      .update({ status: 'countered' })
      .eq('id', params.id)

    // Log negotiation message
    await supabase
      .from('negotiation_messages')
      .insert({
        offer_id: counterOffer.id,
        sender_id: user.id,
        message_type: 'counter_offer',
        message_content: body.message || 'Counter offer submitted',
        offer_changes: {
          investment_amount: {
            old: originalOffer.investment_amount,
            new: counterOffer.investment_amount,
          },
          equity_requested: {
            old: originalOffer.equity_requested,
            new: counterOffer.equity_requested,
          },
        },
      })

    // Notify the other party
    const recipientId =
      user.id === originalOffer.investor_id
        ? originalOffer.entrepreneur_id
        : originalOffer.investor_id

    await supabase
      .from('notifications')
      .insert({
        user_id: recipientId,
        type: 'offer_countered',
        title: 'Counter offer received',
        message: `New counter offer: Rs. ${counterOffer.investment_amount} for ${counterOffer.equity_requested}%`,
        related_id: counterOffer.id,
      })

    return ApiResponse.success(counterOffer, 'Counter offer created successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Counter offer failed', 400)
  }
}
```

### Step 5.3: Accept/Reject Offer API
```typescript
// app/api/investments/offers/[id]/respond/route.ts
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

    const { action, message } = await req.json() // action: 'accept' | 'reject'

    // Get offer
    const { data: offer } = await supabase
      .from('investment_offers')
      .select('*')
      .eq('id', params.id)
      .single()

    if (!offer) {
      return ApiResponse.notFound('Offer not found')
    }

    // Verify authorization
    if (offer.entrepreneur_id !== user.id && offer.investor_id !== user.id) {
      return ApiResponse.forbidden('You cannot respond to this offer')
    }

    if (action === 'accept') {
      // Create investment record
      const { data: investment, error: investmentError } = await supabase
        .from('investments')
        .insert({
          pitch_id: offer.pitch_id,
          investor_id: offer.investor_id,
          entrepreneur_id: offer.entrepreneur_id,
          offer_id: offer.id,
          investment_amount: offer.investment_amount,
          equity_percentage: offer.equity_requested,
          deal_structure: offer.deal_structure,
          // Copy all deal-specific fields
          royalty_per_unit: offer.royalty_per_unit,
          royalty_percentage: offer.royalty_percentage,
          loan_amount: offer.loan_amount,
          interest_rate: offer.interest_rate,
          // ... all other fields
          status: 'active',
          investment_date: new Date().toISOString(),
        })
        .select()
        .single()

      if (investmentError) {
        return ApiResponse.error('Failed to create investment', 500)
      }

      // Update offer status
      await supabase
        .from('investment_offers')
        .update({ status: 'accepted' })
        .eq('id', params.id)

      // If contingent deal, create milestones
      if (offer.is_contingent && offer.contingency_conditions) {
        const milestones = offer.contingency_conditions.milestones || []
        
        for (const milestone of milestones) {
          await supabase
            .from('deal_milestones')
            .insert({
              offer_id: offer.id,
              investment_id: investment.id,
              milestone_title: milestone.title,
              milestone_description: milestone.description,
              target_value: milestone.target,
              deadline: milestone.deadline,
              investment_to_release: milestone.release_amount,
            })
        }
      }

      // Create due diligence checklist
      const ddItems = [
        { category: 'financial', item: 'Last 3 years tax returns', priority: 'critical' },
        { category: 'legal', item: 'Company registration documents', priority: 'critical' },
        { category: 'legal', item: 'Intellectual property documentation', priority: 'high' },
        { category: 'financial', item: 'Bank statements', priority: 'high' },
        { category: 'technical', item: 'Product demo/documentation', priority: 'medium' },
      ]

      for (const item of ddItems) {
        await supabase
          .from('due_diligence_items')
          .insert({
            offer_id: offer.id,
            investment_id: investment.id,
            ...item,
          })
      }

      // Notify both parties
      await supabase.from('notifications').insert([
        {
          user_id: offer.investor_id,
          type: 'offer_accepted',
          title: 'Offer accepted!',
          message: `Your offer has been accepted. Begin due diligence.`,
          related_id: investment.id,
        },
        {
          user_id: offer.entrepreneur_id,
          type: 'investment_completed',
          title: 'Investment deal finalized!',
          message: `Deal with investor finalized. Complete due diligence.`,
          related_id: investment.id,
        },
      ])

      return ApiResponse.success(investment, 'Offer accepted successfully')
    } else {
      // Reject offer
      await supabase
        .from('investment_offers')
        .update({
          status: 'rejected',
          rejection_reason: message,
        })
        .eq('id', params.id)

      // Notify
      const recipientId =
        user.id === offer.investor_id ? offer.entrepreneur_id : offer.investor_id

      await supabase
        .from('notifications')
        .insert({
          user_id: recipientId,
          type: 'offer_rejected',
          title: 'Offer rejected',
          message: message || 'Your offer has been rejected',
          related_id: params.id,
        })

      return ApiResponse.success(null, 'Offer rejected')
    }
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Response failed', 400)
  }
}
```

## Week 3-4: Payment Tracking & Milestones

### Step 5.4: Royalty Payment Recording API
```typescript
// app/api/investments/[id]/royalty-payment/route.ts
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

    const body = await req.json()

    // Get investment
    const { data: investment } = await supabase
      .from('investments')
      .select('*')
      .eq('id', params.id)
      .single()

    if (!investment) {
      return ApiResponse.notFound('Investment not found')
    }

    // Verify entrepreneur ownership
    if (investment.entrepreneur_id !== user.id) {
      return ApiResponse.forbidden('Only the entrepreneur can record payments')
    }

    // Calculate royalty amount
    let royaltyAmount = 0
    
    if (investment.royalty_per_unit) {
      royaltyAmount = body.units_sold * investment.royalty_per_unit
    } else if (investment.royalty_percentage) {
      royaltyAmount = (body.gross_revenue * investment.royalty_percentage) / 100
    }

    // Check royalty cap
    const { data: previousPayments } = await supabase
      .from('royalty_payments')
      .select('royalty_amount')
      .eq('investment_id', params.id)

    const totalPaid = previousPayments?.reduce(
      (sum, p) => sum + parseFloat(p.royalty_amount),
      0
    ) || 0

    if (investment.royalty_cap && totalPaid + royaltyAmount > investment.royalty_cap) {
      // Apply perpetual royalty if configured
      if (investment.perpetual_royalty_amount) {
        if (investment.royalty_per_unit) {
          royaltyAmount = body.units_sold * investment.perpetual_royalty_amount
        } else {
          royaltyAmount = investment.perpetual_royalty_amount
        }
      } else {
        royaltyAmount = investment.royalty_cap - totalPaid
      }
    }

    // Record payment
    const { data: payment, error } = await supabase
      .from('royalty_payments')
      .insert({
        investment_id: params.id,
        period_start: body.period_start,
        period_end: body.period_end,
        units_sold: body.units_sold,
        gross_revenue: body.gross_revenue,
        net_revenue: body.net_revenue,
        royalty_amount: royaltyAmount,
        payment_status: 'paid',
        payment_date: new Date().toISOString(),
        sales_report_url: body.sales_report_url,
      })
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to record payment', 500)
    }

    // Update investment totals
    await supabase.rpc('update_investment_royalty_totals', {
      inv_id: params.id,
      amount: royaltyAmount,
    })

    // Notify investor
    await supabase
      .from('notifications')
      .insert({
        user_id: investment.investor_id,
        type: 'royalty_payment_received',
        title: 'Royalty payment received',
        message: `Rs. ${royaltyAmount.toFixed(2)} royalty payment for period ${body.period_start} to ${body.period_end}`,
        related_id: payment.id,
      })

    return ApiResponse.success(payment, 'Royalty payment recorded')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Payment recording failed', 400)
  }
}
```

### Step 5.5: Milestone Update API
```typescript
// app/api/milestones/[id]/update/route.ts
import { createClient } from '@/lib/supabase/server'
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

    // Get milestone
    const { data: milestone } = await supabase
      .from('deal_milestones')
      .select('*, investments(*)')
      .eq('id', params.id)
      .single()

    if (!milestone) {
      return ApiResponse.notFound('Milestone not found')
    }

    // Verify entrepreneur ownership
    if (milestone.investments.entrepreneur_id !== user.id) {
      return ApiResponse.forbidden('Only the entrepreneur can update milestones')
    }

    // Update milestone
    const { data: updated, error } = await supabase
      .from('deal_milestones')
      .update({
        actual_value: body.actual_value,
        achievement_status: body.achievement_status,
        achievement_date: body.achieved ? new Date().toISOString() : null,
        verification_document_url: body.verification_document_url,
        notes: body.notes,
      })
      .eq('id', params.id)
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to update milestone', 500)
    }

    // If milestone achieved, notify investor
    if (body.achievement_status === 'achieved') {
      await supabase
        .from('notifications')
        .insert({
          user_id: milestone.investments.investor_id,
          type: 'milestone_achieved',
          title: 'Milestone achieved!',
          message: `${milestone.milestone_title} has been completed`,
          related_id: params.id,
        })

      // Check if all milestones achieved for contingent deal
      const { data: allMilestones } = await supabase
        .from('deal_milestones')
        .select('achievement_status')
        .eq('investment_id', milestone.investment_id)

      const allAchieved = allMilestones?.every(
        (m) => m.achievement_status === 'achieved'
      )

      if (allAchieved) {
        // Release full investment amount
        await supabase
          .from('investments')
          .update({ status: 'fully_released' })
          .eq('id', milestone.investment_id)
      }
    }

    return ApiResponse.success(updated, 'Milestone updated')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Milestone update failed', 400)
  }
}
```

---

# 📦 PHASE 6: COMMUNICATION SYSTEM (Month 7)

## Week 1-2: Stream Chat Integration

### Step 6.1: Stream Setup & Token Generation
```typescript
// lib/services/stream.ts
import { StreamChat } from 'stream-chat'

const serverClient = StreamChat.getInstance(
  process.env.NEXT_PUBLIC_STREAM_API_KEY!,
  process.env.STREAM_API_SECRET
)

export class StreamService {
  async createUserToken(userId: string): Promise<string> {
    return serverClient.createToken(userId)
  }

  async createOrUpdateUser(userId: string, userData: any) {
    await serverClient.upsertUser({
      id: userId,
      name: userData.full_name,
      image: userData.avatar_url,
      role: userData.role,
    })
  }

  async createChannel(
    type: 'messaging' | 'pitch-discussion',
    members: string[],
    data?: any
  ) {
    const channel = serverClient.channel(type, {
      members,
      created_by_id: members[0],
      ...data,
    })

    await channel.create()
    return channel
  }

  async deleteChannel(type: string, channelId: string) {
    const channel = serverClient.channel(type, channelId)
    await channel.delete()
  }
}

export const streamService = new StreamService()
```

### Step 6.2: Chat Token API
```typescript
// app/api/chat/token/route.ts
import { createClient } from '@/lib/supabase/server'
import { streamService } from '@/lib/services/stream'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function GET(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    // Get user profile
    const { data: profile } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', user.id)
      .single()

    // Create/update Stream user
    await streamService.createOrUpdateUser(user.id, profile)

    // Generate token
    const token = await streamService.createUserToken(user.id)

    return ApiResponse.success({
      token,
      apiKey: process.env.NEXT_PUBLIC_STREAM_API_KEY,
      userId: user.id,
    })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Token generation failed', 400)
  }
}
```

### Step 6.3: Create Chat Channel API
```typescript
// app/api/chat/channels/create/route.ts
import { createClient } from '@/lib/supabase/server'
import { streamService } from '@/lib/services/stream'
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
    const { recipient_id, pitch_id, channel_name } = body

    // Verify both users exist
    const { data: recipient } = await supabase
      .from('profiles')
      .select('*')
      .eq('id', recipient_id)
      .single()

    if (!recipient) {
      return ApiResponse.notFound('Recipient not found')
    }

    // Create channel
    const channelData = {
      name: channel_name || `Chat with ${recipient.full_name}`,
      ...(pitch_id && { pitch_id }),
    }

    const channel = await streamService.createChannel(
      'messaging',
      [user.id, recipient_id],
      channelData
    )

    // Store channel reference in database
    await supabase
      .from('chat_channels')
      .insert({
        stream_channel_id: channel.id,
        created_by: user.id,
        members: [user.id, recipient_id],
        pitch_id: pitch_id || null,
      })

    return ApiResponse.success({
      channel_id: channel.id,
      channel_type: channel.type,
    }, 'Channel created successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Channel creation failed', 400)
  }
}
```

### Step 6.4: Chat UI Component (Frontend)
```typescript
// components/chat/ChatContainer.tsx
'use client'

import { useEffect, useState } from 'react'
import { StreamChat } from 'stream-chat'
import {
  Chat,
  Channel,
  ChannelHeader,
  MessageInput,
  MessageList,
  Thread,
  Window,
} from 'stream-chat-react'
import 'stream-chat-react/dist/css/v2/index.css'

interface ChatContainerProps {
  currentUserId: string
}

export default function ChatContainer({ currentUserId }: ChatContainerProps) {
  const [client, setClient] = useState<StreamChat | null>(null)
  const [channel, setChannel] = useState<any>(null)

  useEffect(() => {
    async function initChat() {
      try {
        // Get token from API
        const response = await fetch('/api/chat/token')
        const data = await response.json()

        // Initialize Stream client
        const chatClient = StreamChat.getInstance(data.data.apiKey)

        await chatClient.connectUser(
          {
            id: currentUserId,
          },
          data.data.token
        )

        setClient(chatClient)
      } catch (error) {
        console.error('Failed to initialize chat:', error)
      }
    }

    initChat()

    return () => {
      client?.disconnectUser()
    }
  }, [currentUserId])

  if (!client) {
    return <div>Loading chat...</div>
  }

  return (
    <Chat client={client} theme="messaging light">
      <Channel channel={channel}>
        <Window>
          <ChannelHeader />
          <MessageList />
          <MessageInput />
        </Window>
        <Thread />
      </Channel>
    </Chat>
  )
}
```

## Week 3-4: Video/Audio Meetings

### Step 6.5: Stream Video Setup
```typescript
// lib/services/stream-video.ts
import { StreamVideoClient } from '@stream-io/video-react-sdk'

export class StreamVideoService {
  private client: StreamVideoClient | null = null

  async initializeClient(userId: string, token: string) {
    this.client = new StreamVideoClient({
      apiKey: process.env.NEXT_PUBLIC_STREAM_API_KEY!,
      user: {
        id: userId,
      },
      token,
    })

    return this.client
  }

  async createMeeting(callId: string, members: string[]) {
    if (!this.client) {
      throw new Error('Client not initialized')
    }

    const call = this.client.call('default', callId)

    await call.create({
      data: {
        members: members.map((id) => ({ user_id: id })),
      },
    })

    return call
  }

  async joinMeeting(callId: string) {
    if (!this.client) {
      throw new Error('Client not initialized')
    }

    const call = this.client.call('default', callId)
    await call.join()

    return call
  }
}

export const streamVideoService = new StreamVideoService()
```

### Step 6.6: Schedule Meeting API
```typescript
// app/api/meetings/schedule/route.ts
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

    // Create meeting
    const { data: meeting, error } = await supabase
      .from('meetings')
      .insert({
        organizer_id: user.id,
        participant_id: body.participant_id,
        pitch_id: body.pitch_id,
        title: body.title,
        description: body.description,
        scheduled_at: body.scheduled_at,
        duration_minutes: body.duration_minutes || 30,
        meeting_type: body.meeting_type || 'video',
        status: 'scheduled',
      })
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to schedule meeting', 500)
    }

    // Notify participant
    await supabase
      .from('notifications')
      .insert({
        user_id: body.participant_id,
        type: 'meeting_scheduled',
        title: 'New meeting scheduled',
        message: `${body.title} on ${new Date(body.scheduled_at).toLocaleString()}`,
        related_id: meeting.id,
      })

    // Send calendar invite (optional - can integrate with Google Calendar API)

    return ApiResponse.success(meeting, 'Meeting scheduled successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Scheduling failed', 400)
  }
}
```

### Step 6.7: Video Call Component (Frontend)
```typescript
// components/meetings/VideoCall.tsx
'use client'

import { useEffect, useState } from 'react'
import {
  StreamCall,
  StreamVideo,
  StreamVideoClient,
  useCallStateHooks,
} from '@stream-io/video-react-sdk'
import '@stream-io/video-react-sdk/dist/css/styles.css'

interface VideoCallProps {
  meetingId: string
  userId: string
}

export default function VideoCall({ meetingId, userId }: VideoCallProps) {
  const [client, setClient] = useState<StreamVideoClient | null>(null)
  const [call, setCall] = useState<any>(null)

  useEffect(() => {
    async function initVideo() {
      try {
        // Get token
        const response = await fetch('/api/chat/token')
        const data = await response.json()

        // Initialize client
        const videoClient = new StreamVideoClient({
          apiKey: data.data.apiKey,
          user: {
            id: userId,
          },
          token: data.data.token,
        })

        setClient(videoClient)

        // Join call
        const videoCall = videoClient.call('default', meetingId)
        await videoCall.join({ create: true })
        setCall(videoCall)
      } catch (error) {
        console.error('Failed to initialize video:', error)
      }
    }

    initVideo()

    return () => {
      call?.leave()
      client?.disconnectUser()
    }
  }, [meetingId, userId])

  if (!client || !call) {
    return <div>Loading meeting...</div>
  }

  return (
    <StreamVideo client={client}>
      <StreamCall call={call}>
        <MyUILayout />
      </StreamCall>
    </StreamVideo>
  )
}

function MyUILayout() {
  const { useCallCallingState, useParticipantCount } = useCallStateHooks()
  const callingState = useCallCallingState()
  const participantCount = useParticipantCount()

  if (callingState !== 'joined') {
    return <div>Joining meeting...</div>
  }

  return (
    <div className="video-call-container">
      <div className="video-grid">
        {/* Video tiles rendered here by Stream SDK */}
      </div>
      <div className="call-controls">
        <button>Mute</button>
        <button>Camera Off</button>
        <button>Screen Share</button>
        <button>Leave</button>
      </div>
      <div className="participant-count">
        {participantCount} participant(s)
      </div>
    </div>
  )
}
```

---

# 📦 PHASE 7: DOCUMENT MANAGEMENT (Month 8)

## Week 1-2: Secure Document Storage

### Step 7.1: Document Upload API
```typescript
// app/api/documents/upload/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'
import crypto from 'crypto'

export async function POST(req: NextRequest) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    const formData = await req.formData()
    const file = formData.get('file') as File
    const documentType = formData.get('document_type') as string
    const pitchId = formData.get('pitch_id') as string | null
    const isPublic = formData.get('is_public') === 'true'

    if (!file) {
      return ApiResponse.error('No file provided', 400)
    }

    // Validate file size (max 10MB)
    if (file.size > 10 * 1024 * 1024) {
      return ApiResponse.error('File size exceeds 10MB limit', 400)
    }

    // Validate file type
    const allowedTypes = [
      'application/pdf',
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'application/vnd.ms-excel',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    ]

    if (!allowedTypes.includes(file.type)) {
      return ApiResponse.error('Invalid file type', 400)
    }

    // Generate unique filename
    const fileExt = file.name.split('.').pop()
    const fileName = `${user.id}/${Date.now()}_${crypto.randomBytes(8).toString('hex')}.${fileExt}`

    // Upload to Supabase Storage
    const { data: uploadData, error: uploadError } = await supabase.storage
      .from('documents')
      .upload(fileName, file, {
        cacheControl: '3600',
        upsert: false,
      })

    if (uploadError) {
      return ApiResponse.error('Failed to upload file', 500)
    }

    // Create document record
    const { data: document, error: docError } = await supabase
      .from('documents')
      .insert({
        owner_id: user.id,
        file_name: file.name,
        file_path: uploadData.path,
        file_size: file.size,
        file_type: file.type,
        document_type: documentType,
        pitch_id: pitchId,
        is_public: isPublic,
        is_encrypted: false, // Can add encryption later
      })
      .select()
      .single()

    if (docError) {
      return ApiResponse.error('Failed to create document record', 500)
    }

    return ApiResponse.success(document, 'Document uploaded successfully', 201)
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Upload failed', 400)
  }
}
```

### Step 7.2: Document Access API (Signed URLs)
```typescript
// app/api/documents/[id]/access/route.ts
import { createClient } from '@/lib/supabase/server'
import { ApiResponse } from '@/lib/utils/api-response'
import { NextRequest } from 'next/server'

export async function GET(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const supabase = createClient()
    const { data: { user } } = await supabase.auth.getUser()

    if (!user) {
      return ApiResponse.unauthorized()
    }

    // Get document
    const { data: document } = await supabase
      .from('documents')
      .select('*')
      .eq('id', params.id)
      .single()

    if (!document) {
      return ApiResponse.notFound('Document not found')
    }

    // Check access permissions
    let hasAccess = false

    if (document.owner_id === user.id) {
      hasAccess = true
    } else if (document.is_public) {
      hasAccess = true
    } else {
      // Check if user has shared access
      const { data: sharedAccess } = await supabase
        .from('document_shares')
        .select('*')
        .eq('document_id', params.id)
        .eq('shared_with_user_id', user.id)
        .single()

      if (sharedAccess) {
        hasAccess = true
      }
    }

    if (!hasAccess) {
      return ApiResponse.forbidden('You do not have access to this document')
    }

    // Generate signed URL (expires in 15 minutes)
    const { data: signedData } = await supabase.storage
      .from('documents')
      .createSignedUrl(document.file_path, 900) // 15 minutes

    if (!signedData) {
      return ApiResponse.error('Failed to generate access URL', 500)
    }

    // Log access
    await supabase
      .from('document_access_log')
      .insert({
        document_id: params.id,
        accessed_by_user_id: user.id,
      })

    return ApiResponse.success({
      url: signedData.signedUrl,
      expires_at: new Date(Date.now() + 900000).toISOString(),
    })
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Access failed', 400)
  }
}
```

### Step 7.3: Document Sharing API
```typescript
// app/api/documents/[id]/share/route.ts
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

    const body = await req.json()
    const { share_with_user_id, expiry_date, permission_level } = body

    // Verify document ownership
    const { data: document } = await supabase
      .from('documents')
      .select('*')
      .eq('id', params.id)
      .eq('owner_id', user.id)
      .single()

    if (!document) {
      return ApiResponse.forbidden('You can only share your own documents')
    }

    // Create share
    const { data: share, error } = await supabase
      .from('document_shares')
      .insert({
        document_id: params.id,
        shared_by_user_id: user.id,
        shared_with_user_id: share_with_user_id,
        permission_level: permission_level || 'view',
        expires_at: expiry_date || null,
      })
      .select()
      .single()

    if (error) {
      return ApiResponse.error('Failed to share document', 500)
    }

    // Notify recipient
    await supabase
      .from('notifications')
      .insert({
        user_id: share_with_user_id,
        type: 'document_shared',
        title: 'Document shared with you',
        message: `${document.file_name} has been shared with you`,
        related_id: share.id,
      })

    return ApiResponse.success(share, 'Document shared successfully')
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Sharing failed', 400)
  }
}
```

## Week 3-4: Document Watermarking & Security

### Step 7.4: PDF Watermarking Service
```typescript
// lib/services/pdf-watermark.ts
import { PDFDocument, rgb } from 'pdf-lib'

export class PDFWatermarkService {
  async addWatermark(
    pdfBuffer: Buffer,
    watermarkText: string
  ): Promise<Buffer> {
    try {
      // Load PDF
      const pdfDoc = await PDFDocument.load(pdfBuffer)
      const pages = pdfDoc.getPages()

      // Add watermark to each page
      for (const page of pages) {
        const { width, height } = page.getSize()

        page.drawText(watermarkText, {
          x: width / 2 - 100,
          y: height / 2,
          size: 50,
          color: rgb(0.8, 0.8, 0.8),
          opacity: 0.3,
          rotate: { angle: 45, type: 'degrees' },
        })
      }

      // Save PDF
      const watermarkedPdfBytes = await pdfDoc.save()
      return Buffer.from(watermarkedPdfBytes)
    } catch (error) {
      console.error('Watermarking error:', error)
      throw new Error('Failed to add watermark')
    }
  }
}

export const pdfWatermarkService = new PDFWatermarkService()
```

### Step 7.5: Apply Watermark API
```typescript
// app/api/documents/[id]/watermark/route.ts
import { createClient } from '@/lib/supabase/server'
import { pdfWatermarkService } from '@/lib/services/pdf-watermark'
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

    // Get document
    const { data: document } = await supabase
      .from('documents')
      .select('*')
      .eq('id', params.id)
      .eq('owner_id', user.id)
      .single()

    if (!document) {
      return ApiResponse.forbidden('Document not found or unauthorized')
    }

    if (document.file_type !== 'application/pdf') {
      return ApiResponse.error('Only PDF files can be watermarked', 400)
    }

    // Download file
    const { data: fileData } = await supabase.storage
      .from('documents')
      .download(document.file_path)

    if (!fileData) {
      return ApiResponse.error('Failed to download file', 500)
    }

    const buffer = Buffer.from(await fileData.arrayBuffer())

    // Add watermark
    const watermarkText = `CapitalFusion - ${user.email} - ${new Date().toLocaleDateString()}`
    const watermarkedBuffer = await pdfWatermarkService.addWatermark(
      buffer,
      watermarkText
    )

    // Upload watermarked version
    const watermarkedPath = document.file_path.replace('.pdf', '_watermarked.pdf')

    await supabase.storage
      .from('documents')
      .upload(watermarkedPath, watermarkedBuffer, {
        contentType: 'application/pdf',
        upsert: true,
      })

    // Update document record
    await supabase
      .from('documents')
      .update({
        watermarked_file_path: watermarkedPath,
        is_watermarked: true,
      })
      .eq('id', params.id)

    return ApiResponse.success(
      { watermarked_path: watermarkedPath },
      'Watermark applied successfully'
    )
  } catch (error: any) {
    return ApiResponse.error(error.message || 'Watermarking failed', 400)
  }
}
```

---

**Continue to PHASE 8-10 in next message...**

Should I continue with:
- Phase 8: Admin Dashboard & Management
- Phase 9: Testing, Security & Performance
- Phase 10: Deployment & DevOps

Let me know! 🚀