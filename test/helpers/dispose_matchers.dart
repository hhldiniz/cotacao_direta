import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Casa com o erro que um [ChangeNotifier] (um TextEditingController, por
/// exemplo) lança quando é usado depois do dispose.
///
/// O tipo do erro mudou entre versões do Flutter: até a 3.44 era um
/// [FlutterError]; a partir do momento em que o ChangeNotifier passou para o
/// pacote `listen`, virou um [StateError]. A CI fixa uma versão e quem roda os
/// testes localmente pode estar em outra, então os dois valem.
final Matcher throwsUseAfterDispose =
    throwsA(anyOf(isA<FlutterError>(), isA<StateError>()));
