ALTER TABLE file_metadata ADD COLUMN encrypted_filename TEXT;
ALTER TABLE file_metadata ADD COLUMN encrypted_metadata TEXT;
ALTER TABLE file_metadata ADD COLUMN wrapped_dek TEXT;
ALTER TABLE file_metadata ADD COLUMN encryption_version VARCHAR(32);
ALTER TABLE file_metadata ADD COLUMN encrypted_file_size BIGINT;
ALTER TABLE file_metadata ADD COLUMN legacy_plaintext BOOLEAN NOT NULL DEFAULT FALSE;

UPDATE file_metadata
SET legacy_plaintext = TRUE,
    encrypted_file_size = file_size,
    encryption_version = 'LEGACY_PLAINTEXT'
WHERE encryption_version IS NULL;

ALTER TABLE file_metadata ALTER COLUMN original_filename DROP NOT NULL;
ALTER TABLE file_metadata ALTER COLUMN content_type DROP NOT NULL;
ALTER TABLE file_metadata ALTER COLUMN file_size DROP NOT NULL;

CREATE TABLE file_shares (
    id UUID PRIMARY KEY,
    file_id UUID NOT NULL REFERENCES file_metadata(id) ON DELETE CASCADE,
    owner_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    share_token VARCHAR(128) NOT NULL UNIQUE,
    salt TEXT NOT NULL,
    wrapped_dek TEXT NOT NULL,
    encrypted_filename TEXT NOT NULL,
    encryption_version VARCHAR(32) NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE,
    max_downloads INTEGER,
    download_count INTEGER NOT NULL DEFAULT 0,
    revoked BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE TABLE vault_recovery_backups (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    salt TEXT NOT NULL,
    wrapped_vault_key TEXT NOT NULL,
    kdf_params TEXT NOT NULL,
    encryption_version VARCHAR(32) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL
);

CREATE INDEX idx_file_shares_owner ON file_shares(owner_id);
CREATE INDEX idx_file_shares_file ON file_shares(file_id);
