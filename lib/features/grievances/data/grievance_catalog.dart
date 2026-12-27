import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';

class GrievanceRecord {
  const GrievanceRecord({
    required this.id,
    required this.reference,
    required this.categoryId,
    required this.typeId,
    required this.regionId,
    required this.woredaId,
    required this.kebele,
    required this.statusId,
    required this.filed,
    required this.updated,
    this.title = '',
    this.description = '',
    this.place = '',
    this.notes = const <GrievanceNote>[],
  });

  final String id;
  final String reference;
  final String categoryId;
  final String typeId;
  final String regionId;
  final String woredaId;
  final String kebele;
  final String statusId;
  final String filed;
  final String updated;
  final String title;
  final String description;
  final String place;
  final List<GrievanceNote> notes;

  GrievanceRecord copyWith({List<GrievanceNote>? notes}) {
    return GrievanceRecord(
      id: id,
      reference: reference,
      categoryId: categoryId,
      typeId: typeId,
      regionId: regionId,
      woredaId: woredaId,
      kebele: kebele,
      statusId: statusId,
      filed: filed,
      updated: updated,
      title: title,
      description: description,
      place: place,
      notes: notes ?? this.notes,
    );
  }
}

class GrievanceNote {
  const GrievanceNote({required this.text, required this.date});

  final String text;
  final String date;
}

const List<String> grievanceFilters = <String>[
  'all',
  'inProgress',
  'resolved',
  'moreInfo',
  'submitted',
];

const List<String> grievanceSubmitterTypes = <String>[
  'cooperative',
  'agent',
  'fpo',
  'farmer',
  'ngo',
  'woreda',
];

const List<String> grievanceChannels = <String>[
  'agent',
  'ivr',
  'mobile',
  'call',
  'web',
];

const List<String> grievanceKebeles = <String>[
  'kebele01',
  'kebele02',
  'kebele03',
  'kebele04',
  'kebele05',
];

const Map<String, List<String>> grievanceZones = <String, List<String>>{
  'addis': <String>['addis', 'akaki'],
  'oromia': <String>['adama', 'jimma'],
  'amhara': <String>['bahirdar', 'gondar'],
  'tigray': <String>['mekelle', 'adwa'],
  'sidama': <String>['hawassa', 'yirgalem'],
};

const List<String> grievanceCategories = <String>[
  'inputs',
  'schemes',
  'payments',
  'credit',
  'markets',
];

/// Registry service categories. The name is posted as `service_category`.
const List<String> grievanceServiceCategories = <String>[
  'Agricultural inputs',
  'Inputs',
  'Schemes',
  'Extension, advisory and climate services',
  'Payments',
  'Credit',
  'Programmes, cluster schemes and beneficiaries',
  'Land and tenure',
  'Markets',
  'Compensation',
  'Extension Services',
  'Irrigation and water',
  'Irrigation and Water',
  'Livestock and veterinary',
  'Land and Tenure',
  'Markets and buyer–seller disputes',
  'Credit, payments and subsidies',
  'Livestock and Veterinary',
  'Crop Insurance',
  'Natural resources, environment and climate',
  'Conflict between farmers or communities',
  'Staff conduct and integrity',
  'Cooperatives and unions',
  'Protection, health and safety',
  'Data, privacy and consent',
  'Pest and disease outbreak response',
  'Rural infrastructure',
  'OAN digital services',
  'Other',
  'Not a grievance',
  'Out of scope',
];

class GrievanceTypeChoice {
  const GrievanceTypeChoice({required this.id, required this.name});

  final String id;
  final String name;
}

/// Grievance types for each service category. [GrievanceTypeChoice.id] is
/// posted as `grievance_type`.
const Map<String, List<GrievanceTypeChoice>>
grievanceServiceTypes = <String, List<GrievanceTypeChoice>>{
  'Agricultural inputs': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C01-01', name: 'Late delivery'),
    GrievanceTypeChoice(id: 'C01-08', name: 'Paid but not received'),
    GrievanceTypeChoice(
      id: 'C01-05',
      name: 'Poor or fake fertilizer / agro-chemical',
    ),
    GrievanceTypeChoice(id: 'C01-04', name: 'Poor or fake seed'),
    GrievanceTypeChoice(id: 'C01-03', name: 'Price'),
    GrievanceTypeChoice(
      id: 'C01-06',
      name: 'Seed not suited to soil or agro-ecology',
    ),
    GrievanceTypeChoice(id: 'C01-02', name: 'Shortage or rationing'),
    GrievanceTypeChoice(id: 'C01-07', name: 'Unfair distribution'),
  ],
  'Inputs': <GrievanceTypeChoice>[
    GrievanceTypeChoice(
      id: 'GTYPE-00968',
      name: 'Fertilizer Price Overcharging',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00965', name: 'Fertilizer Shortage'),
    GrievanceTypeChoice(id: 'GTYPE-00969', name: 'Input Voucher Not Honoured'),
    GrievanceTypeChoice(id: 'GTYPE-00967', name: 'Pesticide Availability'),
    GrievanceTypeChoice(id: 'GTYPE-00966', name: 'Seed Quality Issue'),
  ],
  'Schemes': <GrievanceTypeChoice>[
    GrievanceTypeChoice(
      id: 'GTYPE-00972',
      name: 'Beneficiary Left Out of Scheme',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-00970',
      name: 'Direct Benefit Transfer Delay',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-00973',
      name: 'Productive Safety Net Enrolment Error',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00971', name: 'Subsidy Allocation Issue'),
  ],
  'Extension, advisory and climate services': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C03-03', name: 'Advice without field visit'),
    GrievanceTypeChoice(id: 'C03-01', name: 'DA absent'),
    GrievanceTypeChoice(id: 'C03-04', name: 'Training or Advisory access'),
    GrievanceTypeChoice(
      id: 'C03-05',
      name: 'Weather and rain-forecast information',
    ),
    GrievanceTypeChoice(id: 'C03-02', name: 'Wrong or outdated advice'),
  ],
  'Payments': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'GTYPE-00975', name: 'Delayed Payment Settlement'),
    GrievanceTypeChoice(
      id: 'GTYPE-00977',
      name: 'Mobile Money Wallet Not Credited',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00974', name: 'Payment Failure'),
    GrievanceTypeChoice(id: 'GTYPE-00976', name: 'Wrong Amount Paid'),
  ],
  'Credit': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'GTYPE-00981', name: 'Collateral Release Delay'),
    GrievanceTypeChoice(id: 'GTYPE-00979', name: 'Interest Rate Discrepancy'),
    GrievanceTypeChoice(
      id: 'GTYPE-00980',
      name: 'Loan Application Rejected Without Reason',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00978', name: 'Loan Disbursement Delay'),
  ],
  'Programmes, cluster schemes and beneficiaries': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C04-01', name: 'Beneficiary selection'),
    GrievanceTypeChoice(id: 'C04-04', name: 'Cluster farming'),
    GrievanceTypeChoice(id: 'C04-06', name: 'Crop rotation'),
    GrievanceTypeChoice(id: 'C04-03', name: 'Delayed benefits'),
    GrievanceTypeChoice(id: 'C04-05', name: 'Imposed crop choice'),
    GrievanceTypeChoice(id: 'C04-02', name: 'Skipped in surveys'),
  ],
  'Land and tenure': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C05-01', name: 'Boundary'),
    GrievanceTypeChoice(id: 'C05-02', name: 'Certificate'),
    GrievanceTypeChoice(id: 'C05-04', name: 'Land taken for projects'),
    GrievanceTypeChoice(id: 'C05-03', name: 'Use rights'),
  ],
  'Markets': <GrievanceTypeChoice>[
    GrievanceTypeChoice(
      id: 'GTYPE-00985',
      name: 'Cooperative Payment Withheld',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00983', name: 'Market Access Obstruction'),
    GrievanceTypeChoice(id: 'GTYPE-00982', name: 'Price Reporting Dispute'),
    GrievanceTypeChoice(
      id: 'GTYPE-00984',
      name: 'Unfair Weighing at Collection Point',
    ),
  ],
  'Compensation': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C06-01', name: 'Crop damage'),
    GrievanceTypeChoice(id: 'C06-02', name: 'Loss of land or property'),
  ],
  'Extension Services': <GrievanceTypeChoice>[
    GrievanceTypeChoice(
      id: 'GTYPE-00989',
      name: 'Demonstration Plot Neglected',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-00986',
      name: 'Extension Agent Not Visiting',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00987', name: 'Training Not Delivered'),
    GrievanceTypeChoice(id: 'GTYPE-00988', name: 'Wrong Agronomic Advice'),
  ],
  'Irrigation and water': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C07-02', name: 'Canals and waterways'),
    GrievanceTypeChoice(id: 'C07-03', name: 'Water for livestock'),
    GrievanceTypeChoice(id: 'C07-01', name: 'Water sharing'),
  ],
  'Irrigation and Water': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'GTYPE-00991', name: 'Canal Maintenance Neglected'),
    GrievanceTypeChoice(
      id: 'GTYPE-00990',
      name: 'Irrigation Water Not Reaching Plot',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-00993',
      name: 'Pump or Drip Equipment Fault',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-00992',
      name: 'Water User Association Dispute',
    ),
  ],
  'Livestock and veterinary': <GrievanceTypeChoice>[
    GrievanceTypeChoice(
      id: 'C08-06',
      name: 'Artificial insemination / breeding',
    ),
    GrievanceTypeChoice(id: 'C08-04', name: 'Breeds'),
    GrievanceTypeChoice(id: 'C08-01', name: 'Drugs'),
    GrievanceTypeChoice(id: 'C08-03', name: 'Feed'),
    GrievanceTypeChoice(id: 'C08-05', name: 'Grazing land'),
    GrievanceTypeChoice(id: 'C08-02', name: 'Vaccines'),
    GrievanceTypeChoice(id: 'C08-07', name: 'Vet service unavailable'),
  ],
  'Land and Tenure': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'GTYPE-00995', name: 'Boundary Dispute'),
    GrievanceTypeChoice(id: 'GTYPE-00994', name: 'Land Certificate Delay'),
    GrievanceTypeChoice(
      id: 'GTYPE-00996',
      name: 'Land Holding Registration Error',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-00997',
      name: 'Land Use Right Transfer Delay',
    ),
  ],
  'Markets and buyer–seller disputes': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C09-05', name: 'Late payment by buyer'),
    GrievanceTypeChoice(id: 'C09-01', name: 'Market access'),
    GrievanceTypeChoice(id: 'C09-03', name: 'Perishables at harvest'),
    GrievanceTypeChoice(id: 'C09-02', name: 'Prices'),
    GrievanceTypeChoice(id: 'C09-04', name: 'Produce quality (e.g. milk)'),
  ],
  'Credit, payments and subsidies': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C10-01', name: 'Finance access'),
    GrievanceTypeChoice(id: 'C10-02', name: 'Repayment disputes'),
    GrievanceTypeChoice(id: 'C10-03', name: 'Subsidy errors'),
  ],
  'Livestock and Veterinary': <GrievanceTypeChoice>[
    GrievanceTypeChoice(
      id: 'GTYPE-01001',
      name: 'Artificial Insemination Service Delay',
    ),
    GrievanceTypeChoice(
      id: 'GTYPE-01000',
      name: 'Livestock Disease Outbreak Unreported',
    ),
    GrievanceTypeChoice(id: 'GTYPE-00998', name: 'Vaccination Not Available'),
    GrievanceTypeChoice(id: 'GTYPE-00999', name: 'Veterinary Clinic Unstaffed'),
  ],
  'Crop Insurance': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'GTYPE-01002', name: 'Claim Not Settled'),
    GrievanceTypeChoice(id: 'GTYPE-01004', name: 'Damage Assessment Delay'),
    GrievanceTypeChoice(
      id: 'GTYPE-01005',
      name: 'Policy Not Issued After Payment',
    ),
    GrievanceTypeChoice(id: 'GTYPE-01003', name: 'Premium Deduction Dispute'),
  ],
  'Natural resources, environment and climate': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C11-04', name: 'Livestock-waste sanitation'),
    GrievanceTypeChoice(id: 'C11-03', name: 'Pollution'),
    GrievanceTypeChoice(id: 'C11-02', name: 'Soil and water conservation'),
    GrievanceTypeChoice(id: 'C11-01', name: 'Soil degradation'),
  ],
  'Conflict between farmers or communities': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C12-01', name: 'Grazing'),
    GrievanceTypeChoice(id: 'C12-02', name: 'Livestock trespass'),
    GrievanceTypeChoice(id: 'C12-03', name: 'Waterway damage by cattle'),
  ],
  'Staff conduct and integrity': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C13-03', name: 'Coercion'),
    GrievanceTypeChoice(id: 'C13-04', name: 'Corruption and favours'),
    GrievanceTypeChoice(id: 'C13-01', name: 'Rudeness'),
    GrievanceTypeChoice(id: 'C13-02', name: 'Unfair treatment'),
  ],
  'Cooperatives and unions': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C14-03', name: 'Governance'),
    GrievanceTypeChoice(id: 'C14-01', name: 'Input distribution by unions'),
    GrievanceTypeChoice(id: 'C14-02', name: 'Membership'),
  ],
  'Protection, health and safety': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C15-02', name: 'Child or forced labour'),
    GrievanceTypeChoice(id: 'C15-01', name: 'GBV and sexual harassment'),
    GrievanceTypeChoice(id: 'C15-03', name: 'Pesticide and by-product safety'),
  ],
  'Data, privacy and consent': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C16-01', name: 'Data shared without consent'),
    GrievanceTypeChoice(id: 'C16-02', name: 'Wrong personal data'),
  ],
  'Pest and disease outbreak response': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C17-04', name: 'Livestock disease outbreak'),
    GrievanceTypeChoice(id: 'C17-01', name: 'Locust'),
    GrievanceTypeChoice(id: 'C17-03', name: 'Other crop pest / disease'),
    GrievanceTypeChoice(id: 'C17-02', name: 'Wheat rust'),
  ],
  'Rural infrastructure': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C18-02', name: 'Electricity'),
    GrievanceTypeChoice(id: 'C18-01', name: 'Roads'),
  ],
  'OAN digital services': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'C19-01', name: 'App / SMS / IVR not working'),
    GrievanceTypeChoice(id: 'C19-02', name: 'Wrong advisory content'),
  ],
  'Other': <GrievanceTypeChoice>[GrievanceTypeChoice(id: 'SYS', name: 'Other')],
  'Not a grievance': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'NGV-03', name: 'Positive feedback'),
    GrievanceTypeChoice(id: 'NGV-02', name: 'Query'),
    GrievanceTypeChoice(id: 'NGV-01', name: 'Suggestion'),
  ],
  'Out of scope': <GrievanceTypeChoice>[
    GrievanceTypeChoice(id: 'OOS-01', name: 'Promotion'),
    GrievanceTypeChoice(id: 'OOS-02', name: 'Salary'),
    GrievanceTypeChoice(id: 'OOS-03', name: 'Training'),
  ],
};

const List<String> grievanceRegions = <String>[
  'addis',
  'oromia',
  'amhara',
  'tigray',
  'sidama',
];

const Map<String, List<String>> grievanceTypes = <String, List<String>>{
  'credit': <String>['rejected', 'delay', 'terms', 'misuse', 'other'],
  'inputs': <String>['quality', 'germination', 'expired', 'other'],
  'schemes': <String>['benefit', 'eligibility', 'other'],
  'payments': <String>['missing', 'amount', 'other'],
  'markets': <String>['service', 'price', 'other'],
};

const Map<String, List<String>> grievanceWoredas = <String, List<String>>{
  'addis': <String>['akaki', 'bole', 'yeka', 'kolfe'],
  'oromia': <String>['adama', 'bishoftu', 'jimma', 'ambo'],
  'amhara': <String>['bahirdar', 'gondar', 'debre', 'dessie'],
  'tigray': <String>['mekelle', 'adwa', 'axum', 'shire'],
  'sidama': <String>['hawassa', 'yirgalem', 'aleta', 'bensa'],
};

List<GrievanceRecord> seedGrievances() {
  return const <GrievanceRecord>[
    GrievanceRecord(
      id: 'unauthorized',
      reference: 'ADDI-AKAK-CRED-12345',
      categoryId: 'credit',
      typeId: 'misuse',
      regionId: 'addis',
      woredaId: 'akaki',
      kebele: 'Kebele 01',
      statusId: 'inProgress',
      filed: '12apr',
      updated: '14apr',
    ),
    GrievanceRecord(
      id: 'seed-batch',
      reference: 'ADDI-BOLE-INPT-12318',
      categoryId: 'inputs',
      typeId: 'quality',
      regionId: 'addis',
      woredaId: 'bole',
      kebele: 'Kebele 03',
      statusId: 'assigned',
      filed: '12apr',
      updated: '14apr',
    ),
    GrievanceRecord(
      id: 'weather-alert',
      reference: 'OROM-ADAM-MRKT-12290',
      categoryId: 'markets',
      typeId: 'service',
      regionId: 'oromia',
      woredaId: 'adama',
      kebele: 'Kebele 02',
      statusId: 'submitted',
      filed: '12apr',
      updated: '12apr',
    ),
    GrievanceRecord(
      id: 'scheme-payout',
      reference: 'AMHA-BAHI-PAYM-12271',
      categoryId: 'payments',
      typeId: 'missing',
      regionId: 'amhara',
      woredaId: 'bahirdar',
      kebele: 'Kebele 04',
      statusId: 'moreInfo',
      filed: '12apr',
      updated: '14apr',
    ),
    GrievanceRecord(
      id: 'fertilizer',
      reference: 'ADDI-YEKA-SCHM-12240',
      categoryId: 'schemes',
      typeId: 'benefit',
      regionId: 'addis',
      woredaId: 'yeka',
      kebele: 'Kebele 05',
      statusId: 'resolved',
      filed: '12apr',
      updated: '14apr',
    ),
    GrievanceRecord(
      id: 'incorrect-price',
      reference: 'ADDI-KOLF-MRKT-12102',
      categoryId: 'markets',
      typeId: 'price',
      regionId: 'addis',
      woredaId: 'kolfe',
      kebele: 'Kebele 06',
      statusId: 'closed',
      filed: '12apr',
      updated: '14apr',
    ),
  ];
}

bool grievanceMatches(String statusId, String filter) {
  return switch (filter) {
    'all' => true,
    'resolved' => statusId == 'resolved',
    _ => statusId == filter,
  };
}

String grievanceReference({
  required String regionId,
  required String woredaId,
  required String categoryId,
  required int serial,
}) {
  final String region = switch (regionId) {
    'oromia' => 'OROM',
    'amhara' => 'AMHA',
    'tigray' => 'TIGR',
    'sidama' => 'SIDA',
    _ => 'ADDI',
  };
  final String woreda = switch (woredaId) {
    'bole' => 'BOLE',
    'yeka' => 'YEKA',
    'kolfe' => 'KOLF',
    'adama' => 'ADAM',
    'bishoftu' => 'BISH',
    'jimma' => 'JIMM',
    'ambo' => 'AMBO',
    'bahirdar' => 'BAHI',
    'gondar' => 'GOND',
    'debre' => 'DEBR',
    'dessie' => 'DESS',
    'mekelle' => 'MEKE',
    'adwa' => 'ADWA',
    'axum' => 'AXUM',
    'shire' => 'SHIR',
    'hawassa' => 'HAWA',
    'yirgalem' => 'YIRG',
    'aleta' => 'ALET',
    'bensa' => 'BENS',
    _ => 'AKAK',
  };
  final String category = switch (categoryId) {
    'inputs' => 'INPT',
    'schemes' => 'SCHM',
    'payments' => 'PAYM',
    'markets' => 'MRKT',
    _ => 'CRED',
  };
  return '$region-$woreda-$category-$serial';
}

IconData grievanceIcon(String categoryId) {
  return Icons.feedback_outlined;
}

String grievanceDate(AppLocalizations l10n, String value) {
  return switch (value) {
    '12apr' => l10n.grievanceDate12Apr,
    '14apr' => l10n.grievanceDate14Apr,
    _ => value,
  };
}

String grievanceTitle(AppLocalizations l10n, GrievanceRecord item) {
  if (item.title.isNotEmpty) {
    return item.title;
  }
  return switch (item.id) {
    'seed-batch' => l10n.grievanceSeedBatch,
    'weather-alert' => l10n.grievanceWeatherAlert,
    'scheme-payout' => l10n.grievanceSchemePayout,
    'fertilizer' => l10n.grievanceFertilizer,
    'incorrect-price' => l10n.grievanceIncorrectPrice,
    _ => l10n.grievanceUnauthorized,
  };
}

String grievanceDescription(AppLocalizations l10n, GrievanceRecord item) {
  if (item.description.isNotEmpty) {
    return item.description;
  }
  return switch (item.id) {
    'seed-batch' => l10n.grievanceSeedBody,
    'weather-alert' => l10n.grievanceWeatherBody,
    'scheme-payout' => l10n.grievanceSchemeBody,
    'fertilizer' => l10n.grievanceFertilizerBody,
    'incorrect-price' => l10n.grievancePriceBody,
    _ => l10n.grievanceUnauthorizedBody,
  };
}

String grievanceFilterLabel(AppLocalizations l10n, String id) {
  return switch (id) {
    'submitted' => l10n.grievanceFilterSubmitted,
    'inProgress' => l10n.grievanceStatusInProgress,
    'moreInfo' => l10n.grievanceStatusMoreInfo,
    'resolved' => l10n.grievanceFilterResolved,
    _ => l10n.grievanceFilterAll,
  };
}

String grievanceStatusLabel(AppLocalizations l10n, String id) {
  return switch (id) {
    'assigned' => l10n.grievanceStatusAssigned,
    'submitted' => l10n.grievanceStatusSubmitted,
    'moreInfo' => l10n.grievanceStatusMoreInfo,
    'awaitingYou' => l10n.grievanceStatusAwaiting,
    'resolved' => l10n.grievanceFilterResolved,
    'closed' => l10n.grievanceStatusClosed,
    _ => l10n.grievanceStatusInProgress,
  };
}

String grievanceCategoryName(AppLocalizations l10n, String id) {
  return switch (id) {
    'inputs' => l10n.grievanceCatInputs,
    'schemes' => l10n.grievanceCatSchemes,
    'payments' => l10n.grievanceCatPayments,
    'markets' => l10n.grievanceCatMarkets,
    'credit' => l10n.grievanceCatCredit,
    _ => id.trim().isEmpty ? l10n.grievanceCatCredit : id,
  };
}

String grievanceCategoryHint(AppLocalizations l10n, String id) {
  return switch (id) {
    'inputs' => l10n.grievanceCatInputsHint,
    'schemes' => l10n.grievanceCatSchemesHint,
    'payments' => l10n.grievanceCatPaymentsHint,
    'markets' => l10n.grievanceCatMarketsHint,
    _ => l10n.grievanceCatCreditHint,
  };
}

String grievanceTypeName(AppLocalizations l10n, String id) {
  return switch (id) {
    'rejected' => l10n.grievanceTypeRejected,
    'delay' => l10n.grievanceTypeDelay,
    'terms' => l10n.grievanceTypeTerms,
    'misuse' => l10n.grievanceTypeMisuse,
    'quality' => l10n.grievanceTypeQuality,
    'germination' => l10n.grievanceTypeGermination,
    'expired' => l10n.grievanceTypeExpired,
    'benefit' => l10n.grievanceTypeBenefit,
    'eligibility' => l10n.grievanceTypeEligibility,
    'missing' => l10n.grievanceTypeMissing,
    'amount' => l10n.grievanceTypeAmount,
    'service' => l10n.grievanceTypeService,
    'price' => l10n.grievanceTypePrice,
    'other' => l10n.grievanceTypeOther,
    _ =>
      id.trim().isEmpty
          ? l10n.grievanceTypeOther
          : grievanceServiceTypeName(id),
  };
}

List<GrievanceTypeChoice> grievanceTypesForCategory(String category) {
  return grievanceServiceTypes[category] ?? const <GrievanceTypeChoice>[];
}

String grievanceServiceTypeName(String id) {
  for (final List<GrievanceTypeChoice> types in grievanceServiceTypes.values) {
    for (final GrievanceTypeChoice type in types) {
      if (type.id == id) {
        return type.name;
      }
    }
  }
  return id;
}

String grievanceRegionName(AppLocalizations l10n, String id) {
  return switch (id) {
    'oromia' => l10n.grievanceRegionOromia,
    'amhara' => l10n.grievanceRegionAmhara,
    'tigray' => l10n.grievanceRegionTigray,
    'sidama' => l10n.grievanceRegionSidama,
    'addis' => l10n.grievanceRegionAddis,
    _ => id.trim().isEmpty ? l10n.grievanceRegionAddis : id,
  };
}

String grievanceSubmitterName(AppLocalizations l10n, String id) {
  return switch (id) {
    'cooperative' => l10n.grievanceSubmitterCooperative,
    'agent' => l10n.grievanceSubmitterAgent,
    'fpo' => l10n.grievanceSubmitterFpo,
    'ngo' => l10n.grievanceSubmitterNgo,
    'woreda' => l10n.grievanceSubmitterWoreda,
    _ => l10n.grievanceSubmitterFarmer,
  };
}

String grievanceChannelName(AppLocalizations l10n, String id) {
  return switch (id) {
    'agent' => l10n.grievanceChannelAgent,
    'ivr' => l10n.grievanceChannelIvr,
    'call' => l10n.grievanceChannelCall,
    'web' => l10n.grievanceChannelWeb,
    _ => l10n.grievanceChannelMobile,
  };
}

String grievanceZoneName(AppLocalizations l10n, String id) {
  if (id == 'addis') {
    return l10n.grievanceRegionAddis;
  }
  return grievanceWoredaName(l10n, id);
}

String grievanceKebeleName(AppLocalizations l10n, String id) {
  final String number = id.replaceFirst('kebele', '');
  return l10n.grievanceKebeleNamed(number.isEmpty ? '01' : number);
}

String grievanceWoredaName(AppLocalizations l10n, String id) {
  return switch (id) {
    'bole' => l10n.grievanceWoredaBole,
    'yeka' => l10n.grievanceWoredaYeka,
    'kolfe' => l10n.grievanceWoredaKolfe,
    'adama' => l10n.grievanceWoredaAdama,
    'bishoftu' => l10n.grievanceWoredaBishoftu,
    'jimma' => l10n.grievanceWoredaJimma,
    'ambo' => l10n.grievanceWoredaAmbo,
    'bahirdar' => l10n.grievanceWoredaBahirdar,
    'gondar' => l10n.grievanceWoredaGondar,
    'debre' => l10n.grievanceWoredaDebre,
    'dessie' => l10n.grievanceWoredaDessie,
    'mekelle' => l10n.grievanceWoredaMekelle,
    'adwa' => l10n.grievanceWoredaAdwa,
    'axum' => l10n.grievanceWoredaAxum,
    'shire' => l10n.grievanceWoredaShire,
    'hawassa' => l10n.grievanceWoredaHawassa,
    'yirgalem' => l10n.grievanceWoredaYirgalem,
    'aleta' => l10n.grievanceWoredaAleta,
    'bensa' => l10n.grievanceWoredaBensa,
    'akaki' => l10n.grievanceWoredaAkaki,
    _ => id.trim().isEmpty ? l10n.grievanceWoredaAkaki : id,
  };
}
