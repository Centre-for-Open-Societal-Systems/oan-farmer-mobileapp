import '../../../core/l10n/app_localizations.dart';
import 'market_catalog.dart';

enum BoardKind { crop, livestock }

enum CropGroup { cereal, pulse, oilseed, vegetable }

enum HarvestState { listed, unshared, upcoming, sold }

class BoardQuote {
  const BoardQuote({
    required this.id,
    required this.kind,
    required this.name,
    required this.nameAm,
    required this.subtitle,
    required this.subtitleAm,
    this.group,
    this.yours = false,
    this.amount,
    this.unit = 'ETB/qt',
    this.change,
    this.asOf,
    this.detail,
  });

  final String id;
  final BoardKind kind;
  final CropGroup? group;
  final bool yours;
  final String name;
  final String nameAm;
  final String subtitle;
  final String subtitleAm;
  final String? amount;
  final String unit;
  final double? change;
  final String? asOf;
  final QuoteDetail? detail;

  String nameOf(bool amharic) => amharic ? nameAm : name;

  String subtitleOf(bool amharic) => amharic ? subtitleAm : subtitle;
}

class QuoteDetail {
  const QuoteDetail({
    required this.range,
    required this.pricedOn,
    required this.sinceDate,
    required this.bands,
    required this.history,
    required this.historyLabels,
    required this.others,
  });

  final String range;
  final String pricedOn;
  final String sinceDate;
  final List<PriceBand> bands;
  final List<double> history;
  final List<String> historyLabels;
  final List<OtherMarketPrice> others;
}

class PriceBand {
  const PriceBand({required this.labelKey, required this.range});

  /// `producer`, `wholesale`, or `retail`.
  final String labelKey;
  final String range;
}

class OtherMarketPrice {
  const OtherMarketPrice({
    required this.name,
    required this.nameAm,
    required this.line,
    required this.lineAm,
    required this.amount,
    required this.unit,
    required this.change,
    required this.asOf,
  });

  final String name;
  final String nameAm;
  final String line;
  final String lineAm;
  final String amount;
  final String unit;
  final double change;
  final String asOf;

  String nameOf(bool amharic) => amharic ? nameAm : name;

  String lineOf(bool amharic) => amharic ? lineAm : line;
}

class BoardMarket {
  const BoardMarket({
    required this.id,
    required this.name,
    required this.nameAm,
    required this.regionId,
    required this.line,
    required this.lineAm,
    required this.km,
    this.nearest = false,
  });

  final String id;
  final String name;
  final String nameAm;
  final String regionId;
  final String line;
  final String lineAm;
  final int km;
  final bool nearest;

  String nameOf(bool amharic) => amharic ? nameAm : name;

  String lineOf(bool amharic) => amharic ? lineAm : line;
}

class HarvestLot {
  const HarvestLot({
    required this.id,
    required this.crop,
    required this.cropAm,
    required this.detail,
    required this.detailAm,
    required this.state,
    this.earlier = false,
    this.lotCode,
    this.variety,
    this.sown,
    this.harvested,
    this.share,
    this.kebele,
    this.offer,
  });

  final String id;
  final String crop;
  final String cropAm;
  final String detail;
  final String detailAm;
  final HarvestState state;
  final bool earlier;
  final String? lotCode;
  final String? variety;
  final String? sown;
  final String? harvested;
  final String? share;
  final String? kebele;
  final String? offer;

  String cropOf(bool amharic) => amharic ? cropAm : crop;

  String detailOf(bool amharic) => amharic ? detailAm : detail;
}

const QuoteDetail whiteTeffDetail = QuoteDetail(
  range: '7,600 – 8,000',
  pricedOn: '12 Nov 2026',
  sinceDate: '5 Nov',
  bands: <PriceBand>[
    PriceBand(labelKey: 'producer', range: '7,600 – 8,000 ETB/qt'),
    PriceBand(labelKey: 'wholesale', range: '8,100 – 8,400 ETB/qt'),
    PriceBand(labelKey: 'retail', range: '8,600 – 9,000 ETB/qt'),
  ],
  history: <double>[0.34, 0.42, 0.5, 0.66, 0.74, 1],
  historyLabels: <String>[
    '15 Oct',
    '22 Oct',
    '29 Oct',
    '5 Nov',
    '8 Nov',
    '12 Nov',
  ],
  others: <OtherMarketPrice>[
    OtherMarketPrice(
      name: 'Bishoftu',
      nameAm: 'ቢሾፍቱ',
      line: 'Oromia · 52 km',
      lineAm: 'ኦሮሚያ · 52 ኪ.ሜ',
      amount: '7,950',
      unit: 'ETB/qt',
      change: 1.1,
      asOf: '12 Nov',
    ),
    OtherMarketPrice(
      name: 'Addis Ababa',
      nameAm: 'አዲስ አበባ',
      line: 'Ehil Berenda · 98 km',
      lineAm: 'እህል በረንዳ · 98 ኪ.ሜ',
      amount: '8,300',
      unit: 'ETB/qt',
      change: 2.0,
      asOf: '11 Nov',
    ),
    OtherMarketPrice(
      name: 'Shashemene',
      nameAm: 'ሻሸመኔ',
      line: 'Oromia · 160 km',
      lineAm: 'ኦሮሚያ · 160 ኪ.ሜ',
      amount: '7,500',
      unit: 'ETB/qt',
      change: 0.4,
      asOf: '10 Nov',
    ),
  ],
);

const List<BoardQuote> boardQuotes = <BoardQuote>[
  BoardQuote(
    id: 'white-teff',
    kind: BoardKind.crop,
    group: CropGroup.cereal,
    yours: true,
    name: 'White Teff',
    nameAm: 'ነጭ ጤፍ',
    subtitle: 'Your crop · Adama',
    subtitleAm: 'የእርስዎ ሰብል · አዳማ',
    amount: '7,800',
    change: 2.4,
    asOf: '12 Nov',
    detail: whiteTeffDetail,
  ),
  BoardQuote(
    id: 'maize',
    kind: BoardKind.crop,
    group: CropGroup.cereal,
    yours: true,
    name: 'Maize',
    nameAm: 'በቆሎ',
    subtitle: 'White · Your crop · Adama',
    subtitleAm: 'ነጭ · የእርስዎ ሰብል · አዳማ',
    amount: '2,600',
    change: -3.5,
    asOf: '12 Nov',
  ),
  BoardQuote(
    id: 'wheat',
    kind: BoardKind.crop,
    group: CropGroup.cereal,
    yours: true,
    name: 'Wheat',
    nameAm: 'ስንዴ',
    subtitle: 'Your crop',
    subtitleAm: 'የእርስዎ ሰብል',
  ),
  BoardQuote(
    id: 'red-teff',
    kind: BoardKind.crop,
    group: CropGroup.cereal,
    name: 'Red Teff',
    nameAm: 'ቀይ ጤፍ',
    subtitle: 'Adama',
    subtitleAm: 'አዳማ',
    amount: '6,300',
    change: 1.8,
    asOf: '12 Nov',
  ),
  BoardQuote(
    id: 'sorghum',
    kind: BoardKind.crop,
    group: CropGroup.cereal,
    name: 'Sorghum',
    nameAm: 'ማሽላ',
    subtitle: 'Red · Adama',
    subtitleAm: 'ቀይ · አዳማ',
    amount: '3,300',
    change: -0.8,
    asOf: '11 Nov',
  ),
  BoardQuote(
    id: 'haricot',
    kind: BoardKind.crop,
    group: CropGroup.pulse,
    name: 'Haricot Bean',
    nameAm: 'ቦሎቄ',
    subtitle: 'White · Adama',
    subtitleAm: 'ነጭ · አዳማ',
    amount: '5,900',
    change: 0.6,
    asOf: '11 Nov',
  ),
  BoardQuote(
    id: 'sesame',
    kind: BoardKind.crop,
    group: CropGroup.oilseed,
    name: 'Sesame',
    nameAm: 'ሰሊጥ',
    subtitle: 'White · Adama',
    subtitleAm: 'ነጭ · አዳማ',
    amount: '10,500',
    change: 2.2,
    asOf: '10 Nov',
  ),
  BoardQuote(
    id: 'ox',
    kind: BoardKind.livestock,
    name: 'Ox (local)',
    nameAm: 'በሬ (አገር በቀል)',
    subtitle: 'Adama · per head',
    subtitleAm: 'አዳማ · በራስ',
    amount: '42,000–58,000',
    unit: 'ETB/head',
    change: 1.8,
    asOf: '12 Nov',
  ),
  BoardQuote(
    id: 'sheep',
    kind: BoardKind.livestock,
    name: 'Sheep',
    nameAm: 'በግ',
    subtitle: 'Adama · per head',
    subtitleAm: 'አዳማ · በራስ',
    amount: '7,500–9,800',
    unit: 'ETB/head',
    change: 0.6,
    asOf: '11 Nov',
  ),
  BoardQuote(
    id: 'goat',
    kind: BoardKind.livestock,
    name: 'Goat',
    nameAm: 'ፍየል',
    subtitle: 'Adama · per head',
    subtitleAm: 'አዳማ · በራስ',
    amount: '6,200–8,400',
    unit: 'ETB/head',
    change: -0.8,
    asOf: '11 Nov',
  ),
];

const List<BoardMarket> boardMarkets = <BoardMarket>[
  BoardMarket(
    id: 'adama',
    name: 'Adama',
    nameAm: 'አዳማ',
    regionId: 'oromia',
    line: 'Oromia · East Shewa · 18 km',
    lineAm: 'ኦሮሚያ · ምሥራቅ ሸዋ · 18 ኪ.ሜ',
    km: 18,
    nearest: true,
  ),
  BoardMarket(
    id: 'bishoftu',
    name: 'Bishoftu',
    nameAm: 'ቢሾፍቱ',
    regionId: 'oromia',
    line: 'Oromia · East Shewa · 52 km',
    lineAm: 'ኦሮሚያ · ምሥራቅ ሸዋ · 52 ኪ.ሜ',
    km: 52,
  ),
  BoardMarket(
    id: 'addis',
    name: 'Addis Ababa',
    nameAm: 'አዲስ አበባ',
    regionId: 'addis',
    line: 'Ehil Berenda · 98 km',
    lineAm: 'እህል በረንዳ · 98 ኪ.ሜ',
    km: 98,
  ),
  BoardMarket(
    id: 'shashemene',
    name: 'Shashemene',
    nameAm: 'ሻሸመኔ',
    regionId: 'oromia',
    line: 'Oromia · West Arsi · 160 km',
    lineAm: 'ኦሮሚያ · ምዕራብ አርሲ · 160 ኪ.ሜ',
    km: 160,
  ),
  BoardMarket(
    id: 'hawassa',
    name: 'Hawassa',
    nameAm: 'ሀዋሳ',
    regionId: 'sidama',
    line: 'Sidama · 210 km',
    lineAm: 'ሲዳማ · 210 ኪ.ሜ',
    km: 210,
  ),
  BoardMarket(
    id: 'bahir-dar',
    name: 'Bahir Dar',
    nameAm: 'ባህር ዳር',
    regionId: 'amhara',
    line: 'Amhara · 560 km',
    lineAm: 'አማራ · 560 ኪ.ሜ',
    km: 560,
  ),
];

const List<HarvestLot> harvestLots = <HarvestLot>[
  HarvestLot(
    id: 'parcel-1',
    crop: 'White Teff',
    cropAm: 'ነጭ ጤፍ',
    detail: 'Harvested · 14 qt stored',
    detailAm: 'ተሰብስቧል · 14 ኩንታል ተከማችቷል',
    state: HarvestState.listed,
    lotCode: 'OAN-LOT-24117',
    variety: 'White Teff · Quncho',
    sown: '4 Aug 2026',
    harvested: '8 Nov 2026',
    share: '14 qt of 120 qt',
    kebele: 'Dire Kebele',
    offer: '7,800 ETB/qt',
  ),
  HarvestLot(
    id: 'parcel-2',
    crop: 'White Teff',
    cropAm: 'ነጭ ጤፍ',
    detail: 'Parcel 2 · 9 qt · from 2 Dec',
    detailAm: 'እርሻ 2 · 9 ኩንታል · ከታህሳስ 2',
    state: HarvestState.unshared,
  ),
  HarvestLot(
    id: 'wheat-lot',
    crop: 'Wheat',
    cropAm: 'ስንዴ',
    detail: '11 qt expected · from 15 Dec',
    detailAm: '11 ኩንታል ይጠበቃል · ከታህሳስ 15',
    state: HarvestState.upcoming,
  ),
  HarvestLot(
    id: 'maize-lot',
    crop: 'Maize',
    cropAm: 'በቆሎ',
    detail: 'Belg 2026 · 8 qt',
    detailAm: 'በልግ 2026 · 8 ኩንታል',
    state: HarvestState.sold,
    earlier: true,
  ),
];

BoardQuote? boardQuoteById(String id) {
  for (final BoardQuote quote in boardQuotes) {
    if (quote.id == id) {
      return quote;
    }
  }
  return null;
}

BoardMarket? boardMarketById(String id) {
  for (final BoardMarket market in boardMarkets) {
    if (market.id == id) {
      return market;
    }
  }
  return null;
}

HarvestLot? harvestLotById(String id) {
  for (final HarvestLot lot in harvestLots) {
    if (lot.id == id) {
      return lot;
    }
  }
  return null;
}

List<BoardMarket> marketsFor({
  required String regionId,
  required String query,
}) {
  final String needle = query.trim().toLowerCase();
  return <BoardMarket>[
    for (final BoardMarket market in boardMarkets)
      if (regionId == 'nearest' ||
          regionId == 'all' ||
          market.regionId == regionId)
        if (needle.isEmpty ||
            market.name.toLowerCase().contains(needle) ||
            market.line.toLowerCase().contains(needle) ||
            market.nameAm.contains(query.trim()))
          market,
  ];
}

bool boardAmharic(AppLocalizations l10n) => marketAmharic(l10n);

String formatBoardChange(double change) {
  final String number = change.abs().toStringAsFixed(1);
  return change >= 0 ? '+$number%' : '-$number%';
}
