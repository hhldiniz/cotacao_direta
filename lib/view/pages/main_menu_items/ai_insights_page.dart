import 'dart:async';

import 'package:cotacao_direta/ai/model/forecast_model_manager.dart';
import 'package:cotacao_direta/blocs/ai_insights_bloc.dart';
import 'package:cotacao_direta/enums/cryptocurrency_enum.dart';
import 'package:cotacao_direta/enums/currency_enum.dart';
import 'package:cotacao_direta/model/financial_analysis.dart';
import 'package:cotacao_direta/providers/ai_insights_bloc_provider.dart';
import 'package:cotacao_direta/util/localizations.dart';
import 'package:cotacao_direta/util/quote_format.dart';
import 'package:cotacao_direta/util/responsive.dart';
import 'package:cotacao_direta/view/widgets/ai_insight_text.dart';
import 'package:cotacao_direta/view/widgets/asset_picker_sheet.dart';
import 'package:cotacao_direta/view/widgets/forecast_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:sprintf/sprintf.dart';

/// Screen for the insights produced by the AI model that runs on the device
/// itself.
///
/// The flow is: download the forecasting model once (it comes from Hugging
/// Face, see ForecastModelManager), pick the asset and the horizon, tap
/// analyse, and the screen shows the market summary, the projection with its
/// confidence band, the chart and the remarks in text form. None of these
/// computations leave the phone.
class AiInsightsPage extends StatefulWidget {
  AiInsightsPage({Key? key}) : super(key: key);

  @override
  State<AiInsightsPage> createState() => _AiInsightsPageState();
}

class _AiInsightsPageState extends State<AiInsightsPage> {
  bool _modelChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Whether the model is already on the device decides what the screen
    // offers first: the download or the analysis.
    if (!_modelChecked) {
      _modelChecked = true;
      AiInsightsBlocProvider.of(context).checkModel();
    }
  }

  List<AssetOption> _assetOptions(String counterCurrency) => [
        // The counter currency has no series of its own: quoted against
        // itself it would always be 1, and the repository skips the query.
        ...Currencies.values
            .where((currency) => currency.name != counterCurrency)
            .map(AssetOption.currency),
        ...Cryptocurrencies.values.map(AssetOption.cryptocurrency),
      ];

  Future<void> _pickAsset(
      BuildContext context, AiInsightsBloc bloc, List<AssetOption> options,
      AssetOption selected) async {
    final picked = await showAssetPicker(context,
        assets: options, selectedAsset: selected);
    if (picked == null || !mounted) return;
    setState(() => bloc.selectAsset(picked.code, picked.kind));
  }

  @override
  Widget build(BuildContext context) {
    final bloc = AiInsightsBlocProvider.of(context);
    final localizations = MyAppLocalizations.of(context)!;
    final scale = Responsive.scaleFactor(context);
    final contentWidth = Responsive.contentMaxWidth(context);

    return FutureBuilder<String>(
      future: bloc.counterCurrencyCode,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final options = _assetOptions(snapshot.data!);
        final selected = options.firstWhere(
          (option) =>
              option.code == bloc.selectedAssetCode &&
              option.kind == bloc.selectedAssetKind,
          orElse: () => options.first,
        );
        // The counter currency may have changed in the settings, leaving the
        // selected asset out of the list.
        if (selected.code != bloc.selectedAssetCode)
          bloc.selectAsset(selected.code, selected.kind);

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: contentWidth),
            child: ListView(
              padding: EdgeInsets.all(16 * scale),
              children: [
                _header(context, localizations, scale),
                SizedBox(height: 16 * scale),
                _modelCard(context, bloc, localizations, scale),
                SizedBox(height: 16 * scale),
                _assetField(
                    context, bloc, localizations, options, selected, scale),
                SizedBox(height: 16 * scale),
                _horizonField(context, bloc, localizations, scale),
                SizedBox(height: 16 * scale),
                _amountField(bloc, localizations),
                SizedBox(height: 16 * scale),
                _analyzeButton(bloc, localizations),
                SizedBox(height: 8 * scale),
                LiveStateBuilder<AiInsightsState>(
                  stream: bloc.stateStream,
                  current: () => bloc.currentState,
                  builder: (context, state) =>
                      _result(context, bloc, localizations, state, scale),
                ),
                SizedBox(height: 24 * scale),
                Text(
                  localizations.aiInsightsDisclaimerLabel!,
                  style: TextStyle(
                    fontSize: 11 * scale,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, MyAppLocalizations localizations,
      double scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome,
                size: 20 * scale, color: Theme.of(context).colorScheme.primary),
            SizedBox(width: 8 * scale),
            Expanded(
              child: Text(
                localizations.aiInsightsSectionLabel!,
                style: TextStyle(
                  fontSize: 16 * scale,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8 * scale),
        Text(
          localizations.aiInsightsDescription!,
          style: TextStyle(
            fontSize: 13 * scale,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  /// The selected asset, in the same shape the other asset lists of the app
  /// use — badge, code and name — and tapping it opens the picker sheet. The
  /// dropdown this replaced turned forty-odd assets into a column of
  /// three-letter codes.
  Widget _assetField(
    BuildContext context,
    AiInsightsBloc bloc,
    MyAppLocalizations localizations,
    List<AssetOption> options,
    AssetOption selected,
    double scale,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16 * scale),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => _pickAsset(context, bloc, options, selected),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              16 * scale, 12 * scale, 12 * scale, 12 * scale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizations.aiInsightsAssetLabel!,
                style: TextStyle(
                  fontSize: 12 * scale,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 8 * scale),
              Row(
                children: [
                  AssetBadge(asset: selected, scale: scale),
                  SizedBox(width: 12 * scale),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          selected.code,
                          style: TextStyle(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          selected.name(locale),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12 * scale,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.unfold_more,
                    size: 20 * scale,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _horizonField(BuildContext context, AiInsightsBloc bloc,
      MyAppLocalizations localizations, double scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          localizations.aiInsightsHorizonLabel!,
          style: TextStyle(fontSize: 13 * scale),
        ),
        SizedBox(height: 8 * scale),
        SegmentedButton<int>(
          segments: AiInsightsBloc.horizonOptions
              .map((days) => ButtonSegment<int>(
                    value: days,
                    label: Text(sprintf(
                        localizations.aiInsightsHorizonOptionLabel!, ["$days"])),
                  ))
              .toList(),
          selected: {bloc.horizonInDays},
          showSelectedIcon: false,
          onSelectionChanged: (selection) =>
              setState(() => bloc.selectHorizon(selection.first)),
        ),
      ],
    );
  }

  Widget _amountField(AiInsightsBloc bloc, MyAppLocalizations localizations) {
    return TextField(
      controller: bloc.amountController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        labelText: localizations.aiInsightsAmountLabel,
        prefixIcon: const Icon(Icons.savings_outlined),
      ),
      // The simulated amount is a rule of three over the projection already
      // computed: it is enough to redraw, with no new forecast.
      onChanged: (_) => setState(() {}),
    );
  }

  /// Where the forecasting model stands: an invitation to download it, the
  /// download progress, or a short line saying it is ready (with the option
  /// to remove it and free the space).
  Widget _modelCard(BuildContext context, AiInsightsBloc bloc,
      MyAppLocalizations localizations, double scale) {
    final colorScheme = Theme.of(context).colorScheme;
    return LiveStateBuilder<ForecastModelState>(
      stream: bloc.modelStateStream,
      current: () => bloc.modelState,
      builder: (context, state) {
        final status = state.status;
        final installed = status == ForecastModelStatus.installed;
        final size = _megabytes(bloc.modelDownloadSize);

        final Widget action;
        switch (status) {
          case ForecastModelStatus.checking:
            action = Row(
              children: [
                SizedBox(
                  width: 16 * scale,
                  height: 16 * scale,
                  child: const CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8 * scale),
                Text(localizations.aiModelCheckingLabel!),
              ],
            );
          case ForecastModelStatus.downloading:
            final progress = state.progress;
            action = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(value: progress),
                SizedBox(height: 6 * scale),
                Text(
                  sprintf(localizations.aiModelDownloadingLabel!, [
                    progress == null
                        ? size
                        : NumberFormat.percentPattern(
                                localizations.locale.toString())
                            .format(progress)
                  ]),
                  style: TextStyle(fontSize: 12 * scale),
                ),
              ],
            );
          case ForecastModelStatus.installed:
            action = Row(
              children: [
                Icon(Icons.check_circle,
                    size: 18 * scale, color: colorScheme.primary),
                SizedBox(width: 8 * scale),
                Expanded(child: Text(localizations.aiModelInstalledLabel!)),
                TextButton(
                  onPressed: () => bloc.deleteModel(),
                  child: Text(localizations.aiModelDeleteBtnLabel!),
                ),
              ],
            );
          case ForecastModelStatus.notInstalled:
          case ForecastModelStatus.failed:
            action = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (status == ForecastModelStatus.failed) ...[
                  Text(
                    localizations.aiModelFailedLabel!,
                    style: TextStyle(
                        fontSize: 12 * scale, color: colorScheme.error),
                  ),
                  SizedBox(height: 8 * scale),
                ],
                FilledButton.tonalIcon(
                  onPressed: () => bloc.downloadModel(),
                  icon: const Icon(Icons.download),
                  label: Text(
                      "${localizations.aiModelDownloadBtnLabel!} ($size)"),
                ),
              ],
            );
        }

        return Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16 * scale),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: EdgeInsets.all(16 * scale),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.memory,
                        size: 18 * scale, color: colorScheme.primary),
                    SizedBox(width: 8 * scale),
                    Expanded(
                      child: Text(
                        "${localizations.aiModelSectionLabel!} · "
                        "${bloc.modelName}",
                        style: TextStyle(
                          fontSize: 13 * scale,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!installed) ...[
                  SizedBox(height: 8 * scale),
                  Text(
                    sprintf(localizations.aiModelDescription!,
                        [bloc.modelName, size]),
                    style: TextStyle(
                      fontSize: 12 * scale,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                SizedBox(height: 12 * scale),
                action,
              ],
            ),
          ),
        );
      },
    );
  }

  /// Download size in megabytes, rounded: "35 MB".
  static String _megabytes(int bytes) => "${(bytes / 1e6).round()} MB";

  Widget _analyzeButton(AiInsightsBloc bloc, MyAppLocalizations localizations) {
    return LiveStateBuilder<ForecastModelState>(
      stream: bloc.modelStateStream,
      current: () => bloc.modelState,
      builder: (context, modelState) => LiveStateBuilder<AiInsightsState>(
        stream: bloc.stateStream,
        current: () => bloc.currentState,
        builder: (context, state) {
          final loading = state.loading;
          final modelReady = modelState.isInstalled;
          return FilledButton.icon(
            onPressed: loading || !modelReady
                ? null
                : () =>
                    bloc.analyze(localeName: localizations.locale.toString()),
            icon: const Icon(Icons.psychology_alt),
            label: Text(localizations.aiInsightsAnalyzeBtnLabel!),
          );
        },
      ),
    );
  }

  Widget _result(
    BuildContext context,
    AiInsightsBloc bloc,
    MyAppLocalizations localizations,
    AiInsightsState state,
    double scale,
  ) {
    if (state.loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32 * scale),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            SizedBox(height: 12 * scale),
            Text(localizations.aiInsightsRunningLabel!),
          ],
        ),
      );
    }

    final error = state.error;
    if (error != null) {
      return _message(
        context,
        Icons.error_outline,
        switch (error) {
          AiInsightsError.noData => localizations.aiInsightsNoDataError!,
          AiInsightsError.insufficientData =>
            localizations.aiInsightsInsufficientDataError!,
          AiInsightsError.modelMissing =>
            localizations.aiInsightsModelMissingError!,
          AiInsightsError.failure => localizations.aiInsightsFailureError!,
        },
        scale,
      );
    }

    final analysis = state.analysis;
    if (analysis == null) {
      return _message(context, Icons.auto_graph,
          localizations.aiInsightsEmptyLabel!, scale);
    }

    final formatter = _NumberFormatter(localizations.locale.toString());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 16 * scale),
        _sectionTitle(context, localizations.aiInsightsSummarySectionLabel!,
            scale),
        _summary(context, localizations, analysis, formatter, scale),
        SizedBox(height: 16 * scale),
        _sectionTitle(context, localizations.aiInsightsProjectionSectionLabel!,
            scale),
        _projection(context, bloc, localizations, analysis, formatter, scale),
        SizedBox(height: 16 * scale),
        SizedBox(
          height: 220 * scale,
          child: Padding(
            padding: EdgeInsets.only(right: 8 * scale, top: 8 * scale),
            child: ForecastChart(
              // A quarter of history gives the projection enough context
              // without squeezing the two weeks that matter.
              history: analysis.series.tail(60),
              forecast: analysis.forecast.points,
            ),
          ),
        ),
        SizedBox(height: 8 * scale),
        _chartLegend(context, localizations, scale),
        SizedBox(height: 16 * scale),
        _sectionTitle(
            context, localizations.aiInsightsInsightsSectionLabel!, scale),
        ...analysis.insights.map(
            (insight) => _insightTile(context, localizations, insight, scale)),
        SizedBox(height: 16 * scale),
        _sectionTitle(context, localizations.aiInsightsModelSectionLabel!, scale),
        _diagnostics(context, localizations, analysis.forecast.diagnostics,
            formatter, scale),
      ],
    );
  }

  Widget _message(
      BuildContext context, IconData icon, String text, double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32 * scale),
      child: Column(
        children: [
          Icon(icon,
              size: 40 * scale, color: Theme.of(context).colorScheme.outline),
          SizedBox(height: 12 * scale),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String label, double scale) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8 * scale),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14 * scale,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _summary(
    BuildContext context,
    MyAppLocalizations localizations,
    FinancialAnalysis analysis,
    _NumberFormatter formatter,
    double scale,
  ) {
    final statistics = analysis.statistics;
    final quoteCurrency = analysis.series.quoteCurrency;
    return _metricCard(context, scale, [
      _metric(context, localizations.aiInsightsLastPriceLabel!,
          "${formatter.price(statistics.lastPrice)} $quoteCurrency", scale),
      if (statistics.weeklyChange != null)
        _metric(context, localizations.aiInsightsWeeklyChangeLabel!,
            formatter.signedPercent(statistics.weeklyChange!), scale),
      if (statistics.monthlyChange != null)
        _metric(context, localizations.aiInsightsMonthlyChangeLabel!,
            formatter.signedPercent(statistics.monthlyChange!), scale),
      _metric(context, localizations.aiInsightsVolatilityLabel!,
          formatter.percent(statistics.annualizedVolatility), scale,
          hint: localizations.aiInsightsVolatilityHint),
      if (statistics.relativeStrengthIndex != null)
        _metric(context, localizations.aiInsightsRsiLabel!,
            formatter.decimal(statistics.relativeStrengthIndex!, digits: 0),
            scale,
            hint: localizations.aiInsightsRsiHint),
      _metric(context, localizations.aiInsightsDrawdownLabel!,
          formatter.percent(statistics.maxDrawdown), scale),
      _metric(context, localizations.aiInsightsTrendLabel!,
          formatter.signedPercent(statistics.compoundAnnualGrowthRate), scale),
      _metric(context, localizations.aiInsightsTrendFitLabel!,
          formatter.decimal(statistics.trendRSquared, digits: 2), scale,
          hint: localizations.aiInsightsTrendFitHint),
    ]);
  }

  Widget _projection(
    BuildContext context,
    AiInsightsBloc bloc,
    MyAppLocalizations localizations,
    FinancialAnalysis analysis,
    _NumberFormatter formatter,
    double scale,
  ) {
    final forecast = analysis.forecast;
    final quoteCurrency = analysis.series.quoteCurrency;
    final amount = bloc.simulationAmount;
    return _metricCard(context, scale, [
      _metric(
          context,
          sprintf(localizations.aiInsightsProjectedPriceLabel!,
              ["${forecast.horizonInDays}"]),
          "${formatter.price(forecast.projectedPrice)} $quoteCurrency",
          scale),
      _metric(context, localizations.aiInsightsProjectedChangeLabel!,
          formatter.signedPercent(forecast.projectedChange), scale),
      _metric(
          context,
          sprintf(localizations.aiInsightsConfidenceBandLabel!,
              [formatter.percent(forecast.confidenceLevel, digits: 0)]),
          "${formatter.price(forecast.projectedLowerBound)} – "
              "${formatter.price(forecast.projectedUpperBound)}",
          scale),
      if (amount != null)
        _metric(
          context,
          localizations.aiInsightsAmountProjectionLabel!,
          "${formatter.money(forecast.projectAmount(amount).expected)} "
              "$quoteCurrency",
          scale,
          hint: sprintf(localizations.aiInsightsAmountProjectionHint!,
              ["${formatter.money(amount)} $quoteCurrency"]),
        ),
    ]);
  }

  Widget _metricCard(BuildContext context, double scale, List<Widget> metrics) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(12 * scale),
        child: Wrap(
          spacing: 24 * scale,
          runSpacing: 12 * scale,
          children: metrics,
        ),
      ),
    );
  }

  Widget _metric(
      BuildContext context, String label, String value, double scale,
      {String? hint}) {
    return SizedBox(
      width: 150 * scale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11 * scale,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          SizedBox(height: 2 * scale),
          Text(
            value,
            style: TextStyle(
                fontSize: 15 * scale, fontWeight: FontWeight.w600),
          ),
          if (hint != null)
            Text(
              hint,
              style: TextStyle(
                fontSize: 10 * scale,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
        ],
      ),
    );
  }

  Widget _chartLegend(
      BuildContext context, MyAppLocalizations localizations, double scale) {
    final colorScheme = Theme.of(context).colorScheme;
    Widget entry(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 16 * scale, height: 3, color: color),
            SizedBox(width: 6 * scale),
            Text(label, style: TextStyle(fontSize: 11 * scale)),
          ],
        );
    return Wrap(
      spacing: 16 * scale,
      alignment: WrapAlignment.center,
      children: [
        entry(colorScheme.primary, localizations.aiInsightsChartHistoryLabel!),
        entry(colorScheme.tertiary,
            localizations.aiInsightsChartProjectionLabel!),
      ],
    );
  }

  Widget _insightTile(BuildContext context, MyAppLocalizations localizations,
      FinancialInsight insight, double scale) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4 * scale),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            insightIcon(insight.sentiment),
            size: 18 * scale,
            color: insightColor(context, insight.sentiment),
          ),
          SizedBox(width: 8 * scale),
          Expanded(
            child: Text(
              insightText(localizations, insight),
              style: TextStyle(fontSize: 13 * scale),
            ),
          ),
        ],
      ),
    );
  }

  Widget _diagnostics(
    BuildContext context,
    MyAppLocalizations localizations,
    ModelDiagnostics diagnostics,
    _NumberFormatter formatter,
    double scale,
  ) {
    final model = _metric(context, localizations.aiInsightsModelNameLabel!,
        diagnostics.modelName, scale);
    if (!diagnostics.evaluated) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _metricCard(context, scale, [
            model,
            _metric(context, localizations.aiInsightsModelSamplesLabel!,
                "${diagnostics.contextLength}", scale),
          ]),
          SizedBox(height: 8 * scale),
          Text(
            localizations.aiInsightsModelUnevaluatedLabel!,
            style: TextStyle(
              fontSize: 12 * scale,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ],
      );
    }
    return _metricCard(context, scale, [
      model,
      _metric(context, localizations.aiInsightsModelSamplesLabel!,
          "${diagnostics.contextLength}", scale),
      _metric(context, localizations.aiInsightsModelSkillLabel!,
          formatter.percent(diagnostics.skill), scale,
          hint: localizations.aiInsightsModelSkillHint),
      _metric(context, localizations.aiInsightsModelBacktestsLabel!,
          "${diagnostics.backtestWindows}", scale),
    ]);
  }
}

/// Rebuilds [builder] whenever [stream] emits, always with the value
/// [current] returns at that moment.
///
/// A StreamBuilder with `initialData` is not enough on this screen: the page
/// is a ListView, which keeps the child widgets of the page's last build and
/// re-inflates them when they scroll back into view. A StreamBuilder created
/// then starts from the `initialData` captured back at that build — before
/// the model was downloaded, say — and the card would offer the download
/// again for a model that is already on the device. Reading the bloc's
/// current state on every build, rather than a value frozen in the widget,
/// keeps whatever scrolls back in step with the bloc.
class LiveStateBuilder<T> extends StatefulWidget {
  final Stream<T> stream;
  final T Function() current;
  final Widget Function(BuildContext context, T value) builder;

  const LiveStateBuilder({
    Key? key,
    required this.stream,
    required this.current,
    required this.builder,
  }) : super(key: key);

  @override
  State<LiveStateBuilder<T>> createState() => _LiveStateBuilderState<T>();
}

class _LiveStateBuilderState<T> extends State<LiveStateBuilder<T>> {
  StreamSubscription<T>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(LiveStateBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stream != widget.stream) {
      _subscription?.cancel();
      _subscribe();
    }
  }

  void _subscribe() {
    // The event itself is not kept: by the time a broadcast event arrives the
    // bloc may already be past it, and the build reads the current value.
    _subscription = widget.stream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.current());

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Formatting of the screen's numbers in the current locale — the region
/// included, since it is what tells apart the decimal separator of Latin
/// American Spanish from the one used in Spain.
class _NumberFormatter {
  final String localeName;

  const _NumberFormatter(this.localeName);

  String decimal(double value, {int digits = 2}) =>
      NumberFormat.decimalPatternDigits(
              locale: localeName, decimalDigits: digits)
          .format(value);

  String percent(double fraction, {int digits = 1}) =>
      NumberFormat.decimalPercentPattern(
              locale: localeName, decimalDigits: digits)
          .format(fraction);

  /// Percentage with an explicit sign: on a change, "+1.2%" and "-1.2%" are
  /// told apart at a glance, and the "+" does not show up by mistake on
  /// zero.
  String signedPercent(double fraction, {int digits = 1}) {
    final formatted = percent(fraction, digits: digits);
    return fraction > 0 ? "+$formatted" : formatted;
  }

  /// Quote, with decimal places following the order of magnitude (crypto in
  /// reais runs in the thousands; some pairs, in the hundredths).
  String price(double value) => decimal(value,
      digits: quoteDecimalDigits(value, minimumDigits: 2, significantDigits: 4));

  /// Simulated monetary amount: two places are enough, it is money.
  String money(double value) => decimal(value, digits: 2);
}
