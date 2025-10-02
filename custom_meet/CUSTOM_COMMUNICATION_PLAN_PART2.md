# 🎥 Custom Chat & Video Meeting System - Implementation Plan (Part 2)

## 📋 Continuation from Part 1
**Previous:** Socket.io setup, WebSocket foundation, Client integration  
**Current:** WebRTC implementation, peer connections, media handling

---

# 🚀 PHASE 2: WEBRTC FOUNDATION (Week 2)

## Understanding WebRTC

### What is WebRTC?
WebRTC (Web Real-Time Communication) enables:
- **Peer-to-peer** audio/video/data communication
- **Browser-to-browser** without plugins
- **Low latency** real-time streaming
- **Encrypted** by default (DTLS-SRTP)

### WebRTC Architecture
```
┌──────────────┐                           ┌──────────────┐
│   Peer A     │                           │   Peer B     │
│              │                           │              │
│  getUserMedia│                           │  getUserMedia│
│      ↓       │                           │      ↓       │
│  MediaStream │                           │  MediaStream │
│      ↓       │                           │      ↓       │
│RTCPeerConnection ←─── Signaling ───────→ RTCPeerConnection│
│              │      (Socket.io)          │              │
│   ↓     ↓    │                           │   ↓     ↓    │
│  ICE  STUN   │                           │  ICE  STUN   │
│      ↓       │                           │      ↓       │
└──────┼───────┘                           └──────┼───────┘
       │                                          │
       └──────────── Direct P2P Stream ──────────┘
              (Audio/Video/Data Channels)
```

### Key Concepts
1. **getUserMedia:** Access camera/microphone
2. **RTCPeerConnection:** Manages peer connection
3. **ICE (Interactive Connectivity Establishment):** NAT traversal
4. **STUN Server:** Discovers public IP address
5. **TURN Server:** Relay server for restrictive networks
6. **SDP (Session Description Protocol):** Media capabilities exchange
7. **Signaling:** Exchange connection metadata (via Socket.io)

---

## Day 1-2: ICE Configuration & TURN/STUN Setup

### Step 2.1: ICE Server Configuration
```typescript
// lib/webrtc/config.ts
export const ICE_SERVERS: RTCConfiguration = {
  iceServers: [
    // Google's public STUN servers
    {
      urls: 'stun:stun.l.google.com:19302',
    },
    {
      urls: 'stun:stun1.l.google.com:19302',
    },
    // Custom TURN server (you'll set this up)
    {
      urls: process.env.NEXT_PUBLIC_TURN_URL || 'turn:your-turn-server.com:3478',
      username: process.env.NEXT_PUBLIC_TURN_USERNAME,
      credential: process.env.NEXT_PUBLIC_TURN_PASSWORD,
    },
  ],
  iceCandidatePoolSize: 10,
}

export const MEDIA_CONSTRAINTS = {
  video: {
    width: { ideal: 1280, max: 1920 },
    height: { ideal: 720, max: 1080 },
    frameRate: { ideal: 30, max: 60 },
    facingMode: 'user',
  },
  audio: {
    echoCancellation: true,
    noiseSuppression: true,
    autoGainControl: true,
  },
}

export const SCREEN_SHARE_CONSTRAINTS = {
  video: {
    cursor: 'always',
    displaySurface: 'monitor',
  },
  audio: false, // Set to true if you want system audio
}
```

### Step 2.2: TURN Server Setup (Coturn)
```bash
# On Ubuntu server (AWS EC2 / DigitalOcean)
# SSH into your server

# Install Coturn
sudo apt-get update
sudo apt-get install coturn

# Enable Coturn
sudo sed -i 's/#TURNSERVER_ENABLED=1/TURNSERVER_ENABLED=1/' /etc/default/coturn

# Configure Coturn
sudo nano /etc/turnserver.conf
```

```conf
# /etc/turnserver.conf

# Listening port
listening-port=3478

# External IP (your server's public IP)
external-ip=YOUR_SERVER_PUBLIC_IP

# Relay IP
relay-ip=YOUR_SERVER_PUBLIC_IP

# Realm
realm=capitalfusion.com

# Server name
server-name=turn.capitalfusion.com

# Credentials (username:password)
user=capitalfusion:YourSecurePassword123!

# Use fingerprint
fingerprint

# Use long-term credentials
lt-cred-mech

# Log file
log-file=/var/log/turnserver.log

# Verbose logging (for debugging)
verbose

# Allow only specific ports
min-port=49152
max-port=65535

# TLS/SSL certificates (for secure TURNS)
# cert=/etc/letsencrypt/live/turn.capitalfusion.com/cert.pem
# pkey=/etc/letsencrypt/live/turn.capitalfusion.com/privkey.pem
```

```bash
# Start Coturn
sudo systemctl start coturn
sudo systemctl enable coturn

# Check status
sudo systemctl status coturn

# Test TURN server
sudo turnutils_uclient -v -u capitalfusion -w YourSecurePassword123! YOUR_SERVER_PUBLIC_IP
```

### Step 2.3: Test TURN/STUN Connection
```typescript
// lib/webrtc/test-ice.ts
export async function testICEConnection() {
  const pc = new RTCPeerConnection(ICE_SERVERS)
  
  const candidates: RTCIceCandidate[] = []
  
  pc.onicecandidate = (event) => {
    if (event.candidate) {
      candidates.push(event.candidate)
      console.log('ICE Candidate:', event.candidate)
    } else {
      console.log('All ICE candidates gathered:', candidates)
      analyzeCandidates(candidates)
    }
  }
  
  // Create a dummy offer to trigger ICE gathering
  const offer = await pc.createOffer()
  await pc.setLocalDescription(offer)
  
  return new Promise((resolve) => {
    setTimeout(() => {
      pc.close()
      resolve(candidates)
    }, 5000)
  })
}

function analyzeCandidates(candidates: RTCIceCandidate[]) {
  const hostCandidates = candidates.filter((c) => c.type === 'host')
  const srflxCandidates = candidates.filter((c) => c.type === 'srflx')
  const relayCandidates = candidates.filter((c) => c.type === 'relay')
  
  console.log('Host candidates:', hostCandidates.length)
  console.log('STUN (srflx) candidates:', srflxCandidates.length)
  console.log('TURN (relay) candidates:', relayCandidates.length)
  
  if (relayCandidates.length === 0) {
    console.warn('⚠️ No TURN candidates found! TURN server may not be working.')
  } else {
    console.log('✅ TURN server is working correctly!')
  }
}
```

---

## Day 3-4: Media Stream Management

### Step 2.4: Media Stream Service
```typescript
// lib/webrtc/media.ts
import { MEDIA_CONSTRAINTS, SCREEN_SHARE_CONSTRAINTS } from './config'

class MediaService {
  private localStream: MediaStream | null = null
  private screenStream: MediaStream | null = null

  // Get user media (camera + microphone)
  async getUserMedia(
    constraints: MediaStreamConstraints = MEDIA_CONSTRAINTS
  ): Promise<MediaStream> {
    try {
      this.localStream = await navigator.mediaDevices.getUserMedia(constraints)
      console.log('Local stream acquired:', this.localStream.id)
      return this.localStream
    } catch (error) {
      console.error('Error accessing media devices:', error)
      throw this.handleMediaError(error)
    }
  }

  // Get screen share
  async getScreenShare(): Promise<MediaStream> {
    try {
      // @ts-ignore - getDisplayMedia is not in TypeScript types yet
      this.screenStream = await navigator.mediaDevices.getDisplayMedia(
        SCREEN_SHARE_CONSTRAINTS
      )
      
      // Listen for user stopping screen share via browser UI
      this.screenStream.getVideoTracks()[0].onended = () => {
        console.log('User stopped screen sharing')
        this.stopScreenShare()
      }
      
      return this.screenStream
    } catch (error) {
      console.error('Error accessing screen share:', error)
      throw error
    }
  }

  // Stop all tracks
  stopUserMedia() {
    if (this.localStream) {
      this.localStream.getTracks().forEach((track) => track.stop())
      this.localStream = null
      console.log('Local stream stopped')
    }
  }

  stopScreenShare() {
    if (this.screenStream) {
      this.screenStream.getTracks().forEach((track) => track.stop())
      this.screenStream = null
      console.log('Screen share stopped')
    }
  }

  // Toggle audio
  toggleAudio(enabled: boolean) {
    if (this.localStream) {
      this.localStream.getAudioTracks().forEach((track) => {
        track.enabled = enabled
      })
      console.log('Audio:', enabled ? 'enabled' : 'disabled')
    }
  }

  // Toggle video
  toggleVideo(enabled: boolean) {
    if (this.localStream) {
      this.localStream.getVideoTracks().forEach((track) => {
        track.enabled = enabled
      })
      console.log('Video:', enabled ? 'enabled' : 'disabled')
    }
  }

  // Check if audio is enabled
  isAudioEnabled(): boolean {
    if (!this.localStream) return false
    const audioTrack = this.localStream.getAudioTracks()[0]
    return audioTrack ? audioTrack.enabled : false
  }

  // Check if video is enabled
  isVideoEnabled(): boolean {
    if (!this.localStream) return false
    const videoTrack = this.localStream.getVideoTracks()[0]
    return videoTrack ? videoTrack.enabled : false
  }

  // Replace video track (switch camera)
  async switchCamera() {
    try {
      const constraints = {
        video: {
          ...MEDIA_CONSTRAINTS.video,
          facingMode:
            MEDIA_CONSTRAINTS.video.facingMode === 'user' ? 'environment' : 'user',
        },
        audio: false,
      }

      const newStream = await navigator.mediaDevices.getUserMedia(constraints)
      const newVideoTrack = newStream.getVideoTracks()[0]

      if (this.localStream) {
        const oldVideoTrack = this.localStream.getVideoTracks()[0]
        this.localStream.removeTrack(oldVideoTrack)
        oldVideoTrack.stop()
        this.localStream.addTrack(newVideoTrack)
      }

      return newVideoTrack
    } catch (error) {
      console.error('Error switching camera:', error)
      throw error
    }
  }

  // Get available devices
  async getDevices() {
    try {
      const devices = await navigator.mediaDevices.enumerateDevices()
      
      return {
        videoInputs: devices.filter((d) => d.kind === 'videoinput'),
        audioInputs: devices.filter((d) => d.kind === 'audioinput'),
        audioOutputs: devices.filter((d) => d.kind === 'audiooutput'),
      }
    } catch (error) {
      console.error('Error enumerating devices:', error)
      throw error
    }
  }

  // Change audio input device
  async changeAudioInput(deviceId: string) {
    try {
      const constraints = {
        audio: { deviceId: { exact: deviceId } },
        video: false,
      }

      const newStream = await navigator.mediaDevices.getUserMedia(constraints)
      const newAudioTrack = newStream.getAudioTracks()[0]

      if (this.localStream) {
        const oldAudioTrack = this.localStream.getAudioTracks()[0]
        this.localStream.removeTrack(oldAudioTrack)
        oldAudioTrack.stop()
        this.localStream.addTrack(newAudioTrack)
      }

      return newAudioTrack
    } catch (error) {
      console.error('Error changing audio input:', error)
      throw error
    }
  }

  // Change video input device
  async changeVideoInput(deviceId: string) {
    try {
      const constraints = {
        video: { deviceId: { exact: deviceId } },
        audio: false,
      }

      const newStream = await navigator.mediaDevices.getUserMedia(constraints)
      const newVideoTrack = newStream.getVideoTracks()[0]

      if (this.localStream) {
        const oldVideoTrack = this.localStream.getVideoTracks()[0]
        this.localStream.removeTrack(oldVideoTrack)
        oldVideoTrack.stop()
        this.localStream.addTrack(newVideoTrack)
      }

      return newVideoTrack
    } catch (error) {
      console.error('Error changing video input:', error)
      throw error
    }
  }

  // Get current streams
  getLocalStream() {
    return this.localStream
  }

  getScreenStream() {
    return this.screenStream
  }

  // Error handling
  private handleMediaError(error: any): Error {
    if (error.name === 'NotAllowedError') {
      return new Error('Camera/Microphone access denied. Please grant permissions.')
    } else if (error.name === 'NotFoundError') {
      return new Error('No camera or microphone found on this device.')
    } else if (error.name === 'NotReadableError') {
      return new Error('Camera/Microphone is already in use by another application.')
    } else if (error.name === 'OverconstrainedError') {
      return new Error('Camera/Microphone does not support the requested constraints.')
    } else {
      return new Error('Failed to access media devices: ' + error.message)
    }
  }

  // Cleanup
  cleanup() {
    this.stopUserMedia()
    this.stopScreenShare()
  }
}

// Export singleton
export const mediaService = new MediaService()
```

---

## Day 5-7: WebRTC Peer Connection

### Step 2.5: Peer Connection Manager (1-to-1 Calls)
```typescript
// lib/webrtc/peer.ts
import { ICE_SERVERS } from './config'
import { socketService } from '../socket/client'

export class PeerConnection {
  private peerConnection: RTCPeerConnection
  private peerId: string
  private localStream: MediaStream | null = null
  private remoteStream: MediaStream | null = null
  private onRemoteStreamCallback?: (stream: MediaStream) => void
  private onConnectionStateChangeCallback?: (state: RTCPeerConnectionState) => void

  constructor(peerId: string, localStream: MediaStream) {
    this.peerId = peerId
    this.localStream = localStream
    this.peerConnection = new RTCPeerConnection(ICE_SERVERS)
    
    this.setupPeerConnection()
  }

  private setupPeerConnection() {
    // Add local tracks to peer connection
    if (this.localStream) {
      this.localStream.getTracks().forEach((track) => {
        this.peerConnection.addTrack(track, this.localStream!)
      })
    }

    // Handle ICE candidates
    this.peerConnection.onicecandidate = (event) => {
      if (event.candidate) {
        console.log('Sending ICE candidate to', this.peerId)
        socketService.sendIceCandidate(this.peerId, event.candidate.toJSON())
      }
    }

    // Handle remote stream
    this.peerConnection.ontrack = (event) => {
      console.log('Received remote track from', this.peerId)
      
      if (!this.remoteStream) {
        this.remoteStream = new MediaStream()
        if (this.onRemoteStreamCallback) {
          this.onRemoteStreamCallback(this.remoteStream)
        }
      }
      
      this.remoteStream.addTrack(event.track)
    }

    // Handle connection state changes
    this.peerConnection.onconnectionstatechange = () => {
      console.log('Connection state:', this.peerConnection.connectionState)
      
      if (this.onConnectionStateChangeCallback) {
        this.onConnectionStateChangeCallback(this.peerConnection.connectionState)
      }

      // Handle disconnection
      if (
        this.peerConnection.connectionState === 'disconnected' ||
        this.peerConnection.connectionState === 'failed'
      ) {
        console.warn('Peer connection failed/disconnected')
        // Attempt reconnection or cleanup
      }
    }

    // Handle ICE connection state
    this.peerConnection.oniceconnectionstatechange = () => {
      console.log('ICE connection state:', this.peerConnection.iceConnectionState)
      
      if (this.peerConnection.iceConnectionState === 'failed') {
        // Restart ICE
        this.peerConnection.restartIce()
      }
    }

    // Handle signaling state
    this.peerConnection.onsignalingstatechange = () => {
      console.log('Signaling state:', this.peerConnection.signalingState)
    }
  }

  // Create offer (caller initiates)
  async createOffer(): Promise<RTCSessionDescriptionInit> {
    try {
      const offer = await this.peerConnection.createOffer({
        offerToReceiveAudio: true,
        offerToReceiveVideo: true,
      })
      
      await this.peerConnection.setLocalDescription(offer)
      console.log('Offer created for', this.peerId)
      
      return offer
    } catch (error) {
      console.error('Error creating offer:', error)
      throw error
    }
  }

  // Create answer (callee responds)
  async createAnswer(): Promise<RTCSessionDescriptionInit> {
    try {
      const answer = await this.peerConnection.createAnswer()
      await this.peerConnection.setLocalDescription(answer)
      console.log('Answer created for', this.peerId)
      
      return answer
    } catch (error) {
      console.error('Error creating answer:', error)
      throw error
    }
  }

  // Set remote offer
  async setRemoteOffer(offer: RTCSessionDescriptionInit) {
    try {
      await this.peerConnection.setRemoteDescription(
        new RTCSessionDescription(offer)
      )
      console.log('Remote offer set from', this.peerId)
    } catch (error) {
      console.error('Error setting remote offer:', error)
      throw error
    }
  }

  // Set remote answer
  async setRemoteAnswer(answer: RTCSessionDescriptionInit) {
    try {
      await this.peerConnection.setRemoteDescription(
        new RTCSessionDescription(answer)
      )
      console.log('Remote answer set from', this.peerId)
    } catch (error) {
      console.error('Error setting remote answer:', error)
      throw error
    }
  }

  // Add ICE candidate
  async addIceCandidate(candidate: RTCIceCandidateInit) {
    try {
      await this.peerConnection.addIceCandidate(new RTCIceCandidate(candidate))
      console.log('ICE candidate added from', this.peerId)
    } catch (error) {
      console.error('Error adding ICE candidate:', error)
      throw error
    }
  }

  // Replace track (for switching camera or screen share)
  async replaceTrack(
    oldTrack: MediaStreamTrack,
    newTrack: MediaStreamTrack
  ): Promise<void> {
    const sender = this.peerConnection
      .getSenders()
      .find((s) => s.track?.kind === oldTrack.kind)
    
    if (sender) {
      await sender.replaceTrack(newTrack)
      console.log('Track replaced:', oldTrack.kind)
    }
  }

  // Get connection stats
  async getStats(): Promise<RTCStatsReport> {
    return await this.peerConnection.getStats()
  }

  // Event handlers
  onRemoteStream(callback: (stream: MediaStream) => void) {
    this.onRemoteStreamCallback = callback
  }

  onConnectionStateChange(callback: (state: RTCPeerConnectionState) => void) {
    this.onConnectionStateChangeCallback = callback
  }

  // Get remote stream
  getRemoteStream(): MediaStream | null {
    return this.remoteStream
  }

  // Close connection
  close() {
    this.peerConnection.close()
    console.log('Peer connection closed for', this.peerId)
  }
}
```

### Step 2.6: Peer Manager (Manages Multiple Peers)
```typescript
// lib/webrtc/peer-manager.ts
import { PeerConnection } from './peer'
import { socketService } from '../socket/client'
import { mediaService } from './media'

class PeerManager {
  private peers: Map<string, PeerConnection> = new Map()
  private meetingId: string | null = null

  // Initialize meeting
  async initializeMeeting(meetingId: string) {
    this.meetingId = meetingId
    
    // Join meeting room via Socket.io
    socketService.joinMeeting(meetingId)
    
    // Setup signaling event listeners
    this.setupSignalingListeners()
    
    console.log('Joined meeting:', meetingId)
  }

  private setupSignalingListeners() {
    // Handle existing participants
    socketService.onExistingParticipants((participantIds: string[]) => {
      console.log('Existing participants:', participantIds)
      
      // Create offers for all existing participants
      participantIds.forEach((peerId) => {
        this.createPeerConnection(peerId, true) // true = initiator
      })
    })

    // Handle new participant joining
    socketService.onParticipantJoined((data: { peer_id: string }) => {
      console.log('New participant joined:', data.peer_id)
      // Don't create offer yet, wait for them to send offer to us
    })

    // Handle participant leaving
    socketService.onParticipantLeft((data: { peer_id: string }) => {
      console.log('Participant left:', data.peer_id)
      this.removePeerConnection(data.peer_id)
    })

    // Handle incoming offer
    socketService.onOffer(async (data: { from: string; offer: RTCSessionDescriptionInit }) => {
      console.log('Received offer from', data.from)
      
      // Create peer connection for this peer
      const peer = this.createPeerConnection(data.from, false) // false = not initiator
      
      // Set remote offer and create answer
      await peer.setRemoteOffer(data.offer)
      const answer = await peer.createAnswer()
      
      // Send answer back
      socketService.sendAnswer(data.from, answer)
    })

    // Handle incoming answer
    socketService.onAnswer(async (data: { from: string; answer: RTCSessionDescriptionInit }) => {
      console.log('Received answer from', data.from)
      
      const peer = this.peers.get(data.from)
      if (peer) {
        await peer.setRemoteAnswer(data.answer)
      }
    })

    // Handle incoming ICE candidate
    socketService.onIceCandidate(
      async (data: { from: string; candidate: RTCIceCandidateInit }) => {
        console.log('Received ICE candidate from', data.from)
        
        const peer = this.peers.get(data.from)
        if (peer) {
          await peer.addIceCandidate(data.candidate)
        }
      }
    )
  }

  private createPeerConnection(peerId: string, initiator: boolean): PeerConnection {
    // Check if peer already exists
    if (this.peers.has(peerId)) {
      return this.peers.get(peerId)!
    }

    // Get local stream
    const localStream = mediaService.getLocalStream()
    if (!localStream) {
      throw new Error('No local stream available')
    }

    // Create peer connection
    const peer = new PeerConnection(peerId, localStream)
    
    // Handle remote stream
    peer.onRemoteStream((remoteStream) => {
      console.log('Remote stream received from', peerId)
      // Emit event to UI to display remote stream
      window.dispatchEvent(
        new CustomEvent('remote-stream-added', {
          detail: { peerId, stream: remoteStream },
        })
      )
    })

    // Handle connection state changes
    peer.onConnectionStateChange((state) => {
      if (state === 'failed' || state === 'disconnected') {
        this.removePeerConnection(peerId)
      }
    })

    this.peers.set(peerId, peer)

    // If initiator, create and send offer
    if (initiator) {
      peer.createOffer().then((offer) => {
        socketService.sendOffer(peerId, offer)
      })
    }

    return peer
  }

  private removePeerConnection(peerId: string) {
    const peer = this.peers.get(peerId)
    if (peer) {
      peer.close()
      this.peers.delete(peerId)
      
      // Emit event to UI to remove video tile
      window.dispatchEvent(
        new CustomEvent('remote-stream-removed', {
          detail: { peerId },
        })
      )
    }
  }

  // Get all peers
  getPeers(): Map<string, PeerConnection> {
    return this.peers
  }

  // Leave meeting
  leaveMeeting() {
    if (this.meetingId) {
      socketService.leaveMeeting(this.meetingId)
      
      // Close all peer connections
      this.peers.forEach((peer) => peer.close())
      this.peers.clear()
      
      this.meetingId = null
      console.log('Left meeting')
    }
  }

  // Replace video track for all peers (switch camera or screen share)
  async replaceVideoTrack(newTrack: MediaStreamTrack) {
    const localStream = mediaService.getLocalStream()
    if (!localStream) return

    const oldTrack = localStream.getVideoTracks()[0]
    
    // Replace in all peer connections
    const promises = Array.from(this.peers.values()).map((peer) =>
      peer.replaceTrack(oldTrack, newTrack)
    )
    
    await Promise.all(promises)
    
    // Update local stream
    localStream.removeTrack(oldTrack)
    oldTrack.stop()
    localStream.addTrack(newTrack)
  }
}

// Export singleton
export const peerManager = new PeerManager()
```

---

**Continue to Part 3 for UI components and chat implementation...**

This covers WebRTC foundation! Next part will have:
- Video call UI components
- Chat UI components
- Screen sharing
- Recording

Ready for Part 3? 🎬