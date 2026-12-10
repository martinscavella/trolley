import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trolley/dati/errori.dart';
import 'package:trolley/dati/racconti.dart';

import '../aiuti.dart';

/// I racconti dei luoghi dalla funzione `racconti` (CR-01, ADR-016), e le
/// schede tenute sul telefono.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final riga = {
    'chiave': 'it:123',
    'titolo': 'Palácio da Bolsa',
    'storia': 'La Borsa di Porto.',
    'curiosita': ['Uno', ' ', 'Due', 'Tre'],
    'guardare': '',
    'fonte': 'https://it.wikipedia.org/wiki/Pal%C3%A1cio_da_Bolsa',
    'modello': 'claude-haiku-5-5',
    'scritto_il': '2026-11-30T09:00:00Z',
  };

  RaccontiDalServer server(http.Response Function(http.Request) risponde) =>
      RaccontiDalServer(
        indirizzo: 'https://x.supabase.co/functions/v1/racconti',
        chiavePubblica: 'pubblica',
        accesso: () => 'gettone',
        client: MockClient((r) async => risponde(r)),
      );

  test('le voci intorno: dove si è va arrotondato a circa 100 metri', () async {
    late Map<String, dynamic> mandato;
    late http.Request richiesta;
    final r = server((req) {
      richiesta = req;
      mandato = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'voci': [
            {
              'chiave': 'it:1',
              'titolo': 'Bolsa',
              'lat': 41.142,
              'lon': -8.6155,
            },
            {'chiave': 'it:2', 'titolo': 'Senza posto'},
          ],
        }),
        200,
      );
    });
    final voci = await r.vicini((lat: 41.141349, lon: -8.615521));
    expect(richiesta.url.path, '/functions/v1/racconti/vicini');
    expect(richiesta.headers['authorization'], 'Bearer gettone');
    expect(mandato['parametri'], {'lat': 41.141, 'lon': -8.616});
    expect([for (final v in voci) v.chiave], ['it:1']);
  });

  test(
    'la scheda: le curiosità vuote si tolgono, «guardare» vuoto è niente',
    () async {
      final r = server(
        (_) => http.Response.bytes(
          utf8.encode(jsonEncode({'scheda': riga, 'nuova': true})),
          200,
        ),
      );
      final (:racconto, :nuova) = await r.scheda('it:123');
      expect(nuova, isTrue);
      expect(racconto.curiosita, ['Uno', 'Due', 'Tre']);
      expect(racconto.guardare, isNull);
      expect(racconto.daLeggere, startsWith('Palácio da Bolsa\n\nLa Borsa'));
    },
  );

  test('al tetto il suo codice; senza voce lo dice', () async {
    await expectLater(
      server((_) => http.Response('{"codice":"tetto"}', 429)).scheda('it:1'),
      throwsA(
        isA<ErroreTrolley>().having(
          (e) => e.codice,
          'codice',
          codiceTettoRacconti,
        ),
      ),
    );
    await expectLater(
      server((_) => http.Response('{"codice":"voce"}', 404)).scheda('it:1'),
      throwsA(
        isA<ErroreTrolley>().having(
          (e) => e.messaggio,
          'messaggio',
          contains('Wikipedia non dice abbastanza'),
        ),
      ),
    );
  });

  test('sul telefono: la scheda e il luogo di una tappa, finché la tappa '
      'resta lì', () async {
    final ambiente = Ambiente();
    addTearDown(ambiente.chiudi);
    final sul = RaccontiSulTelefono(ambiente.db);
    expect(await sul.letto('it:123'), isNull);
    await sul.ricorda(Racconto.daJson(riga)!);
    expect((await sul.letto('it:123'))!.storia, 'La Borsa di Porto.');

    const posto = (lat: 41.1413, lon: -8.6155);
    const luogo = LuogoDaRaccontare(
      chiave: 'it:123',
      titolo: 'Palácio da Bolsa',
      posto: (lat: 41.142, lon: -8.6155),
    );
    await sul.ricordaLuogo('t', posto, luogo);
    expect(await sul.luogoDellaTappa('t', posto), luogo);
    expect(await sul.luogoDellaTappa('t', (lat: 41.15, lon: -8.6)), isNull);
  });
}
