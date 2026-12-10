-- I racconti dei luoghi (CR-01; 09, regola 18; ADR-016): «Raccontamelo».
--
-- Una scheda per luogo, per tutti: la storia, tre curiosità e cosa guardare,
-- scritte da un modello dalla voce di Wikipedia del luogo. Il luogo è la
-- voce: la chiave è la lingua e il numero della pagina («it:12345»).
--
-- - La scrive solo la funzione `racconti` (supabase/functions/racconti), con
--   la chiave di servizio: qui nessuna regola lascia scrivere chi usa l'app.
--   Chi ha un accesso la legge.
-- - Una scheda nuova si conta sul tetto della persona che la chiede
--   (`consuma_racconto`, 20 al giorno di default, in `configurazione`); una
--   scheda già scritta si legge senza contare. Dopo sei mesi la funzione la
--   riscrive.
-- - «Segnala un errore»: una segnalazione per persona e per scheda, con il
--   motivo e basta. Si guardano dall'editor SQL (`moderazione.racconti`).
--   Dentro non c'è niente di personale: chi segnala si tiene per non contare
--   due volte la stessa persona, e se ne va con il suo account.

-- ─── Le schede ────────────────────────────────────────────────────────────

create table public.racconto (
  chiave text primary key check (chiave ~ '^[a-z]{2,3}:[0-9]{1,12}$'),
  -- Il titolo della voce di Wikipedia, com'è.
  titolo text not null check (length(titolo) between 1 and 300),
  storia text not null check (length(storia) between 1 and 4000),
  -- Tre curiosità, ognuna un testo.
  curiosita jsonb not null check (jsonb_typeof(curiosita) = 'array'),
  guardare text check (length(guardare) <= 2000),
  -- L'indirizzo della voce: la fonte, con la sua licenza (CC BY-SA).
  fonte text not null check (fonte ~ '^https://[a-z]{2,3}\.wikipedia\.org/'),
  modello text not null,
  scritto_il timestamptz not null default now()
);

alter table public.racconto enable row level security;

create policy "si legge con un accesso"
  on public.racconto for select
  to authenticated
  using (true);

revoke insert, update, delete on public.racconto from anon, authenticated;

-- ─── Segnala un errore ────────────────────────────────────────────────────

create table public.segnalazione_racconto (
  id uuid primary key default gen_random_uuid(),
  chiave text not null references public.racconto (chiave) on delete cascade,
  -- Legata all'accesso, non al profilo: chiudendo l'account il profilo resta
  -- come lapide (chiusura_account.sql), l'accesso se ne va e la segnalazione
  -- con lui.
  da_utente uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  motivo text not null
    check (motivo in ('fatto_sbagliato', 'altro_posto', 'altro')),
  creata_il timestamptz not null default now(),
  unique (chiave, da_utente)
);

alter table public.segnalazione_racconto enable row level security;

-- Si segnala solo a proprio nome; non si leggono le segnalazioni, nemmeno le
-- proprie (non servono all'app).
create policy "si segnala a proprio nome"
  on public.segnalazione_racconto for insert
  to authenticated
  with check (da_utente = (select auth.uid()));

revoke select, update, delete on public.segnalazione_racconto from anon, authenticated;

-- Le schede segnalate, prima quelle segnalate da più persone. Riscriverne
-- una: `delete from public.racconto where chiave = '…'` (le segnalazioni se
-- ne vanno con lei); la prossima persona che la apre la fa riscrivere.
create view moderazione.racconti as
select r.chiave,
       r.titolo,
       r.fonte,
       count(s.id) as segnalazioni,
       count(s.id) filter (where s.motivo = 'fatto_sbagliato') as fatti_sbagliati,
       count(s.id) filter (where s.motivo = 'altro_posto') as altro_posto,
       min(s.creata_il) as prima,
       r.scritto_il
  from public.racconto r
  join public.segnalazione_racconto s on s.chiave = r.chiave
 group by r.chiave
 order by segnalazioni desc, prima;

-- ─── Il tetto ─────────────────────────────────────────────────────────────

create table privato.consumo_racconti (
  utente_id uuid not null,
  giorno date not null,
  schede integer not null default 0,
  primary key (utente_id, giorno)
);

revoke all on privato.consumo_racconti from public, anon, authenticated;

insert into public.configurazione (chiave, valore)
values ('tetto_racconti', '{"schede": 20}')
on conflict (chiave) do nothing;

-- Conta una scheda nuova per chi chiama, se è sotto il tetto di oggi. `true`:
-- la si scriva; `false`: per oggi basta, e non si è contato niente.
create function public.consuma_racconto()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_io uuid := (select auth.uid());
  v_limite integer;
  v_ok boolean;
begin
  if v_io is null then
    raise exception 'accesso richiesto' using errcode = 'TR401';
  end if;

  select coalesce((valore ->> 'schede')::integer, 20) into v_limite
    from public.configurazione where chiave = 'tetto_racconti';
  v_limite := coalesce(v_limite, 20);

  insert into privato.consumo_racconti (utente_id, giorno)
  values (v_io, current_date)
  on conflict do nothing;

  update privato.consumo_racconti
     set schede = schede + 1
   where utente_id = v_io and giorno = current_date and schede < v_limite
  returning true into v_ok;

  return coalesce(v_ok, false);
end;
$$;

revoke execute on function public.consuma_racconto() from public, anon;
grant execute on function public.consuma_racconto() to authenticated;

select cron.schedule(
  'pulisci_consumo_racconti',
  '35 3 * * *',
  $$delete from privato.consumo_racconti where giorno < current_date - 7$$
);
