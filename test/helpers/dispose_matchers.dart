import 'package:flutter_test/flutter_test.dart';

/// Casa com o erro que um ChangeNotifier (um TextEditingController, por
/// exemplo) lança quando é usado depois do dispose.
///
/// Desde que o ChangeNotifier passou para o pacote `listen`, esse erro é um
/// [StateError]; antes era um FlutterError, que o projeto não vê mais porque o
/// pubspec exige o Flutter 3.50 ou mais novo.
final Matcher throwsUseAfterDispose = throwsA(isA<StateError>());
