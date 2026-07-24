-- SQL to create user_stats table in Supabase
-- Run this in your Supabase SQL Editor

-- First, drop the table if it exists (optional, only if you want to reset)
-- DROP TABLE IF NOT EXISTS user_stats;

CREATE TABLE IF NOT EXISTS user_stats (
  uid TEXT PRIMARY KEY,
  meals_ordered INTEGER NOT NULL DEFAULT 0,
  wallet_balance NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
  meals_skipped INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_user_stats_meals_ordered ON user_stats(meals_ordered);
CREATE INDEX IF NOT EXISTS idx_user_stats_wallet_balance ON user_stats(wallet_balance);
CREATE INDEX IF NOT EXISTS idx_user_stats_created_at ON user_stats(created_at);

-- Enable Row Level Security (RLS)
ALTER TABLE user_stats ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Users can view their own stats" ON user_stats;
DROP POLICY IF EXISTS "Users can update their own stats" ON user_stats;
DROP POLICY IF EXISTS "Users can insert their own stats" ON user_stats;

-- Create policy to allow users to read their own stats
CREATE POLICY "Users can view their own stats" ON user_stats
  FOR SELECT USING (auth.uid()::text = uid);

-- Create policy to allow updating own stats
CREATE POLICY "Users can update their own stats" ON user_stats
  FOR UPDATE USING (auth.uid()::text = uid);

-- Allow authenticated users to insert stats
CREATE POLICY "Users can insert their own stats" ON user_stats
  FOR INSERT WITH CHECK (auth.uid()::text = uid);