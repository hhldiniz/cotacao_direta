import 'package:cotacao_direta/ai/model/forecast_model_manager.dart';
import 'package:cotacao_direta/blocs/ai_insights_bloc.dart';
import 'package:cotacao_direta/model/asset_series.dart';
import 'package:cotacao_direta/providers/ai_insights_bloc_provider.dart';
import 'package:cotacao_direta/util/localizations.dart';
import 'package:cotacao_direta/view/pages/main_menu_items/ai_insights_page.dart';
import 'package:cotacao_direta/view/widgets/forecast_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprintf/sprintf.dart';

import '../helpers/chronos_test_helper.dart';
import '../helpers/fakes.dart';
import '../helpers/series_test_helper.dart';

/// A busca da folha de escolha de ativo. A tela por baixo dela também tem um
/// campo de texto (o valor a simular), então o find vai pela lupa.
final _assetSearchField = find.widgetWithIcon(TextField, Icons.search);

void main() {
  late FakeCurrencyRepository repository;
  late ForecastModelManager modelManager;
  late AiInsightsBloc bloc;

  final localizations = MyAppLocalizations(const Locale("pt"));

  setUp(() {
    repository = FakeCurrencyRepository()
      ..historicalData = quoteHistoryFromPrices(
          syntheticPrices(length: 150, dailyDrift: 0.002));
    modelManager = tinyChronosManager();
    bloc = AiInsightsBloc(
        currencyRepository: repository, modelManager: modelManager);
  });

  tearDown(() {
    bloc.dispose();
    // Sem await: o modelo carregado durante o teste vive em Futures da zona
    // de relógio falso do testWidgets, que não andam mais depois dele.
    modelManager.dispose();
  });

  /// Troca o bloc do setUp por um cujo modelo ainda não foi baixado.
  void useModelNotInstalled() {
    bloc.dispose();
    modelManager = tinyChronosManager(installed: false);
    bloc = AiInsightsBloc(
        currencyRepository: repository, modelManager: modelManager);
  }

  FilledButton analyzeButton(WidgetTester tester) => tester.widget<FilledButton>(
      find.ancestor(
          of: find.text(localizations.aiInsightsAnalyzeBtnLabel!),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton)));

  Future<void> pumpPage(WidgetTester tester,
      {Size size = const Size(1000, 3000)}) async {
    // Tela alta: a página é uma lista rolável e os widgets fora da área
    // visível não entram na árvore, o que esconderia o resultado do find.
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      locale: const Locale("pt"),
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        MyAppLocalizationsDelegate()
      ],
      supportedLocales: const [Locale("pt"), Locale("en")],
      home: Scaffold(
        body: AiInsightsBlocProvider(bloc: bloc, child: AiInsightsPage()),
      ),
    ));
    await tester.pumpAndSettle();
  }

  group('AiInsightsPage', () {
    testWidgets('abre explicando que o modelo roda no aparelho',
        (WidgetTester tester) async {
      await pumpPage(tester);

      expect(find.text(localizations.aiInsightsSectionLabel!), findsOneWidget);
      expect(find.text(localizations.aiInsightsDescription!), findsOneWidget);
      expect(find.text(localizations.aiInsightsEmptyLabel!), findsOneWidget);
      expect(find.text(localizations.aiInsightsDisclaimerLabel!),
          findsOneWidget);
    });

    testWidgets('com o modelo no aparelho, diz que está pronto',
        (WidgetTester tester) async {
      await pumpPage(tester);

      expect(find.text(localizations.aiModelInstalledLabel!), findsOneWidget);
      expect(find.textContaining("Chronos-Bolt Fixture"), findsOneWidget);
      expect(analyzeButton(tester).onPressed, isNotNull);
    });

    testWidgets('sem o modelo, oferece o download e trava a análise',
        (WidgetTester tester) async {
      useModelNotInstalled();
      await pumpPage(tester);

      expect(find.textContaining(localizations.aiModelDownloadBtnLabel!),
          findsOneWidget);
      expect(
          find.text(sprintf(localizations.aiModelDescription!, [
            "Chronos-Bolt Fixture",
            "${(modelManager.model.totalSize / 1e6).round()} MB"
          ])),
          findsOneWidget);
      expect(analyzeButton(tester).onPressed, isNull);
    });

    testWidgets('baixar o modelo libera a análise',
        (WidgetTester tester) async {
      useModelNotInstalled();
      await pumpPage(tester);

      await tester
          .tap(find.textContaining(localizations.aiModelDownloadBtnLabel!));
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiModelInstalledLabel!), findsOneWidget);
      expect(analyzeButton(tester).onPressed, isNotNull);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();
      expect(find.byType(ForecastChart), findsOneWidget);
    });

    group('rolando a tela', () {
      // Tela de celular: o cartão do modelo sai da árvore quando a lista rola
      // até o resultado e é recriado quando ela volta ao topo.
      const phone = Size(400, 700);

      Future<void> scroll(WidgetTester tester, double dy) async {
        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ListView), Offset(0, dy));
          await tester.pumpAndSettle();
        }
      }

      Future<void> downloadAndAnalyze(WidgetTester tester) async {
        await tester
            .tap(find.textContaining(localizations.aiModelDownloadBtnLabel!));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
            find.text(localizations.aiInsightsAnalyzeBtnLabel!));
        await tester.pumpAndSettle();
        await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
        await tester.pumpAndSettle();
      }

      testWidgets('o modelo baixado continua instalado ao voltar ao topo',
          (WidgetTester tester) async {
        useModelNotInstalled();
        await pumpPage(tester, size: phone);
        await downloadAndAnalyze(tester);

        await scroll(tester, -500);
        // O cartão saiu mesmo da árvore: é a recriação dele que está em teste.
        expect(find.text(localizations.aiModelInstalledLabel!), findsNothing);
        await scroll(tester, 500);

        expect(find.text(localizations.aiModelInstalledLabel!), findsOneWidget);
        expect(find.textContaining(localizations.aiModelDownloadBtnLabel!),
            findsNothing);
        expect(modelManager.state.status, ForecastModelStatus.installed);
      });

      testWidgets('o resultado continua na tela depois de rolar para longe',
          (WidgetTester tester) async {
        useModelNotInstalled();
        await pumpPage(tester, size: phone);
        await downloadAndAnalyze(tester);

        // Rola até o fim e volta ao topo: o início do resultado sai da árvore
        // e é recriado no caminho.
        await scroll(tester, -500);
        await scroll(tester, 500);
        await tester.ensureVisible(
            find.text(localizations.aiInsightsSummarySectionLabel!));
        await tester.pumpAndSettle();

        expect(find.text(localizations.aiInsightsEmptyLabel!), findsNothing);
        expect(find.text(localizations.aiInsightsSummarySectionLabel!),
            findsOneWidget);
      });
    });

    testWidgets('remover o modelo volta a oferecer o download',
        (WidgetTester tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiModelDeleteBtnLabel!));
      await tester.pumpAndSettle();

      expect(find.textContaining(localizations.aiModelDownloadBtnLabel!),
          findsOneWidget);
      expect(modelManager.state.status, ForecastModelStatus.notInstalled);
    });

    testWidgets('mostra de qual modelo veio a projeção e como ele foi testado',
        (WidgetTester tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiInsightsModelNameLabel!),
          findsOneWidget);
      expect(find.text("Chronos-Bolt Fixture"), findsOneWidget);
      expect(find.text(localizations.aiInsightsModelBacktestsLabel!),
          findsOneWidget);
      expect(find.text(localizations.aiInsightsModelSamplesLabel!),
          findsOneWidget);
    });

    testWidgets('não analisa nada antes de o usuário pedir',
        (WidgetTester tester) async {
      await pumpPage(tester);

      expect(repository.historicalDataCalls, isEmpty);
    });

    testWidgets('mostra resumo, projeção e gráfico depois da análise',
        (WidgetTester tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiInsightsSummarySectionLabel!),
          findsOneWidget);
      expect(find.text(localizations.aiInsightsProjectionSectionLabel!),
          findsOneWidget);
      expect(find.text(localizations.aiInsightsInsightsSectionLabel!),
          findsOneWidget);
      expect(find.byType(ForecastChart), findsOneWidget);
    });

    testWidgets('explica a escala dos números menos óbvios do resumo',
        (WidgetTester tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      // Uma volatilidade anualizada, um IFR ou um R² não dizem nada a quem
      // nunca os viu: a dica embaixo do número conta em que escala lê-lo.
      expect(
          find.text(localizations.aiInsightsVolatilityHint!), findsOneWidget);
      expect(find.text(localizations.aiInsightsRsiHint!), findsOneWidget);
      expect(find.text(localizations.aiInsightsTrendFitHint!), findsOneWidget);
      expect(
          find.text(localizations.aiInsightsModelSkillHint!), findsOneWidget);
    });

    testWidgets('a análise roda no idioma da tela', (WidgetTester tester) async {
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      // Em português os números saem com vírgula decimal.
      expect(
          bloc.currentState.analysis!.insights
              .expand((insight) => insight.arguments)
              .any((argument) => argument.contains(",")),
          isTrue);
    });

    testWidgets('sem cotação nenhuma mostra o aviso de falta de dados',
        (WidgetTester tester) async {
      repository.historicalData = [];
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiInsightsNoDataError!), findsOneWidget);
    });

    testWidgets('falha na busca mostra o aviso genérico',
        (WidgetTester tester) async {
      repository.failure = Exception("sem rede");
      await pumpPage(tester);

      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiInsightsFailureError!), findsOneWidget);
    });

    testWidgets('o valor digitado aparece como simulação',
        (WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();
      expect(find.text(localizations.aiInsightsAmountProjectionLabel!),
          findsNothing);

      await tester.enterText(find.byType(TextField), "1.000,00");
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiInsightsAmountProjectionLabel!),
          findsOneWidget);
      expect(bloc.simulationAmount, 1000);
    });

    testWidgets('trocar o horizonte refaz a projeção',
        (WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text(localizations.aiInsightsAnalyzeBtnLabel!));
      await tester.pumpAndSettle();

      await tester.tap(find.text("30 dias"));
      await tester.pumpAndSettle();

      expect(bloc.horizonInDays, 30);
      expect(bloc.currentState.analysis!.forecast.points.length, 30);
    });

    testWidgets('a moeda de contrapartida fica fora da lista de ativos',
        (WidgetTester tester) async {
      await pumpPage(tester);

      // O campo mostra o ativo selecionado; tocar nele abre a lista.
      await tester.tap(find.text("USD").first);
      await tester.pumpAndSettle();

      // BRL é a contrapartida das cotações: não há série de BRL contra BRL.
      expect(find.text("BRL"), findsNothing);
      expect(find.text("EUR"), findsWidgets);
    });

    testWidgets('o campo mostra o código e o nome do ativo escolhido',
        (WidgetTester tester) async {
      await pumpPage(tester);

      expect(find.text("USD"), findsOneWidget);
      expect(find.text("Dólar Americano"), findsOneWidget);
    });

    testWidgets('a lista abre no ativo escolhido', (WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text("USD").first);
      await tester.pumpAndSettle();

      // O visto só existe na linha do ativo escolhido, e a lista só monta o
      // que está por perto da área visível: achá-lo é achar a linha do USD
      // sem ter rolado nada.
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('a lista separa moedas de criptomoedas',
        (WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text("USD").first);
      await tester.pumpAndSettle();

      // Cada grupo tem o próprio título, e um título só aparece quando sobrou
      // algum ativo dele na busca.
      await tester.enterText(_assetSearchField, "dolar");
      await tester.pumpAndSettle();

      expect(find.text(localizations.currencyHistoryCurrenciesSectionLabel!),
          findsOneWidget);
      expect(
          find.text(localizations.currencyHistoryCryptocurrenciesSectionLabel!),
          findsNothing);

      await tester.enterText(_assetSearchField, "bitcoin");
      await tester.pumpAndSettle();

      expect(
          find.text(localizations.currencyHistoryCryptocurrenciesSectionLabel!),
          findsOneWidget);
      expect(find.text(localizations.currencyHistoryCurrenciesSectionLabel!),
          findsNothing);
      expect(find.text("BTC"), findsOneWidget);
    });

    testWidgets('escolher um ativo na lista troca o ativo da análise',
        (WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text("USD").first);
      await tester.pumpAndSettle();

      await tester.enterText(_assetSearchField, "bitcoin");
      await tester.pumpAndSettle();
      await tester.tap(find.text("BTC"));
      await tester.pumpAndSettle();

      expect(bloc.selectedAssetCode, "BTC");
      expect(bloc.selectedAssetKind, AssetKind.cryptocurrency);
      expect(find.text("Bitcoin"), findsOneWidget);
    });

    testWidgets('busca sem resultado avisa que não há ativo',
        (WidgetTester tester) async {
      await pumpPage(tester);
      await tester.tap(find.text("USD").first);
      await tester.pumpAndSettle();

      await tester.enterText(_assetSearchField, "moeda que não existe");
      await tester.pumpAndSettle();

      expect(find.text(localizations.aiInsightsAssetNotFoundLabel!),
          findsOneWidget);
    });
  });
}
