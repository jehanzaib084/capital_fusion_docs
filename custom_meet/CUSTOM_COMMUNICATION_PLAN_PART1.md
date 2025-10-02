# 🎥 Custom Chat & Video Meeting System - Implementation Plan (Part 1)

## 📋 Overview

**Purpose:** Build a custom real-time chat and video/audio meeting system from scratch  
**Alternative to:** Stream.io, Agora.io, Twilio  
**Tech Stack:** WebRTC, Socket.io, WebSockets, MediaSoup, Next.js  
**Timeline:** 6-8 weeks (can run parallel to main project)

---

## 🎯 Why Custom Build?

### Advantages:
✅ **Full Control:** Complete customization of features  
✅ **No Monthly Fees:** No recurring costs like Stream.io  
✅ **Learning:** Deep understanding of WebRTC & real-time systems  
✅ **Privacy:** All data stays on your servers  
✅ **Scalability:** Scale as needed without vendor limits  

### Disadvantages:
⚠️ **Complex:** WebRTC is challenging  
⚠️ **Time-Consuming:** 6-8 weeks additional development  
⚠️ **Maintenance:** You maintain the infrastructure  
⚠️ **Server Costs:** Need dedicated servers for media routing  

---

## 🏗️ Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                     CLIENT (Browser)                     │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │
│  │   Chat UI    │  │   Video UI   │  │   Audio UI   │  │
│  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘  │
│         │                  │                  │          │
│  ┌──────┴──────────────────┴──────────────────┴───────┐ │
│  │           WebSocket Client (Socket.io)             │ │
│  └──────┬──────────────────┬──────────────────────────┘ │
│         │                  │                             │
│  ┌──────┴───────┐   ┌──────┴───────┐                    │
│  │  Chat Client │   │ WebRTC Peer  │                    │
│  └──────────────┘   └──────────────┘                    │
└────────────┬───────────────┬──────────────────────────────┘
             │               │
    ┌────────┴───────┐  ┌────┴─────────┐
    │  HTTP/HTTPS    │  │   WebSocket  │
    └────────┬───────┘  └────┬─────────┘
             │               │
┌────────────┴───────────────┴──────────────────────────────┐
│                   BACKEND SERVERS                         │
│  ┌──────────────────────────────────────────────────────┐ │
│  │         Next.js API Routes (REST APIs)               │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌──────────────────────────────────────────────────────┐ │
│  │    Socket.io Server (WebSocket + Signaling)          │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌──────────────────────────────────────────────────────┐ │
│  │       MediaSoup SFU (Selective Forwarding Unit)      │ │
│  │           (Routes Audio/Video Streams)               │ │
│  └──────────────────────────────────────────────────────┘ │
│  ┌──────────────────────────────────────────────────────┐ │
│  │           TURN/STUN Server (Coturn)                  │ │
│  │        (NAT Traversal for WebRTC)                    │ │
│  └──────────────────────────────────────────────────────┘ │
└───────────────────────────┬───────────────────────────────┘
                            │
                 ┌──────────┴──────────┐
                 │   Supabase (PostgreSQL)  │
                 │   - Chat messages         │
                 │   - Meeting records       │
                 │   - User presence         │
                 └────────────────────────────┘
```

---

## 📦 Technology Stack

### Frontend
```typescript
✅ Next.js 14 (App Router)
✅ TypeScript
✅ Socket.io Client
✅ Simple-peer or PeerJS (WebRTC wrapper)
✅ React hooks for media streams
✅ TailwindCSS for UI
```

### Backend
```typescript
✅ Node.js + Express
✅ Socket.io Server
✅ MediaSoup (SFU for multi-party calls)
✅ Coturn (TURN/STUN server)
✅ Redis (for presence & session management)
✅ Supabase (PostgreSQL for persistence)
```

### Infrastructure
```typescript
✅ AWS EC2 or DigitalOcean Droplet (for MediaSoup)
✅ Redis Cloud (for real-time state)
✅ Supabase (database)
✅ Vercel (for Next.js frontend)
```

---

# 🚀 PHASE 1: PROJECT SETUP & WEBSOCKET FOUNDATION (Week 1)

## Day 1-2: Project Structure Setup

### Step 1.1: Create Custom Meet Project Structure
```bash
# In your docs/custom_meet folder, create a new Next.js project
cd e:\Jehanzaib_DATA\FYP
npx create-next-app@latest custom-meet --typescript --tailwind --app --use-npm

cd custom-meet

# Project structure
custom-meet/
├── app/
│   ├── (meeting)/
│   │   ├── chat/[roomId]/
│   │   ├── meet/[meetId]/
│   │   └── layout.tsx
│   ├── api/
│   │   ├── chat/
│   │   ├── meetings/
│   │   └── socket/
│   ├── layout.tsx
│   └── page.tsx
├── components/
│   ├── chat/
│   │   ├── ChatWindow.tsx
│   │   ├── MessageList.tsx
│   │   ├── MessageInput.tsx
│   │   └── UserList.tsx
│   ├── video/
│   │   ├── VideoCall.tsx
│   │   ├── VideoTile.tsx
│   │   ├── ControlBar.tsx
│   │   └── ScreenShare.tsx
│   └── shared/
├── lib/
│   ├── socket/
│   │   ├── client.ts
│   │   └── events.ts
│   ├── webrtc/
│   │   ├── peer.ts
│   │   ├── media.ts
│   │   └── utils.ts
│   └── utils/
├── server/
│   ├── socket-server.ts
│   ├── mediasoup/
│   │   ├── config.ts
│   │   ├── room.ts
│   │   └── peer.ts
│   └── index.ts
├── types/
│   ├── chat.ts
│   ├── meeting.ts
│   └── webrtc.ts
└── public/
```

### Step 1.2: Install Core Dependencies
```bash
# Core dependencies
npm install socket.io socket.io-client
npm install simple-peer
npm install mediasoup mediasoup-client
npm install ioredis
npm install uuid
npm install @supabase/supabase-js

# Dev dependencies
npm install -D @types/uuid
npm install -D nodemon ts-node
npm install -D concurrently
```

### Step 1.3: Environment Configuration
```env
# .env.local

# Supabase (for persistent chat)
NEXT_PUBLIC_SUPABASE_URL=your_supabase_url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your_anon_key
SUPABASE_SERVICE_ROLE_KEY=your_service_role_key

# Socket.io Server
NEXT_PUBLIC_SOCKET_URL=http://localhost:3001
SOCKET_SERVER_PORT=3001

# Redis (for presence & sessions)
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_PASSWORD=your_redis_password

# TURN/STUN Server (Coturn)
NEXT_PUBLIC_STUN_URL=stun:stun.l.google.com:19302
NEXT_PUBLIC_TURN_URL=turn:your-turn-server.com:3478
TURN_USERNAME=your_turn_username
TURN_PASSWORD=your_turn_password

# MediaSoup
MEDIASOUP_LISTEN_IP=0.0.0.0
MEDIASOUP_ANNOUNCED_IP=your_public_ip
MEDIASOUP_MIN_PORT=40000
MEDIASOUP_MAX_PORT=49999
```

### Step 1.4: TypeScript Types
```typescript
// types/chat.ts
export interface ChatMessage {
  id: string
  room_id: string
  sender_id: string
  sender_name: string
  sender_avatar?: string
  content: string
  message_type: 'text' | 'image' | 'file' | 'system'
  created_at: string
  read_by?: string[]
}

export interface ChatRoom {
  id: string
  name: string
  type: 'direct' | 'group' | 'pitch_discussion'
  members: string[]
  created_by: string
  created_at: string
  last_message?: ChatMessage
}

export interface UserPresence {
  user_id: string
  status: 'online' | 'offline' | 'away' | 'busy'
  last_seen: string
}

export interface TypingIndicator {
  user_id: string
  user_name: string
  room_id: string
}

// types/meeting.ts
export interface Meeting {
  id: string
  title: string
  organizer_id: string
  participants: string[]
  scheduled_at?: string
  started_at?: string
  ended_at?: string
  status: 'scheduled' | 'active' | 'ended' | 'cancelled'
  meeting_type: 'video' | 'audio_only'
  pitch_id?: string
}

export interface MeetingParticipant {
  user_id: string
  user_name: string
  avatar_url?: string
  role: 'host' | 'participant'
  audio_enabled: boolean
  video_enabled: boolean
  screen_sharing: boolean
  joined_at: string
}

// types/webrtc.ts
export interface PeerConnection {
  peer_id: string
  connection: RTCPeerConnection
  stream?: MediaStream
}

export interface MediaConstraints {
  video: boolean | MediaTrackConstraints
  audio: boolean | MediaTrackConstraints
}

export interface ICEServer {
  urls: string | string[]
  username?: string
  credential?: string
}
```

---

## Day 3-4: Socket.io Server Setup

### Step 1.5: Socket.io Server Configuration
```typescript
// server/socket-server.ts
import express from 'express'
import { createServer } from 'http'
import { Server, Socket } from 'socket.io'
import Redis from 'ioredis'
import { createAdapter } from '@socket.io/redis-adapter'

const app = express()
const httpServer = createServer(app)

// Initialize Redis for pub/sub
const pubClient = new Redis({
  host: process.env.REDIS_HOST || 'localhost',
  port: parseInt(process.env.REDIS_PORT || '6379'),
  password: process.env.REDIS_PASSWORD,
})

const subClient = pubClient.duplicate()

// Initialize Socket.io with Redis adapter
const io = new Server(httpServer, {
  cors: {
    origin: process.env.NEXT_PUBLIC_APP_URL || 'http://localhost:3000',
    methods: ['GET', 'POST'],
    credentials: true,
  },
  adapter: createAdapter(pubClient, subClient),
})

// Socket.io event handlers
io.on('connection', (socket: Socket) => {
  console.log(`User connected: ${socket.id}`)

  // User authentication
  socket.on('authenticate', async (data: { userId: string; token: string }) => {
    try {
      // Verify token (use Supabase or JWT)
      const { userId, token } = data

      // Associate socket with user
      socket.data.userId = userId

      // Join user's personal room
      socket.join(`user:${userId}`)

      // Update presence
      await updateUserPresence(userId, 'online')

      socket.emit('authenticated', { success: true })
    } catch (error) {
      socket.emit('authenticated', { success: false, error: 'Invalid token' })
      socket.disconnect()
    }
  })

  // Chat events
  socket.on('join_room', (roomId: string) => {
    socket.join(`room:${roomId}`)
    console.log(`User ${socket.data.userId} joined room ${roomId}`)
    
    // Notify others
    socket.to(`room:${roomId}`).emit('user_joined', {
      user_id: socket.data.userId,
      room_id: roomId,
    })
  })

  socket.on('leave_room', (roomId: string) => {
    socket.leave(`room:${roomId}`)
    
    socket.to(`room:${roomId}`).emit('user_left', {
      user_id: socket.data.userId,
      room_id: roomId,
    })
  })

  socket.on('send_message', async (data: {
    room_id: string
    content: string
    message_type: string
  }) => {
    const message = {
      id: generateId(),
      room_id: data.room_id,
      sender_id: socket.data.userId,
      content: data.content,
      message_type: data.message_type,
      created_at: new Date().toISOString(),
    }

    // Save to database
    await saveChatMessage(message)

    // Broadcast to room
    io.to(`room:${data.room_id}`).emit('new_message', message)
  })

  socket.on('typing_start', (roomId: string) => {
    socket.to(`room:${roomId}`).emit('user_typing', {
      user_id: socket.data.userId,
      room_id: roomId,
    })
  })

  socket.on('typing_stop', (roomId: string) => {
    socket.to(`room:${roomId}`).emit('user_stopped_typing', {
      user_id: socket.data.userId,
      room_id: roomId,
    })
  })

  // WebRTC Signaling events
  socket.on('join_meeting', (meetingId: string) => {
    socket.join(`meeting:${meetingId}`)
    
    // Get existing participants
    const room = io.sockets.adapter.rooms.get(`meeting:${meetingId}`)
    const participants = Array.from(room || []).filter((id) => id !== socket.id)

    // Send existing participants to new user
    socket.emit('existing_participants', participants)

    // Notify others about new participant
    socket.to(`meeting:${meetingId}`).emit('participant_joined', {
      peer_id: socket.id,
      user_id: socket.data.userId,
    })
  })

  socket.on('leave_meeting', (meetingId: string) => {
    socket.leave(`meeting:${meetingId}`)
    
    socket.to(`meeting:${meetingId}`).emit('participant_left', {
      peer_id: socket.id,
      user_id: socket.data.userId,
    })
  })

  // WebRTC signaling
  socket.on('offer', (data: { to: string; offer: RTCSessionDescriptionInit }) => {
    io.to(data.to).emit('offer', {
      from: socket.id,
      offer: data.offer,
    })
  })

  socket.on('answer', (data: { to: string; answer: RTCSessionDescriptionInit }) => {
    io.to(data.to).emit('answer', {
      from: socket.id,
      answer: data.answer,
    })
  })

  socket.on('ice_candidate', (data: { to: string; candidate: RTCIceCandidateInit }) => {
    io.to(data.to).emit('ice_candidate', {
      from: socket.id,
      candidate: data.candidate,
    })
  })

  // Media control events
  socket.on('toggle_audio', (data: { meeting_id: string; enabled: boolean }) => {
    socket.to(`meeting:${data.meeting_id}`).emit('participant_audio_toggled', {
      peer_id: socket.id,
      enabled: data.enabled,
    })
  })

  socket.on('toggle_video', (data: { meeting_id: string; enabled: boolean }) => {
    socket.to(`meeting:${data.meeting_id}`).emit('participant_video_toggled', {
      peer_id: socket.id,
      enabled: data.enabled,
    })
  })

  socket.on('start_screen_share', (meetingId: string) => {
    socket.to(`meeting:${meetingId}`).emit('participant_screen_share_started', {
      peer_id: socket.id,
    })
  })

  socket.on('stop_screen_share', (meetingId: string) => {
    socket.to(`meeting:${meetingId}`).emit('participant_screen_share_stopped', {
      peer_id: socket.id,
    })
  })

  // Disconnect
  socket.on('disconnect', async () => {
    console.log(`User disconnected: ${socket.id}`)
    
    if (socket.data.userId) {
      await updateUserPresence(socket.data.userId, 'offline')
    }
  })
})

// Helper functions
async function updateUserPresence(userId: string, status: string) {
  await pubClient.hset(`presence:${userId}`, {
    status,
    last_seen: new Date().toISOString(),
  })
  
  // Expire after 5 minutes of inactivity
  await pubClient.expire(`presence:${userId}`, 300)
}

async function saveChatMessage(message: any) {
  // Save to Supabase
  // Implementation in next step
}

function generateId(): string {
  return `${Date.now()}-${Math.random().toString(36).substr(2, 9)}`
}

// Start server
const PORT = process.env.SOCKET_SERVER_PORT || 3001

httpServer.listen(PORT, () => {
  console.log(`Socket.io server running on port ${PORT}`)
})

export { io }
```

### Step 1.6: Start Script Configuration
```json
// package.json
{
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "socket-server": "ts-node --project tsconfig.server.json server/socket-server.ts",
    "dev:all": "concurrently \"npm run dev\" \"npm run socket-server\""
  }
}
```

```json
// tsconfig.server.json
{
  "extends": "./tsconfig.json",
  "compilerOptions": {
    "module": "commonjs",
    "outDir": "./dist",
    "rootDir": "./server",
    "noEmit": false
  },
  "include": ["server/**/*"],
  "exclude": ["node_modules"]
}
```

---

## Day 5-7: Socket.io Client Integration

### Step 1.7: Socket.io Client Service
```typescript
// lib/socket/client.ts
import { io, Socket } from 'socket.io-client'
import { ChatMessage, UserPresence } from '@/types/chat'

class SocketService {
  private socket: Socket | null = null
  private userId: string | null = null

  connect(userId: string, token: string) {
    if (this.socket?.connected) {
      return this.socket
    }

    this.userId = userId

    this.socket = io(process.env.NEXT_PUBLIC_SOCKET_URL!, {
      auth: {
        token,
      },
      reconnection: true,
      reconnectionDelay: 1000,
      reconnectionAttempts: 5,
    })

    this.setupEventListeners()

    // Authenticate
    this.socket.emit('authenticate', { userId, token })

    return this.socket
  }

  private setupEventListeners() {
    if (!this.socket) return

    this.socket.on('connect', () => {
      console.log('Socket connected:', this.socket?.id)
    })

    this.socket.on('disconnect', (reason) => {
      console.log('Socket disconnected:', reason)
    })

    this.socket.on('connect_error', (error) => {
      console.error('Socket connection error:', error)
    })

    this.socket.on('authenticated', (data) => {
      if (data.success) {
        console.log('Socket authenticated successfully')
      } else {
        console.error('Socket authentication failed:', data.error)
      }
    })
  }

  disconnect() {
    if (this.socket) {
      this.socket.disconnect()
      this.socket = null
    }
  }

  // Chat methods
  joinRoom(roomId: string) {
    this.socket?.emit('join_room', roomId)
  }

  leaveRoom(roomId: string) {
    this.socket?.emit('leave_room', roomId)
  }

  sendMessage(roomId: string, content: string, messageType = 'text') {
    this.socket?.emit('send_message', {
      room_id: roomId,
      content,
      message_type: messageType,
    })
  }

  startTyping(roomId: string) {
    this.socket?.emit('typing_start', roomId)
  }

  stopTyping(roomId: string) {
    this.socket?.emit('typing_stop', roomId)
  }

  // Event listeners
  onNewMessage(callback: (message: ChatMessage) => void) {
    this.socket?.on('new_message', callback)
  }

  onUserJoined(callback: (data: any) => void) {
    this.socket?.on('user_joined', callback)
  }

  onUserLeft(callback: (data: any) => void) {
    this.socket?.on('user_left', callback)
  }

  onUserTyping(callback: (data: any) => void) {
    this.socket?.on('user_typing', callback)
  }

  onUserStoppedTyping(callback: (data: any) => void) {
    this.socket?.on('user_stopped_typing', callback)
  }

  // Meeting methods
  joinMeeting(meetingId: string) {
    this.socket?.emit('join_meeting', meetingId)
  }

  leaveMeeting(meetingId: string) {
    this.socket?.emit('leave_meeting', meetingId)
  }

  // WebRTC signaling
  sendOffer(to: string, offer: RTCSessionDescriptionInit) {
    this.socket?.emit('offer', { to, offer })
  }

  sendAnswer(to: string, answer: RTCSessionDescriptionInit) {
    this.socket?.emit('answer', { to, answer })
  }

  sendIceCandidate(to: string, candidate: RTCIceCandidateInit) {
    this.socket?.emit('ice_candidate', { to, candidate })
  }

  // WebRTC event listeners
  onOffer(callback: (data: { from: string; offer: RTCSessionDescriptionInit }) => void) {
    this.socket?.on('offer', callback)
  }

  onAnswer(callback: (data: { from: string; answer: RTCSessionDescriptionInit }) => void) {
    this.socket?.on('answer', callback)
  }

  onIceCandidate(callback: (data: { from: string; candidate: RTCIceCandidateInit }) => void) {
    this.socket?.on('ice_candidate', callback)
  }

  onExistingParticipants(callback: (participantIds: string[]) => void) {
    this.socket?.on('existing_participants', callback)
  }

  onParticipantJoined(callback: (data: any) => void) {
    this.socket?.on('participant_joined', callback)
  }

  onParticipantLeft(callback: (data: any) => void) {
    this.socket?.on('participant_left', callback)
  }

  // Media control
  toggleAudio(meetingId: string, enabled: boolean) {
    this.socket?.emit('toggle_audio', { meeting_id: meetingId, enabled })
  }

  toggleVideo(meetingId: string, enabled: boolean) {
    this.socket?.emit('toggle_video', { meeting_id: meetingId, enabled })
  }

  startScreenShare(meetingId: string) {
    this.socket?.emit('start_screen_share', meetingId)
  }

  stopScreenShare(meetingId: string) {
    this.socket?.emit('stop_screen_share', meetingId)
  }

  onParticipantAudioToggled(callback: (data: any) => void) {
    this.socket?.on('participant_audio_toggled', callback)
  }

  onParticipantVideoToggled(callback: (data: any) => void) {
    this.socket?.on('participant_video_toggled', callback)
  }

  onParticipantScreenShareStarted(callback: (data: any) => void) {
    this.socket?.on('participant_screen_share_started', callback)
  }

  onParticipantScreenShareStopped(callback: (data: any) => void) {
    this.socket?.on('participant_screen_share_stopped', callback)
  }

  getSocket() {
    return this.socket
  }
}

// Export singleton instance
export const socketService = new SocketService()
```

### Step 1.8: Socket Context Provider (React)
```typescript
// lib/socket/SocketProvider.tsx
'use client'

import { createContext, useContext, useEffect, useState } from 'react'
import { socketService } from './client'
import { Socket } from 'socket.io-client'

interface SocketContextType {
  socket: Socket | null
  isConnected: boolean
}

const SocketContext = createContext<SocketContextType>({
  socket: null,
  isConnected: false,
})

export function SocketProvider({
  children,
  userId,
  token,
}: {
  children: React.ReactNode
  userId: string
  token: string
}) {
  const [socket, setSocket] = useState<Socket | null>(null)
  const [isConnected, setIsConnected] = useState(false)

  useEffect(() => {
    if (userId && token) {
      const socketInstance = socketService.connect(userId, token)
      setSocket(socketInstance)

      socketInstance.on('connect', () => {
        setIsConnected(true)
      })

      socketInstance.on('disconnect', () => {
        setIsConnected(false)
      })

      return () => {
        socketService.disconnect()
      }
    }
  }, [userId, token])

  return (
    <SocketContext.Provider value={{ socket, isConnected }}>
      {children}
    </SocketContext.Provider>
  )
}

export function useSocket() {
  const context = useContext(SocketContext)
  if (!context) {
    throw new Error('useSocket must be used within SocketProvider')
  }
  return context
}
```

---

**Continue to Part 2 for WebRTC implementation...**

This covers the foundation! Next part will have:
- WebRTC peer connection setup
- Media stream handling
- Chat UI components
- Video call components

Should I continue with Part 2? 🚀