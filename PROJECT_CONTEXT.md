# Machtia Desktop - Project Context

## Overview
Machtia is a Duolingo-style educational app for young coffee farmers in low-resource areas. This desktop app (macOS) is the **lesson authoring tool** that enables non-technical users to create AI-powered lessons for the mobile app.

**Class Project**: Spanish-only functionality

## Architecture

### System Components
1. **Desktop App (macOS/Swift)**: Lesson creation tool
2. **Mobile App (iOS)**: Student-facing learning app with offline AI chat

### Content Pipeline
```
YouTube URL/Text Input (English or Spanish)
    ↓
Desktop App Processing:
    - Fetch transcript (if YouTube)
    - Translate to Spanish (if English source)
    - Chunk into logical segments (300-500 words)
    - Generate embeddings using Spanish embedding model
    - Store in SQLite vector database
    ↓
Export as .lessonpack file
    ↓
Import into iOS app (one-time large download ~2-4GB)
```

## Mobile App Specifications

### Constraints
- **Target Devices**: iPhone 11 and upwards
- **Internet**: Occasionally available for updates only
- **Operating Mode**: Fully offline AI conversations
- **App Size**: Large initial download (2-4GB) acceptable, small updates (<200MB)
- **Language**: Spanish only

### Technical Stack
- **LLM**: Llama 3.2 3B quantized (~2GB) or Phi-3 Mini via CoreML
- **Embedding Model**: Spanish sentence transformers (~100MB)
- **Storage**: SQLite with vector extensions
- **Content Database**: ~500MB-1GB

### Mobile App Architecture
```
Student asks question in Spanish
    ↓
Embed question using on-device embedding model
    ↓
Vector search retrieves top 3-5 relevant lesson chunks
    ↓
Chunks + question → Llama 3.2 prompt
    ↓
Llama generates contextual answer in Spanish
```

## Key Design Decisions

### Why RAG (Not Fine-tuning)?
- **No model retraining needed** per lesson topic
- Base LLM stays general-purpose, context is retrieved dynamically
- Easier content updates (just add chunks to vector DB)
- Smaller app updates (only content changes, not model weights)

### Why Translate in Desktop App?
- Keeps mobile app simpler and smaller (Spanish-only model)
- Better translation quality (can review/edit before export)
- Supports any source language → Spanish pipeline
- One-time processing cost vs. runtime translation overhead

### Update Strategy
- **App code updates**: 50-200MB (frequently)
- **Model updates**: 2-4GB (rare, only when upgrading base LLM)
- **Content updates**: Incremental lesson packs (only changed content)
- Use iOS on-demand resources for asset separation

## Desktop App Requirements

### User Experience (Non-technical users)
1. Paste YouTube URL or raw text
2. Click "Create Lesson"
3. Wait 10-30 seconds (processing indication)
4. Export/sync lesson pack to mobile apps

### Behind the Scenes
- Extract transcripts using `yt-dlp`
- Translate English → Spanish (DeepL API or local Opus-MT model)
- Auto-chunk with intelligent segmentation (paragraph boundaries, topic shifts)
- Generate embeddings with same model that mobile uses
- Store in SQLite database with vector extension
- Export as `.lessonpack` file (portable SQLite DB)

### Chunking Strategy
- Self-contained segments (complete thoughts)
- 300-500 words per chunk
- Slight overlap between chunks (last sentence = first sentence of next)
- Preserves context for better retrieval

## Content Sources
- YouTube videos (transcripts via API)
- Educational free-license text
- Manual text input

## Project Status
- **Current Phase**: Initial desktop app development
- **Platform**: macOS (Swift)
- **Goal**: Simple lesson authoring tool for educators

## Technical Notes
- Desktop and mobile share Swift ecosystem
- Same embedding model used in both apps (consistency critical)
- Vector similarity search uses cosine distance
- LLM doesn't "know" content - it reads retrieved chunks at runtime
