import '../models/form_definition.dart';
import 'json_logic.dart';

class const DisclosedFieldItem({
  required final FormFieldSpec field,
  required final bool isRequired,
  required final bool userIncluded,
  required final String value,
});

class const WithheldFieldItem({
  required final FormFieldSpec field,
  required final String reason,
  required final bool statutoryDeeming,
});

class const MinimalDisclosurePreview({
  required final FormDefinition form,
  required final bool benefitDeemingActive,
  required final List<DisclosedFieldItem> disclosedFields,
  required final List<WithheldFieldItem> withheldFields,
}) {
  List<DisclosedFieldItem> get exportableFields => [
    for (final item in disclosedFields)
      if (item.userIncluded) item,
  ];
}

/// Evaluates an OOTS Minimal-Disclosure Preview for [form] given ephemeral
/// [vaultFacts], optional resident-disabled field IDs ([omittedOptionalIds]),
/// and whether statutory benefit deeming applies ([hasBenefitDeeming]).
MinimalDisclosurePreview evaluateDisclosure(
  FormDefinition form, {
  Map<String, Object?> vaultFacts = const {},
  Set<String> omittedOptionalIds = const {},
  bool hasBenefitDeeming = false,
}) {
  final requiredSet = form.requiredFields.toSet();
  final redactedSet = form.redactedByDefaultFields.toSet();
  final contextData = <String, Object?>{
    ...vaultFacts,
    'active_means_tested_benefit': hasBenefitDeeming,
  };

  final disclosed = <DisclosedFieldItem>[];
  final withheld = <WithheldFieldItem>[];

  for (final field in form.fields) {
    final deemRule = field.deemedNotRequiredWhen;
    final deemedOut =
        deemRule != null && JsonLogic.applyBool(deemRule, contextData);

    if (deemedOut) {
      withheld.add(
        WithheldFieldItem(
          field: field,
          reason:
              field.deemingReason ??
              'Not required - withheld under statutory benefit deeming',
          statutoryDeeming: true,
        ),
      );
      continue;
    }

    if (redactedSet.contains(field.fieldId) &&
        !requiredSet.contains(field.fieldId)) {
      withheld.add(
        WithheldFieldItem(
          field: field,
          reason:
              field.deemingReason ??
              'Withheld by default to protect privacy unless needed',
          statutoryDeeming: false,
        ),
      );
      continue;
    }

    final isReq = requiredSet.contains(field.fieldId) && !field.optional;
    final include = isReq || !omittedOptionalIds.contains(field.fieldId);
    final rawVal = vaultFacts[field.fieldId];
    final val = switch (rawVal) {
      null => field.defaultValue ?? '',
      final String s => s,
      final bool b => b ? 'Yes' : 'No',
      _ => rawVal.toString(),
    };

    disclosed.add(
      DisclosedFieldItem(
        field: field,
        isRequired: isReq,
        userIncluded: include,
        value: val,
      ),
    );
  }

  return MinimalDisclosurePreview(
    form: form,
    benefitDeemingActive: hasBenefitDeeming,
    disclosedFields: disclosed,
    withheldFields: withheld,
  );
}
