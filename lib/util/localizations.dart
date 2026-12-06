import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Os idiomas que entram na build do aplicativo.
///
/// É a mesma lista que o MaterialApp declara em supportedLocales, que o
/// [MyAppLocalizationsDelegate] aceita e que a tela de opções oferece: com uma
/// fonte única, acrescentar uma tradução ao mapa de textos é o bastante para
/// ela aparecer nas três pontas.
///
/// O espanhol entra em duas traduções, uma para cada norma: a da Espanha e a
/// da América Latina — es-419, o código que o CLDR usa para a região. Por isso
/// um idioma é identificado pela etiqueta inteira ("es-ES", "es-419"), e não
/// só pelo código do idioma.
class AppLocales {
  static const List<Locale> supported = [
    Locale("en"),
    Locale("pt"),
    Locale("es", "ES"),
    Locale("es", "419"),
  ];

  /// Nome de cada idioma escrito nele mesmo. Quem está com o app em um idioma
  /// que não entende precisa reconhecer o seu na lista para conseguir voltar,
  /// então estes nomes não são traduzidos.
  static const Map<String, String> displayNames = {
    "en": "English",
    "pt": "Português",
    "es-ES": "Español (España)",
    "es-419": "Español (Latinoamérica)",
  };

  /// Os países de língua espanhola que seguem a norma da Espanha; o resto do
  /// mundo hispanofalante fica com a tradução latino-americana. São os mesmos
  /// que o CLDR pendura em "es" em vez de em "es-419".
  static const Set<String> _europeanSpanishCountries = {"ES", "GQ", "PH"};

  /// A etiqueta de um idioma da build: o código do idioma, mais a região
  /// quando ela separa duas traduções ("es-ES", "es-419").
  static String tagOf(Locale locale) {
    var countryCode = locale.countryCode;
    if (countryCode == null || countryCode.isEmpty) return locale.languageCode;
    return "${locale.languageCode}-$countryCode";
  }

  /// A etiqueta canônica do que está gravado nas configurações, ou vazio
  /// quando não é um idioma desta build — o que inclui o valor vazio, que
  /// significa "seguir o aparelho".
  ///
  /// O banco guarda o texto em caixa baixa, e a etiqueta pode chegar com "_"
  /// no lugar do "-" de quem a montou a partir de um Locale, então a
  /// comparação não depende nem da caixa nem do separador.
  static String tagFor(String? storedTag) {
    if (storedTag == null) return "";
    var normalized = storedTag.trim().toLowerCase().replaceAll("_", "-");
    if (normalized.isEmpty) return "";
    for (var locale in supported) {
      if (tagOf(locale).toLowerCase() == normalized) return tagOf(locale);
    }
    return "";
  }

  static bool isSupported(String? storedTag) => tagFor(storedTag).isNotEmpty;

  /// O idioma gravado nas configurações como [Locale], ou nulo para seguir o
  /// aparelho — o que também vale para uma etiqueta que esta build não tem,
  /// caso o app seja instalado por cima de uma versão com mais traduções.
  static Locale? localeFor(String? storedTag) {
    var tag = tagFor(storedTag);
    if (tag.isEmpty) return null;
    return supported.firstWhere((locale) => tagOf(locale) == tag);
  }

  /// O idioma da build que atende [locale], ou nulo quando nenhum atende.
  ///
  /// Comparar o código do idioma não basta desde que existem duas traduções em
  /// espanhol: o aparelho chega aqui como es-MX, es-AR, es-US… e nenhum deles
  /// é igual a uma das duas. Sem região, ou em um país que segue a norma
  /// europeia, vale a tradução da Espanha; o resto fica com a
  /// latino-americana.
  static Locale? resolve(Locale? locale) {
    if (locale == null) return null;
    for (var supportedLocale in supported) {
      if (supportedLocale == locale) return supportedLocale;
    }
    if (locale.languageCode == "es") {
      var countryCode = locale.countryCode?.toUpperCase() ?? "";
      return countryCode.isEmpty ||
              _europeanSpanishCountries.contains(countryCode)
          ? const Locale("es", "ES")
          : const Locale("es", "419");
    }
    for (var supportedLocale in supported) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return supportedLocale;
      }
    }
    return null;
  }

  /// O idioma a usar entre os que o aparelho pede, na ordem de preferência
  /// dele, com o primeiro da build como reserva — o mesmo que o Flutter faz
  /// quando nada corresponde.
  ///
  /// Vai no localeListResolutionCallback do MaterialApp: a escolha padrão do
  /// Flutter, sem país correspondente, daria a primeira variante de espanhol
  /// da lista para todo mundo, isto é, a da Espanha também para quem está no
  /// México.
  static Locale resolveDeviceLocales(
      List<Locale>? deviceLocales, Iterable<Locale> supportedLocales) {
    for (var deviceLocale in deviceLocales ?? const <Locale>[]) {
      var resolved = resolve(deviceLocale);
      if (resolved != null) return resolved;
    }
    return supportedLocales.first;
  }

  /// O nome a mostrar para uma etiqueta de idioma, com a própria etiqueta como
  /// último recurso.
  static String displayNameOf(String tag) => displayNames[tagFor(tag)] ?? tag;
}

class MyAppLocalizations {
  MyAppLocalizations(this.locale) : _values = _valuesFor(locale);

  final Locale locale;

  /// Os textos do idioma resolvido, guardados na construção: os getters são
  /// muitos e são lidos a cada quadro, e o locale de uma instância não muda.
  final Map<String, String> _values;

  static MyAppLocalizations? of(BuildContext context) {
    return Localizations.of<MyAppLocalizations>(context, MyAppLocalizations);
  }

  /// Os textos do idioma da build que atende [locale]. Um idioma que não está
  /// na build cai no primeiro da lista, em vez de deixar a interface sem
  /// nenhum texto — o delegate não carrega um locale desses, mas a classe
  /// também é construída direto nos testes.
  static Map<String, String> _valuesFor(Locale locale) {
    var resolved = AppLocales.resolve(locale) ?? AppLocales.supported.first;
    return _localizedValues[AppLocales.tagOf(resolved)]!;
  }

  static Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'conversionButtonLabel': 'Conversions',
      'conversionPageTitle': "Currency Conversion",
      'homePageHeadsUpText': 'Exchange rates in %s',
      'homeReorderHintLabel': 'Press and hold a quote to rearrange the grid, '
          'or drag it onto the bin to remove it.',
      'homeReorderMoveEarlierLabel': 'Move one position back',
      'homeReorderMoveLaterLabel': 'Move one position forward',
      'homeRemoveDropZoneLabel': 'Drop here to remove',
      'homeRemoveCardLabel': 'Remove from the home screen',
      'homeAddCurrencyCardLabel': 'Add currency',
      'conversionMultiplierHint': 'Amount',
      'conversionPageExplanationText': 'Insert the amount value of the currency '
          'that will be converted, selected a currency to be converted and the '
          'currency that it will be converted to.',
      'conversionFromLabel': 'From',
      'conversionToLabel': 'To',
      'conversionSwapTooltip': 'Swap currencies',
      'conversionClearAmountTooltip': 'Clear amount',
      'conversionInvalidAmountError': 'Enter a valid amount',
      'conversionCurrencyPickerTitle': 'Choose a currency',
      'conversionCurrencySearchHint': 'Search by name or code',
      'conversionCurrencyNotFoundLabel': 'No currency found',
      'conversionCurrencyPickerYoursLabel': 'Your currencies',
      'conversionCurrencyPickerOthersLabel': 'All currencies',
      'conversionRateUnavailableLabel': 'Exchange rate unavailable',
      'conversionCopyResultTooltip': 'Copy result',
      'conversionResultCopiedLabel': 'Result copied',
      'conversionHistorySectionLabel': 'Last %s days',
      'conversionHistoryUnavailableLabel': 'No history for this period',
      'mainCurrenciesBottomNavItemLabel': 'Currencies',
      'currencyHistoryBottomNavItemLabel': 'History',
      'configBottomNavItemLabel': 'Options',
      'aboutBottomNavItemLabel': 'About',
      'currencyHistoryFromDateLabel': 'From',
      'currencyHistoryToDateLabel': 'Until',
      'currencyHistoryCurrenciesSectionLabel': 'Currencies',
      'currencyHistoryCryptocurrenciesSectionLabel': 'Cryptocurrencies',
      'noDataLabel': 'No Data',
      'getCurrencyHistoryBtnLabel': 'Get history',
      'currencyHistoryPeriodOptionLabel': '%s days',
      'overrideDefaultCurrencySwitchLabel': 'Override default currency',
      'selectedOverrideCurrencyLabel': 'Currency',
      'homeCurrenciesPickerTitle': 'Quotes shown as bubbles',
      'homeCurrenciesPickerDescription':
          'The first currency chosen gets the big bubble.',
      'homeCurrenciesSelectedCountLabel': '%s selected',
      'homeCurrenciesEmptySelectionLabel': 'Choose at least one currency',
      'homeCurrenciesSaveBtnLabel': 'Save',
      'appLanguageSettingLabel': 'App language',
      'appLanguageSystemOptionLabel': 'System language',
      'appConfigurationsSectionLabel': 'App Configurations',
      'pwaInstallSectionLabel': 'Install on this device',
      'pwaInstallCardLabel': 'Install app',
      'pwaInstallCardDescription':
          'Add Cotação Direta to your device and open it from its own icon, '
          'without the browser bar.',
      'pwaInstallBtnLabel': 'Install',
      'pwaInstallIosCardDescription':
          'On iPhone and iPad the app is installed from the Safari share menu.',
      'pwaInstallIosBtnLabel': 'How to install',
      'pwaInstallIosDialogTitle': 'Add to Home Screen',
      'pwaInstallIosDialogBody':
          'In Safari, tap the share button at the bottom of the screen, choose '
          '"Add to Home Screen" and confirm. Cotação Direta then shows up '
          'among your apps.',
      'pwaInstallIosDialogCloseBtnLabel': 'Got it',
      'pwaInstallAcceptedLabel': 'App installed',
      'pwaInstallDismissedLabel': 'Installation cancelled',
      'aboutAppDescription': 'A simple app that shows the exchange rate of '
          'the main currencies against the Brazilian real.',
      'aboutVersionLabel': 'Version',
      'aboutDeveloperLabel': 'Developed by',
      'aboutSourceCodeLabel': 'Source code',
      'aboutCreditsSectionLabel': 'Credits',
      'aboutCreditsDescription':
          'Cotação Direta is built on the work of other people. The licences '
          'below require the copyright notice to be kept, so here it is, with '
          'our thanks to every author.',
      'aboutCreditsDataSourcesLabel': 'Data sources',
      'aboutCreditsFontsAndIconsLabel': 'Fonts and icons',
      'aboutCreditsSoftwareLabel': 'Open source software',
      'aboutCreditsLicensesCardLabel': 'Full licences',
      'aboutCreditsLicensesCardDescription':
          'The complete licence text of every bundled package',
      'currencyAlertsBottomNavItemLabel': 'Alerts',
      'currencyAlertsSectionLabel': 'Exchange rate alerts',
      'currencyAlertEmptyListLabel':
          'No alerts yet. Tap the button below to create one.',
      'addCurrencyAlertBtnLabel': 'New alert',
      'addCurrencyAlertDialogTitle': 'New exchange rate alert',
      'currencyAlertCurrencyLabel': 'Currency',
      'currencyAlertConditionLabel': 'Condition',
      'currencyAlertConditionAbove': 'Rises above',
      'currencyAlertConditionBelow': 'Falls below',
      'currencyAlertTargetValueLabel': 'Target value',
      'currencyAlertInvalidValueError': 'Enter a valid value',
      'currencyAlertSaveBtnLabel': 'Save',
      'currencyAlertCancelBtnLabel': 'Cancel',
      'currencyAlertTriggeredLabel': 'Triggered',
      'currencyAlertActiveLabel': 'Waiting',
      'currencyAlertDeleteTooltip': 'Delete',
      'currencyAlertNotificationTitle': 'Exchange rate alert',
      'currencyAlertNotificationBody': '%s reached %s',
      'notificationPermissionCardLabel': 'Alert notifications',
      'notificationPermissionCardDescription':
          'Allow notifications to be told when an alert is reached. Alerts '
              'are checked while the app is open.',
      'notificationPermissionBtnLabel': 'Allow',
      'notificationPermissionDeniedDescription':
          'Notifications are blocked. Allow them again in this browser\'s '
              'site settings to be told when an alert is reached.',
      'notificationPermissionIosDescription':
          'On iPhone and iPad notifications only work with the app added to '
              'the Home Screen. Install it from the Safari share menu and '
              'open it from its icon.',
      'notificationPermissionGrantedLabel': 'Notifications enabled',
      'notificationPermissionRefusedLabel': 'Notifications not enabled',
      'aiInsightsBottomNavItemLabel': 'AI',
      'aiInsightsSectionLabel': 'AI analysis on your phone',
      'aiInsightsDescription': 'The app goes over the quotes it has already '
          'downloaded to show how the asset has been doing and what may come '
          'next. Everything is worked out on your phone, and nothing is sent '
          'anywhere.',
      'aiInsightsAssetLabel': 'Asset',
      'aiInsightsAssetPickerTitle': 'Choose an asset',
      'aiInsightsAssetNotFoundLabel': 'No asset found',
      'aiInsightsHorizonLabel': 'How far ahead to look',
      'aiInsightsHorizonOptionLabel': '%s days',
      'aiInsightsAmountLabel': 'How much you would put in (optional)',
      'aiInsightsAnalyzeBtnLabel': 'Analyse',
      'aiInsightsRunningLabel': 'Going over the quotes…',
      'aiInsightsEmptyLabel': 'Pick an asset and tap Analyse.',
      'aiInsightsNoDataError': 'No quotes found for this asset.',
      'aiInsightsInsufficientDataError':
          'There are not enough past quotes for this asset yet.',
      'aiInsightsFailureError': 'The analysis could not be completed.',
      'aiInsightsModelMissingError': 'Download the forecasting model first.',
      'aiInsightsSummarySectionLabel': 'How it has been going',
      'aiInsightsProjectionSectionLabel': 'What may come next',
      'aiInsightsInsightsSectionLabel': 'What this means',
      'aiInsightsModelSectionLabel': 'How much to trust this',
      'aiInsightsLastPriceLabel': 'Price today',
      'aiInsightsWeeklyChangeLabel': 'Last 7 days',
      'aiInsightsMonthlyChangeLabel': 'Last 30 days',
      'aiInsightsVolatilityLabel': 'How much it swings',
      'aiInsightsVolatilityHint': 'over a year; the bigger, the bumpier',
      'aiInsightsRsiLabel': 'Recent strength',
      'aiInsightsRsiHint':
          'from 0 to 100; over 70 is pricey, under 30 is cheap',
      'aiInsightsDrawdownLabel': 'Biggest fall from a peak',
      'aiInsightsTrendLabel': 'Pace over a year',
      'aiInsightsTrendFitLabel': 'How steady that pace is',
      'aiInsightsTrendFitHint':
          'from 0 to 1; the bigger, the straighter the line',
      'aiInsightsProjectedPriceLabel': 'Price in %s days',
      'aiInsightsProjectedChangeLabel': 'Difference from today',
      'aiInsightsConfidenceBandLabel': 'Likely range (%s of the time)',
      'aiInsightsAmountProjectionLabel': 'What you would have',
      'aiInsightsAmountProjectionHint': 'putting in %s today',
      'aiInsightsModelNameLabel': 'Model',
      'aiInsightsModelSamplesLabel': 'Quotes read',
      'aiInsightsModelSkillLabel': 'Better than a plain guess',
      'aiInsightsModelSkillHint': 'zero means it added nothing',
      'aiInsightsModelBacktestsLabel': 'Tests against the past',
      'aiInsightsModelUnevaluatedLabel': 'There is too little history here to '
          'test the model against the past, so read the projection with extra '
          'care.',
      'aiInsightsDisclaimerLabel': 'These are estimates worked out on your '
          'phone from past prices. Nobody can know the future, so do not take '
          'them as investment advice.',
      'aiInsightsChartHistoryLabel': 'So far',
      'aiInsightsChartProjectionLabel': 'What may come',
      'aiModelSectionLabel': 'Forecasting model',
      'aiModelDescription': 'Projections come from %s, an open model published '
          'by Amazon on Hugging Face. It is downloaded once (%s) and from then '
          'on runs only on this device, even offline.',
      'aiModelDownloadBtnLabel': 'Download model',
      'aiModelDownloadingLabel': 'Downloading… %s',
      'aiModelCheckingLabel': 'Looking for the model…',
      'aiModelInstalledLabel': 'Ready on this device.',
      'aiModelFailedLabel':
          'The download did not finish. Check your connection and try again.',
      'aiModelDeleteBtnLabel': 'Remove',
      'aiInsightTrendUp': 'It has been going up: %s in the last %s days.',
      'aiInsightTrendDown': 'It has been going down: %s in the last %s days.',
      'aiInsightTrendSideways':
          'It has been holding steady: %s in the last %s days.',
      'aiInsightMomentumOverbought': 'It has climbed fast lately and may be '
          'getting expensive (strength at %s out of 100).',
      'aiInsightMomentumOversold': 'It has dropped fast lately and may be '
          'getting cheap (strength at %s out of 100).',
      'aiInsightMomentumNeutral':
          'Rises and falls are balanced right now (strength at %s out of 100).',
      'aiInsightVolatilityHigh': 'The price moves a lot (%s over a year), so '
          'what comes next is harder to pin down.',
      'aiInsightVolatilityLow': 'The price moves little (%s over a year), so '
          'big surprises are less likely.',
      'aiInsightProjectionUp':
          'The app expects a rise of %s in %s days, to around %s.',
      'aiInsightProjectionDown':
          'The app expects a fall of %s in %s days, to around %s.',
      'aiInsightProjectionStable':
          'The app expects little change in %s days, staying around %s.',
      'aiInsightDrawdown':
          'At its worst it lost %s from the highest price of the period.',
      'aiInsightConfidenceGood': 'In testing, the app came %s closer to the '
          'real prices than a plain guess.',
      'aiInsightConfidenceLow': 'In testing, the app did no better than a '
          'plain guess, so read what comes next with care.',
      'aiInsightDataLimited': 'There is little history here (%s quotes), so '
          'the model could not be tested against the past.',
    },
    'pt': {
      'conversionButtonLabel': "Conversões",
      'conversionPageTitle': "Conversão de Moedas",
      'homePageHeadsUpText': "Cotações em %s",
      'homeReorderHintLabel': 'Segure uma cotação para reorganizar a grade '
          'ou arraste-a até a lixeira para removê-la.',
      'homeReorderMoveEarlierLabel': 'Mover uma posição para trás',
      'homeReorderMoveLaterLabel': 'Mover uma posição para frente',
      'homeRemoveDropZoneLabel': 'Solte aqui para remover',
      'homeRemoveCardLabel': 'Remover da tela inicial',
      'homeAddCurrencyCardLabel': 'Adicionar moeda',
      'conversionMultiplierHint': 'Quantidade',
      'conversionPageExplanationText': 'Insira a quantidade da moeda que será '
          'convertida, selecionada a moeda que será convertida e a moeda para '
          'a qual será feita a conversão.',
      'conversionFromLabel': 'De',
      'conversionToLabel': 'Para',
      'conversionSwapTooltip': 'Inverter as moedas',
      'conversionClearAmountTooltip': 'Limpar a quantidade',
      'conversionInvalidAmountError': 'Informe um valor válido',
      'conversionCurrencyPickerTitle': 'Escolha a moeda',
      'conversionCurrencySearchHint': 'Busque pelo nome ou código',
      'conversionCurrencyNotFoundLabel': 'Nenhuma moeda encontrada',
      'conversionCurrencyPickerYoursLabel': 'Suas moedas',
      'conversionCurrencyPickerOthersLabel': 'Todas as moedas',
      'conversionRateUnavailableLabel': 'Cotação indisponível',
      'conversionCopyResultTooltip': 'Copiar o resultado',
      'conversionResultCopiedLabel': 'Resultado copiado',
      'conversionHistorySectionLabel': 'Últimos %s dias',
      'conversionHistoryUnavailableLabel': 'Sem histórico para o período',
      'mainCurrenciesBottomNavItemLabel': 'Moedas',
      'currencyHistoryBottomNavItemLabel': 'Histórico',
      'configBottomNavItemLabel': 'Opções',
      'aboutBottomNavItemLabel': 'Sobre',
      'currencyHistoryFromDateLabel': 'De',
      'currencyHistoryToDateLabel': 'Até',
      'currencyHistoryCurrenciesSectionLabel': 'Moedas',
      'currencyHistoryCryptocurrenciesSectionLabel': 'Criptomoedas',
      'noDataLabel': 'Sem Dados',
      'getCurrencyHistoryBtnLabel': 'Obter histórico',
      'currencyHistoryPeriodOptionLabel': '%s dias',
      'overrideDefaultCurrencySwitchLabel': 'Sobrescrever moeda padrão',
      'selectedOverrideCurrencyLabel': 'Moeda',
      'homeCurrenciesPickerTitle': 'Cotações mostradas em bolhas',
      'homeCurrenciesPickerDescription':
          'A primeira moeda escolhida fica na bolha de destaque.',
      'homeCurrenciesSelectedCountLabel': '%s escolhidas',
      'homeCurrenciesEmptySelectionLabel': 'Escolha pelo menos uma moeda',
      'homeCurrenciesSaveBtnLabel': 'Salvar',
      'appLanguageSettingLabel': 'Idioma do aplicativo',
      'appLanguageSystemOptionLabel': 'Idioma do sistema',
      'appConfigurationsSectionLabel': 'Configurações do Aplicativo',
      'pwaInstallSectionLabel': 'Instalar no aparelho',
      'pwaInstallCardLabel': 'Instalar aplicativo',
      'pwaInstallCardDescription':
          'Adicione o Cotação Direta ao seu aparelho e abra pelo ícone dele, '
          'sem a barra do navegador.',
      'pwaInstallBtnLabel': 'Instalar',
      'pwaInstallIosCardDescription':
          'No iPhone e no iPad a instalação é feita pelo menu de compartilhar '
          'do Safari.',
      'pwaInstallIosBtnLabel': 'Como instalar',
      'pwaInstallIosDialogTitle': 'Adicionar à Tela de Início',
      'pwaInstallIosDialogBody':
          'No Safari, toque no botão de compartilhar, na parte de baixo da '
          'tela, escolha "Adicionar à Tela de Início" e confirme. O Cotação '
          'Direta passa a aparecer junto dos seus aplicativos.',
      'pwaInstallIosDialogCloseBtnLabel': 'Entendi',
      'pwaInstallAcceptedLabel': 'Aplicativo instalado',
      'pwaInstallDismissedLabel': 'Instalação cancelada',
      'aboutAppDescription': 'Um aplicativo simples que mostra a cotação das '
          'principais moedas frente ao real.',
      'aboutVersionLabel': 'Versão',
      'aboutDeveloperLabel': 'Desenvolvido por',
      'aboutSourceCodeLabel': 'Código fonte',
      'aboutCreditsSectionLabel': 'Créditos',
      'aboutCreditsDescription':
          'O Cotação Direta é feito em cima do trabalho de outras pessoas. As '
          'licenças abaixo pedem que o aviso de direito autoral seja mantido, '
          'então aqui está ele, com o nosso agradecimento a cada autor.',
      'aboutCreditsDataSourcesLabel': 'Fontes de dados',
      'aboutCreditsFontsAndIconsLabel': 'Fontes e ícones',
      'aboutCreditsSoftwareLabel': 'Software de código aberto',
      'aboutCreditsLicensesCardLabel': 'Licenças completas',
      'aboutCreditsLicensesCardDescription':
          'O texto integral da licença de cada pacote embarcado',
      'currencyAlertsBottomNavItemLabel': 'Alertas',
      'currencyAlertsSectionLabel': 'Alertas de câmbio',
      'currencyAlertEmptyListLabel':
          'Nenhum alerta cadastrado. Toque no botão abaixo para criar um.',
      'addCurrencyAlertBtnLabel': 'Novo alerta',
      'addCurrencyAlertDialogTitle': 'Novo alerta de câmbio',
      'currencyAlertCurrencyLabel': 'Moeda',
      'currencyAlertConditionLabel': 'Condição',
      'currencyAlertConditionAbove': 'Subir acima de',
      'currencyAlertConditionBelow': 'Cair abaixo de',
      'currencyAlertTargetValueLabel': 'Valor alvo',
      'currencyAlertInvalidValueError': 'Informe um valor válido',
      'currencyAlertSaveBtnLabel': 'Salvar',
      'currencyAlertCancelBtnLabel': 'Cancelar',
      'currencyAlertTriggeredLabel': 'Disparado',
      'currencyAlertActiveLabel': 'Aguardando',
      'currencyAlertDeleteTooltip': 'Excluir',
      'currencyAlertNotificationTitle': 'Alerta de câmbio',
      'currencyAlertNotificationBody': '%s atingiu %s',
      'notificationPermissionCardLabel': 'Notificações dos alertas',
      'notificationPermissionCardDescription':
          'Permita as notificações para ser avisado quando um alerta for '
              'atingido. Os alertas são conferidos enquanto o app está aberto.',
      'notificationPermissionBtnLabel': 'Permitir',
      'notificationPermissionDeniedDescription':
          'As notificações estão bloqueadas. Libere-as nas configurações do '
              'site, neste navegador, para voltar a ser avisado quando um '
              'alerta for atingido.',
      'notificationPermissionIosDescription':
          'No iPhone e no iPad as notificações só funcionam com o app '
              'adicionado à Tela de Início. Instale-o pelo menu Compartilhar '
              'do Safari e abra pelo ícone.',
      'notificationPermissionGrantedLabel': 'Notificações ativadas',
      'notificationPermissionRefusedLabel': 'Notificações não ativadas',
      'aiInsightsBottomNavItemLabel': 'IA',
      'aiInsightsSectionLabel': 'Análise com IA no seu aparelho',
      'aiInsightsDescription': 'O app olha as cotações que já baixou para '
          'mostrar como o ativo vem se comportando e o que pode vir pela '
          'frente. Tudo é calculado no seu celular, e nada é enviado para '
          'lugar nenhum.',
      'aiInsightsAssetLabel': 'Ativo',
      'aiInsightsAssetPickerTitle': 'Escolha o ativo',
      'aiInsightsAssetNotFoundLabel': 'Nenhum ativo encontrado',
      'aiInsightsHorizonLabel': 'Até quando olhar',
      'aiInsightsHorizonOptionLabel': '%s dias',
      'aiInsightsAmountLabel': 'Quanto você aplicaria (opcional)',
      'aiInsightsAnalyzeBtnLabel': 'Analisar',
      'aiInsightsRunningLabel': 'Olhando as cotações…',
      'aiInsightsEmptyLabel': 'Escolha um ativo e toque em Analisar.',
      'aiInsightsNoDataError': 'Nenhuma cotação encontrada para este ativo.',
      'aiInsightsInsufficientDataError':
          'Ainda não há cotações passadas suficientes para este ativo.',
      'aiInsightsFailureError': 'Não foi possível concluir a análise.',
      'aiInsightsModelMissingError': 'Baixe o modelo de previsão primeiro.',
      'aiInsightsSummarySectionLabel': 'Como vem se comportando',
      'aiInsightsProjectionSectionLabel': 'O que pode vir pela frente',
      'aiInsightsInsightsSectionLabel': 'O que isso quer dizer',
      'aiInsightsModelSectionLabel': 'O quanto confiar nisso',
      'aiInsightsLastPriceLabel': 'Preço hoje',
      'aiInsightsWeeklyChangeLabel': 'Últimos 7 dias',
      'aiInsightsMonthlyChangeLabel': 'Últimos 30 dias',
      'aiInsightsVolatilityLabel': 'O quanto balança',
      'aiInsightsVolatilityHint': 'no ano; quanto maior, mais sobe e desce',
      'aiInsightsRsiLabel': 'Força recente',
      'aiInsightsRsiHint':
          'de 0 a 100; acima de 70 está caro, abaixo de 30 está barato',
      'aiInsightsDrawdownLabel': 'Maior queda a partir de um topo',
      'aiInsightsTrendLabel': 'Ritmo no ano',
      'aiInsightsTrendFitLabel': 'O quanto esse ritmo é firme',
      'aiInsightsTrendFitHint':
          'de 0 a 1; quanto maior, mais parecido com uma reta',
      'aiInsightsProjectedPriceLabel': 'Preço em %s dias',
      'aiInsightsProjectedChangeLabel': 'Diferença para hoje',
      'aiInsightsConfidenceBandLabel': 'Faixa provável (%s das vezes)',
      'aiInsightsAmountProjectionLabel': 'Quanto você teria',
      'aiInsightsAmountProjectionHint': 'aplicando %s hoje',
      'aiInsightsModelNameLabel': 'Modelo',
      'aiInsightsModelSamplesLabel': 'Cotações lidas',
      'aiInsightsModelSkillLabel': 'Melhor que um palpite simples',
      'aiInsightsModelSkillHint': 'zero quer dizer que não acrescentou nada',
      'aiInsightsModelBacktestsLabel': 'Testes com o passado',
      'aiInsightsModelUnevaluatedLabel': 'Há pouco histórico aqui para testar '
          'o modelo com o passado, então olhe a projeção com cuidado '
          'redobrado.',
      'aiInsightsDisclaimerLabel': 'São estimativas calculadas no seu aparelho '
          'a partir de preços passados. Ninguém consegue saber o futuro, então '
          'não tome isso como recomendação de investimento.',
      'aiInsightsChartHistoryLabel': 'Até agora',
      'aiInsightsChartProjectionLabel': 'O que pode vir',
      'aiModelSectionLabel': 'Modelo de previsão',
      'aiModelDescription': 'As projeções vêm do %s, um modelo aberto '
          'publicado pela Amazon no Hugging Face. Ele é baixado uma vez (%s) e '
          'daí em diante roda só neste aparelho, mesmo sem internet.',
      'aiModelDownloadBtnLabel': 'Baixar modelo',
      'aiModelDownloadingLabel': 'Baixando… %s',
      'aiModelCheckingLabel': 'Procurando o modelo…',
      'aiModelInstalledLabel': 'Pronto neste aparelho.',
      'aiModelFailedLabel':
          'O download não terminou. Confira a conexão e tente de novo.',
      'aiModelDeleteBtnLabel': 'Remover',
      'aiInsightTrendUp': 'Vem subindo: %s nos últimos %s dias.',
      'aiInsightTrendDown': 'Vem caindo: %s nos últimos %s dias.',
      'aiInsightTrendSideways': 'Vem se mantendo: %s nos últimos %s dias.',
      'aiInsightMomentumOverbought': 'Subiu rápido nos últimos dias e pode '
          'estar ficando caro (força em %s de 100).',
      'aiInsightMomentumOversold': 'Caiu rápido nos últimos dias e pode estar '
          'ficando barato (força em %s de 100).',
      'aiInsightMomentumNeutral':
          'Altas e quedas estão equilibradas no momento (força em %s de 100).',
      'aiInsightVolatilityHigh': 'O preço balança bastante (%s no ano), então '
          'o que vem pela frente é mais difícil de cravar.',
      'aiInsightVolatilityLow': 'O preço balança pouco (%s no ano), então '
          'grandes surpresas são menos prováveis.',
      'aiInsightProjectionUp':
          'O app espera alta de %s em %s dias, para perto de %s.',
      'aiInsightProjectionDown':
          'O app espera queda de %s em %s dias, para perto de %s.',
      'aiInsightProjectionStable':
          'O app espera pouca mudança em %s dias, em torno de %s.',
      'aiInsightDrawdown':
          'No pior momento, chegou a perder %s do preço mais alto do período.',
      'aiInsightConfidenceGood': 'Nos testes, o app chegou %s mais perto dos '
          'preços reais do que um palpite simples.',
      'aiInsightConfidenceLow': 'Nos testes, o app não foi melhor que um '
          'palpite simples, então olhe o que vem pela frente com cautela.',
      'aiInsightDataLimited': 'Há pouco histórico aqui (%s cotações), então '
          'não deu para testar o modelo com o passado.',
    },
    // O espanhol da Espanha. A diferença para o de baixo é de vocabulário —
    // "ajustes" e "móvil" aqui, "configuración" e "celular" lá — e do tempo
    // verbal do passado, que na Espanha costuma ser composto.
    'es-ES': {
      'conversionButtonLabel': 'Conversiones',
      'conversionPageTitle': 'Conversión de divisas',
      'homePageHeadsUpText': 'Cotizaciones en %s',
      'homeReorderHintLabel': 'Mantén pulsada una cotización para reorganizar '
          'la cuadrícula o arrástrala a la papelera para quitarla.',
      'homeReorderMoveEarlierLabel': 'Mover una posición hacia atrás',
      'homeReorderMoveLaterLabel': 'Mover una posición hacia delante',
      'homeRemoveDropZoneLabel': 'Suelta aquí para quitar',
      'homeRemoveCardLabel': 'Quitar de la pantalla de inicio',
      'homeAddCurrencyCardLabel': 'Añadir divisa',
      'conversionMultiplierHint': 'Cantidad',
      'conversionPageExplanationText': 'Introduce la cantidad de la divisa que '
          'se va a convertir, elige esa divisa y la divisa a la que quieres '
          'convertirla.',
      'conversionFromLabel': 'De',
      'conversionToLabel': 'A',
      'conversionSwapTooltip': 'Invertir las divisas',
      'conversionClearAmountTooltip': 'Borrar la cantidad',
      'conversionInvalidAmountError': 'Introduce un valor válido',
      'conversionCurrencyPickerTitle': 'Elige una divisa',
      'conversionCurrencySearchHint': 'Busca por nombre o código',
      'conversionCurrencyNotFoundLabel': 'No se ha encontrado ninguna divisa',
      'conversionCurrencyPickerYoursLabel': 'Tus divisas',
      'conversionCurrencyPickerOthersLabel': 'Todas las divisas',
      'conversionRateUnavailableLabel': 'Cotización no disponible',
      'conversionCopyResultTooltip': 'Copiar el resultado',
      'conversionResultCopiedLabel': 'Resultado copiado',
      'conversionHistorySectionLabel': 'Últimos %s días',
      'conversionHistoryUnavailableLabel': 'Sin historial para el periodo',
      'mainCurrenciesBottomNavItemLabel': 'Divisas',
      'currencyHistoryBottomNavItemLabel': 'Histórico',
      'configBottomNavItemLabel': 'Ajustes',
      'aboutBottomNavItemLabel': 'Acerca de',
      'currencyHistoryFromDateLabel': 'Desde',
      'currencyHistoryToDateLabel': 'Hasta',
      'currencyHistoryCurrenciesSectionLabel': 'Divisas',
      'currencyHistoryCryptocurrenciesSectionLabel': 'Criptomonedas',
      'noDataLabel': 'Sin datos',
      'getCurrencyHistoryBtnLabel': 'Obtener el histórico',
      'currencyHistoryPeriodOptionLabel': '%s días',
      'overrideDefaultCurrencySwitchLabel': 'Sustituir la divisa por defecto',
      'selectedOverrideCurrencyLabel': 'Divisa',
      'homeCurrenciesPickerTitle': 'Cotizaciones mostradas en burbujas',
      'homeCurrenciesPickerDescription':
          'La primera divisa elegida ocupa la burbuja destacada.',
      'homeCurrenciesSelectedCountLabel': '%s seleccionadas',
      'homeCurrenciesEmptySelectionLabel': 'Elige al menos una divisa',
      'homeCurrenciesSaveBtnLabel': 'Guardar',
      'appLanguageSettingLabel': 'Idioma de la aplicación',
      'appLanguageSystemOptionLabel': 'Idioma del sistema',
      'appConfigurationsSectionLabel': 'Ajustes de la aplicación',
      'pwaInstallSectionLabel': 'Instalar en este dispositivo',
      'pwaInstallCardLabel': 'Instalar la aplicación',
      'pwaInstallCardDescription':
          'Añade Cotação Direta a tu dispositivo y ábrelo desde su propio '
          'icono, sin la barra del navegador.',
      'pwaInstallBtnLabel': 'Instalar',
      'pwaInstallIosCardDescription':
          'En el iPhone y el iPad la instalación se hace desde el menú de '
          'compartir de Safari.',
      'pwaInstallIosBtnLabel': 'Cómo instalar',
      'pwaInstallIosDialogTitle': 'Añadir a pantalla de inicio',
      'pwaInstallIosDialogBody':
          'En Safari, pulsa el botón de compartir, en la parte inferior de la '
          'pantalla, elige "Añadir a pantalla de inicio" y confirma. Cotação '
          'Direta aparecerá junto a tus aplicaciones.',
      'pwaInstallIosDialogCloseBtnLabel': 'Entendido',
      'pwaInstallAcceptedLabel': 'Aplicación instalada',
      'pwaInstallDismissedLabel': 'Instalación cancelada',
      'aboutAppDescription': 'Una aplicación sencilla que muestra la '
          'cotización de las principales divisas frente al real brasileño.',
      'aboutVersionLabel': 'Versión',
      'aboutDeveloperLabel': 'Desarrollado por',
      'aboutSourceCodeLabel': 'Código fuente',
      'aboutCreditsSectionLabel': 'Créditos',
      'aboutCreditsDescription':
          'Cotação Direta está construido sobre el trabajo de otras personas. '
          'Las licencias de abajo piden que se conserve el aviso de derechos '
          'de autor, así que aquí está, con nuestro agradecimiento a cada '
          'autor.',
      'aboutCreditsDataSourcesLabel': 'Fuentes de datos',
      'aboutCreditsFontsAndIconsLabel': 'Tipografías e iconos',
      'aboutCreditsSoftwareLabel': 'Software de código abierto',
      'aboutCreditsLicensesCardLabel': 'Licencias completas',
      'aboutCreditsLicensesCardDescription':
          'El texto íntegro de la licencia de cada paquete incluido',
      'currencyAlertsBottomNavItemLabel': 'Alertas',
      'currencyAlertsSectionLabel': 'Alertas de cambio',
      'currencyAlertEmptyListLabel':
          'Todavía no hay alertas. Pulsa el botón de abajo para crear una.',
      'addCurrencyAlertBtnLabel': 'Nueva alerta',
      'addCurrencyAlertDialogTitle': 'Nueva alerta de cambio',
      'currencyAlertCurrencyLabel': 'Divisa',
      'currencyAlertConditionLabel': 'Condición',
      'currencyAlertConditionAbove': 'Suba por encima de',
      'currencyAlertConditionBelow': 'Baje por debajo de',
      'currencyAlertTargetValueLabel': 'Valor objetivo',
      'currencyAlertInvalidValueError': 'Introduce un valor válido',
      'currencyAlertSaveBtnLabel': 'Guardar',
      'currencyAlertCancelBtnLabel': 'Cancelar',
      'currencyAlertTriggeredLabel': 'Activada',
      'currencyAlertActiveLabel': 'En espera',
      'currencyAlertDeleteTooltip': 'Eliminar',
      'currencyAlertNotificationTitle': 'Alerta de cambio',
      'currencyAlertNotificationBody': '%s ha alcanzado %s',
      'notificationPermissionCardLabel': 'Notificaciones de las alertas',
      'notificationPermissionCardDescription':
          'Permite las notificaciones para saber cuándo se alcanza una '
              'alerta. Las alertas se comprueban mientras la aplicación está '
              'abierta.',
      'notificationPermissionBtnLabel': 'Permitir',
      'notificationPermissionDeniedDescription':
          'Las notificaciones están bloqueadas. Vuelve a permitirlas en los '
              'ajustes del sitio de este navegador para recibir el aviso '
              'cuando se alcance una alerta.',
      'notificationPermissionIosDescription':
          'En el iPhone y el iPad las notificaciones solo funcionan con la '
              'aplicación añadida a la pantalla de inicio. Instálala desde el '
              'menú Compartir de Safari y ábrela desde su icono.',
      'notificationPermissionGrantedLabel': 'Notificaciones activadas',
      'notificationPermissionRefusedLabel': 'Notificaciones no activadas',
      'aiInsightsBottomNavItemLabel': 'IA',
      'aiInsightsSectionLabel': 'Análisis con IA en tu móvil',
      'aiInsightsDescription': 'La app repasa las cotizaciones que ya ha '
          'descargado para enseñarte cómo se ha comportado el activo y qué '
          'puede venir. Todo se calcula en tu móvil, y no se envía nada a '
          'ninguna parte.',
      'aiInsightsAssetLabel': 'Activo',
      'aiInsightsAssetPickerTitle': 'Elige un activo',
      'aiInsightsAssetNotFoundLabel': 'No se ha encontrado ningún activo',
      'aiInsightsHorizonLabel': 'Hasta cuándo mirar',
      'aiInsightsHorizonOptionLabel': '%s días',
      'aiInsightsAmountLabel': 'Cuánto invertirías (opcional)',
      'aiInsightsAnalyzeBtnLabel': 'Analizar',
      'aiInsightsRunningLabel': 'Repasando las cotizaciones…',
      'aiInsightsEmptyLabel': 'Elige un activo y pulsa Analizar.',
      'aiInsightsNoDataError':
          'No se ha encontrado ninguna cotización de este activo.',
      'aiInsightsInsufficientDataError':
          'Todavía no hay suficientes cotizaciones pasadas de este activo.',
      'aiInsightsFailureError': 'No se ha podido completar el análisis.',
      'aiInsightsModelMissingError': 'Descarga primero el modelo de previsión.',
      'aiInsightsSummarySectionLabel': 'Cómo se ha comportado',
      'aiInsightsProjectionSectionLabel': 'Qué puede venir',
      'aiInsightsInsightsSectionLabel': 'Qué significa esto',
      'aiInsightsModelSectionLabel': 'Cuánto fiarte de esto',
      'aiInsightsLastPriceLabel': 'Precio de hoy',
      'aiInsightsWeeklyChangeLabel': 'Últimos 7 días',
      'aiInsightsMonthlyChangeLabel': 'Últimos 30 días',
      'aiInsightsVolatilityLabel': 'Cuánto se mueve',
      'aiInsightsVolatilityHint': 'en un año; cuanto mayor, más sube y baja',
      'aiInsightsRsiLabel': 'Fuerza reciente',
      'aiInsightsRsiHint': 'de 0 a 100; por encima de 70 está caro, por debajo '
          'de 30 está barato',
      'aiInsightsDrawdownLabel': 'Mayor caída desde un máximo',
      'aiInsightsTrendLabel': 'Ritmo en un año',
      'aiInsightsTrendFitLabel': 'Cuán firme es ese ritmo',
      'aiInsightsTrendFitHint':
          'de 0 a 1; cuanto mayor, más se parece a una recta',
      'aiInsightsProjectedPriceLabel': 'Precio en %s días',
      'aiInsightsProjectedChangeLabel': 'Diferencia con hoy',
      'aiInsightsConfidenceBandLabel': 'Rango probable (%s de las veces)',
      'aiInsightsAmountProjectionLabel': 'Cuánto tendrías',
      'aiInsightsAmountProjectionHint': 'invirtiendo %s hoy',
      'aiInsightsModelNameLabel': 'Modelo',
      'aiInsightsModelSamplesLabel': 'Cotizaciones leídas',
      'aiInsightsModelSkillLabel': 'Mejor que una simple corazonada',
      'aiInsightsModelSkillHint': 'cero significa que no ha aportado nada',
      'aiInsightsModelBacktestsLabel': 'Pruebas con el pasado',
      'aiInsightsModelUnevaluatedLabel': 'Hay muy poco histórico aquí para '
          'probar el modelo con el pasado, así que mira la proyección con '
          'especial cuidado.',
      'aiInsightsDisclaimerLabel': 'Son estimaciones calculadas en tu móvil a '
          'partir de precios pasados. Nadie puede saber el futuro, así que no '
          'lo tomes como una recomendación de inversión.',
      'aiInsightsChartHistoryLabel': 'Hasta ahora',
      'aiInsightsChartProjectionLabel': 'Lo que puede venir',
      'aiModelSectionLabel': 'Modelo de previsión',
      'aiModelDescription': 'Las proyecciones vienen de %s, un modelo abierto '
          'que Amazon publica en Hugging Face. Se descarga una vez (%s) y a '
          'partir de ahí funciona solo en este móvil, incluso sin conexión.',
      'aiModelDownloadBtnLabel': 'Descargar modelo',
      'aiModelDownloadingLabel': 'Descargando… %s',
      'aiModelCheckingLabel': 'Buscando el modelo…',
      'aiModelInstalledLabel': 'Listo en este móvil.',
      'aiModelFailedLabel': 'La descarga no ha terminado. Comprueba la '
          'conexión y vuelve a intentarlo.',
      'aiModelDeleteBtnLabel': 'Eliminar',
      'aiInsightTrendUp': 'Viene subiendo: %s en los últimos %s días.',
      'aiInsightTrendDown': 'Viene bajando: %s en los últimos %s días.',
      'aiInsightTrendSideways': 'Se ha mantenido: %s en los últimos %s días.',
      'aiInsightMomentumOverbought': 'Ha subido rápido estos días y puede '
          'estar poniéndose caro (fuerza en %s de 100).',
      'aiInsightMomentumOversold': 'Ha bajado rápido estos días y puede estar '
          'poniéndose barato (fuerza en %s de 100).',
      'aiInsightMomentumNeutral': 'Subidas y bajadas están equilibradas ahora '
          'mismo (fuerza en %s de 100).',
      'aiInsightVolatilityHigh': 'El precio se mueve bastante (%s en un año), '
          'así que lo que viene es más difícil de precisar.',
      'aiInsightVolatilityLow': 'El precio se mueve poco (%s en un año), así '
          'que las sorpresas grandes son menos probables.',
      'aiInsightProjectionUp':
          'La app espera una subida de %s en %s días, hasta cerca de %s.',
      'aiInsightProjectionDown':
          'La app espera una bajada de %s en %s días, hasta cerca de %s.',
      'aiInsightProjectionStable':
          'La app espera pocos cambios en %s días, alrededor de %s.',
      'aiInsightDrawdown': 'En su peor momento llegó a perder %s desde el '
          'precio más alto del período.',
      'aiInsightConfidenceGood': 'En las pruebas, la app se acercó %s más a '
          'los precios reales que una simple corazonada.',
      'aiInsightConfidenceLow': 'En las pruebas, la app no lo ha hecho mejor '
          'que una simple corazonada, así que mira lo que viene con cautela.',
      'aiInsightDataLimited': 'Hay poco histórico aquí (%s cotizaciones), así '
          'que no se ha podido probar el modelo con el pasado.',
    },
    // O espanhol da América Latina, o es-419 do CLDR: uma tradução só para as
    // Américas, já que as diferenças entre os países de lá são menores do que
    // as que separam qualquer um deles da Espanha.
    'es-419': {
      'conversionButtonLabel': 'Conversiones',
      'conversionPageTitle': 'Conversión de monedas',
      'homePageHeadsUpText': 'Cotizaciones en %s',
      'homeReorderHintLabel': 'Mantén presionada una cotización para '
          'reorganizar la cuadrícula o arrástrala al bote de basura para '
          'quitarla.',
      'homeReorderMoveEarlierLabel': 'Mover una posición hacia atrás',
      'homeReorderMoveLaterLabel': 'Mover una posición hacia adelante',
      'homeRemoveDropZoneLabel': 'Suelta aquí para quitar',
      'homeRemoveCardLabel': 'Quitar de la pantalla de inicio',
      'homeAddCurrencyCardLabel': 'Agregar moneda',
      'conversionMultiplierHint': 'Cantidad',
      'conversionPageExplanationText': 'Ingresa la cantidad de la moneda que '
          'vas a convertir, selecciona esa moneda y la moneda a la que quieres '
          'convertirla.',
      'conversionFromLabel': 'De',
      'conversionToLabel': 'A',
      'conversionSwapTooltip': 'Invertir las monedas',
      'conversionClearAmountTooltip': 'Borrar la cantidad',
      'conversionInvalidAmountError': 'Ingresa un valor válido',
      'conversionCurrencyPickerTitle': 'Selecciona una moneda',
      'conversionCurrencySearchHint': 'Busca por nombre o código',
      'conversionCurrencyNotFoundLabel': 'No se encontró ninguna moneda',
      'conversionCurrencyPickerYoursLabel': 'Tus monedas',
      'conversionCurrencyPickerOthersLabel': 'Todas las monedas',
      'conversionRateUnavailableLabel': 'Cotización no disponible',
      'conversionCopyResultTooltip': 'Copiar el resultado',
      'conversionResultCopiedLabel': 'Resultado copiado',
      'conversionHistorySectionLabel': 'Últimos %s días',
      'conversionHistoryUnavailableLabel': 'Sin historial para el período',
      'mainCurrenciesBottomNavItemLabel': 'Monedas',
      'currencyHistoryBottomNavItemLabel': 'Historial',
      'configBottomNavItemLabel': 'Configuración',
      'aboutBottomNavItemLabel': 'Acerca de',
      'currencyHistoryFromDateLabel': 'Desde',
      'currencyHistoryToDateLabel': 'Hasta',
      'currencyHistoryCurrenciesSectionLabel': 'Monedas',
      'currencyHistoryCryptocurrenciesSectionLabel': 'Criptomonedas',
      'noDataLabel': 'Sin datos',
      'getCurrencyHistoryBtnLabel': 'Obtener el historial',
      'currencyHistoryPeriodOptionLabel': '%s días',
      'overrideDefaultCurrencySwitchLabel':
          'Reemplazar la moneda predeterminada',
      'selectedOverrideCurrencyLabel': 'Moneda',
      'homeCurrenciesPickerTitle': 'Cotizaciones mostradas en burbujas',
      'homeCurrenciesPickerDescription':
          'La primera moneda seleccionada ocupa la burbuja destacada.',
      'homeCurrenciesSelectedCountLabel': '%s seleccionadas',
      'homeCurrenciesEmptySelectionLabel': 'Selecciona al menos una moneda',
      'homeCurrenciesSaveBtnLabel': 'Guardar',
      'appLanguageSettingLabel': 'Idioma de la aplicación',
      'appLanguageSystemOptionLabel': 'Idioma del sistema',
      'appConfigurationsSectionLabel': 'Configuración de la aplicación',
      'pwaInstallSectionLabel': 'Instalar en este dispositivo',
      'pwaInstallCardLabel': 'Instalar la aplicación',
      'pwaInstallCardDescription':
          'Agrega Cotação Direta a tu dispositivo y ábrelo desde su propio '
          'ícono, sin la barra del navegador.',
      'pwaInstallBtnLabel': 'Instalar',
      'pwaInstallIosCardDescription':
          'En el iPhone y el iPad la instalación se hace desde el menú de '
          'compartir de Safari.',
      'pwaInstallIosBtnLabel': 'Cómo instalar',
      'pwaInstallIosDialogTitle': 'Agregar a la pantalla de inicio',
      'pwaInstallIosDialogBody':
          'En Safari, toca el botón de compartir, en la parte de abajo de la '
          'pantalla, elige "Agregar a la pantalla de inicio" y confirma. '
          'Cotação Direta va a aparecer junto a tus aplicaciones.',
      'pwaInstallIosDialogCloseBtnLabel': 'Entendido',
      'pwaInstallAcceptedLabel': 'Aplicación instalada',
      'pwaInstallDismissedLabel': 'Instalación cancelada',
      'aboutAppDescription': 'Una aplicación sencilla que muestra la '
          'cotización de las principales monedas frente al real brasileño.',
      'aboutVersionLabel': 'Versión',
      'aboutDeveloperLabel': 'Desarrollado por',
      'aboutSourceCodeLabel': 'Código fuente',
      'aboutCreditsSectionLabel': 'Créditos',
      'aboutCreditsDescription':
          'Cotação Direta está construido sobre el trabajo de otras personas. '
          'Las licencias de abajo piden que se conserve el aviso de derechos '
          'de autor, así que aquí está, con nuestro agradecimiento a cada '
          'autor.',
      'aboutCreditsDataSourcesLabel': 'Fuentes de datos',
      'aboutCreditsFontsAndIconsLabel': 'Tipografías e íconos',
      'aboutCreditsSoftwareLabel': 'Software de código abierto',
      'aboutCreditsLicensesCardLabel': 'Licencias completas',
      'aboutCreditsLicensesCardDescription':
          'El texto íntegro de la licencia de cada paquete incluido',
      'currencyAlertsBottomNavItemLabel': 'Alertas',
      'currencyAlertsSectionLabel': 'Alertas de cambio',
      'currencyAlertEmptyListLabel':
          'Todavía no hay alertas. Toca el botón de abajo para crear una.',
      'addCurrencyAlertBtnLabel': 'Nueva alerta',
      'addCurrencyAlertDialogTitle': 'Nueva alerta de cambio',
      'currencyAlertCurrencyLabel': 'Moneda',
      'currencyAlertConditionLabel': 'Condición',
      'currencyAlertConditionAbove': 'Suba por encima de',
      'currencyAlertConditionBelow': 'Baje por debajo de',
      'currencyAlertTargetValueLabel': 'Valor objetivo',
      'currencyAlertInvalidValueError': 'Ingresa un valor válido',
      'currencyAlertSaveBtnLabel': 'Guardar',
      'currencyAlertCancelBtnLabel': 'Cancelar',
      'currencyAlertTriggeredLabel': 'Activada',
      'currencyAlertActiveLabel': 'En espera',
      'currencyAlertDeleteTooltip': 'Eliminar',
      'currencyAlertNotificationTitle': 'Alerta de cambio',
      'currencyAlertNotificationBody': '%s alcanzó %s',
      'notificationPermissionCardLabel': 'Notificaciones de las alertas',
      'notificationPermissionCardDescription':
          'Permite las notificaciones para saber cuándo se alcanza una '
              'alerta. Las alertas se revisan mientras la aplicación está '
              'abierta.',
      'notificationPermissionBtnLabel': 'Permitir',
      'notificationPermissionDeniedDescription':
          'Las notificaciones están bloqueadas. Vuelve a permitirlas en la '
              'configuración del sitio de este navegador para recibir el '
              'aviso cuando se alcance una alerta.',
      'notificationPermissionIosDescription':
          'En el iPhone y el iPad las notificaciones solo funcionan con la '
              'aplicación agregada a la pantalla de inicio. Instálala desde '
              'el menú Compartir de Safari y ábrela desde su ícono.',
      'notificationPermissionGrantedLabel': 'Notificaciones activadas',
      'notificationPermissionRefusedLabel': 'Notificaciones no activadas',
      'aiInsightsBottomNavItemLabel': 'IA',
      'aiInsightsSectionLabel': 'Análisis con IA en tu celular',
      'aiInsightsDescription': 'La app repasa las cotizaciones que ya descargó '
          'para mostrarte cómo se comportó el activo y qué puede venir. Todo '
          'se calcula en tu celular, y no se envía nada a ninguna parte.',
      'aiInsightsAssetLabel': 'Activo',
      'aiInsightsAssetPickerTitle': 'Selecciona un activo',
      'aiInsightsAssetNotFoundLabel': 'No se encontró ningún activo',
      'aiInsightsHorizonLabel': 'Hasta cuándo mirar',
      'aiInsightsHorizonOptionLabel': '%s días',
      'aiInsightsAmountLabel': 'Cuánto invertirías (opcional)',
      'aiInsightsAnalyzeBtnLabel': 'Analizar',
      'aiInsightsRunningLabel': 'Repasando las cotizaciones…',
      'aiInsightsEmptyLabel': 'Selecciona un activo y toca Analizar.',
      'aiInsightsNoDataError':
          'No se encontró ninguna cotización de este activo.',
      'aiInsightsInsufficientDataError':
          'Todavía no hay suficientes cotizaciones pasadas de este activo.',
      'aiInsightsFailureError': 'No se pudo completar el análisis.',
      'aiInsightsModelMissingError':
          'Primero descarga el modelo de pronóstico.',
      'aiInsightsSummarySectionLabel': 'Cómo se comportó',
      'aiInsightsProjectionSectionLabel': 'Qué puede venir',
      'aiInsightsInsightsSectionLabel': 'Qué significa esto',
      'aiInsightsModelSectionLabel': 'Cuánto confiar en esto',
      'aiInsightsLastPriceLabel': 'Precio de hoy',
      'aiInsightsWeeklyChangeLabel': 'Últimos 7 días',
      'aiInsightsMonthlyChangeLabel': 'Últimos 30 días',
      'aiInsightsVolatilityLabel': 'Cuánto se mueve',
      'aiInsightsVolatilityHint': 'en un año; cuanto mayor, más sube y baja',
      'aiInsightsRsiLabel': 'Fuerza reciente',
      'aiInsightsRsiHint':
          'de 0 a 100; arriba de 70 está caro, abajo de 30 está barato',
      'aiInsightsDrawdownLabel': 'Mayor caída desde un máximo',
      'aiInsightsTrendLabel': 'Ritmo en un año',
      'aiInsightsTrendFitLabel': 'Qué tan firme es ese ritmo',
      'aiInsightsTrendFitHint':
          'de 0 a 1; cuanto mayor, más se parece a una recta',
      'aiInsightsProjectedPriceLabel': 'Precio en %s días',
      'aiInsightsProjectedChangeLabel': 'Diferencia con hoy',
      'aiInsightsConfidenceBandLabel': 'Rango probable (%s de las veces)',
      'aiInsightsAmountProjectionLabel': 'Cuánto tendrías',
      'aiInsightsAmountProjectionHint': 'invirtiendo %s hoy',
      'aiInsightsModelNameLabel': 'Modelo',
      'aiInsightsModelSamplesLabel': 'Cotizaciones leídas',
      'aiInsightsModelSkillLabel': 'Mejor que una simple corazonada',
      'aiInsightsModelSkillHint': 'cero significa que no aportó nada',
      'aiInsightsModelBacktestsLabel': 'Pruebas con el pasado',
      'aiInsightsModelUnevaluatedLabel': 'Hay muy poco historial aquí para '
          'probar el modelo con el pasado, así que mira la proyección con '
          'especial cuidado.',
      'aiInsightsDisclaimerLabel': 'Son estimaciones calculadas en tu celular '
          'a partir de precios pasados. Nadie puede saber el futuro, así que '
          'no lo tomes como una recomendación de inversión.',
      'aiInsightsChartHistoryLabel': 'Hasta ahora',
      'aiInsightsChartProjectionLabel': 'Lo que puede venir',
      'aiModelSectionLabel': 'Modelo de pronóstico',
      'aiModelDescription': 'Los pronósticos vienen de %s, un modelo abierto '
          'que Amazon publica en Hugging Face. Se descarga una vez (%s) y '
          'desde entonces funciona solo en este celular, incluso sin conexión.',
      'aiModelDownloadBtnLabel': 'Descargar modelo',
      'aiModelDownloadingLabel': 'Descargando… %s',
      'aiModelCheckingLabel': 'Buscando el modelo…',
      'aiModelInstalledLabel': 'Listo en este celular.',
      'aiModelFailedLabel':
          'La descarga no terminó. Revisa la conexión y vuelve a intentarlo.',
      'aiModelDeleteBtnLabel': 'Eliminar',
      'aiInsightTrendUp': 'Viene subiendo: %s en los últimos %s días.',
      'aiInsightTrendDown': 'Viene bajando: %s en los últimos %s días.',
      'aiInsightTrendSideways': 'Se mantuvo: %s en los últimos %s días.',
      'aiInsightMomentumOverbought': 'Subió rápido estos días y puede estar '
          'poniéndose caro (fuerza en %s de 100).',
      'aiInsightMomentumOversold': 'Bajó rápido estos días y puede estar '
          'poniéndose barato (fuerza en %s de 100).',
      'aiInsightMomentumNeutral': 'Subidas y bajadas están equilibradas en '
          'este momento (fuerza en %s de 100).',
      'aiInsightVolatilityHigh': 'El precio se mueve bastante (%s en un año), '
          'así que lo que viene es más difícil de precisar.',
      'aiInsightVolatilityLow': 'El precio se mueve poco (%s en un año), así '
          'que las sorpresas grandes son menos probables.',
      'aiInsightProjectionUp':
          'La app espera una subida de %s en %s días, hasta cerca de %s.',
      'aiInsightProjectionDown':
          'La app espera una baja de %s en %s días, hasta cerca de %s.',
      'aiInsightProjectionStable':
          'La app espera pocos cambios en %s días, alrededor de %s.',
      'aiInsightDrawdown': 'En su peor momento llegó a perder %s desde el '
          'precio más alto del período.',
      'aiInsightConfidenceGood': 'En las pruebas, la app se acercó %s más a '
          'los precios reales que una simple corazonada.',
      'aiInsightConfidenceLow': 'En las pruebas, la app no lo hizo mejor que '
          'una simple corazonada, así que mira lo que viene con cuidado.',
      'aiInsightDataLimited': 'Hay poco historial aquí (%s cotizaciones), así '
          'que no se pudo probar el modelo con el pasado.',
    }
  };

  String? get conversionButtonLabel {
    return _values['conversionButtonLabel'];
  }

  String? get conversionPageTitle {
    return _values['conversionPageTitle'];
  }

  String? get homePageHeadsUpText {
    return _values['homePageHeadsUpText'];
  }

  /// Diz que dá para reordenar a grade da tela inicial: o arrasto por toque
  /// longo não se anuncia sozinho.
  String? get homeReorderHintLabel {
    return _values['homeReorderHintLabel'];
  }

  /// Ações da grade para o leitor de tela, no lugar do arrasto.
  String? get homeReorderMoveEarlierLabel {
    return _values['homeReorderMoveEarlierLabel'];
  }

  String? get homeReorderMoveLaterLabel {
    return _values['homeReorderMoveLaterLabel'];
  }

  /// Texto da faixa que aparece no rodapé enquanto uma bolha está sendo
  /// arrastada: soltá-la ali tira a moeda da tela inicial.
  String? get homeRemoveDropZoneLabel {
    return _values['homeRemoveDropZoneLabel'];
  }

  /// A mesma remoção, oferecida ao leitor de tela como ação — arrastar até a
  /// faixa não é um gesto disponível para quem navega por ele.
  String? get homeRemoveCardLabel {
    return _values['homeRemoveCardLabel'];
  }

  /// Rótulo do cartão que fecha a grade da tela inicial e abre a escolha das
  /// moedas mostradas.
  String? get homeAddCurrencyCardLabel {
    return _values['homeAddCurrencyCardLabel'];
  }

  String? get conversionMultiplierHint {
    return _values['conversionMultiplierHint'];
  }

  String? get conversionPageExplanationText {
    return _values['conversionPageExplanationText'];
  }

  String? get conversionFromLabel {
    return _values['conversionFromLabel'];
  }

  String? get conversionToLabel {
    return _values['conversionToLabel'];
  }

  String? get conversionSwapTooltip {
    return _values['conversionSwapTooltip'];
  }

  String? get conversionClearAmountTooltip {
    return _values['conversionClearAmountTooltip'];
  }

  String? get conversionInvalidAmountError {
    return _values['conversionInvalidAmountError'];
  }

  String? get conversionCurrencyPickerTitle {
    return _values['conversionCurrencyPickerTitle'];
  }

  String? get conversionCurrencySearchHint {
    return _values['conversionCurrencySearchHint'];
  }

  String? get conversionCurrencyNotFoundLabel {
    return _values['conversionCurrencyNotFoundLabel'];
  }

  /// Título da seção do seletor com as moedas da tela inicial, que aparecem
  /// antes das demais.
  String? get conversionCurrencyPickerYoursLabel {
    return _values['conversionCurrencyPickerYoursLabel'];
  }

  /// Título da seção com o resto da lista, logo abaixo das moedas da tela
  /// inicial.
  String? get conversionCurrencyPickerOthersLabel {
    return _values['conversionCurrencyPickerOthersLabel'];
  }

  String? get conversionRateUnavailableLabel {
    return _values['conversionRateUnavailableLabel'];
  }

  String? get conversionCopyResultTooltip {
    return _values['conversionCopyResultTooltip'];
  }

  String? get conversionResultCopiedLabel {
    return _values['conversionResultCopiedLabel'];
  }

  /// Título do gráfico da tela de conversão. Traz o marcador do número de dias
  /// mostrados, que é fixo na tela mas mora no bloc.
  String? get conversionHistorySectionLabel {
    return _values['conversionHistorySectionLabel'];
  }

  String? get conversionHistoryUnavailableLabel {
    return _values['conversionHistoryUnavailableLabel'];
  }

  String? get mainCurrenciesBottomNavItemLabel {
    return _values['mainCurrenciesBottomNavItemLabel'];
  }

  String? get currencyHistoryBottomNavItemLabel {
    return _values['currencyHistoryBottomNavItemLabel'];
  }

  String? get aboutBottomNavItemLabel {
    return _values['aboutBottomNavItemLabel'];
  }

  String? get currencyHistoryFromDateLabel {
    return _values['currencyHistoryFromDateLabel'];
  }

  String? get currencyHistoryToDateLabel {
    return _values['currencyHistoryToDateLabel'];
  }

  String? get currencyHistoryCurrenciesSectionLabel {
    return _values['currencyHistoryCurrenciesSectionLabel'];
  }

  String? get currencyHistoryCryptocurrenciesSectionLabel {
    return _values['currencyHistoryCryptocurrenciesSectionLabel'];
  }

  String? get noDataLabel {
    return _values['noDataLabel'];
  }

  String? get getCurrencyHistoryBtnLabel {
    return _values['getCurrencyHistoryBtnLabel'];
  }

  /// Rótulo de cada chip de período rápido da tela de histórico. Traz o
  /// marcador do número de dias.
  String? get currencyHistoryPeriodOptionLabel {
    return _values['currencyHistoryPeriodOptionLabel'];
  }

  String? get getConfigBottomNavItemLabel {
    return _values['configBottomNavItemLabel'];
  }

  String? get overrideDefaultCurrencySwitchLabel {
    return _values['overrideDefaultCurrencySwitchLabel'];
  }

  String? get selectedOverrideCurrencyLabel {
    return _values['selectedOverrideCurrencyLabel'];
  }

  String? get homeCurrenciesPickerTitle {
    return _values['homeCurrenciesPickerTitle'];
  }

  String? get homeCurrenciesPickerDescription {
    return _values['homeCurrenciesPickerDescription'];
  }

  String? get homeCurrenciesSelectedCountLabel {
    return _values['homeCurrenciesSelectedCountLabel'];
  }

  String? get homeCurrenciesEmptySelectionLabel {
    return _values['homeCurrenciesEmptySelectionLabel'];
  }

  String? get homeCurrenciesSaveBtnLabel {
    return _values['homeCurrenciesSaveBtnLabel'];
  }

  String? get appLanguageSettingLabel {
    return _values['appLanguageSettingLabel'];
  }

  String? get appLanguageSystemOptionLabel {
    return _values['appLanguageSystemOptionLabel'];
  }

  String? get appConfigurationsSectionLabel {
    return _values['appConfigurationsSectionLabel'];
  }

  String? get pwaInstallSectionLabel {
    return _values['pwaInstallSectionLabel'];
  }

  String? get pwaInstallCardLabel {
    return _values['pwaInstallCardLabel'];
  }

  String? get pwaInstallCardDescription {
    return _values['pwaInstallCardDescription'];
  }

  String? get pwaInstallBtnLabel {
    return _values['pwaInstallBtnLabel'];
  }

  String? get pwaInstallIosCardDescription {
    return _values['pwaInstallIosCardDescription'];
  }

  String? get pwaInstallIosBtnLabel {
    return _values['pwaInstallIosBtnLabel'];
  }

  String? get pwaInstallIosDialogTitle {
    return _values['pwaInstallIosDialogTitle'];
  }

  String? get pwaInstallIosDialogBody {
    return _values['pwaInstallIosDialogBody'];
  }

  String? get pwaInstallIosDialogCloseBtnLabel {
    return _values['pwaInstallIosDialogCloseBtnLabel'];
  }

  String? get pwaInstallAcceptedLabel {
    return _values['pwaInstallAcceptedLabel'];
  }

  String? get pwaInstallDismissedLabel {
    return _values['pwaInstallDismissedLabel'];
  }

  String? get aboutAppDescription {
    return _values['aboutAppDescription'];
  }

  String? get aboutVersionLabel {
    return _values['aboutVersionLabel'];
  }

  String? get aboutDeveloperLabel {
    return _values['aboutDeveloperLabel'];
  }

  String? get aboutSourceCodeLabel {
    return _values['aboutSourceCodeLabel'];
  }

  String? get aboutCreditsSectionLabel {
    return _values['aboutCreditsSectionLabel'];
  }

  String? get aboutCreditsDescription {
    return _values['aboutCreditsDescription'];
  }

  String? get aboutCreditsDataSourcesLabel {
    return _values['aboutCreditsDataSourcesLabel'];
  }

  String? get aboutCreditsFontsAndIconsLabel {
    return _values['aboutCreditsFontsAndIconsLabel'];
  }

  String? get aboutCreditsSoftwareLabel {
    return _values['aboutCreditsSoftwareLabel'];
  }

  String? get aboutCreditsLicensesCardLabel {
    return _values['aboutCreditsLicensesCardLabel'];
  }

  String? get aboutCreditsLicensesCardDescription {
    return _values['aboutCreditsLicensesCardDescription'];
  }

  String? get currencyAlertsBottomNavItemLabel {
    return _values['currencyAlertsBottomNavItemLabel'];
  }

  String? get currencyAlertsSectionLabel {
    return _values['currencyAlertsSectionLabel'];
  }

  String? get currencyAlertEmptyListLabel {
    return _values['currencyAlertEmptyListLabel'];
  }

  String? get addCurrencyAlertBtnLabel {
    return _values['addCurrencyAlertBtnLabel'];
  }

  String? get addCurrencyAlertDialogTitle {
    return _values['addCurrencyAlertDialogTitle'];
  }

  String? get currencyAlertCurrencyLabel {
    return _values['currencyAlertCurrencyLabel'];
  }

  String? get currencyAlertConditionLabel {
    return _values['currencyAlertConditionLabel'];
  }

  String? get currencyAlertConditionAbove {
    return _values['currencyAlertConditionAbove'];
  }

  String? get currencyAlertConditionBelow {
    return _values['currencyAlertConditionBelow'];
  }

  String? get currencyAlertTargetValueLabel {
    return _values['currencyAlertTargetValueLabel'];
  }

  String? get currencyAlertInvalidValueError {
    return _values['currencyAlertInvalidValueError'];
  }

  String? get currencyAlertSaveBtnLabel {
    return _values['currencyAlertSaveBtnLabel'];
  }

  String? get currencyAlertCancelBtnLabel {
    return _values['currencyAlertCancelBtnLabel'];
  }

  String? get currencyAlertTriggeredLabel {
    return _values['currencyAlertTriggeredLabel'];
  }

  String? get currencyAlertActiveLabel {
    return _values['currencyAlertActiveLabel'];
  }

  String? get currencyAlertDeleteTooltip {
    return _values['currencyAlertDeleteTooltip'];
  }

  String? get currencyAlertNotificationTitle {
    return _values['currencyAlertNotificationTitle'];
  }

  String? get currencyAlertNotificationBody {
    return _values['currencyAlertNotificationBody'];
  }

  String? get notificationPermissionCardLabel {
    return _values['notificationPermissionCardLabel'];
  }

  String? get notificationPermissionCardDescription {
    return _values['notificationPermissionCardDescription'];
  }

  String? get notificationPermissionBtnLabel {
    return _values['notificationPermissionBtnLabel'];
  }

  String? get notificationPermissionDeniedDescription {
    return _values['notificationPermissionDeniedDescription'];
  }

  String? get notificationPermissionIosDescription {
    return _values['notificationPermissionIosDescription'];
  }

  String? get notificationPermissionGrantedLabel {
    return _values['notificationPermissionGrantedLabel'];
  }

  String? get notificationPermissionRefusedLabel {
    return _values['notificationPermissionRefusedLabel'];
  }

  String? get aiInsightsBottomNavItemLabel {
    return _values['aiInsightsBottomNavItemLabel'];
  }

  String? get aiInsightsSectionLabel {
    return _values['aiInsightsSectionLabel'];
  }

  String? get aiInsightsDescription {
    return _values['aiInsightsDescription'];
  }

  String? get aiInsightsAssetLabel {
    return _values['aiInsightsAssetLabel'];
  }

  String? get aiInsightsAssetPickerTitle {
    return _values['aiInsightsAssetPickerTitle'];
  }

  String? get aiInsightsAssetNotFoundLabel {
    return _values['aiInsightsAssetNotFoundLabel'];
  }

  String? get aiInsightsHorizonLabel {
    return _values['aiInsightsHorizonLabel'];
  }

  String? get aiInsightsHorizonOptionLabel {
    return _values['aiInsightsHorizonOptionLabel'];
  }

  String? get aiInsightsAmountLabel {
    return _values['aiInsightsAmountLabel'];
  }

  String? get aiInsightsAnalyzeBtnLabel {
    return _values['aiInsightsAnalyzeBtnLabel'];
  }

  String? get aiInsightsRunningLabel {
    return _values['aiInsightsRunningLabel'];
  }

  String? get aiInsightsEmptyLabel {
    return _values['aiInsightsEmptyLabel'];
  }

  String? get aiInsightsNoDataError {
    return _values['aiInsightsNoDataError'];
  }

  String? get aiInsightsInsufficientDataError {
    return _values['aiInsightsInsufficientDataError'];
  }

  String? get aiInsightsFailureError {
    return _values['aiInsightsFailureError'];
  }

  String? get aiInsightsModelMissingError {
    return _values['aiInsightsModelMissingError'];
  }

  String? get aiInsightsSummarySectionLabel {
    return _values['aiInsightsSummarySectionLabel'];
  }

  String? get aiInsightsProjectionSectionLabel {
    return _values['aiInsightsProjectionSectionLabel'];
  }

  String? get aiInsightsInsightsSectionLabel {
    return _values['aiInsightsInsightsSectionLabel'];
  }

  String? get aiInsightsModelSectionLabel {
    return _values['aiInsightsModelSectionLabel'];
  }

  String? get aiInsightsLastPriceLabel {
    return _values['aiInsightsLastPriceLabel'];
  }

  String? get aiInsightsWeeklyChangeLabel {
    return _values['aiInsightsWeeklyChangeLabel'];
  }

  String? get aiInsightsMonthlyChangeLabel {
    return _values['aiInsightsMonthlyChangeLabel'];
  }

  String? get aiInsightsVolatilityLabel {
    return _values['aiInsightsVolatilityLabel'];
  }

  /// Dica embaixo do número: em que prazo a oscilação foi medida.
  String? get aiInsightsVolatilityHint {
    return _values['aiInsightsVolatilityHint'];
  }

  String? get aiInsightsRsiLabel {
    return _values['aiInsightsRsiLabel'];
  }

  /// Dica embaixo do número: a escala da força recente e o que é caro
  /// ou barato dentro dela.
  String? get aiInsightsRsiHint {
    return _values['aiInsightsRsiHint'];
  }

  String? get aiInsightsDrawdownLabel {
    return _values['aiInsightsDrawdownLabel'];
  }

  String? get aiInsightsTrendLabel {
    return _values['aiInsightsTrendLabel'];
  }

  String? get aiInsightsTrendFitLabel {
    return _values['aiInsightsTrendFitLabel'];
  }

  /// Dica embaixo do número: a escala em que o ritmo é firme ou
  /// irregular.
  String? get aiInsightsTrendFitHint {
    return _values['aiInsightsTrendFitHint'];
  }

  String? get aiInsightsProjectedPriceLabel {
    return _values['aiInsightsProjectedPriceLabel'];
  }

  String? get aiInsightsProjectedChangeLabel {
    return _values['aiInsightsProjectedChangeLabel'];
  }

  String? get aiInsightsConfidenceBandLabel {
    return _values['aiInsightsConfidenceBandLabel'];
  }

  String? get aiInsightsAmountProjectionLabel {
    return _values['aiInsightsAmountProjectionLabel'];
  }

  String? get aiInsightsAmountProjectionHint {
    return _values['aiInsightsAmountProjectionHint'];
  }

  String? get aiInsightsModelNameLabel {
    return _values['aiInsightsModelNameLabel'];
  }

  String? get aiInsightsModelSamplesLabel {
    return _values['aiInsightsModelSamplesLabel'];
  }

  String? get aiInsightsModelSkillLabel {
    return _values['aiInsightsModelSkillLabel'];
  }

  /// Dica embaixo do número: o que a ausência de vantagem quer dizer.
  String? get aiInsightsModelSkillHint {
    return _values['aiInsightsModelSkillHint'];
  }

  String? get aiInsightsModelBacktestsLabel {
    return _values['aiInsightsModelBacktestsLabel'];
  }

  String? get aiInsightsModelUnevaluatedLabel {
    return _values['aiInsightsModelUnevaluatedLabel'];
  }

  String? get aiInsightsDisclaimerLabel {
    return _values['aiInsightsDisclaimerLabel'];
  }

  String? get aiInsightsChartHistoryLabel {
    return _values['aiInsightsChartHistoryLabel'];
  }

  String? get aiInsightsChartProjectionLabel {
    return _values['aiInsightsChartProjectionLabel'];
  }

  String? get aiModelSectionLabel {
    return _values['aiModelSectionLabel'];
  }

  String? get aiModelDescription {
    return _values['aiModelDescription'];
  }

  String? get aiModelDownloadBtnLabel {
    return _values['aiModelDownloadBtnLabel'];
  }

  String? get aiModelDownloadingLabel {
    return _values['aiModelDownloadingLabel'];
  }

  String? get aiModelCheckingLabel {
    return _values['aiModelCheckingLabel'];
  }

  String? get aiModelInstalledLabel {
    return _values['aiModelInstalledLabel'];
  }

  String? get aiModelFailedLabel {
    return _values['aiModelFailedLabel'];
  }

  String? get aiModelDeleteBtnLabel {
    return _values['aiModelDeleteBtnLabel'];
  }

  String? get aiInsightTrendUp {
    return _values['aiInsightTrendUp'];
  }

  String? get aiInsightTrendDown {
    return _values['aiInsightTrendDown'];
  }

  String? get aiInsightTrendSideways {
    return _values['aiInsightTrendSideways'];
  }

  String? get aiInsightMomentumOverbought {
    return _values['aiInsightMomentumOverbought'];
  }

  String? get aiInsightMomentumOversold {
    return _values['aiInsightMomentumOversold'];
  }

  String? get aiInsightMomentumNeutral {
    return _values['aiInsightMomentumNeutral'];
  }

  String? get aiInsightVolatilityHigh {
    return _values['aiInsightVolatilityHigh'];
  }

  String? get aiInsightVolatilityLow {
    return _values['aiInsightVolatilityLow'];
  }

  String? get aiInsightProjectionUp {
    return _values['aiInsightProjectionUp'];
  }

  String? get aiInsightProjectionDown {
    return _values['aiInsightProjectionDown'];
  }

  String? get aiInsightProjectionStable {
    return _values['aiInsightProjectionStable'];
  }

  String? get aiInsightDrawdown {
    return _values['aiInsightDrawdown'];
  }

  String? get aiInsightConfidenceGood {
    return _values['aiInsightConfidenceGood'];
  }

  String? get aiInsightConfidenceLow {
    return _values['aiInsightConfidenceLow'];
  }

  String? get aiInsightDataLimited {
    return _values['aiInsightDataLimited'];
  }
}

class MyAppLocalizationsDelegate
    extends LocalizationsDelegate<MyAppLocalizations> {
  @override
  bool isSupported(Locale locale) => AppLocales.resolve(locale) != null;

  @override
  Future<MyAppLocalizations> load(Locale locale) {
    return SynchronousFuture<MyAppLocalizations>(MyAppLocalizations(locale));
  }

  @override
  bool shouldReload(LocalizationsDelegate<MyAppLocalizations> old) => false;
}
