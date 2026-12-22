-- Easter eggs trouvés par chaque invité : alimente l'onglet « Classement » (nombre de photos et temps).
-- PAS ENCORE EXÉCUTÉ dans Supabase : à lancer une fois, quand le classement doit être partagé entre invités.
-- Temps affiché = dernier trouve_le - trouve_le de l'oeuf-1 (débloqué à l'envoi du formulaire), une fois les 8 trouvés.
create table if not exists public.trouvailles (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  initiale text not null check (char_length(initiale) = 1),
  mot text not null check (char_length(mot) between 1 and 40),
  oeuf text not null check (oeuf ~ '^oeuf-[1-8]$'),
  trouve_le timestamptz, -- heure de la trouvaille sur l'appareil ; vide si trouvé avant l'ajout du temps
  unique (initiale, mot, oeuf)
);
alter table public.trouvailles enable row level security;
revoke all on public.trouvailles from anon, authenticated;
grant select (initiale, mot, oeuf, trouve_le) on public.trouvailles to anon;
grant insert (initiale, mot, oeuf, trouve_le) on public.trouvailles to anon;
drop policy if exists "tous lisent" on public.trouvailles;
create policy "tous lisent" on public.trouvailles for select to anon using (true);
drop policy if exists "invites ajoutent" on public.trouvailles;
create policy "invites ajoutent" on public.trouvailles for insert to anon with check (true);
