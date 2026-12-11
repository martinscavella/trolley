import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'dati/acquisizione.dart';
import 'dati/archivio.dart';
import 'dati/database.dart';
import 'dati/documenti.dart';
import 'dati/guida.dart';
import 'dati/mappe.dart';
import 'dati/mappe_del_telefono.dart';
import 'dati/pagine.dart';
import 'dati/parte_pubblica.dart';
import 'dati/posizione.dart';
import 'dati/promemoria.dart';
import 'dati/foto.dart';
import 'dati/in_tasca.dart';
import 'dati/racconti.dart';
import 'dati/rete.dart';
import 'dati/telefono.dart';
import 'dati/voce.dart';
import 'invito/ingresso_da_invito.dart';
import 'misurazione/misurazione.dart';

/// Ciò che le schermate usano, messo a disposizione dell'albero dei widget.
class Servizi extends InheritedWidget {
  const Servizi({
    super.key,
    required this.db,
    required this.supabase,
    required this.archivio,
    required this.misurazione,
    required this.ingresso,
    required this.rete,
    required this.documenti,
    required this.acquisizione,
    required this.mappe,
    required this.guida,
    required this.posizione,
    required this.mappeDelTelefono,
    required this.pagine,
    required this.partePubblica,
    required this.telefono,
    required this.promemoria,
    required this.fuori,
    this.racconti = const RaccontiAssenti(),
    this.voce = const VoceDelTelefono(),
    this.foto = const FotoAssenti(),
    required super.child,
  });

  final DatabaseLocale db;
  final SupabaseClient supabase;
  final Archivio archivio;
  final Misurazione misurazione;
  final IngressoDaInvito ingresso;
  final Rete rete;

  /// I documenti, che stanno solo sul telefono (dati/documenti.dart).
  final CartellaDocumenti documenti;

  /// Da dove arriva un documento nuovo: scansione, foto, file.
  final Acquisizione acquisizione;

  /// La mappa e la ricerca dei luoghi (ADR-006, ADR-014).
  final Mappe mappe;

  /// La guida passo passo verso una tappa (CR-06, passo 4).
  final Guida guida;

  /// Dove si trova il telefono: solo per la mappa, mai fuori (08, regola 7).
  final Posizione posizione;

  /// Le Mappe del telefono, a cui si consegna una tappa.
  final MappeDelTelefono mappeDelTelefono;

  /// Le pagine del sito: l'informativa, che cosa si misura (U.3).
  final PagineDelSito pagine;

  /// Il proprio profilo pubblico, chi si è bloccato, le segnalazioni (5.1).
  final PartePubblica partePubblica;

  /// La verifica del numero con un codice SMS (5.1, ADR-011).
  final VerificaDelTelefono telefono;

  /// I promemoria che il telefono si programma da solo (14-notifiche.md).
  final Promemoria promemoria;

  /// Fuori dall'app: la giornata in tasca e «+ Spesa» (tela, 203–210).
  final FuoriDallApp fuori;

  /// I racconti dei luoghi, «Raccontamelo» (CR-01, ADR-016).
  final Racconti racconti;

  /// La voce del telefono, per «Ascolta».
  final Voce voce;

  /// Le foto del telefono, per i momenti del racconto (CR-08): non lasciano
  /// mai il telefono.
  final FotoDelTelefono foto;

  static Servizi of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Servizi>()!;

  @override
  bool updateShouldNotify(Servizi oldWidget) => false;
}
