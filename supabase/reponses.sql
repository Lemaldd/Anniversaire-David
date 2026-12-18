-- Table privée des réponses complètes du formulaire.
-- Les invités peuvent seulement ajouter une ligne : personne ne peut la relire avec la clé publique du site.
create table if not exists public.reponses (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  prenom text not null check (char_length(prenom) between 1 and 60),
  mot text not null check (char_length(mot) between 1 and 40),
  after text not null check (after in ('Oui', 'Non', 'Peut être'))
);
alter table public.reponses enable row level security;
revoke all on public.reponses from anon, authenticated;
grant insert (prenom, mot, after) on public.reponses to anon;
drop policy if exists "invites ajoutent" on public.reponses;
create policy "invites ajoutent" on public.reponses for insert to anon with check (true);
