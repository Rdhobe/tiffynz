# created  project 
    
    flutter create tiffynz

# integrate database (supabase)
// create user table 
create table user_profiles (
  id uuid primary key default gen_random_uuid(),
  name text,
  phone text,
  email text,
  created_at timestamp with time zone default now()
);