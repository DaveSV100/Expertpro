-- ExpertPro — Row-Level Security policies
-- Run this AFTER schema.sql (Supabase SQL Editor → New query → paste → Run).
--
-- This app uses a "load everything into a local cache at startup" architecture,
-- so signed-in users need broad SELECT access (to browse the marketplace), plus
-- write access to participate. These v1 policies grant authenticated users full
-- access and lock out anonymous traffic.
--
-- TODO (hardening, post-launch): scope writes per-owner — e.g. a user may only
-- UPDATE their own users/profile row, INSERT bookings where customer_user_id is
-- theirs, etc. Left permissive now so every demo flow works end to end.

do $$
declare t text;
begin
  foreach t in array array[
    'users','addresses','customer_profiles','provider_profiles','company_profiles',
    'verification_requests','admin_actions','service_categories','service_subcategories',
    'services','availability_rules','blackout_dates','portfolios','portfolio_media',
    'featured_listings','promo_codes','bookings','booking_messages','quotes','payments',
    'payouts','reviews','favorites','saved_searches','notifications','chat_threads',
    'chat_messages','disputes','support_tickets','ai_suggestions','ai_activity_logs',
    'ai_assistant_sessions'
  ]
  loop
    execute format('alter table %I enable row level security;', t);
    execute format('drop policy if exists authenticated_all on %I;', t);
    execute format(
      'create policy authenticated_all on %I for all to authenticated using (true) with check (true);',
      t
    );
  end loop;
end $$;
