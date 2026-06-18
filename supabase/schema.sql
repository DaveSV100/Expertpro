-- ExpertPro — Postgres schema for Supabase
-- Run this once in the Supabase SQL Editor (Dashboard → SQL Editor → New query → paste → Run).
-- Safe to re-run: it drops and recreates every table.
--
-- IDs are TEXT to preserve the app's existing string ids (e.g. 'user-1', 'bk-1001'),
-- so seeded relationships map across without translation.
-- Enums are stored as TEXT matching the Dart enum .name values.

-- ----------------------------------------------------------------------------
-- Clean slate (drop in reverse-dependency order)
-- ----------------------------------------------------------------------------
drop table if exists ai_assistant_sessions cascade;
drop table if exists ai_activity_logs cascade;
drop table if exists ai_suggestions cascade;
drop table if exists support_tickets cascade;
drop table if exists disputes cascade;
drop table if exists chat_messages cascade;
drop table if exists chat_threads cascade;
drop table if exists notifications cascade;
drop table if exists saved_searches cascade;
drop table if exists favorites cascade;
drop table if exists reviews cascade;
drop table if exists payouts cascade;
drop table if exists payments cascade;
drop table if exists quotes cascade;
drop table if exists booking_messages cascade;
drop table if exists bookings cascade;
drop table if exists promo_codes cascade;
drop table if exists featured_listings cascade;
drop table if exists portfolio_media cascade;
drop table if exists portfolios cascade;
drop table if exists blackout_dates cascade;
drop table if exists availability_rules cascade;
drop table if exists services cascade;
drop table if exists service_subcategories cascade;
drop table if exists service_categories cascade;
drop table if exists admin_actions cascade;
drop table if exists verification_requests cascade;
drop table if exists company_profiles cascade;
drop table if exists provider_profiles cascade;
drop table if exists customer_profiles cascade;
drop table if exists addresses cascade;
drop table if exists users cascade;

-- ----------------------------------------------------------------------------
-- Accounts & profiles
-- ----------------------------------------------------------------------------
create table users (
  id                  text primary key,
  auth_id             uuid unique references auth.users(id) on delete set null,
  email               text unique not null,
  role                text not null,
  name                text not null,
  photo_url           text,
  phone               text,
  created_at          timestamptz not null default now(),
  suspended           boolean not null default false,
  onboarding_complete boolean not null default false
);
create index on users (auth_id);

create table addresses (
  id          text primary key,
  user_id     text not null references users(id) on delete cascade,
  label       text not null,
  line1       text not null,
  city        text not null,
  state       text not null,
  zip         text not null,
  is_default  boolean not null default false
);

create table customer_profiles (
  user_id                text primary key references users(id) on delete cascade,
  preferred_category_ids text[] not null default '{}',
  notes                  text
);

create table provider_profiles (
  user_id          text primary key references users(id) on delete cascade,
  headline         text not null default '',
  bio              text not null default '',
  category_ids     text[] not null default '{}',
  skills           text[] not null default '{}',
  certifications   text[] not null default '{}',
  licenses         text[] not null default '{}',
  years_experience int not null default 0,
  service_area     text not null default '',
  hourly_rate      numeric not null default 0,
  callout_fee      numeric not null default 0,
  working_hours    text not null default '',
  verification     text not null default 'unverified',
  instant_booking  boolean not null default true,
  featured         boolean not null default false,
  rating           numeric not null default 0,
  review_count     int not null default 0,
  completed_jobs   int not null default 0,
  response_rate    numeric not null default 0,
  completion_rate  numeric not null default 0,
  response_minutes int not null default 60,
  company_id       text
);

create table company_profiles (
  user_id              text primary key references users(id) on delete cascade,
  legal_name           text not null,
  description          text not null default '',
  logo_url             text,
  website              text not null default '',
  team_size            int not null default 1,
  founded_year         int not null default 2020,
  team_member_user_ids text[] not null default '{}'
);

create table verification_requests (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  submitted_at     timestamptz not null default now(),
  status           text not null default 'pending',
  documents_note   text not null default '',
  admin_note       text
);

create table admin_actions (
  id            text primary key,
  admin_user_id text not null,
  action        text not null,
  target_type   text not null,
  target_id     text not null,
  at            timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- Catalog
-- ----------------------------------------------------------------------------
create table service_categories (
  id          text primary key,
  name        text not null,
  icon_name   text not null,
  description text not null default '',
  trending    boolean not null default false
);

create table service_subcategories (
  id          text primary key,
  category_id text not null references service_categories(id) on delete cascade,
  name        text not null
);

create table services (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  category_id      text not null references service_categories(id) on delete cascade,
  subcategory_id   text,
  title            text not null,
  description      text not null default '',
  price            numeric not null default 0,
  fixed_price      boolean not null default false,
  instant_booking  boolean not null default true,
  duration_minutes int not null default 60,
  ai_tags          text[] not null default '{}',
  active           boolean not null default true
);

create table availability_rules (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  weekday          int not null,
  start_hour       int not null,
  end_hour         int not null,
  enabled          boolean not null default true
);

create table blackout_dates (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  date             timestamptz not null,
  reason           text not null default ''
);

create table portfolios (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  title            text not null,
  description      text not null default ''
);

create table portfolio_media (
  id              text primary key,
  portfolio_id    text not null references portfolios(id) on delete cascade,
  type            text not null,
  url             text not null,
  caption         text not null default '',
  is_before_after boolean not null default false,
  ai_tags         text[] not null default '{}'
);

create table featured_listings (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  starts_at        timestamptz not null,
  ends_at          timestamptz not null,
  placement        text not null default 'search_boost'
);

create table promo_codes (
  id          text primary key,
  code        text not null,
  percent_off numeric not null default 0,
  expires_at  timestamptz not null,
  active      boolean not null default true
);

-- ----------------------------------------------------------------------------
-- Bookings & money
-- ----------------------------------------------------------------------------
create table bookings (
  id                  text primary key,
  customer_user_id    text not null references users(id) on delete cascade,
  provider_user_id    text not null references users(id) on delete cascade,
  service_id          text not null,
  type                text not null,
  status              text not null,
  scheduled_at        timestamptz not null,
  address_text        text not null default '',
  notes               text not null default '',
  description         text not null default '',
  attachment_names    text[] not null default '{}',
  price               numeric not null default 0,
  fee                 numeric not null default 0,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  ai_summary          text,
  cancellation_reason text
);

create table booking_messages (
  id         text primary key,
  booking_id text not null references bookings(id) on delete cascade,
  text       text not null,
  at         timestamptz not null default now(),
  by_user_id text
);

create table quotes (
  id                 text primary key,
  booking_id         text not null references bookings(id) on delete cascade,
  provider_user_id   text not null,
  customer_user_id   text not null,
  status             text not null,
  amount             numeric not null default 0,
  scope_of_work      text not null default '',
  estimated_duration text not null default '',
  created_at         timestamptz not null default now(),
  responded_at       timestamptz,
  ai_assisted        boolean not null default false
);

create table payments (
  id               text primary key,
  booking_id       text not null references bookings(id) on delete cascade,
  customer_user_id text not null,
  provider_user_id text not null,
  amount           numeric not null default 0,
  fee              numeric not null default 0,
  status           text not null,
  method           text not null,
  created_at       timestamptz not null default now(),
  promo_code       text,
  discount         numeric not null default 0
);

create table payouts (
  id               text primary key,
  provider_user_id text not null references users(id) on delete cascade,
  amount           numeric not null default 0,
  status           text not null,
  created_at       timestamptz not null default now(),
  payment_ids      text[] not null default '{}'
);

create table reviews (
  id                 text primary key,
  booking_id         text not null,
  author_user_id     text not null,
  target_user_id     text not null,
  quality            numeric not null default 0,
  punctuality        numeric not null default 0,
  communication      numeric not null default 0,
  professionalism    numeric not null default 0,
  value              numeric not null default 0,
  comment            text not null default '',
  created_at         timestamptz not null default now(),
  flagged            boolean not null default false,
  ai_moderation_note text,
  provider_reply     text
);

create table favorites (
  id               text primary key,
  customer_user_id text not null references users(id) on delete cascade,
  provider_user_id text not null,
  created_at       timestamptz not null default now()
);

create table saved_searches (
  id               text primary key,
  customer_user_id text not null references users(id) on delete cascade,
  query            text not null,
  category_id      text,
  created_at       timestamptz not null default now()
);

-- ----------------------------------------------------------------------------
-- Messaging & notifications
-- ----------------------------------------------------------------------------
create table notifications (
  id           text primary key,
  user_id      text not null references users(id) on delete cascade,
  kind         text not null,
  title        text not null,
  body         text not null default '',
  at           timestamptz not null default now(),
  read         boolean not null default false,
  route_target text
);

create table chat_threads (
  id                   text primary key,
  customer_user_id     text not null,
  provider_user_id     text not null,
  booking_id           text,
  last_message_at      timestamptz not null default now(),
  last_message_preview text not null default ''
);

create table chat_messages (
  id             text primary key,
  thread_id      text not null references chat_threads(id) on delete cascade,
  sender_user_id text not null,
  text           text not null,
  at             timestamptz not null default now(),
  read           boolean not null default false,
  flagged_by_ai  boolean not null default false,
  ai_flag_reason text
);

-- ----------------------------------------------------------------------------
-- Support, disputes
-- ----------------------------------------------------------------------------
create table disputes (
  id                text primary key,
  booking_id        text not null,
  opened_by_user_id text not null,
  status            text not null,
  reason            text not null default '',
  resolution        text,
  created_at        timestamptz not null default now()
);

create table support_tickets (
  id          text primary key,
  user_id     text not null references users(id) on delete cascade,
  subject     text not null,
  body        text not null default '',
  status      text not null,
  created_at  timestamptz not null default now(),
  agent_reply text
);

-- ----------------------------------------------------------------------------
-- AI
-- ----------------------------------------------------------------------------
create table ai_suggestions (
  id          text primary key,
  user_id     text not null references users(id) on delete cascade,
  kind        text not null,
  title       text not null,
  body        text not null default '',
  at          timestamptz not null default now(),
  dismissed   boolean not null default false,
  applied     boolean not null default false,
  confidence  numeric not null default 0.8,
  target_id   text
);

create table ai_activity_logs (
  id      text primary key,
  feature text not null,
  user_id text,
  input   text not null default '',
  output  text not null default '',
  at      timestamptz not null default now()
);

create table ai_assistant_sessions (
  id         text primary key,
  user_id    text not null references users(id) on delete cascade,
  started_at timestamptz not null default now(),
  turns      jsonb not null default '[]'
);

-- ----------------------------------------------------------------------------
-- Helpful indexes for the hot query paths
-- ----------------------------------------------------------------------------
create index on services (provider_user_id);
create index on services (category_id);
create index on bookings (customer_user_id);
create index on bookings (provider_user_id);
create index on booking_messages (booking_id);
create index on quotes (provider_user_id);
create index on payments (customer_user_id);
create index on payments (provider_user_id);
create index on reviews (target_user_id);
create index on favorites (customer_user_id);
create index on chat_messages (thread_id);
create index on notifications (user_id);
