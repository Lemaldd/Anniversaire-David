-- Exécuté dans Supabase le 22/12/2026, juste après la mise en ligne du site qui utilise les profils (après profils-1-tables.sql).
-- Ferme l'ancien envoi direct : tout passe par envoyer_formulaire, qui fait respecter la limite de 2 envois.
revoke insert on public.reponses, public.bulles from anon, authenticated;
revoke insert (prenom, mot, after) on public.reponses from anon;
revoke insert (initiale, mot) on public.bulles from anon;
