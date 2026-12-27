-- PAS ENCORE EXÉCUTÉ. À lancer juste APRÈS la mise en ligne du site qui connaît la réponse 'mot_pris'.
-- Un mot pour décrire David ne sert qu'une fois, tous invités confondus (majuscules, accents et espaces ignorés).
-- Tous les stickers comptent, même ceux des anciens tests : les supprimer de « bulles » libère leur mot.
-- N'efface et ne modifie aucune ligne.

-- etat : 'ok', 'limite' (2 envois déjà faits), 'existe' (même prénom + même mot chez un autre profil) ou 'mot_pris'
create or replace function public.envoyer_formulaire(p_profil uuid, p_prenom text, p_mot text, p_after text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_prenom text := btrim(p_prenom); v_mot text := btrim(p_mot);
begin
  perform pg_advisory_xact_lock(hashtext('envoyer_formulaire'));
  select id into v_id from public.profils where id = p_profil;
  -- La limite passe avant : si la réponse du 2e envoi s'est perdue, réessayer rend le profil complet
  if v_id is not null and (select count(*) from public.reponses r where r.profil = v_id) >= 2 then
    return jsonb_build_object('etat', 'limite', 'profil', public.profil_json(v_id));
  end if;
  if exists (select 1 from public.reponses r where r.profil is not null and r.profil is distinct from v_id
      and public.cle_texte(r.prenom) = public.cle_texte(v_prenom) and public.cle_texte(r.mot) = public.cle_texte(v_mot)) then
    return jsonb_build_object('etat', 'existe');
  end if;
  if exists (select 1 from public.bulles b where public.cle_texte(b.mot) = public.cle_texte(v_mot)) then
    return jsonb_build_object('etat', 'mot_pris');
  end if;
  if v_id is null then
    insert into public.profils default values returning id into v_id;
  end if;
  insert into public.reponses (prenom, mot, after, profil) values (v_prenom, v_mot, p_after, v_id);
  insert into public.bulles (initiale, mot, profil) values (upper(left(v_prenom, 1)), v_mot, v_id);
  return jsonb_build_object('etat', 'ok', 'profil', public.profil_json(v_id));
end $$;
