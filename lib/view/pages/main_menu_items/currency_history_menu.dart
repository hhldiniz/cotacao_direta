import 'package:cotacao_direta/blocs/currency_history_menu_bloc.dart';
import 'package:cotacao_direta/blocs/selected_currency_details_bloc.dart';
import 'package:cotacao_direta/enums/cryptocurrency_enum.dart';
import 'package:cotacao_direta/enums/currency_enum.dart';
import 'package:cotacao_direta/providers/currency_history_menu_bloc_provider.dart';
import 'package:cotacao_direta/providers/selected_currency_details_bloc_provider.dart';
import 'package:cotacao_direta/util/cryptocurrency_info.dart';
import 'package:cotacao_direta/util/currency_colors.dart';
import 'package:cotacao_direta/util/currency_flag.dart';
import 'package:cotacao_direta/util/currency_name.dart';
import 'package:cotacao_direta/util/localizations.dart';
import 'package:cotacao_direta/util/responsive.dart';
import 'package:cotacao_direta/util/string_utils.dart';
import 'package:cotacao_direta/view/pages/selected_currency_details.dart';
import 'package:cotacao_direta/view/widgets/animated_list_entry.dart';
import 'package:cotacao_direta/view/widgets/bento_card.dart';
import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';

/// Uma linha da listagem: o título de uma seção, uma moeda fiduciária ou uma
/// criptomoeda. As três convivem na mesma lista para que a rolagem e a
/// animação de entrada continuem valendo para o conjunto todo.
sealed class _HistoryEntry {}

class _SectionEntry extends _HistoryEntry {
  final String label;

  _SectionEntry(this.label);
}

class _CurrencyEntry extends _HistoryEntry {
  final Currencies currency;

  _CurrencyEntry(this.currency);
}

class _CryptocurrencyEntry extends _HistoryEntry {
  final Cryptocurrencies cryptocurrency;

  _CryptocurrencyEntry(this.cryptocurrency);
}

/// Código a partir do valor do enum: `Currencies.USD` -> "USD",
/// `Cryptocurrencies.BTC` -> "BTC".
String _codeOf(Object enumValue) =>
    EnumValueAsString().getEnumValue(enumValue.toString());

class CurrencyHistory extends StatefulWidget {
  @override
  State<CurrencyHistory> createState() => _CurrencyHistoryState();
}

class _CurrencyHistoryState extends State<CurrencyHistory> {
  final _searchController = TextEditingController();
  final _listController = ScrollController();
  var _query = "";

  @override
  void dispose() {
    _searchController.dispose();
    _listController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    // Os resultados da busca começam do topo, mesmo que a lista estivesse
    // rolada até as criptomoedas.
    if (_listController.hasClients) _listController.jumpTo(0);
  }

  /// As linhas da lista para a busca atual. Uma seção só aparece quando
  /// sobrou algum ativo dela: um título sem nada embaixo só ocuparia espaço.
  ///
  /// O nome comparado é o da moeda no idioma em que o app está rodando ("Dólar
  /// Americano" em português, "US Dollar" em inglês), e não o do país que a
  /// linha mostra: esse vem da rede e nem sempre já chegou quando o usuário
  /// começa a digitar.
  List<_HistoryEntry> _entries(
    List<Currencies> currencies,
    Locale locale,
    MyAppLocalizations localizations,
  ) {
    final matchingCurrencies = currencies
        .where((currency) => matchesSearchQuery(
            _query, [_codeOf(currency), currencyName(currency, locale)]))
        .toList();
    final matchingCryptocurrencies = Cryptocurrencies.values
        .where((cryptocurrency) => matchesSearchQuery(_query,
            [_codeOf(cryptocurrency), cryptocurrencyName(cryptocurrency)]))
        .toList();

    return [
      if (matchingCurrencies.isNotEmpty) ...[
        _SectionEntry(localizations.currencyHistoryCurrenciesSectionLabel!),
        ...matchingCurrencies.map((currency) => _CurrencyEntry(currency)),
      ],
      if (matchingCryptocurrencies.isNotEmpty) ...[
        _SectionEntry(
          localizations.currencyHistoryCryptocurrenciesSectionLabel!,
        ),
        ...matchingCryptocurrencies.map(
          (cryptocurrency) => _CryptocurrencyEntry(cryptocurrency),
        ),
      ],
    ];
  }

  /// Chave de cada linha. Com a busca, uma mesma posição da lista passa a
  /// mostrar outro ativo; sem a chave, o Flutter reaproveitaria o estado da
  /// linha anterior — o StreamBuilder ficaria com o nome do país da moeda
  /// que estava ali antes, e a animação de entrada não rodaria de novo.
  Key _keyOf(_HistoryEntry entry) => switch (entry) {
        _SectionEntry() => ValueKey("section:${entry.label}"),
        _CurrencyEntry() => ValueKey(entry.currency),
        _CryptocurrencyEntry() => ValueKey(entry.cryptocurrency),
      };

  @override
  Widget build(BuildContext context) {
    final bloc = CurrencyHistoryMenuBlocProvider.of(context);
    final localizations = MyAppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final _scale = Responsive.scaleFactor(context);

    return FutureBuilder<String>(
      future: bloc.counterCurrencyCode,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final counterCurrency = snapshot.data!;
        // A moeda usada como contrapartida não tem série própria para
        // desenhar: CurrencyRepository.getCurrencyHistoricalData pula a
        // consulta quando a moeda pedida é a própria contrapartida, e o
        // gráfico ficaria sempre em "Sem Dados" para ela.
        final _currencies = Currencies.values
            .where((currency) => _codeOf(currency) != counterCurrency)
            .toList();

        bloc.initStreamControllers(_currencies.map(_codeOf).toList());

        final _entries = this._entries(_currencies, locale, localizations);

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: Responsive.contentMaxWidth(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Fora da ListView, para a busca continuar à mão enquanto a
                // lista rola por baixo.
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16 * _scale,
                    12 * _scale,
                    16 * _scale,
                    4 * _scale,
                  ),
                  child: _searchField(localizations, _scale),
                ),
                Expanded(
                  child: _entries.isEmpty
                      ? _notFound(context, localizations, _scale)
                      : _list(context, bloc, _entries, _scale),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _searchField(MyAppLocalizations localizations, double scale) {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: localizations.conversionCurrencySearchHint,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close),
                tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                onPressed: () {
                  _searchController.clear();
                  _onQueryChanged("");
                },
              ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28 * scale),
        ),
        isDense: true,
      ),
      onChanged: _onQueryChanged,
    );
  }

  Widget _notFound(
    BuildContext context,
    MyAppLocalizations localizations,
    double scale,
  ) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24 * scale),
        child: Text(
          localizations.conversionCurrencyNotFoundLabel!,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }

  Widget _list(
    BuildContext context,
    CurrencyHistoryMenuBloc bloc,
    List<_HistoryEntry> entries,
    double scale,
  ) {
    return ListView.builder(
      controller: _listController,
      // Rolar a lista é sinal de que o usuário já achou o que buscava: o
      // teclado sai da frente dos resultados.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(16 * scale, 0, 16 * scale, 24 * scale),
      itemBuilder: (BuildContext context, index) {
        final entry = entries[index];
        return AnimatedListEntry(
          key: _keyOf(entry),
          index: index,
          child: switch (entry) {
            _SectionEntry() => BentoSectionTitle(entry.label),
            _CurrencyEntry() => Padding(
                padding: EdgeInsets.only(bottom: 10 * scale),
                child: _currencyTile(context, bloc, entry.currency, scale),
              ),
            _CryptocurrencyEntry() => Padding(
                padding: EdgeInsets.only(bottom: 10 * scale),
                child: _cryptocurrencyTile(
                  context,
                  bloc,
                  entry.cryptocurrency,
                  scale,
                ),
              ),
          },
        );
      },
      itemCount: entries.length,
    );
  }

  Widget _currencyTile(
    BuildContext context,
    CurrencyHistoryMenuBloc bloc,
    Currencies currency,
    double scale,
  ) {
    final currencyCode = _codeOf(currency);
    return _quoteTile(
      context,
      bloc: bloc,
      currencyCode: currencyCode,
      scale: scale,
      accent: CurrencyColors.eur,
      badge: ClipRRect(
        borderRadius: BorderRadius.circular(6 * scale),
        child: Flag.fromCode(
          flagCodeForCurrency(currency),
          height: 24 * scale,
          width: 32 * scale,
        ),
      ),
      subtitle: StreamBuilder<String?>(
        initialData: bloc.cachedCountryName(currencyCode),
        stream: bloc.getCountryNameController(currencyCode),
        builder: (context, snapshot) {
          bloc.getCountryNameByCurrencyCode(currencyCode);
          return _subtitleText(context, snapshot.data ?? "", scale);
        },
      ),
    );
  }

  Widget _cryptocurrencyTile(
    BuildContext context,
    CurrencyHistoryMenuBloc bloc,
    Cryptocurrencies cryptocurrency,
    double scale,
  ) {
    return _quoteTile(
      context,
      bloc: bloc,
      currencyCode: _codeOf(cryptocurrency),
      scale: scale,
      accent: CurrencyColors.usd,
      badge: Icon(
        iconForCryptocurrency(cryptocurrency),
        size: 22 * scale,
        color: CurrencyColors.usd,
      ),
      subtitle: _subtitleText(
        context,
        cryptocurrencyName(cryptocurrency),
        scale,
      ),
    );
  }

  Widget _subtitleText(BuildContext context, String text, double scale) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13 * scale,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }

  Widget _quoteTile(
    BuildContext context, {
    required CurrencyHistoryMenuBloc bloc,
    required String currencyCode,
    required Widget badge,
    required Widget subtitle,
    required Color accent,
    required double scale,
  }) {
    return BentoCard(
      padding: EdgeInsets.all(12 * scale),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SelectedCurrencyDetailsBlocProvider(
              bloc: SelectedCurrencyDetailsBloc(
                  currencyRepository: bloc.currencyRepository),
              child: SelectedCurrencyDetails(
                selectedCurrencyCode: currencyCode,
              ),
            ),
          ),
        );
      },
      child: Row(
        children: [
          // Bandeira e ícone ganham a mesma moldura colorida, para os dois
          // tipos de ativo ficarem alinhados e com o mesmo peso visual.
          Container(
            width: 46 * scale,
            height: 40 * scale,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12 * scale),
            ),
            child: badge,
          ),
          SizedBox(width: 14 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currencyCode,
                  style: TextStyle(
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle,
              ],
            ),
          ),
          Icon(
            Icons.chevron_right,
            size: 20 * scale,
            color: Theme.of(context).colorScheme.outline,
          ),
        ],
      ),
    );
  }
}
