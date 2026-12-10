-- Prova dei racconti dei luoghi (CR-01): le schede le legge chi ha un
-- accesso e non le scrive nessuno dall'app; si segnala solo a proprio nome,
-- una volta per scheda, senza leggere le segnalazioni; il tetto delle schede
-- nuove è per persona e per giorno; le segnalazioni se ne vanno con la
-- scheda e con l'account.
--
-- Va lanciata dopo la migrazione racconti.sql. Come regole_di_accesso.sql:
-- gira dentro un blocco che alla fine solleva un'eccezione e non lascia
-- niente. Il messaggio finale è il resoconto.

do $$
declare
  a uuid := gen_random_uuid();
  b uuid := gen_random_uuid();
  n int;
  fallita boolean;
  log text := '';
begin
  insert into auth.users (id, email) values
    (a, a || '@prova.local'), (b, b || '@prova.local');
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  insert into public.utente (id, nome, data_nascita) values (a, 'Giulia', '1993-05-01');
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  insert into public.utente (id, nome, data_nascita) values (b, 'Marco', '1994-03-01');
  perform set_config('role', 'postgres', true);

  -- La scrive la funzione, con la chiave di servizio.
  insert into public.racconto (chiave, titolo, storia, curiosita, guardare, fonte, modello)
  values ('it:123', 'Palácio da Bolsa', 'La Borsa di Porto.',
          '["Uno", "Due", "Tre"]', 'Il Salone arabo.',
          'https://it.wikipedia.org/wiki/Pal%C3%A1cio_da_Bolsa', 'claude-haiku-5-5');

  -- ── Una chiave che non è una voce non entra ───────────────────────────────
  fallita := false;
  begin
    insert into public.racconto (chiave, titolo, storia, curiosita, fonte, modello)
    values ('ChIJ-qualcosa', 'X', 'Y', '[]', 'https://it.wikipedia.org/wiki/X', 'm');
  exception when check_violation then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: entra una chiave che non è una voce'; end if;
  fallita := false;
  begin
    insert into public.racconto (chiave, titolo, storia, curiosita, fonte, modello)
    values ('it:9', 'X', 'Y', '[]', 'https://esempio.it/X', 'm');
  exception when check_violation then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: entra una fonte che non è Wikipedia'; end if;
  log := log || E'\nok  la chiave è una voce, la fonte è Wikipedia';

  -- ── Si legge con un accesso, senza no ─────────────────────────────────────
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  select count(*) into n from public.racconto;
  if n <> 1 then raise exception 'FALLITA: chi ha un accesso non legge la scheda'; end if;

  perform set_config('role', 'anon', true);
  fallita := false;
  begin
    select count(*) into n from public.racconto;
    if n = 0 then fallita := true; end if;
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: senza accesso si legge la scheda'; end if;
  log := log || E'\nok  la scheda si legge solo con un accesso';

  -- ── Dall'app non si scrive ────────────────────────────────────────────────
  perform set_config('role', 'authenticated', true);
  fallita := false;
  begin
    insert into public.racconto (chiave, titolo, storia, curiosita, fonte, modello)
    values ('it:456', 'Falso', 'Inventato', '[]', 'https://it.wikipedia.org/wiki/F', 'io');
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: dall''app si scrive una scheda'; end if;
  fallita := false;
  begin
    update public.racconto set storia = 'Cambiata' where chiave = 'it:123';
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: dall''app si cambia una scheda'; end if;
  fallita := false;
  begin
    delete from public.racconto where chiave = 'it:123';
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: dall''app si toglie una scheda'; end if;
  log := log || E'\nok  dall''app non si scrive, non si cambia, non si toglie';

  -- ── Segnalare: a proprio nome, una volta, senza leggere ───────────────────
  insert into public.segnalazione_racconto (chiave, motivo) values ('it:123', 'fatto_sbagliato');
  fallita := false;
  begin
    insert into public.segnalazione_racconto (chiave, motivo) values ('it:123', 'altro');
  exception when unique_violation then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: si segnala due volte la stessa scheda'; end if;
  fallita := false;
  begin
    insert into public.segnalazione_racconto (chiave, da_utente, motivo) values ('it:123', b, 'altro');
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: si segnala a nome di un altro'; end if;
  fallita := false;
  begin
    insert into public.segnalazione_racconto (chiave, motivo) values ('it:123', 'non mi piace');
  exception when check_violation then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: entra un motivo che non c''è'; end if;
  fallita := false;
  begin
    select count(*) into n from public.segnalazione_racconto;
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: le segnalazioni si leggono dall''app'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  insert into public.segnalazione_racconto (chiave, motivo) values ('it:123', 'altro_posto');
  perform set_config('role', 'postgres', true);
  select segnalazioni into n from moderazione.racconti where chiave = 'it:123';
  if n <> 2 then raise exception 'FALLITA: la moderazione non vede le due segnalazioni (%)', n; end if;
  log := log || E'\nok  si segnala a proprio nome, una volta, senza leggere; la moderazione le vede';

  -- ── Il tetto: per persona, per giorno ─────────────────────────────────────
  update public.configurazione set valore = '{"schede": 2}' where chiave = 'tetto_racconti';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  if not public.consuma_racconto() then raise exception 'FALLITA: la prima scheda è fermata'; end if;
  if not public.consuma_racconto() then raise exception 'FALLITA: la seconda scheda è fermata'; end if;
  if public.consuma_racconto() then raise exception 'FALLITA: la terza passa il tetto'; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  if not public.consuma_racconto() then raise exception 'FALLITA: il tetto di Giulia ferma Marco'; end if;
  perform set_config('role', 'postgres', true);
  select schede into n from privato.consumo_racconti where utente_id = a;
  if n <> 2 then raise exception 'FALLITA: al tetto si conta lo stesso (%)', n; end if;
  perform set_config('role', 'authenticated', true);
  fallita := false;
  begin
    select count(*) into n from privato.consumo_racconti;
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: il conto si legge dall''app'; end if;
  perform set_config('request.jwt.claims', '{}', true);
  fallita := false;
  begin
    perform public.consuma_racconto();
  exception when others then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: senza accesso si conta una scheda'; end if;
  perform set_config('role', 'anon', true);
  fallita := false;
  begin
    perform public.consuma_racconto();
  exception when insufficient_privilege then fallita := true;
  end;
  if not fallita then raise exception 'FALLITA: anon chiama il tetto'; end if;
  log := log || E'\nok  il tetto è per persona e per giorno, e non si conta al tetto';

  -- ── Senza numeri in configurazione valgono 20 ─────────────────────────────
  perform set_config('role', 'postgres', true);
  delete from public.configurazione where chiave = 'tetto_racconti';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  if not public.consuma_racconto() then raise exception 'FALLITA: senza configurazione il tetto è zero'; end if;
  log := log || E'\nok  senza configurazione il tetto è 20';

  -- ── Se ne vanno con l'account e con la scheda; il conto si pulisce ────────
  perform set_config('role', 'postgres', true);
  delete from auth.users where id = b;
  select count(*) into n from public.segnalazione_racconto where da_utente = b;
  if n <> 0 then raise exception 'FALLITA: la segnalazione resta dopo l''account'; end if;
  delete from public.racconto where chiave = 'it:123';
  select count(*) into n from public.segnalazione_racconto;
  if n <> 0 then raise exception 'FALLITA: le segnalazioni restano dopo la scheda'; end if;
  select count(*) into n from cron.job where jobname = 'pulisci_consumo_racconti';
  if n <> 1 then raise exception 'FALLITA: nessuno pulisce il conto'; end if;
  log := log || E'\nok  le segnalazioni se ne vanno con l''account e con la scheda';

  raise exception 'TUTTE LE PROVE PASSATE (annullate)%', log;
end;
$$;
