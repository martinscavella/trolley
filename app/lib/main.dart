import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'configurazione.dart';
import 'dati/acquisizione.dart';
import 'dati/archivio.dart';
import 'dati/database.dart';
import 'dati/documenti.dart';
import 'dati/file_del_telefono.dart';
import 'dati/guida_google.dart';
import 'dati/mappe.dart';
import 'dati/mappe_del_telefono.dart';
import 'dati/notifiche.dart';
import 'dati/pagine.dart';
import 'dati/parte_pubblica.dart';
import 'dati/posizione.dart';
import 'dati/promemoria.dart';
import 'dati/foto.dart';
import 'dati/in_tasca.dart';
import 'dati/racconti.dart';
import 'dati/rete.dart';
import 'dati/telefono.dart';
import 'invito/ingresso_da_invito.dart';
import 'misurazione/misurazione.dart';
import 'servizi.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseChiave,
    postgrestOptions: opzioniDelServer,
  );

  final supabase = Supabase.instance.client;
  final db = DatabaseLocale();
  final rete = ReteDelTelefono();
  // I documenti stanno in Application Support (su Android, files/): su iOS
  // dentro il backup e mai visibili nell'app File, su Android fuori dal backup
  // su Google ma nel passaggio al telefono nuovo (ADR-008).
  final documenti = CartellaDocumenti(
    db,
    telefono: const FileDelTelefonoNativo(),
    cartellaApp: getApplicationSupportDirectory,
    io: () => supabase.auth.currentUser?.id,
  );
  // Un'aggiunta interrotta a metà non lascia file.
  unawaited(documenti.pulisci().catchError((_) {}));

  final misurazione = Misurazione(db, supabase, versioneApp: versioneApp);
  final mappe = MappeGoogle(
    indirizzo: indirizzoMappe,
    chiavePubblica: supabaseChiave,
    accesso: () => supabase.auth.currentSession?.accessToken,
  );
  final archivio = Archivio(
    db,
    supabase,
    rete: rete,
    mappe: mappe,
    misurazione: misurazione,
  );
  // Le coordinate di Google scadute vanno via anche senza rete (ADR-014).
  unawaited(archivio.scadiCoordinate().catchError((_) {}));

  runApp(
    Servizi(
      db: db,
      supabase: supabase,
      archivio: archivio,
      misurazione: misurazione,
      ingresso: IngressoDaLink(),
      rete: rete,
      documenti: documenti,
      acquisizione: const AcquisizioneDelTelefono(),
      mappe: mappe,
      guida: GuidaGoogle(),
      posizione: const PosizioneDelTelefono(),
      mappeDelTelefono: const MappeDiSistema(),
      pagine: const PagineNelBrowser(),
      partePubblica: PartePubblica(
        supabase,
        rete: rete,
        ricorda: archivio.ricordaCommunity,
      ),
      telefono: VerificaSulServer(
        indirizzo: indirizzoTelefono,
        chiavePubblica: supabaseChiave,
        accesso: () => supabase.auth.currentSession?.accessToken,
        rete: rete,
      ),
      promemoria: Promemoria(
        db,
        notifiche: NotificheDelTelefono(),
        misurazione: misurazione,
        io: () => supabase.auth.currentUser?.id,
      ),
      fuori: FuoriDallApp(
        db,
        telefono: Platform.isIOS
            ? TelefonoConLaTasca()
            : const TelefonoSenzaTasca(),
        misurazione: misurazione,
      ),
      foto: const FotoDelSistema(),
      racconti: RaccontiDalServer(
        indirizzo: indirizzoRacconti,
        chiavePubblica: supabaseChiave,
        accesso: () => supabase.auth.currentSession?.accessToken,
      ),
      child: const TrolleyApp(),
    ),
  );
}
