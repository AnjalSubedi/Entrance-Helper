-- ENUMS Creation
CREATE TYPE target_exam_type AS ENUM ('IOE', 'KU', 'BOTH');
CREATE TYPE otp_purpose_type AS ENUM ('REGISTER', 'RESET_PASSWORD');
CREATE TYPE exam_type_enum AS ENUM ('IOE', 'KU');
CREATE TYPE credit_type_enum AS ENUM ('IOE', 'KU', 'COMBO');
CREATE TYPE grant_source_enum AS ENUM ('PURCHASE', 'FREE_MONTHLY');
CREATE TYPE transaction_status_enum AS ENUM ('PENDING', 'COMPLETED', 'FAILED');
CREATE TYPE session_status_enum AS ENUM ('ACTIVE', 'COMPLETED', 'EXPIRED');
CREATE TYPE resource_type_enum AS ENUM ('PDF', 'NOTE', 'PAST_PAPER');
CREATE TYPE subject_enum AS ENUM ('Physics', 'Chemistry', 'Maths', 'English');
CREATE TYPE difficulty_enum AS ENUM ('Easy', 'Medium', 'Hard');

-- Enable UUID extension if not already present
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Table: users
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    is_verified BOOLEAN DEFAULT FALSE,
    target_exam target_exam_type NOT NULL DEFAULT 'BOTH',
    exam_date DATE NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: otp_codes
CREATE TABLE otp_codes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email VARCHAR(255) NOT NULL,
    code VARCHAR(6) NOT NULL,
    purpose otp_purpose_type NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    used BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: user_wallet
CREATE TABLE user_wallet (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    ioe_credits INTEGER NOT NULL DEFAULT 0,
    ku_credits INTEGER NOT NULL DEFAULT 0,
    combo_credits INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT unique_user_wallet UNIQUE (user_id)
);

-- Table: credit_grants
CREATE TABLE credit_grants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    credits INTEGER NOT NULL,
    exam_type credit_type_enum NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    source grant_source_enum NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: transactions
CREATE TABLE transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    amount INTEGER NOT NULL,
    esewa_ref_id VARCHAR(255) NULL,
    bundle_type VARCHAR(50) NOT NULL,
    status transaction_status_enum NOT NULL DEFAULT 'PENDING',
    transaction_uuid VARCHAR(255) UNIQUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: tests
CREATE TABLE tests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    exam_type exam_type_enum NOT NULL,
    title VARCHAR(255) NOT NULL,
    duration_mins INTEGER NOT NULL DEFAULT 120,
    is_free BOOLEAN NOT NULL DEFAULT FALSE,
    is_mock BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Table: questions
CREATE TABLE questions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    test_id UUID NOT NULL REFERENCES tests(id) ON DELETE CASCADE,
    subject subject_enum NOT NULL,
    chapter VARCHAR(100) NOT NULL,
    difficulty difficulty_enum NOT NULL,
    year INTEGER NULL,
    question_text TEXT NOT NULL,
    option_a TEXT NOT NULL,
    option_b TEXT NOT NULL,
    option_c TEXT NOT NULL,
    option_d TEXT NOT NULL,
    answer_index INTEGER NOT NULL CHECK (answer_index >= 0 AND answer_index <= 3)
);

-- Table: test_sessions
CREATE TABLE test_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    test_id UUID NOT NULL REFERENCES tests(id) ON DELETE CASCADE,
    started_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    ends_at TIMESTAMP WITH TIME ZONE NOT NULL,
    submitted_at TIMESTAMP WITH TIME ZONE NULL,
    score NUMERIC(5,2) NULL,
    responses JSONB NOT NULL DEFAULT '{}'::jsonb,
    status session_status_enum NOT NULL DEFAULT 'ACTIVE'
);

-- Table: resources
CREATE TABLE resources (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title VARCHAR(255) NOT NULL,
    subject VARCHAR(100) NOT NULL,
    exam_type exam_type_enum NOT NULL,
    year INTEGER NULL,
    type resource_type_enum NOT NULL,
    storage_path TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_otp_codes_email_code ON otp_codes(email, code);
CREATE INDEX idx_questions_test_id ON questions(test_id);
CREATE INDEX idx_test_sessions_user_id ON test_sessions(user_id);
CREATE INDEX idx_test_sessions_test_id ON test_sessions(test_id);
