// Le mappe passano da qui (U.2; ADR-006, ADR-014): la ricerca dei posti
// con Google Places (New), il rinnovo delle loro coordinate, e il conto
// delle guide. La mappa e la guida sono
// sul telefono, con gli SDK di Google (CR-06, passi 2 e 4): qui non passano.
// La chiave di Places sta solo sul server (il segreto GOOGLE_MAPS_CHIAVE),
// con il tetto per persona, per viaggio e per giorno.
//
// Prima di ogni chiamata si chiede a consuma_mappe, con l'accesso di chi
// chiama: è il server che sa chi è, se partecipa al viaggio e se è sotto il
// tetto (migrazione tetto_mappe). Al tetto si risponde 429 e il fornitore non
// si chiama.
//
// Cosa passa di qui: il testo cercato e il posto scelto vanno a Google e
// tornano indietro, senza restare. Arrivano nel corpo, non nell'indirizzo:
// così non finiscono nei registri delle richieste. Google vede il server,
// non il telefono.
//
//   POST /mappe/cerca     { viaggio, parametri }  → Google, places:autocomplete
//   POST /mappe/posto     { viaggio, parametri }  → Google, places/{id}
//   POST /mappe/scheda    { viaggio, parametri }  → Google, places/{id}, con orari
//   POST /mappe/orari     { viaggio, parametri }  → Google, places/{id}: solo gli
//                                                   orari della settimana
//   POST /mappe/guida     { viaggio }             → nessuno: conta la guida
//   POST /mappe/rinnova   { viaggio, parametri }  → Google, places/{id}, per le
//                                                   coordinate da rinnovare
//   POST /mappe/mezzi     { viaggio, parametri }  → Google, Routes computeRoutes
//                                                   con i mezzi pubblici
//   POST /mappe/tragitto  { viaggio, parametri }  → Google, Routes computeRoutes:
//                                                   durata e distanza fra due tappe
//   POST /mappe/vicino    { viaggio, parametri }  → Google, places:searchNearby:
//                                                   caffè, ristoranti e bar intorno
//
// Qui vicino (CR-03, passo 1; tela, 181–184): i locali intorno a chi guarda,
// o intorno a una tappa. Dove si è arriva già arrotondato a circa 100 metri
// dal telefono, e qui lo si arrotonda di nuovo: va a Google e torna, senza
// restare (08, regola 7). Tornano il nome, il tipo, dove sta e se è aperto:
// il telefono li mostra in un elenco, mai su una mappa (ADR-014), e non li
// tiene. Si conta sul tetto come una ricerca.
//
// Gli orari delle tappe (CR-03, passo 2; tela, 185–186): per le tappe dei
// prossimi sette giorni il telefono chiede qui, al massimo una volta al
// giorno per tappa, gli orari della settimana del posto e se ha chiuso. Solo
// quelli (Enterprise, senza descrizione): il telefono li confronta con
// l'ora della tappa e tiene solo il verdetto, non gli orari (ADR-014). Si
// conta sul tetto come una ricerca.
//
// Il tragitto (CR-07, passo 2; tela, 173): quanto ci vuole davvero dalla
// tappa prima alla tappa, con il mezzo scelto, chiesto dal foglio della
// tappa con un tocco. Solo durata e distanza (Essentials, senza traffico):
// tornano al telefono, che le mostra finché il foglio è aperto. Si conta
// sul tetto come una guida (`percorsi`). Non arriva dove si è: solo i posti
// delle due tappe.
//
// I mezzi (CR-07, passo 3; tela, 164): il percorso a passi da dove si è
// alla tappa, con i mezzi pubblici, che la guida non ha. Dove si è arriva
// già arrotondato a circa 100 metri dal telefono, e qui lo si arrotonda di
// nuovo: va a Google e torna, senza restare (04, regola 39; decisioni,
// CR-05). Si conta sul tetto come una guida (`percorsi`). Il percorso torna
// com'è: il telefono lo mostra finché è aperto, e non lo tiene.
//
// La guida (il Navigation SDK, sul telefono) si paga a destinazione: prima
// di partire l'app chiede qui, e la destinazione si conta sul tetto come
// `percorsi` (il nome del contatore dai tempi di Geoapify). Non arriva né il
// posto né dove si è: solo il viaggio.
//
// La ricerca e il posto scelto vanno nella stessa sessione di Google
// (`sessione`): così i suggerimenti non si pagano, si paga il posto scelto.
// Del posto scelto si chiedono solo le coordinate e l'indirizzo (Place
// Details Essentials). La scheda del posto, nel dettaglio di una tappa,
// chiede anche gli orari e la descrizione (Enterprise e Atmosphere: le più
// care, 1000 al mese gratis). Si contano tutti come `ricerche` sul tetto.
//
// Il rinnovo: le coordinate di Google si tengono al massimo 30 giorni
// (ADR-014). Il telefono, quando aggiorna la copia, chiede qui di rinnovare
// quelle del viaggio più vecchie di `giorni`; la funzione chiede al database
// quali sono (`coordinate_da_rinnovare`, solo se si partecipa), chiede a
// Google solo dove stanno (`id,location`: Place Details Essentials), e le
// riscrive (`rinnova_coordinate`), sempre con l'accesso di chi chiama. Non si
// conta sul tetto della persona: non l'ha chiesto lei, e ogni tappa si
// rinnova al massimo una volta al giorno (lo fa rispettare il database), su
// posti che sono già passati dal tetto quando li si è cercati.
//
// Si pubblica senza il controllo dell'accesso del gateway (verify_jwt
// spento): lo fa consuma_mappe, attraverso le regole del database.

const chiaveGoogle = Deno.env.get('GOOGLE_MAPS_CHIAVE') ?? '';
const server = Deno.env.get('SUPABASE_URL') ?? '';
const chiavePubblica = Deno.env.get('SUPABASE_ANON_KEY') ?? '';

type Tipo = 'ricerche' | 'percorsi';

function errore(stato: number, codice: string): Response {
  return new Response(JSON.stringify({ codice }), {
    status: stato,
    headers: { 'content-type': 'application/json' },
  });
}

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/// Chiede al database se chi chiama può fare una chiamata di [tipo] nel
/// viaggio. `null`: sì, e l'ha contata; altrimenti la risposta da dare.
async function consuma(
  richiesta: Request,
  viaggio: unknown,
  tipo: Tipo,
): Promise<Response | null> {
  const accesso = richiesta.headers.get('authorization');
  if (!accesso) return errore(401, 'accesso');
  if (typeof viaggio !== 'string' || !uuid.test(viaggio)) {
    return errore(400, 'viaggio');
  }
  let risposta: Response;
  try {
    risposta = await fetch(`${server}/rest/v1/rpc/consuma_mappe`, {
      method: 'POST',
      headers: {
        authorization: accesso,
        apikey: richiesta.headers.get('apikey') ?? chiavePubblica,
        'content-type': 'application/json',
      },
      body: JSON.stringify({ p_viaggio: viaggio, p_tipo: tipo }),
    });
  } catch {
    return errore(502, 'server');
  }
  if (risposta.status === 401 || risposta.status === 403) {
    await risposta.body?.cancel();
    return errore(401, 'accesso');
  }
  if (!risposta.ok) {
    const corpo = await risposta.json().catch(() => ({}));
    if (corpo?.code === 'TR404') return errore(403, 'viaggio');
    if (corpo?.code === 'TR401' || corpo?.code === '42501') {
      return errore(401, 'accesso');
    }
    return errore(502, 'server');
  }
  return (await risposta.json()) === true ? null : errore(429, 'tetto');
}

/// Il fornitore non risponde, o non ha più crediti per oggi: per l'app è lo
/// stesso, la mappa non risponde.
function dalFornitore(risposta: Response, intestazioni: string[]): Response {
  if (!risposta.ok) {
    risposta.body?.cancel();
    return errore(502, 'fornitore');
  }
  const headers = new Headers();
  for (const nome of intestazioni) {
    const valore = risposta.headers.get(nome);
    if (valore) headers.set(nome, valore);
  }
  return new Response(risposta.body, { status: 200, headers });
}

// ─── Google Places (New) ────────────────────────────────────────────────

const places = 'https://places.googleapis.com/v1';

/// Un testo corto, o niente.
function testo(valore: unknown, massimo = 300): string | undefined {
  return typeof valore === 'string' && valore.length > 0 && valore.length <= massimo
    ? valore
    : undefined;
}

/// Un numero finito fra [min] e [max], o niente.
function numero(valore: unknown, min: number, max: number): number | undefined {
  return typeof valore === 'number' && Number.isFinite(valore) && valore >= min && valore <= max
    ? valore
    : undefined;
}

async function leggiCorpo(
  richiesta: Request,
): Promise<{ viaggio?: unknown; parametri?: Record<string, unknown> } | null> {
  try {
    const corpo = await richiesta.json();
    return corpo && typeof corpo === 'object' ? corpo : null;
  } catch {
    return null;
  }
}

/// I suggerimenti per un testo: `{ testo, lingua?, sessione?, lat?, lon?,
/// raggio? }`. Vicino a lat/lon prima, ma non solo lì: una gita in
/// giornata ci sta.
async function cerca(richiesta: Request): Promise<Response> {
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const p = corpo.parametri ?? {};
  const input = testo(p.testo, 200);
  if (!input) return errore(400, 'parametri');
  const lat = numero(p.lat, -90, 90);
  const lon = numero(p.lon, -180, 180);
  const raggio = numero(p.raggio, 1, 50000) ?? 40000;
  const chiesta: Record<string, unknown> = {
    input,
    languageCode: testo(p.lingua, 10) ?? 'it',
  };
  const sessione = testo(p.sessione, 100);
  if (sessione) chiesta.sessionToken = sessione;
  if (lat !== undefined && lon !== undefined) {
    chiesta.locationBias = {
      circle: { center: { latitude: lat, longitude: lon }, radius: raggio },
    };
  }
  const no = await consuma(richiesta, corpo.viaggio, 'ricerche');
  if (no) return no;
  try {
    const risposta = await fetch(`${places}/places:autocomplete`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'x-goog-api-key': chiaveGoogle,
        // Solo quello che l'app legge.
        'x-goog-fieldmask':
          'suggestions.placePrediction.placeId,' +
          'suggestions.placePrediction.structuredFormat,' +
          'suggestions.placePrediction.types',
      },
      body: JSON.stringify(chiesta),
    });
    return dalFornitore(risposta, ['content-type']);
  } catch {
    return errore(502, 'fornitore');
  }
}

/// I campi che si chiedono: per il posto scelto, e per la sua scheda.
const campi = {
  posto: 'id,location,formattedAddress',
  scheda:
    'id,location,formattedAddress,businessStatus,utcOffsetMinutes,' +
    'currentOpeningHours.openNow,currentOpeningHours.nextOpenTime,' +
    'currentOpeningHours.nextCloseTime,regularOpeningHours.periods,' +
    'editorialSummary',
  orari: 'id,businessStatus,utcOffsetMinutes,regularOpeningHours.periods',
} as const;

/// Il posto: `{ id, lingua?, sessione? }` → coordinate e indirizzo; per la
/// scheda anche gli orari e la descrizione.
async function posto(
  richiesta: Request,
  cosa: keyof typeof campi,
): Promise<Response> {
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const p = corpo.parametri ?? {};
  const id = testo(p.id, 300);
  if (!id || !/^[A-Za-z0-9_-]+$/.test(id)) return errore(400, 'parametri');
  const no = await consuma(richiesta, corpo.viaggio, 'ricerche');
  if (no) return no;
  const indirizzo = new URL(`${places}/places/${id}`);
  indirizzo.searchParams.set('languageCode', testo(p.lingua, 10) ?? 'it');
  const sessione = testo(p.sessione, 100);
  if (sessione) indirizzo.searchParams.set('sessionToken', sessione);
  try {
    const risposta = await fetch(indirizzo, {
      headers: {
        'x-goog-api-key': chiaveGoogle,
        // Mai il nome, le foto, le recensioni.
        'x-goog-fieldmask': campi[cosa],
      },
    });
    return dalFornitore(risposta, ['content-type']);
  } catch {
    return errore(502, 'fornitore');
  }
}

/// Che cosa si cerca per ogni scelta di «Qui vicino».
const tipiVicini: Record<string, string[]> = {
  tutto: ['cafe', 'coffee_shop', 'restaurant', 'bar'],
  caffe: ['cafe', 'coffee_shop'],
  ristoranti: ['restaurant'],
  bar: ['bar'],
};

/// Qui vicino: `{ intorno: {lat, lon}, categoria?, raggio?, lingua? }` → i
/// locali di Google, i più vicini prima. Mai le foto, le recensioni, i
/// prezzi.
async function vicino(richiesta: Request): Promise<Response> {
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const p = corpo.parametri ?? {};
  const intorno = punto(p.intorno);
  if (!intorno) return errore(400, 'parametri');
  const tipi = tipiVicini[testo(p.categoria, 20) ?? 'tutto'];
  if (!tipi) return errore(400, 'parametri');
  const raggio = numero(p.raggio, 100, 2000) ?? 800;
  const no = await consuma(richiesta, corpo.viaggio, 'ricerche');
  if (no) return no;
  try {
    const risposta = await fetch(`${places}/places:searchNearby`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'x-goog-api-key': chiaveGoogle,
        'x-goog-fieldmask':
          'places.id,places.displayName,places.location,places.primaryType,' +
          'places.types,places.businessStatus,places.utcOffsetMinutes,' +
          'places.currentOpeningHours.openNow,' +
          'places.currentOpeningHours.nextOpenTime,' +
          'places.currentOpeningHours.nextCloseTime',
      },
      body: JSON.stringify({
        includedTypes: tipi,
        maxResultCount: 20,
        rankPreference: 'DISTANCE',
        languageCode: testo(p.lingua, 10) ?? 'it',
        locationRestriction: {
          circle: {
            center: {
              latitude: arrotonda(intorno.lat),
              longitude: arrotonda(intorno.lon),
            },
            radius: raggio,
          },
        },
      }),
    });
    return dalFornitore(risposta, ['content-type']);
  } catch {
    return errore(502, 'fornitore');
  }
}

/// La guida: `{ viaggio }`. Conta una destinazione sul tetto, e basta.
async function guida(richiesta: Request): Promise<Response> {
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const no = await consuma(richiesta, corpo.viaggio, 'percorsi');
  if (no) return no;
  return new Response(JSON.stringify({ ok: true }), {
    status: 200,
    headers: { 'content-type': 'application/json' },
  });
}

// ─── I mezzi pubblici ───────────────────────────────────────────────────

const routes = 'https://routes.googleapis.com/directions/v2:computeRoutes';

/// Solo quello che il percorso a passi mostra: niente traffico, niente
/// pedaggi, niente indicazioni svolta per svolta a piedi.
const campiMezzi = [
  'routes.duration',
  'routes.distanceMeters',
  'routes.polyline.encodedPolyline',
  'routes.legs.steps.travelMode',
  'routes.legs.steps.distanceMeters',
  'routes.legs.steps.staticDuration',
  'routes.legs.steps.startLocation',
  'routes.legs.steps.endLocation',
  'routes.legs.steps.transitDetails',
].join(',');

/// Un punto `{ lat, lon }`, o niente.
function punto(valore: unknown): { lat: number; lon: number } | undefined {
  if (!valore || typeof valore !== 'object') return undefined;
  const v = valore as Record<string, unknown>;
  const lat = numero(v.lat, -90, 90);
  const lon = numero(v.lon, -180, 180);
  return lat === undefined || lon === undefined ? undefined : { lat, lon };
}

/// Circa 100 metri: tre decimali.
const arrotonda = (x: number) => Math.round(x * 1000) / 1000;

/// I mezzi: `{ da: {lat, lon}, a: {lat, lon}, posto?, lingua? }` → il
/// percorso di Google, com'è. `posto` è il place_id della tappa, che sa
/// dov'è l'ingresso.
async function mezzi(richiesta: Request): Promise<Response> {
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const p = corpo.parametri ?? {};
  const da = punto(p.da);
  const a = punto(p.a);
  if (!da || !a) return errore(400, 'parametri');
  const posto = testo(p.posto, 300);
  if (posto && !/^[A-Za-z0-9_-]+$/.test(posto)) return errore(400, 'parametri');
  const no = await consuma(richiesta, corpo.viaggio, 'percorsi');
  if (no) return no;
  const chiesta = {
    origin: {
      location: { latLng: { latitude: arrotonda(da.lat), longitude: arrotonda(da.lon) } },
    },
    destination: posto
      ? { placeId: posto }
      : { location: { latLng: { latitude: a.lat, longitude: a.lon } } },
    travelMode: 'TRANSIT',
    computeAlternativeRoutes: false,
    languageCode: testo(p.lingua, 10) ?? 'it',
    units: 'METRIC',
  };
  try {
    const risposta = await fetch(routes, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'x-goog-api-key': chiaveGoogle,
        'x-goog-fieldmask': campiMezzi,
      },
      body: JSON.stringify(chiesta),
    });
    return dalFornitore(risposta, ['content-type']);
  } catch {
    return errore(502, 'fornitore');
  }
}

/// Come Google chiama i mezzi: il monopattino come la bici, il taxi come
/// l'auto.
const modi: Record<string, string> = {
  a_piedi: 'WALK',
  bici: 'BICYCLE',
  monopattino: 'BICYCLE',
  auto: 'DRIVE',
  taxi: 'DRIVE',
  mezzi: 'TRANSIT',
};

/// Il tragitto: `{ da: {lat, lon}, a: {lat, lon}, posto_da?, posto_a?,
/// mezzo }` → durata e distanza di Google.
async function tragitto(richiesta: Request): Promise<Response> {
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const p = corpo.parametri ?? {};
  const da = punto(p.da);
  const a = punto(p.a);
  const modo = typeof p.mezzo === 'string' ? modi[p.mezzo] : undefined;
  if (!da || !a || !modo) return errore(400, 'parametri');
  const postoDa = testo(p.posto_da, 300);
  const postoA = testo(p.posto_a, 300);
  for (const posto of [postoDa, postoA]) {
    if (posto && !/^[A-Za-z0-9_-]+$/.test(posto)) return errore(400, 'parametri');
  }
  const no = await consuma(richiesta, corpo.viaggio, 'percorsi');
  if (no) return no;
  const dove = (punto: { lat: number; lon: number }, posto?: string) =>
    posto
      ? { placeId: posto }
      : { location: { latLng: { latitude: punto.lat, longitude: punto.lon } } };
  const chiesta: Record<string, unknown> = {
    origin: dove(da, postoDa),
    destination: dove(a, postoA),
    travelMode: modo,
    computeAlternativeRoutes: false,
    languageCode: 'it',
    units: 'METRIC',
  };
  // In auto senza traffico: è Essentials, e il tragitto non è per adesso.
  if (modo === 'DRIVE') chiesta.routingPreference = 'TRAFFIC_UNAWARE';
  try {
    const risposta = await fetch(routes, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'x-goog-api-key': chiaveGoogle,
        'x-goog-fieldmask': 'routes.duration,routes.distanceMeters',
      },
      body: JSON.stringify(chiesta),
    });
    return dalFornitore(risposta, ['content-type']);
  } catch {
    return errore(502, 'fornitore');
  }
}

// ─── Il rinnovo delle coordinate ────────────────────────────────────────

/// Chiama una funzione del database con l'accesso di chi chiama.
async function rpc(
  richiesta: Request,
  nome: string,
  argomenti: Record<string, unknown>,
): Promise<Response> {
  return await fetch(`${server}/rest/v1/rpc/${nome}`, {
    method: 'POST',
    headers: {
      authorization: richiesta.headers.get('authorization') ?? '',
      apikey: richiesta.headers.get('apikey') ?? chiavePubblica,
      'content-type': 'application/json',
    },
    body: JSON.stringify(argomenti),
  });
}

type Rinnovo = { id: string; place_id: string; nuovo: string; lat: number; lon: number };

/// Dove sta il posto [placeId] adesso, per Google; `null` se non lo sa più.
async function dove(placeId: string): Promise<Rinnovo | null> {
  if (!/^[A-Za-z0-9_-]{1,300}$/.test(placeId)) return null;
  try {
    const risposta = await fetch(`${places}/places/${placeId}`, {
      headers: { 'x-goog-api-key': chiaveGoogle, 'x-goog-fieldmask': 'id,location' },
    });
    if (!risposta.ok) {
      await risposta.body?.cancel();
      return null;
    }
    const json = await risposta.json();
    const lat = numero(json?.location?.latitude, -90, 90);
    const lon = numero(json?.location?.longitude, -180, 180);
    const nuovo = testo(json?.id, 300) ?? placeId;
    if (lat === undefined || lon === undefined) return null;
    return { id: '', place_id: placeId, nuovo, lat, lon };
  } catch {
    return null;
  }
}

/// Il rinnovo: `{ viaggio, parametri: { giorni? } }` → `{ rinnovate:
/// [{id, place_id, lat, lon, coordinate_il}], mancate }`. Le mancate sono
/// i posti che Google non ha saputo dire: restano come sono, e il lavoro di
/// notte toglierà le loro coordinate quando scadono.
async function rinnova(richiesta: Request): Promise<Response> {
  if (!richiesta.headers.get('authorization')) return errore(401, 'accesso');
  const corpo = await leggiCorpo(richiesta);
  if (!corpo) return errore(400, 'corpo');
  const viaggio = corpo.viaggio;
  if (typeof viaggio !== 'string' || !uuid.test(viaggio)) return errore(400, 'viaggio');
  const giorni = numero(corpo.parametri?.giorni, 1, 29) ?? 20;
  let tappe: { id: string; place_id: string }[];
  try {
    const risposta = await rpc(richiesta, 'coordinate_da_rinnovare', {
      p_viaggio: viaggio,
      p_giorni: Math.round(giorni),
    });
    if (risposta.status === 401 || risposta.status === 403) {
      await risposta.body?.cancel();
      return errore(401, 'accesso');
    }
    if (!risposta.ok) {
      await risposta.body?.cancel();
      return errore(502, 'server');
    }
    tappe = await risposta.json();
  } catch {
    return errore(502, 'server');
  }
  if (!Array.isArray(tappe) || tappe.length === 0) {
    return Response.json({ rinnovate: [], mancate: 0 });
  }
  // Cinque alla volta: Google risponde in fretta, e non si chiede troppo
  // insieme.
  const rinnovi: Rinnovo[] = [];
  let mancate = 0;
  for (let i = 0; i < tappe.length; i += 5) {
    const gruppo = tappe.slice(i, i + 5);
    const risposte = await Promise.all(gruppo.map((t) => dove(t.place_id)));
    risposte.forEach((r, j) => {
      if (r) rinnovi.push({ ...r, id: gruppo[j].id });
      else mancate++;
    });
  }
  if (rinnovi.length === 0) return Response.json({ rinnovate: [], mancate });
  try {
    const risposta = await rpc(richiesta, 'rinnova_coordinate', {
      p_viaggio: viaggio,
      p_rinnovi: rinnovi,
    });
    if (!risposta.ok) {
      await risposta.body?.cancel();
      return errore(502, 'server');
    }
    return Response.json({ rinnovate: await risposta.json(), mancate });
  } catch {
    return errore(502, 'server');
  }
}

Deno.serve((richiesta) => {
  // L'indirizzo arriva come /mappe/…: si guarda quello che segue.
  const parti = new URL(richiesta.url).pathname.split('/').filter(Boolean);
  const [cosa, ...resto] = parti.slice(parti.indexOf('mappe') + 1);
  const post = richiesta.method === 'POST' && resto.length === 0;
  if (post && cosa === 'guida') return guida(richiesta);
  if (post && (cosa === 'mezzi' || cosa === 'tragitto')) {
    if (!chiaveGoogle) return errore(502, 'fornitore');
    return cosa === 'mezzi' ? mezzi(richiesta) : tragitto(richiesta);
  }
  if (post && cosa === 'vicino') {
    if (!chiaveGoogle) return errore(502, 'fornitore');
    return vicino(richiesta);
  }
  if (post && cosa === 'rinnova') {
    if (!chiaveGoogle) return errore(502, 'fornitore');
    return rinnova(richiesta);
  }
  if (
    post &&
    (cosa === 'cerca' || cosa === 'posto' || cosa === 'scheda' || cosa === 'orari')
  ) {
    if (!chiaveGoogle) return errore(502, 'fornitore');
    return cosa === 'cerca' ? cerca(richiesta) : posto(richiesta, cosa);
  }
  return errore(404, 'indirizzo');
});
