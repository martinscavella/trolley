/// Come si riconosce un mezzo (CR-07; tela, 166–169): il nome e un'icona.
library;

import 'package:flutter/material.dart';

import '../dominio/tragitti.dart';

export '../dominio/tragitti.dart' show mezzoInFrase, nomeMezzo;
import 'formati.dart';

IconData iconaMezzo(Mezzo? m) => switch (m) {
  Mezzo.aPiedi => Icons.directions_walk_rounded,
  Mezzo.bici => Icons.pedal_bike_rounded,
  Mezzo.mezzi => Icons.directions_transit_rounded,
  Mezzo.monopattino => Icons.electric_scooter_rounded,
  Mezzo.auto => Icons.directions_car_rounded,
  Mezzo.taxi => Icons.local_taxi_rounded,
  null => Icons.alt_route_rounded,
};

/// «circa 15 min»: la stima, che non è mai esatta.
String circa(Duration d) => 'circa ${durataBreve(d)}';
