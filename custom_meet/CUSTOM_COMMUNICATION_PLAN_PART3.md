# 🎥 Custom Chat & Video Meeting System - Implementation Plan (Part 3)

## 📋 Continuation from Part 2
**Previous:** WebRTC foundation, peer connections, media handling  
**Current:** UI components, chat implementation, screen sharing

---

# 🚀 PHASE 3: UI COMPONENTS & CHAT (Week 3-4)

## Day 1-3: Chat UI Implementation

### Step 3.1: Chat Database Schema (Supabase)
```sql
-- Create chat_rooms table
CREATE TABLE chat_rooms (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('direct', 'group', 'pitch_discussion')),
  members TEXT[] NOT NULL,
  created_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  last_message_at TIMESTAMPTZ
);

-- Create chat_messages table
CREATE TABLE chat_messages (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  room_id UUID REFERENCES chat_rooms(id) ON DELETE CASCADE,
  sender_id UUID REFERENCES auth.users(id),
  sender_name TEXT NOT NULL,
  sender_avatar TEXT,
  content TEXT NOT NULL,
  message_type TEXT NOT NULL CHECK (message_type IN ('text', 'image', 'file', 'system')),
  file_url TEXT,
  file_name TEXT,
  file_size INTEGER,
  read_by TEXT[] DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  edited_at TIMESTAMPTZ,
  deleted_at TIMESTAMPTZ
);

-- Create indexes for performance
CREATE INDEX idx_chat_messages_room_id ON chat_messages(room_id);
CREATE INDEX idx_chat_messages_created_at ON chat_messages(created_at DESC);
CREATE INDEX idx_chat_rooms_members ON chat_rooms USING GIN(members);

-- Enable Row Level Security
ALTER TABLE chat_rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages ENABLE ROW LEVEL SECURITY;

-- RLS Policies for chat_rooms
CREATE POLICY "Users can view rooms they are members of"
  ON chat_rooms FOR SELECT
  USING (auth.uid()::TEXT = ANY(members));

CREATE POLICY "Users can create rooms"
  ON chat_rooms FOR INSERT
  WITH CHECK (auth.uid()::TEXT = ANY(members));

-- RLS Policies for chat_messages
CREATE POLICY "Users can view messages in their rooms"
  ON chat_messages FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM chat_rooms
      WHERE chat_rooms.id = chat_messages.room_id
      AND auth.uid()::TEXT = ANY(chat_rooms.members)
    )
  );

CREATE POLICY "Users can send messages to their rooms"
  ON chat_messages FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM chat_rooms
      WHERE chat_rooms.id = chat_messages.room_id
      AND auth.uid()::TEXT = ANY(chat_rooms.members)
    )
  );
```

### Step 3.2: Chat Service (API Layer)
```typescript
// lib/chat/chat-service.ts
import { createClient } from '@supabase/supabase-js'
import { ChatMessage, ChatRoom } from '@/types/chat'

const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
)

export class ChatService {
  // Create a new chat room
  async createRoom(
    name: string,
    type: 'direct' | 'group' | 'pitch_discussion',
    members: string[],
    createdBy: string
  ): Promise<ChatRoom> {
    const { data, error } = await supabase
      .from('chat_rooms')
      .insert({
        name,
        type,
        members,
        created_by: createdBy,
      })
      .select()
      .single()

    if (error) throw error
    return data
  }

  // Get user's chat rooms
  async getUserRooms(userId: string): Promise<ChatRoom[]> {
    const { data, error } = await supabase
      .from('chat_rooms')
      .select(
        `
        *,
        last_message:chat_messages(*)
      `
      )
      .contains('members', [userId])
      .order('last_message_at', { ascending: false, nullsFirst: false })

    if (error) throw error
    return data || []
  }

  // Get room messages (paginated)
  async getRoomMessages(
    roomId: string,
    limit = 50,
    before?: string
  ): Promise<ChatMessage[]> {
    let query = supabase
      .from('chat_messages')
      .select('*')
      .eq('room_id', roomId)
      .is('deleted_at', null)
      .order('created_at', { ascending: false })
      .limit(limit)

    if (before) {
      query = query.lt('created_at', before)
    }

    const { data, error } = await query

    if (error) throw error
    return (data || []).reverse() // Reverse to show oldest first
  }

  // Save message to database
  async saveMessage(message: {
    room_id: string
    sender_id: string
    sender_name: string
    sender_avatar?: string
    content: string
    message_type: string
    file_url?: string
    file_name?: string
    file_size?: number
  }): Promise<ChatMessage> {
    const { data, error } = await supabase
      .from('chat_messages')
      .insert(message)
      .select()
      .single()

    if (error) throw error

    // Update room's last_message_at
    await supabase
      .from('chat_rooms')
      .update({ last_message_at: new Date().toISOString() })
      .eq('id', message.room_id)

    return data
  }

  // Mark messages as read
  async markMessagesAsRead(roomId: string, userId: string) {
    const { error } = await supabase.rpc('mark_messages_read', {
      p_room_id: roomId,
      p_user_id: userId,
    })

    if (error) throw error
  }

  // Search messages
  async searchMessages(roomId: string, query: string): Promise<ChatMessage[]> {
    const { data, error } = await supabase
      .from('chat_messages')
      .select('*')
      .eq('room_id', roomId)
      .textSearch('content', query)
      .order('created_at', { ascending: false })
      .limit(20)

    if (error) throw error
    return data || []
  }

  // Delete message
  async deleteMessage(messageId: string) {
    const { error } = await supabase
      .from('chat_messages')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', messageId)

    if (error) throw error
  }

  // Edit message
  async editMessage(messageId: string, newContent: string) {
    const { error } = await supabase
      .from('chat_messages')
      .update({
        content: newContent,
        edited_at: new Date().toISOString(),
      })
      .eq('id', messageId)

    if (error) throw error
  }

  // Upload file
  async uploadFile(file: File, roomId: string): Promise<string> {
    const fileName = `${roomId}/${Date.now()}-${file.name}`

    const { error } = await supabase.storage
      .from('chat-files')
      .upload(fileName, file)

    if (error) throw error

    const { data } = supabase.storage.from('chat-files').getPublicUrl(fileName)

    return data.publicUrl
  }
}

export const chatService = new ChatService()
```

### Step 3.3: Chat Window Component
```typescript
// components/chat/ChatWindow.tsx
'use client'

import { useEffect, useState, useRef } from 'react'
import { socketService } from '@/lib/socket/client'
import { chatService } from '@/lib/chat/chat-service'
import { ChatMessage } from '@/types/chat'
import { MessageList } from './MessageList'
import { MessageInput } from './MessageInput'
import { UserList } from './UserList'

interface ChatWindowProps {
  roomId: string
  userId: string
  userName: string
}

export function ChatWindow({ roomId, userId, userName }: ChatWindowProps) {
  const [messages, setMessages] = useState<ChatMessage[]>([])
  const [loading, setLoading] = useState(true)
  const [typingUsers, setTypingUsers] = useState<string[]>([])
  const messagesEndRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    // Join room
    socketService.joinRoom(roomId)

    // Load initial messages
    loadMessages()

    // Setup event listeners
    socketService.onNewMessage(handleNewMessage)
    socketService.onUserTyping(handleUserTyping)
    socketService.onUserStoppedTyping(handleUserStoppedTyping)

    return () => {
      socketService.leaveRoom(roomId)
    }
  }, [roomId])

  const loadMessages = async () => {
    try {
      setLoading(true)
      const data = await chatService.getRoomMessages(roomId)
      setMessages(data)
      scrollToBottom()
    } catch (error) {
      console.error('Failed to load messages:', error)
    } finally {
      setLoading(false)
    }
  }

  const handleNewMessage = (message: ChatMessage) => {
    if (message.room_id === roomId) {
      setMessages((prev) => [...prev, message])
      scrollToBottom()

      // Mark as read if not sent by current user
      if (message.sender_id !== userId) {
        chatService.markMessagesAsRead(roomId, userId)
      }
    }
  }

  const handleUserTyping = (data: { user_id: string; user_name: string }) => {
    if (data.user_id !== userId) {
      setTypingUsers((prev) => [...prev, data.user_name])
    }
  }

  const handleUserStoppedTyping = (data: { user_id: string; user_name: string }) => {
    setTypingUsers((prev) => prev.filter((name) => name !== data.user_name))
  }

  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' })
  }

  const handleSendMessage = (content: string) => {
    socketService.sendMessage(roomId, content, 'text')
  }

  const handleTyping = (isTyping: boolean) => {
    if (isTyping) {
      socketService.startTyping(roomId)
    } else {
      socketService.stopTyping(roomId)
    }
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center h-full">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600"></div>
      </div>
    )
  }

  return (
    <div className="flex flex-col h-full bg-white">
      {/* Header */}
      <div className="flex items-center justify-between px-6 py-4 border-b">
        <div>
          <h2 className="text-xl font-semibold">Chat Room</h2>
          <p className="text-sm text-gray-500">
            {typingUsers.length > 0 && (
              <span className="text-blue-600">
                {typingUsers.join(', ')} {typingUsers.length === 1 ? 'is' : 'are'} typing...
              </span>
            )}
          </p>
        </div>
        <UserList roomId={roomId} />
      </div>

      {/* Messages */}
      <div className="flex-1 overflow-y-auto px-6 py-4">
        <MessageList messages={messages} currentUserId={userId} />
        <div ref={messagesEndRef} />
      </div>

      {/* Input */}
      <div className="border-t p-4">
        <MessageInput
          onSend={handleSendMessage}
          onTyping={handleTyping}
          roomId={roomId}
        />
      </div>
    </div>
  )
}
```

### Step 3.4: Message List Component
```typescript
// components/chat/MessageList.tsx
'use client'

import { ChatMessage } from '@/types/chat'
import { formatDistanceToNow } from 'date-fns'
import Image from 'next/image'

interface MessageListProps {
  messages: ChatMessage[]
  currentUserId: string
}

export function MessageList({ messages, currentUserId }: MessageListProps) {
  return (
    <div className="space-y-4">
      {messages.map((message) => {
        const isOwn = message.sender_id === currentUserId
        
        return (
          <div
            key={message.id}
            className={`flex items-start gap-3 ${
              isOwn ? 'flex-row-reverse' : 'flex-row'
            }`}
          >
            {/* Avatar */}
            <div className="flex-shrink-0">
              {message.sender_avatar ? (
                <Image
                  src={message.sender_avatar}
                  alt={message.sender_name}
                  width={40}
                  height={40}
                  className="rounded-full"
                />
              ) : (
                <div className="w-10 h-10 rounded-full bg-blue-600 flex items-center justify-center text-white font-semibold">
                  {message.sender_name.charAt(0).toUpperCase()}
                </div>
              )}
            </div>

            {/* Message content */}
            <div className={`flex-1 ${isOwn ? 'text-right' : 'text-left'}`}>
              <div className="flex items-center gap-2 mb-1">
                <span className="font-semibold text-sm">{message.sender_name}</span>
                <span className="text-xs text-gray-500">
                  {formatDistanceToNow(new Date(message.created_at), {
                    addSuffix: true,
                  })}
                </span>
                {message.edited_at && (
                  <span className="text-xs text-gray-400">(edited)</span>
                )}
              </div>

              <div
                className={`inline-block max-w-lg rounded-lg px-4 py-2 ${
                  isOwn
                    ? 'bg-blue-600 text-white'
                    : 'bg-gray-100 text-gray-900'
                }`}
              >
                {message.message_type === 'text' && (
                  <p className="whitespace-pre-wrap break-words">
                    {message.content}
                  </p>
                )}

                {message.message_type === 'image' && (
                  <div>
                    <Image
                      src={message.file_url!}
                      alt="Shared image"
                      width={400}
                      height={300}
                      className="rounded"
                    />
                    {message.content && (
                      <p className="mt-2 whitespace-pre-wrap">{message.content}</p>
                    )}
                  </div>
                )}

                {message.message_type === 'file' && (
                  <a
                    href={message.file_url!}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="flex items-center gap-2 hover:underline"
                  >
                    <svg
                      className="w-5 h-5"
                      fill="none"
                      stroke="currentColor"
                      viewBox="0 0 24 24"
                    >
                      <path
                        strokeLinecap="round"
                        strokeLinejoin="round"
                        strokeWidth={2}
                        d="M12 10v6m0 0l-3-3m3 3l3-3m2 8H7a2 2 0 01-2-2V5a2 2 0 012-2h5.586a1 1 0 01.707.293l5.414 5.414a1 1 0 01.293.707V19a2 2 0 01-2 2z"
                      />
                    </svg>
                    <div>
                      <div className="font-semibold">{message.file_name}</div>
                      <div className="text-xs opacity-75">
                        {(message.file_size! / 1024).toFixed(1)} KB
                      </div>
                    </div>
                  </a>
                )}

                {message.message_type === 'system' && (
                  <p className="text-center text-sm italic opacity-75">
                    {message.content}
                  </p>
                )}
              </div>
            </div>
          </div>
        )
      })}
    </div>
  )
}
```

### Step 3.5: Message Input Component
```typescript
// components/chat/MessageInput.tsx
'use client'

import { useState, useRef, useEffect } from 'react'
import { chatService } from '@/lib/chat/chat-service'

interface MessageInputProps {
  onSend: (content: string) => void
  onTyping: (isTyping: boolean) => void
  roomId: string
}

export function MessageInput({ onSend, onTyping, roomId }: MessageInputProps) {
  const [message, setMessage] = useState('')
  const [uploading, setUploading] = useState(false)
  const typingTimeoutRef = useRef<NodeJS.Timeout>()
  const fileInputRef = useRef<HTMLInputElement>(null)

  useEffect(() => {
    return () => {
      if (typingTimeoutRef.current) {
        clearTimeout(typingTimeoutRef.current)
      }
    }
  }, [])

  const handleChange = (e: React.ChangeEvent<HTMLTextAreaElement>) => {
    setMessage(e.target.value)

    // Trigger typing indicator
    onTyping(true)

    // Clear previous timeout
    if (typingTimeoutRef.current) {
      clearTimeout(typingTimeoutRef.current)
    }

    // Stop typing after 2 seconds of no input
    typingTimeoutRef.current = setTimeout(() => {
      onTyping(false)
    }, 2000)
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault()

    if (message.trim()) {
      onSend(message.trim())
      setMessage('')
      onTyping(false)

      if (typingTimeoutRef.current) {
        clearTimeout(typingTimeoutRef.current)
      }
    }
  }

  const handleKeyDown = (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault()
      handleSubmit(e)
    }
  }

  const handleFileSelect = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    if (!file) return

    try {
      setUploading(true)

      // Upload file
      const fileUrl = await chatService.uploadFile(file, roomId)

      // Send message with file
      const messageType = file.type.startsWith('image/') ? 'image' : 'file'
      onSend(JSON.stringify({
        type: messageType,
        url: fileUrl,
        name: file.name,
        size: file.size,
      }))

    } catch (error) {
      console.error('File upload failed:', error)
      alert('Failed to upload file')
    } finally {
      setUploading(false)
      if (fileInputRef.current) {
        fileInputRef.current.value = ''
      }
    }
  }

  return (
    <form onSubmit={handleSubmit} className="flex items-end gap-2">
      {/* File upload */}
      <input
        ref={fileInputRef}
        type="file"
        onChange={handleFileSelect}
        className="hidden"
        accept="image/*,.pdf,.doc,.docx,.xls,.xlsx"
      />
      
      <button
        type="button"
        onClick={() => fileInputRef.current?.click()}
        disabled={uploading}
        className="p-3 text-gray-500 hover:text-gray-700 hover:bg-gray-100 rounded-lg transition"
      >
        <svg
          className="w-6 h-6"
          fill="none"
          stroke="currentColor"
          viewBox="0 0 24 24"
        >
          <path
            strokeLinecap="round"
            strokeLinejoin="round"
            strokeWidth={2}
            d="M15.172 7l-6.586 6.586a2 2 0 102.828 2.828l6.414-6.586a4 4 0 00-5.656-5.656l-6.415 6.585a6 6 0 108.486 8.486L20.5 13"
          />
        </svg>
      </button>

      {/* Text input */}
      <textarea
        value={message}
        onChange={handleChange}
        onKeyDown={handleKeyDown}
        placeholder="Type a message... (Shift+Enter for new line)"
        className="flex-1 px-4 py-3 border border-gray-300 rounded-lg focus:outline-none focus:ring-2 focus:ring-blue-600 resize-none"
        rows={1}
        style={{ minHeight: '48px', maxHeight: '120px' }}
      />

      {/* Send button */}
      <button
        type="submit"
        disabled={!message.trim() || uploading}
        className="p-3 bg-blue-600 text-white rounded-lg hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed transition"
      >
        {uploading ? (
          <div className="animate-spin rounded-full h-6 w-6 border-b-2 border-white"></div>
        ) : (
          <svg
            className="w-6 h-6"
            fill="none"
            stroke="currentColor"
            viewBox="0 0 24 24"
          >
            <path
              strokeLinecap="round"
              strokeLinejoin="round"
              strokeWidth={2}
              d="M12 19l9 2-9-18-9 18 9-2zm0 0v-8"
            />
          </svg>
        )}
      </button>
    </form>
  )
}
```

---

## Day 4-7: Video Meeting UI Components

### Step 3.6: Video Call Page
```typescript
// app/(meeting)/meet/[meetId]/page.tsx
'use client'

import { useEffect, useState } from 'react'
import { useParams, useRouter } from 'next/navigation'
import { VideoCall } from '@/components/video/VideoCall'
import { socketService } from '@/lib/socket/client'
import { mediaService } from '@/lib/webrtc/media'
import { peerManager } from '@/lib/webrtc/peer-manager'

export default function MeetingPage() {
  const params = useParams()
  const router = useRouter()
  const meetId = params.meetId as string

  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [localStream, setLocalStream] = useState<MediaStream | null>(null)

  useEffect(() => {
    initializeMeeting()

    return () => {
      cleanup()
    }
  }, [meetId])

  const initializeMeeting = async () => {
    try {
      setLoading(true)

      // Get user media
      const stream = await mediaService.getUserMedia()
      setLocalStream(stream)

      // Initialize peer manager
      await peerManager.initializeMeeting(meetId)

      setLoading(false)
    } catch (err: any) {
      console.error('Failed to initialize meeting:', err)
      setError(err.message || 'Failed to access camera/microphone')
      setLoading(false)
    }
  }

  const cleanup = () => {
    peerManager.leaveMeeting()
    mediaService.cleanup()
  }

  const handleLeaveMeeting = () => {
    cleanup()
    router.push('/dashboard')
  }

  if (loading) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-900">
        <div className="text-center">
          <div className="animate-spin rounded-full h-16 w-16 border-b-2 border-white mx-auto mb-4"></div>
          <p className="text-white text-lg">Joining meeting...</p>
        </div>
      </div>
    )
  }

  if (error) {
    return (
      <div className="flex items-center justify-center h-screen bg-gray-900">
        <div className="text-center max-w-md">
          <div className="text-red-500 text-6xl mb-4">⚠️</div>
          <h2 className="text-white text-2xl font-bold mb-2">Failed to Join</h2>
          <p className="text-gray-300 mb-6">{error}</p>
          <button
            onClick={() => router.push('/dashboard')}
            className="px-6 py-3 bg-blue-600 text-white rounded-lg hover:bg-blue-700"
          >
            Go Back
          </button>
        </div>
      </div>
    )
  }

  return (
    <VideoCall
      meetingId={meetId}
      localStream={localStream!}
      onLeave={handleLeaveMeeting}
    />
  )
}
```

### Step 3.7: Video Call Component
```typescript
// components/video/VideoCall.tsx
'use client'

import { useEffect, useState } from 'react'
import { VideoTile } from './VideoTile'
import { ControlBar } from './ControlBar'
import { ScreenShare } from './ScreenShare'
import { mediaService } from '@/lib/webrtc/media'
import { peerManager } from '@/lib/webrtc/peer-manager'

interface Participant {
  peerId: string
  stream: MediaStream
  audioEnabled: boolean
  videoEnabled: boolean
  isScreenSharing: boolean
}

interface VideoCallProps {
  meetingId: string
  localStream: MediaStream
  onLeave: () => void
}

export function VideoCall({ meetingId, localStream, onLeave }: VideoCallProps) {
  const [participants, setParticipants] = useState<Map<string, Participant>>(
    new Map()
  )
  const [audioEnabled, setAudioEnabled] = useState(true)
  const [videoEnabled, setVideoEnabled] = useState(true)
  const [isScreenSharing, setIsScreenSharing] = useState(false)
  const [screenStream, setScreenStream] = useState<MediaStream | null>(null)
  const [layout, setLayout] = useState<'grid' | 'spotlight'>('grid')

  useEffect(() => {
    // Listen for remote streams
    const handleRemoteStreamAdded = (event: any) => {
      const { peerId, stream } = event.detail
      
      setParticipants((prev) => {
        const updated = new Map(prev)
        updated.set(peerId, {
          peerId,
          stream,
          audioEnabled: true,
          videoEnabled: true,
          isScreenSharing: false,
        })
        return updated
      })
    }

    const handleRemoteStreamRemoved = (event: any) => {
      const { peerId } = event.detail
      
      setParticipants((prev) => {
        const updated = new Map(prev)
        updated.delete(peerId)
        return updated
      })
    }

    window.addEventListener('remote-stream-added', handleRemoteStreamAdded)
    window.addEventListener('remote-stream-removed', handleRemoteStreamRemoved)

    return () => {
      window.removeEventListener('remote-stream-added', handleRemoteStreamAdded)
      window.removeEventListener('remote-stream-removed', handleRemoteStreamRemoved)
    }
  }, [])

  const toggleAudio = () => {
    const newState = !audioEnabled
    mediaService.toggleAudio(newState)
    setAudioEnabled(newState)
  }

  const toggleVideo = () => {
    const newState = !videoEnabled
    mediaService.toggleVideo(newState)
    setVideoEnabled(newState)
  }

  const toggleScreenShare = async () => {
    if (isScreenSharing) {
      // Stop screen share
      mediaService.stopScreenShare()
      setScreenStream(null)
      setIsScreenSharing(false)
      
      // Switch back to camera
      const cameraStream = mediaService.getLocalStream()
      if (cameraStream) {
        const videoTrack = cameraStream.getVideoTracks()[0]
        await peerManager.replaceVideoTrack(videoTrack)
      }
    } else {
      // Start screen share
      try {
        const stream = await mediaService.getScreenShare()
        setScreenStream(stream)
        setIsScreenSharing(true)
        
        // Replace video track for all peers
        const screenTrack = stream.getVideoTracks()[0]
        await peerManager.replaceVideoTrack(screenTrack)
        
        // Listen for user stopping via browser UI
        screenTrack.onended = () => {
          toggleScreenShare()
        }
      } catch (error) {
        console.error('Failed to start screen share:', error)
      }
    }
  }

  const getGridLayout = () => {
    const totalParticipants = participants.size + 1 // +1 for local
    
    if (totalParticipants === 1) return 'grid-cols-1'
    if (totalParticipants === 2) return 'grid-cols-2'
    if (totalParticipants <= 4) return 'grid-cols-2'
    if (totalParticipants <= 9) return 'grid-cols-3'
    return 'grid-cols-4'
  }

  return (
    <div className="h-screen bg-gray-900 flex flex-col">
      {/* Video grid */}
      <div className="flex-1 p-4 overflow-auto">
        <div className={`grid ${getGridLayout()} gap-4 h-full`}>
          {/* Local video */}
          <VideoTile
            stream={isScreenSharing ? screenStream! : localStream}
            isLocal={true}
            isMuted={!audioEnabled}
            isVideoOff={!videoEnabled}
            label="You"
          />

          {/* Remote videos */}
          {Array.from(participants.values()).map((participant) => (
            <VideoTile
              key={participant.peerId}
              stream={participant.stream}
              isLocal={false}
              isMuted={!participant.audioEnabled}
              isVideoOff={!participant.videoEnabled}
              label={`Participant ${participant.peerId.slice(0, 6)}`}
            />
          ))}
        </div>
      </div>

      {/* Control bar */}
      <ControlBar
        audioEnabled={audioEnabled}
        videoEnabled={videoEnabled}
        isScreenSharing={isScreenSharing}
        onToggleAudio={toggleAudio}
        onToggleVideo={toggleVideo}
        onToggleScreenShare={toggleScreenShare}
        onLeave={onLeave}
        participantCount={participants.size + 1}
      />
    </div>
  )
}
```

**Continue to Part 4 for remaining components and advanced features...**

Next part covers:
- Video tile component
- Control bar
- Screen sharing UI
- Recording
- Testing

Ready for Part 4? 🎬