enum PlanOrigin {
  input,
  classic,
  saved,
  shared,
}

PlanOrigin planOriginFromRaw(String? raw) {
  switch (raw?.trim()) {
    case 'classic':
      return PlanOrigin.classic;
    case 'saved':
    case 'saved_edit':
      return PlanOrigin.saved;
    case 'shared':
      return PlanOrigin.shared;
    default:
      return PlanOrigin.input;
  }
}

String planOriginToRaw(PlanOrigin origin) {
  switch (origin) {
    case PlanOrigin.classic:
      return 'classic';
    case PlanOrigin.saved:
      return 'saved';
    case PlanOrigin.shared:
      return 'shared';
    case PlanOrigin.input:
      return 'input';
  }
}

class PlanHandle {
  const PlanHandle({
    required this.draftId,
    required this.origin,
    this.sourcePlanId,
    this.savedPlanId,
  });

  final String draftId;
  final PlanOrigin origin;
  final String? sourcePlanId;
  final int? savedPlanId;

  Map<String, dynamic> toJson() => {
        'draftId': draftId,
        'origin': planOriginToRaw(origin),
        if (sourcePlanId != null) 'sourcePlanId': sourcePlanId,
        if (savedPlanId != null) 'savedPlanId': savedPlanId,
      };

  factory PlanHandle.fromJson(Map<String, dynamic> json) {
    return PlanHandle(
      draftId: '${json['draftId'] ?? ''}',
      origin:
          planOriginFromRaw('${json['origin'] ?? json['sourceType'] ?? ''}'),
      sourcePlanId: json['sourcePlanId'] == null
          ? null
          : '${json['sourcePlanId']}'.trim().isEmpty
              ? null
              : '${json['sourcePlanId']}',
      savedPlanId: (json['savedPlanId'] as num?)?.toInt() ??
          int.tryParse('${json['savedPlanId'] ?? ''}'),
    );
  }
}
