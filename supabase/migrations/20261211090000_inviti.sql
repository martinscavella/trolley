-- I link d'invito, 11 dicembre 2026.
--
-- CR-09: solo chi è responsabile del viaggio ritira i link d'invito ancora
-- validi. Crearne uno resta di tutti (03, regola 1): invitare
-- è un modo di contribuire; ritirarli tocca gli inviti degli altri.
--
-- Le funzioni del server che li ritirano da sole (togliere qualcuno, chiudere
-- l'account) girano come security definer, e questa regola non le tocca.

drop policy "lo ritira un partecipante" on public.invito;

create policy "lo ritira chi è responsabile" on public.invito
  for update to authenticated
  using (
    exists (
      select 1 from public.partecipazione p
       where p.viaggio_id = invito.viaggio_id
         and p.utente_id = (select auth.uid())
         and p.ruolo = 'creatore'
         and p.stato = 'attivo'
         and p.eliminato_il is null
    )
  )
  with check (
    exists (
      select 1 from public.partecipazione p
       where p.viaggio_id = invito.viaggio_id
         and p.utente_id = (select auth.uid())
         and p.ruolo = 'creatore'
         and p.stato = 'attivo'
         and p.eliminato_il is null
    )
  );

-- CR-12: un link fa entrare più persone (03, regola 1), e togliere qualcuno
-- non li ritira più tutti. Si ritira il link con cui era entrato, che potrebbe
-- essere passato di mano, e quelli che aveva creato lui; gli altri restano
-- validi. Per saperlo la partecipazione ricorda il suo link.

alter table public.partecipazione
  add column invito_id uuid references public.invito (id) on delete set null,
  add column tolto_il timestamptz;

-- Come prima (partecipanti.sql), più il link con cui si entra. Chi è stato
-- tolto rientra solo con un link creato da chi è responsabile adesso, e dopo
-- che è stato tolto: quelli di prima possono essere ancora validi.
create or replace function public.accetta_invito(p_token text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_utente uuid := (select auth.uid());
  v_invito uuid;
  v_viaggio uuid;
  v_da uuid;
  v_creato timestamptz;
  v_stato text;
  v_tolto timestamptz;
begin
  if v_utente is null then
    raise exception 'accesso richiesto' using errcode = 'TR401';
  end if;
  if not exists (select 1 from public.utente where id = v_utente and eliminato_il is null) then
    raise exception 'profilo mancante' using errcode = 'TR403';
  end if;

  select i.id, i.viaggio_id, i.creato_da, i.creato_il
    into v_invito, v_viaggio, v_da, v_creato
  from public.invito i
  join public.viaggio v on v.id = i.viaggio_id
  where i.token = upper(replace(trim(p_token), '-', ''))
    and i.eliminato_il is null
    and v.eliminato_il is null;

  if v_viaggio is null then
    raise exception 'invito non valido' using errcode = 'TR404';
  end if;

  select stato, tolto_il into v_stato, v_tolto
  from public.partecipazione
  where viaggio_id = v_viaggio and utente_id = v_utente
  for update;

  if v_stato is null then
    insert into public.partecipazione (viaggio_id, utente_id, ruolo, stato, creato_da, invito_id)
    values (v_viaggio, v_utente, 'partecipante', 'attivo', v_utente, v_invito);
  elsif v_stato in ('uscito', 'invitato') then
    update public.partecipazione set stato = 'attivo', invito_id = v_invito
    where viaggio_id = v_viaggio and utente_id = v_utente;
  elsif v_stato = 'rimosso' then
    if v_creato <= coalesce(v_tolto, '-infinity') or not exists (
      select 1 from public.partecipazione
       where viaggio_id = v_viaggio and utente_id = v_da
         and ruolo = 'creatore' and stato = 'attivo' and eliminato_il is null
    ) then
      raise exception 'rimosso dal viaggio' using errcode = 'TR403';
    end if;
    update public.partecipazione set stato = 'attivo', invito_id = v_invito
    where viaggio_id = v_viaggio and utente_id = v_utente;
  end if;

  return v_viaggio;
end;
$$;

-- Come prima (lista_del_viaggio.sql), con il ritiro mirato. Chi è entrato
-- prima che la partecipazione ricordasse il suo link non si sa con quale sia
-- entrato: per lui si ritirano tutti, come prima.
create or replace function public.rimuovi_partecipante(p_viaggio uuid, p_utente uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_io uuid := (select auth.uid());
  v_voci jsonb;
  v_invito uuid;
begin
  if v_io is null then
    raise exception 'accesso richiesto' using errcode = 'TR401';
  end if;
  perform 1
     from public.partecipazione
    where viaggio_id = p_viaggio and utente_id = v_io
      and ruolo = 'creatore' and stato = 'attivo' and eliminato_il is null
    for update;
  if not found then
    raise exception 'solo chi è responsabile del viaggio toglie qualcuno'
      using errcode = 'TR403';
  end if;
  update public.partecipazione
     set stato = 'rimosso', tolto_il = now()
   where viaggio_id = p_viaggio and utente_id = p_utente
     and ruolo = 'partecipante' and stato = 'attivo' and eliminato_il is null
  returning invito_id into v_invito;
  if not found then
    raise exception 'non partecipa a questo viaggio' using errcode = 'TR404';
  end if;
  update public.invito
     set eliminato_il = now()
   where viaggio_id = p_viaggio and eliminato_il is null
     and (v_invito is null or id = v_invito or creato_da = p_utente);
  v_voci := privato.libera_voci(p_viaggio, p_utente);
  -- Le personali di chi è tolto non sono mai assegnate: fra le liberate
  -- ci sono solo voci del viaggio, che chi toglie può leggere.
  return privato.righe_del_viaggio(p_viaggio) || jsonb_build_object('voci', v_voci);
end;
$$;
