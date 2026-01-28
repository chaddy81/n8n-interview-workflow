-- CEO Interview Sessions Schema
-- Run this against the n8n PostgreSQL database

-- Interview sessions table
CREATE TABLE IF NOT EXISTS interview_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ceo_user_id VARCHAR(50) NOT NULL,
    slack_channel_id VARCHAR(50),
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'awaiting_initial', 'active', 'awaiting_answer', 'completed', 'cancelled', 'timeout')),
    initial_idea TEXT,
    question_count INTEGER DEFAULT 0,
    conversation_history JSONB DEFAULT '[]'::jsonb,
    notion_page_id VARCHAR(100),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE
);

-- Interview Q&A pairs table
CREATE TABLE IF NOT EXISTS interview_qa_pairs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID REFERENCES interview_sessions(id) ON DELETE CASCADE,
    question_number INTEGER NOT NULL,
    question_text TEXT NOT NULL,
    answer_text TEXT,
    asked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    answered_at TIMESTAMP WITH TIME ZONE
);

-- Indexes for common queries
CREATE INDEX IF NOT EXISTS idx_interview_sessions_status ON interview_sessions(status);
CREATE INDEX IF NOT EXISTS idx_interview_sessions_channel ON interview_sessions(slack_channel_id);
CREATE INDEX IF NOT EXISTS idx_interview_sessions_ceo ON interview_sessions(ceo_user_id);
CREATE INDEX IF NOT EXISTS idx_interview_qa_pairs_session ON interview_qa_pairs(session_id);

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_interview_session_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger for auto-updating timestamp
DROP TRIGGER IF EXISTS trigger_update_interview_session_timestamp ON interview_sessions;
CREATE TRIGGER trigger_update_interview_session_timestamp
    BEFORE UPDATE ON interview_sessions
    FOR EACH ROW
    EXECUTE FUNCTION update_interview_session_timestamp();
