# CEO Idea Interview Agent - Setup Guide

This guide walks through setting up the CEO Interview Agent that conducts daily Slack interviews and saves ideas to Notion.

## Architecture Overview

```
Schedule/Manual Trigger → Send DM "Any ideas?"
                              ↓
                     CEO responds in Slack
                              ↓
          ┌─────── "No" → Exit gracefully
          │
          └─────── Shares idea → Loop (up to 5 questions):
                                   1. Claude generates follow-up question
                                   2. Send question via Slack
                                   3. Wait for answer
                                   4. Store Q&A
                                   5. Check if complete
                                          ↓
                                 Save to Notion + confirm
```

## Prerequisites

- Docker and Docker Compose
- Slack workspace with admin access
- Notion workspace
- Anthropic API key

## Setup Steps

### 1. Create Slack App

1. Go to [api.slack.com/apps](https://api.slack.com/apps) and click "Create New App"
2. Choose "From scratch" and name it "CEO Interview Bot"
3. Add Bot Token Scopes under OAuth & Permissions:
   - `chat:write` - Send messages
   - `im:write` - Send direct messages
   - `im:read` - View DM metadata
   - `im:history` - View DM message history
   - `users:read` - View user info
4. Enable Events under Event Subscriptions:
   - Request URL will be: `https://your-domain.com/webhook/slack-events` (or use n8n's Slack trigger)
   - Subscribe to bot event: `message.im`
5. Install to workspace
6. Copy:
   - **Bot User OAuth Token** (`xoxb-...`) → `SLACK_BOT_TOKEN`
   - **Signing Secret** (Basic Information page) → `SLACK_SIGNING_SECRET`
7. Find CEO's User ID:
   - Open their Slack profile
   - Click "..." → "Copy member ID" → `CEO_SLACK_USER_ID`

### 2. Create Notion Database

1. Go to [notion.so/my-integrations](https://notion.so/my-integrations) and create a new integration
2. Name it "CEO Ideas Bot" and copy the **Internal Integration Token** → `NOTION_API_KEY`
3. Create a new database in Notion called "CEO Ideas" with these properties:

| Property | Type | Options |
|----------|------|---------|
| Title | Title | (default) |
| Status | Select | New, In Review, Approved, In Progress, Completed |
| Date Captured | Date | - |
| Summary | Rich Text | - |
| Source | Select | CEO Interview |
| Priority | Select | High, Medium, Low |
| Tags | Multi-select | (add as needed) |

4. Share the database with your integration (click "..." → "Add connections" → select your integration)
5. Copy the **Database ID** from the URL:
   - URL: `https://notion.so/yourworkspace/abc123def456...`
   - Database ID: `abc123def456...` → `NOTION_IDEAS_DATABASE_ID`

### 3. Get Anthropic API Key

1. Go to [console.anthropic.com](https://console.anthropic.com)
2. Create an API key → `ANTHROPIC_API_KEY`

### 4. Configure Environment

```bash
# Copy the sample environment file
cp .env.sample .env

# Edit .env with your values
nano .env
```

### 5. Initialize Database Schema

```bash
# Start PostgreSQL
docker-compose up -d postgres

# Wait for it to be ready
sleep 5

# Run the schema migration
docker-compose exec postgres psql -U n8n -d n8n -f /docker-entrypoint-initdb.d/001_interview_sessions.sql
```

Or manually connect and run the SQL:
```bash
docker-compose exec postgres psql -U n8n -d n8n
```
Then paste the contents of `sql/001_interview_sessions.sql`.

### 6. Start n8n

```bash
docker-compose up -d
```

Access n8n at http://localhost:5678 (admin/admin)

### 7. Import Workflows

1. In n8n, go to Workflows → Import from File
2. Import these files from the `workflows/` directory:
   - `ceo_interview_initiator.json`
   - `ceo_interview_handler.json`
   - `ceo_interview_cleanup.json`

### 8. Configure n8n Credentials

In n8n, go to Credentials and create:

1. **PostgreSQL**
   - Host: `postgres`
   - Database: `n8n`
   - User: `n8n`
   - Password: `n8n`
   - Port: `5432`

2. **Slack API**
   - Access Token: Your `SLACK_BOT_TOKEN`

3. **Notion API**
   - API Key: Your `NOTION_API_KEY`

4. **Anthropic API**
   - API Key: Your `ANTHROPIC_API_KEY`

### 9. Activate Workflows

1. Open each workflow and click "Active" toggle
2. The Interview Initiator will run daily at 9 AM
3. Test manually: `POST http://localhost:5678/webhook/start-ceo-interview`

## Workflow Behaviors

### Termination Conditions

The interview ends when:
1. **Max questions reached** (5 follow-up questions)
2. **AI signals complete** (Claude determines idea is fully captured)
3. **CEO opts out** (says "no", "done", "that's all", etc.)
4. **24-hour timeout** (cleanup job marks stale sessions)

### Error Handling

- Bot messages are filtered to prevent loops
- Sessions are deduplicated (only one active session per CEO)
- Stale sessions are automatically timed out every 6 hours

## Testing

1. **Manual trigger test:**
   ```bash
   curl -X POST http://localhost:5678/webhook/start-ceo-interview
   ```

2. **Verify DM received** in Slack

3. **Test "no" response** - should exit gracefully

4. **Test idea flow:**
   - Share an idea
   - Answer follow-up questions
   - Verify Notion page created
   - Verify confirmation message with link

## Troubleshooting

### DM not received
- Verify `CEO_SLACK_USER_ID` is correct
- Check Slack app has `im:write` scope
- Ensure bot is added to workspace

### Session not found
- Check PostgreSQL connection in n8n
- Verify schema was created: `SELECT * FROM interview_sessions;`

### Notion page not created
- Verify database ID is correct
- Check integration has access to database
- Verify properties match expected names

### Claude not responding
- Check Anthropic API key is valid
- Verify model `claude-sonnet-4-20250514` is accessible
