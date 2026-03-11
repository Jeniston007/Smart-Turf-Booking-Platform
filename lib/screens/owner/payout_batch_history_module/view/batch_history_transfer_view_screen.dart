import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../model/batch_history_model.dart';

class BatchHistoryTransferViewScreen extends StatelessWidget {
  final TransferDataModel transfer;

  const BatchHistoryTransferViewScreen({Key? key, required this.transfer})
      : super(key: key);

  String formatDate(String dateString) {
    if (dateString.isEmpty) return "N/A";
    try {
      final dt = DateTime.tryParse(dateString);
      if (dt == null) return dateString;
      return DateFormat('MMM dd, yyyy · hh:mm a').format(dt);
    } catch (_) {
      return dateString;
    }
  }

  Widget buildField(BuildContext context, String label, String value,
      {IconData? icon}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null)
            Icon(icon, size: 20, color: colors.primary.withOpacity(0.8)),
          if (icon != null) const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isNotEmpty ? value : "N/A",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Transfer Details"),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// Card for summary info
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    buildField(context, "Transfer ID", transfer.transferId,
                        icon: FluentIcons.person_info_16_filled),
                    buildField(context, "CF Transfer ID", transfer.cfTransferId,
                        icon: FluentIcons.person_info_16_filled),
                    buildField(context, "Beneficiary ID", transfer.beneficiaryId,
                        icon: FluentIcons.person_info_16_filled),
                    buildField(context, "Currency", transfer.currency,
                        icon: FluentIcons.wallet_16_filled),
                    buildField(
                        context,
                        "Amount",
                        "₹${transfer.transferAmount.toStringAsFixed(2)}",
                        icon: FluentIcons.money_16_filled),
                    buildField(context, "Transfer Mode", transfer.transferMode,
                        icon: FluentIcons.send_16_filled),
                    buildField(context, "Status", transfer.status,
                        icon: FluentIcons.info_12_filled),
                    buildField(context, "Status Description",
                        transfer.statusDescription,
                        icon: FluentIcons.note_16_filled),
                    buildField(context, "Added On", formatDate(transfer.addedOn),
                        icon: FluentIcons.calendar_12_filled),
                    buildField(
                        context, "Updated On", formatDate(transfer.updatedOn),
                        icon: FluentIcons.clock_12_filled),
                  ],
                ),
              ),
            ),

            /// Bank details
            if (transfer.bankAccountNumber.isNotEmpty ||
                transfer.bankIfsc.isNotEmpty) ...[
              buildSectionTitle(context, "Bank Details"),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      buildField(context, "Bank Account Number",
                          transfer.bankAccountNumber,
                          icon: FluentIcons.credit_card_person_20_filled),
                      buildField(context, "Bank IFSC", transfer.bankIfsc,
                          icon: FluentIcons.building_16_filled),
                    ],
                  ),
                ),
              ),
            ],



         
          ],
        ),
      ),
    );
  }
}
