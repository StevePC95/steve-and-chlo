-- Money tab (8 Dec 2026): allow kind 'money' in sc_items. Data (trip, budget, basics, g-… shops) is entered by Claude, not kept in this public repo.
alter table public.sc_items drop constraint if exists sc_items_kind_check;
alter table public.sc_items add constraint sc_items_kind_check check (kind in
  ('meals','plan','ticks','extras','todos','chores','ideas','notes','counts','events','reminders','meta','money'));
