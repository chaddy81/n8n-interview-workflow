# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CEO Interview Agent - an n8n workflow automation that conducts daily Slack interviews with a CEO, asks follow-up questions using Claude, and saves structured ideas to Notion.

## Architecture

```
Schedule/Manual Trigger → Slack DM "Any ideas?" → CEO responds
                                                       ↓
                              "No" → Exit | Idea → Follow-up loop (max 5 questions)
                                                       ↓
                                              Save to Notion → Confirm
```

**Components:**
- **n8n workflows** (`workflows/`) - Three JSON workflow files that handle interview lifecycle
- **PostgreSQL** - Session state management with `interview_sessions` and `interview_qa_pairs` tables
- **Qdrant** - Vector storage (available but not actively used in current workflows)

**Workflow files:**
- `ceo_interview_initiator.json` - Triggers daily at 9 AM, sends initial Slack DM
- `ceo_interview_handler.json` - Handles responses, Claude follow-ups, Notion saving
- `ceo_interview_cleanup.json` - Runs every 6 hours to timeout stale sessions

## Commands

```bash
# Start all services
docker-compose up -d

# Start only PostgreSQL (for schema work)
docker-compose up -d postgres

# Run schema migration
docker-compose exec postgres psql -U n8n -d n8n -f /docker-entrypoint-initdb.d/001_interview_sessions.sql

# Connect to PostgreSQL directly
docker-compose exec postgres psql -U n8n -d n8n

# View logs
docker-compose logs -f n8n
docker-compose logs -f postgres

# Trigger interview manually
curl -X POST http://localhost:5678/webhook/start-ceo-interview

# Stop services
docker-compose down
```

## Configuration

Environment variables in `.env` (see `.env.sample`):
- `CEO_SLACK_USER_ID` - Slack user ID of the CEO
- `SLACK_BOT_TOKEN` - Bot OAuth token (`xoxb-...`)
- `SLACK_SIGNING_SECRET` - Signing secret for webhooks
- `NOTION_API_KEY` - Internal integration token
- `NOTION_IDEAS_DATABASE_ID` - Target database for ideas
- `ANTHROPIC_API_KEY` - Claude API access

n8n accessible at http://localhost:5678 (admin/admin)

## Database Schema

Two tables in PostgreSQL:
- `interview_sessions` - Tracks session state, conversation history (JSONB), question count
- `interview_qa_pairs` - Individual question/answer pairs linked to sessions

Session statuses: `pending`, `awaiting_initial`, `active`, `awaiting_answer`, `completed`, `cancelled`, `timeout`

## Workflow Modification

n8n workflows are JSON files. To modify:
1. Edit in n8n UI (http://localhost:5678)
2. Export updated workflow to `workflows/` directory
3. Re-import after `docker-compose down && docker-compose up -d` if needed

The n8n container mounts workflows read-only; persistent workflow storage is in the `n8n_data` volume.
