import 'dart:convert';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:test/test.dart';

void main() {
  group('FormDefinition, DriftEntry, OOTS Disclosure & PDF Packet Writer', () {
    const feeWaiverForm = FormDefinition(
      formId: 'or-ojd-fee-waiver',
      title: 'Oregon Fee Deferral or Waiver Cover Sheet',
      shortTitle: 'Fee waiver',
      targetType: FormTargetType.officialAcroformPdf,
      jurisdiction: 'us-or',
      workflowIds: ['us-or-id-records-core'],
      bridgeIds: ['or-court-fee-waiver'],
      cite: 'ORS 21.682; ORS 21.685',
      sourceUrl: 'https://www.courts.oregon.gov/forms/Pages/fee-waiver.aspx',
      sourceRetrieved: '2026-12-03',
      bundledPdfAsset: '/assets/forms/Gen-FeeWaiver-Applic-Decl.pdf',
      bundledPdfSha256:
          'da6483363ee0e4f116cfbf1fb6bcb66d44d9c9364301f823477f374d49886bc8',
      safetySensitive: false,
      deemingSummary: 'OHP/SNAP letter deems wages and bank lines unnecessary.',
      requiredFields: ['applicant_full_name', 'county_circuit_court'],
      redactedByDefaultFields: [],
      fields: [
        FormFieldSpec(
          fieldId: 'applicant_full_name',
          label: 'Applicant full name',
          portalFieldLabel: 'Applicant Name',
          inputType: FormFieldInputType.text,
          factRef: 'legal_identity_and_name_order',
        ),
        FormFieldSpec(
          fieldId: 'county_circuit_court',
          label: 'County Circuit Court',
          portalFieldLabel: 'Circuit Court County',
          inputType: FormFieldInputType.text,
          factRef: 'legal_identity_and_name_order',
        ),
        FormFieldSpec(
          fieldId: 'optional_phone',
          label: 'Safe phone',
          portalFieldLabel: 'Optional Safe Phone',
          inputType: FormFieldInputType.text,
          factRef: 'legal_identity_and_name_order',
          optional: true,
        ),
        FormFieldSpec(
          fieldId: 'monthly_gross_wages',
          label: 'Monthly gross wages',
          portalFieldLabel: 'Monthly Gross Wages',
          inputType: FormFieldInputType.currency,
          factRef: 'active_means_tested_benefit',
          optional: true,
          sensitive: true,
          deemedNotRequiredWhen: {
            '==': [
              {'var': 'active_means_tested_benefit'},
              true,
            ],
          },
          deemingReason: 'Not required - withheld under ORS 21.682 deeming',
        ),
      ],
    );

    const noticeForm = FormDefinition(
      formId: 'or-tenant-90-453-release',
      title: '14-Day Lease Release Notice (ORS 90.453)',
      shortTitle: '14-day release',
      targetType: FormTargetType.printableStatutoryNotice,
      jurisdiction: 'us-or',
      workflowIds: ['us-or-safety-options'],
      cite: 'ORS 90.453',
      sourceUrl: 'https://www.oregonlegislature.gov/bills_laws/ors/ors090.html',
      sourceRetrieved: '2026-12-03',
      safetySensitive: true,
      sharedComputerWarning: 'Download only on a personal device.',
      requiredFields: ['tenant_full_name'],
      redactedByDefaultFields: ['forwarding_safe_address'],
      noticeTemplate: NoticeTemplateSpec(
        heading: '14-Day Notice of Lease Release (ORS 90.453)',
        statutoryRecipientLabel: 'Landlord or Manager',
        supportsMailPlusDays: 3,
        bodyParagraphs: [
          'Notice by {{tenant_full_name}} to terminate lease under ORS 90.453.',
        ],
        signatureLabel: 'Tenant Signature',
      ),
      fields: [
        FormFieldSpec(
          fieldId: 'tenant_full_name',
          label: 'Tenant full name',
          portalFieldLabel: 'Tenant Name',
          inputType: FormFieldInputType.text,
          factRef: 'domestic_safety_verification',
        ),
        FormFieldSpec(
          fieldId: 'forwarding_safe_address',
          label: 'Safe forwarding address',
          portalFieldLabel: 'Safe Forwarding Address',
          inputType: FormFieldInputType.textarea,
          factRef: 'domestic_safety_verification',
          optional: true,
          sensitive: true,
        ),
      ],
    );

    test('FormDefinition and DriftEntry JSON round-trips preserve fields', () {
      final roundTrip = FormDefinition.fromJson(feeWaiverForm.toJson());
      expect(roundTrip.formId, equals('or-ojd-fee-waiver'));
      expect(roundTrip.targetType, equals(FormTargetType.officialAcroformPdf));
      expect(roundTrip.fields.length, equals(4));

      const drift = DriftEntry(
        driftId: 'or-ojd-fee-waiver-drift',
        workflowId: 'us-or-family-core',
        criterionId: 'or_family_response_benefit_waiver',
        observedDate: '2026-11-15',
        actorType: DriftActorType.courtClerk,
        actorLabel: 'Circuit Court Counter',
        observedPractice: 'Asked for paystubs alongside an active OHP letter.',
        legalRequirement: 'Benefit proof suffices under ORS 21.682.',
        cite: 'ORS 21.682',
        sourceUrl: 'https://www.courts.oregon.gov/forms/Pages/fee-waiver.aspx',
        resolutionStatus: DriftResolutionStatus.resolvedInRules,
        resolutionSummary: 'Added cover sheet and OOTS deemed-withheld line.',
        conformanceTestCase: 'OR-FAM-01',
      );
      final driftRoundTrip = DriftEntry.fromJson(drift.toJson());
      expect(driftRoundTrip.actorType, equals(DriftActorType.courtClerk));
      expect(driftRoundTrip.conformanceTestCase, equals('OR-FAM-01'));
    });

    test(
      'evaluateDisclosure withholds deemed wage fields and optional exclusions',
      () {
        final preview = evaluateDisclosure(
          feeWaiverForm,
          vaultFacts: {
            'applicant_full_name': 'Alex Rivera',
            'county_circuit_court': 'Multnomah',
            'optional_phone': '555-0100',
            'monthly_gross_wages': '1950',
          },
          omittedOptionalIds: {'optional_phone'},
          hasBenefitDeeming: true,
        );

        expect(preview.benefitDeemingActive, isTrue);
        expect(preview.withheldFields.length, equals(1));
        expect(
          preview.withheldFields.single.field.fieldId,
          equals('monthly_gross_wages'),
        );
        expect(preview.withheldFields.single.statutoryDeeming, isTrue);
        expect(
          preview.exportableFields.map((e) => e.field.fieldId),
          equals(['applicant_full_name', 'county_circuit_court']),
        );
      },
    );

    test('buildCivicPacketPdf builds a court prep sheet (no AcroForm) without leaking withheld values', () {
      final preview = evaluateDisclosure(
        feeWaiverForm,
        vaultFacts: {
          'applicant_full_name': 'Alex Rivera',
          'county_circuit_court': 'Multnomah',
          'monthly_gross_wages': 'SECRET_WAGE_1950',
        },
        hasBenefitDeeming: true,
      );
      final pdfBytes = buildCivicPacketPdf(
        form: feeWaiverForm,
        preview: preview,
        generatedDateIso: '2026-12-03',
      );
      final pdfText = latin1.decode(pdfBytes);

      expect(pdfText.startsWith('%PDF-1.7\n'), isTrue);
      expect(pdfText.trimRight().endsWith('%%EOF'), isTrue);
      // Flat court forms get an honest prep sheet: no fillable fields and
      // no coordinate overlays, just box-by-box answers to copy by hand.
      expect(pdfText, isNot(contains('/AcroForm')));
      expect(pdfText, contains('COURT FORM PREP SHEET'));
      expect(pdfText, contains('1. CivicDesk did not fill in or change'));
      expect(pdfText, contains('BOX-BY-BOX ANSWERS'));
      expect(pdfText, contains('1. Applicant Name:'));
      expect(pdfText, contains('(Alex Rivera)'));
      expect(pdfText, contains('[WITHHELD] Monthly Gross Wages'));
      expect(pdfText, contains('Gen-FeeWaiver-Applic-Decl.pdf'));
      expect(pdfText, isNot(contains('SECRET_WAGE_1950')));
      expect(
        packetDownloadFilename(feeWaiverForm),
        equals('or-ojd-fee-waiver-prep-sheet.pdf'),
      );
      expect(packetDownloadFilename(noticeForm), equals('document.pdf'));
      expect(
        courtPrepSheetButtonLabel,
        equals('Download prep sheet + blank court form'),
      );
    });

    test('buildCivicPacketPdf includes +3d ORS 90.155 mail rule and keeps forwarding address withheld', () {
      final preview = evaluateDisclosure(
        noticeForm,
        vaultFacts: {
          'tenant_full_name': 'Jordan Lee',
          'forwarding_safe_address': '999 SECRET SAFE AVE',
        },
      );
      final pdfBytes = buildCivicPacketPdf(
        form: noticeForm,
        preview: preview,
        generatedDateIso: '2026-12-03',
        servedByMail: true,
      );
      final pdfText = latin1.decode(pdfBytes);

      expect(pdfText, contains('/AcroForm'));
      expect(pdfText, contains('/T (tenant_full_name) /V (Jordan Lee)'));
      expect(pdfText, contains('+3 calendar days per ORS 90.155'));
      expect(pdfText, contains('Jordan Lee'));
      expect(pdfText, isNot(contains('999 SECRET SAFE AVE')));
    });

    test('DecisionMode.mixedHeaderLabel and mixedSublineFor preserve canonical labels and order', () {
      expect(DecisionMode.ruleBound.label, equals('Set by law'));
      expect(
        DecisionMode.ruleBound.shortMeaning,
        equals('Applies if you meet rules.'),
      );
      expect(DecisionMode.judgmentBound.label, equals('Case-by-case'));
      expect(
        DecisionMode.judgmentBound.shortMeaning,
        equals('Judge or worker decides.'),
      );
      expect(DecisionMode.inCourt.label, equals('Challenged in court'));
      expect(
        DecisionMode.inCourt.shortMeaning,
        equals('Active lawsuit affects rule.'),
      );
      expect(DecisionMode.localVaries.label, equals('Varies locally'));
      expect(
        DecisionMode.localVaries.shortMeaning,
        equals('Depends on local office.'),
      );

      expect(DecisionMode.mixedHeaderLabel, equals('Mixed rule types'));
      expect(DecisionMode.mixedSublineFor(const []), isEmpty);
      expect(
        DecisionMode.mixedSublineFor(const [
          DecisionMode.ruleBound,
          DecisionMode.ruleBound,
        ]),
        equals('Applies if you meet rules.'),
      );
      expect(
        DecisionMode.mixedSublineFor(const [
          DecisionMode.ruleBound,
          DecisionMode.inCourt,
          DecisionMode.judgmentBound,
          DecisionMode.inCourt,
        ]),
        equals(
          'Steps below: Challenged in court \u00B7 Case-by-case \u00B7 Set by law.',
        ),
      );
    });

    test('FormDefinition scopes usesBenefitDeeming and deduplicates displayHeading citations', () {
      expect(feeWaiverForm.usesBenefitDeeming, isTrue);
      expect(noticeForm.usesBenefitDeeming, isFalse);
      expect(
        noticeForm.displayHeading,
        equals('14-Day Lease Release Notice (ORS 90.453)'),
      );
      final multiCiteForm = FormDefinition.fromJson({
        ...noticeForm.toJson(),
        'title': '14-Day Survivor Lease Release Notice (ORS 90.453)',
        'cite': 'ORS 90.453; ORS 90.456',
      });
      expect(
        multiCiteForm.displayHeading,
        equals('14-Day Survivor Lease Release Notice (ORS 90.453; ORS 90.456)'),
      );
    });

    test('buildCivicPacketPdf preserves WinAnsi Latin-1 accents, aligns Prepared (PT)/(MT), and removes OOTS jargon', () {
      final preview = evaluateDisclosure(
        noticeForm,
        vaultFacts: {
          'tenant_full_name': 'José García-Peña',
          'forwarding_safe_address': 'Hidden address',
        },
      );
      final orBytes = buildCivicPacketPdf(
        form: noticeForm,
        preview: preview,
        generatedDateIso: '2026-12-03',
      );
      final orText = latin1.decode(orBytes);
      expect(orText, contains(r'Prepared: 2026-12-03 \(PT\)'));
      expect(orText, contains('José García-Peña'));
      expect(orText, contains(r'LEFT OUT BY LAW \(1 - NOT NEEDED\)'));
      expect(orText, isNot(contains('OOTS MINIMAL DISCLOSURE')));

      final utForm = FormDefinition.fromJson({
        ...noticeForm.toJson(),
        'jurisdiction': 'us-ut',
      });
      final utBytes = buildCivicPacketPdf(
        form: utForm,
        preview: preview,
        generatedDateIso: '2026-12-03',
      );
      final utText = latin1.decode(utBytes);
      expect(utText, contains(r'Prepared: 2026-12-03 \(MT\)'));
    });
  });
}
