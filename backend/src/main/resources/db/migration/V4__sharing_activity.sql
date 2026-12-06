CREATE TABLE share_activity (
    id UUID PRIMARY KEY,
    share_id UUID,
    file_id UUID,
    owner_id UUID NOT NULL,
    event_type VARCHAR(64) NOT NULL,
    occurred_at TIMESTAMP WITH TIME ZONE NOT NULL,
    visitor_name VARCHAR(100),
    limited_client_metadata VARCHAR(255),
    outcome VARCHAR(32) NOT NULL
);

CREATE INDEX idx_share_activity_owner ON share_activity(owner_id, occurred_at DESC);
CREATE INDEX idx_share_activity_share ON share_activity(share_id, occurred_at DESC);
CREATE INDEX idx_share_activity_file ON share_activity(file_id, occurred_at DESC);
CREATE INDEX idx_share_activity_type ON share_activity(event_type);

CREATE TABLE password_attempt (
    share_token VARCHAR(128) PRIMARY KEY,
    failed_attempts INTEGER NOT NULL DEFAULT 0,
    window_started_at TIMESTAMP WITH TIME ZONE NOT NULL
);
