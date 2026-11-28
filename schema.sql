-- Planning Garage Tomi — à coller dans Supabase > SQL Editor > Run

create table if not exists public.rdv (
  id uuid primary key default gen_random_uuid(),
  debut timestamptz not null,
  fin timestamptz not null,
  client text not null,
  telephone text,
  vehicule text not null,
  immatriculation text,
  travaux text not null,
  assigne text,
  statut text not null default 'a_faire'
    check (statut in ('a_faire', 'en_cours', 'termine')),
  modifie_par text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (fin > debut)
);

create index if not exists rdv_debut_idx on public.rdv (debut);

-- Mise à jour automatique de updated_at
create or replace function public.rdv_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists rdv_touch on public.rdv;
create trigger rdv_touch before update on public.rdv
for each row execute function public.rdv_touch();

-- Sécurité : seuls les comptes connectés (l'équipe) peuvent lire/écrire
alter table public.rdv enable row level security;

drop policy if exists "equipe lecture" on public.rdv;
drop policy if exists "equipe ajout" on public.rdv;
drop policy if exists "equipe modif" on public.rdv;
drop policy if exists "equipe suppression" on public.rdv;
create policy "equipe lecture" on public.rdv for select to authenticated using (true);
create policy "equipe ajout" on public.rdv for insert to authenticated with check (true);
create policy "equipe modif" on public.rdv for update to authenticated using (true) with check (true);
create policy "equipe suppression" on public.rdv for delete to authenticated using (true);

-- Temps réel
alter table public.rdv replica identity full;
do $$
begin
  alter publication supabase_realtime add table public.rdv;
exception when duplicate_object then null;
end $$;

-- Droits explicites pour les comptes connectés
grant select, insert, update, delete on public.rdv to authenticated;

-- Prix fixé (€)
alter table public.rdv add column if not exists prix numeric(10,2) check (prix >= 0);
