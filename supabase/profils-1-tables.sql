-- Profils des invités : réponses, easter eggs et temps gardés en ligne et récupérables avec « prénom + mot ».
-- Exécuté dans Supabase le 22/12/2026. Ordre : 1) ce fichier, 2) mise en ligne du site, 3) profils-2-fermeture.sql.
-- N'efface rien : les réponses et stickers déjà envoyés restent, sans profil.

-- Un profil = un invité. Son numéro (id) est secret : seul son téléphone le connaît.
create table if not exists public.profils (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);
alter table public.profils enable row level security;
revoke all on public.profils from anon, authenticated;

alter table public.reponses add column if not exists profil uuid references public.profils(id) on delete cascade;
alter table public.bulles add column if not exists profil uuid references public.profils(id) on delete cascade;
create index if not exists reponses_profil on public.reponses (profil);
create index if not exists bulles_profil on public.bulles (profil);
-- La colonne « profil » des stickers ne doit pas être lisible : on n'ouvre que l'initiale, le mot et la date.
revoke select, insert on public.bulles from anon, authenticated;
grant select (initiale, mot, created_at) on public.bulles to anon;
grant insert (initiale, mot) on public.bulles to anon;

-- Easter eggs trouvés, avec l'heure de la trouvaille (vide si inconnue)
create table if not exists public.trouvailles (
  profil uuid not null references public.profils(id) on delete cascade,
  oeuf text not null check (oeuf ~ '^oeuf-[1-8]$'),
  trouve_le timestamptz,
  primary key (profil, oeuf)
);
alter table public.trouvailles enable row level security;
revoke all on public.trouvailles from anon, authenticated;

-- Comparaison souple : majuscules, accents, espaces et forme de l'apostrophe ne comptent pas
create or replace function public.cle_texte(t text) returns text language sql immutable set search_path = '' as $$
  select translate(regexp_replace(btrim(lower(normalize(t, nfc))), '\s+', ' ', 'g'), 'àâäáãéèêëíìîïóòôöõúùûüçñ’', 'aaaaaeeeeiiiiooooouuuucn''')
$$;

-- Contenu complet d'un profil (usage interne)
create or replace function public.profil_json(p_profil uuid) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', p.id,
    'envois', coalesce((select jsonb_agg(jsonb_build_object('prenom', r.prenom, 'mot', r.mot) order by r.id) from public.reponses r where r.profil = p.id), '[]'),
    'oeufs', coalesce((select jsonb_object_agg(t.oeuf, t.trouve_le) from public.trouvailles t where t.profil = p.id), '{}'))
  from public.profils p where p.id = p_profil
$$;

-- Envoi du formulaire, 2 fois maximum par profil. etat : 'ok', 'existe' (prénom + mot déjà pris) ou 'limite' — remplacée par profils-3-mot-unique.sql
create or replace function public.envoyer_formulaire(p_profil uuid, p_prenom text, p_mot text, p_after text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_prenom text := btrim(p_prenom); v_mot text := btrim(p_mot);
begin
  perform pg_advisory_xact_lock(hashtext('envoyer_formulaire'));
  select id into v_id from public.profils where id = p_profil;
  if exists (select 1 from public.reponses r where r.profil is not null and r.profil is distinct from v_id
      and public.cle_texte(r.prenom) = public.cle_texte(v_prenom) and public.cle_texte(r.mot) = public.cle_texte(v_mot)) then
    return jsonb_build_object('etat', 'existe');
  end if;
  if v_id is null then
    insert into public.profils default values returning id into v_id;
  elsif (select count(*) from public.reponses r where r.profil = v_id) >= 2 then
    return jsonb_build_object('etat', 'limite', 'profil', public.profil_json(v_id));
  end if;
  insert into public.reponses (prenom, mot, after, profil) values (v_prenom, v_mot, p_after, v_id);
  insert into public.bulles (initiale, mot, profil) values (upper(left(v_prenom, 1)), v_mot, v_id);
  return jsonb_build_object('etat', 'ok', 'profil', public.profil_json(v_id));
end $$;

-- « Retrouver mon profil » : renvoie le profil, ou rien si le prénom et le mot ne correspondent pas
create or replace function public.retrouver_profil(p_prenom text, p_mot text) returns jsonb language sql stable security definer set search_path = '' as $$
  select public.profil_json(r.profil) from public.reponses r
  where r.profil is not null and public.cle_texte(r.prenom) = public.cle_texte(p_prenom) and public.cle_texte(r.mot) = public.cle_texte(p_mot)
  order by r.id limit 1
$$;

-- Ajoute les easter eggs du téléphone ({ "oeuf-3": "2027-01-02T20:15:00Z" }) et renvoie le profil à jour. La première date est gardée.
create or replace function public.ajouter_trouvailles(p_profil uuid, p_oeufs jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.profils where id = p_profil) then return null; end if;
  insert into public.trouvailles as t (profil, oeuf, trouve_le)
    select p_profil, e.key, least(e.value::timestamptz, now()) from jsonb_each_text(p_oeufs) e where e.key ~ '^oeuf-[1-8]$' and e.value is not null
    union all
    select p_profil, e.key, null from jsonb_each_text(p_oeufs) e where e.key ~ '^oeuf-[1-8]$' and e.value is null
  on conflict (profil, oeuf) do update set trouve_le = least(t.trouve_le, excluded.trouve_le);
  return public.profil_json(p_profil);
end $$;

-- Classement : une ligne par profil, sans son numéro secret. « moi » = la ligne de l'invité qui regarde.
create or replace function public.classement(p_profil uuid default null) returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('i', upper(left(r.prenom, 1)), 'mot', r.mot, 'moi', p.id is not distinct from p_profil,
    'oeufs', coalesce((select jsonb_object_agg(t.oeuf, t.trouve_le) from public.trouvailles t where t.profil = p.id), '{}')) order by r.id), '[]')
  from public.profils p
  join lateral (select * from public.reponses x where x.profil = p.id order by x.id limit 1) r on true
$$;

revoke all on function public.cle_texte(text), public.profil_json(uuid), public.envoyer_formulaire(uuid, text, text, text),
  public.retrouver_profil(text, text), public.ajouter_trouvailles(uuid, jsonb), public.classement(uuid) from public, anon, authenticated;
grant execute on function public.envoyer_formulaire(uuid, text, text, text), public.retrouver_profil(text, text),
  public.ajouter_trouvailles(uuid, jsonb), public.classement(uuid) to anon;
notify pgrst, 'reload schema';
