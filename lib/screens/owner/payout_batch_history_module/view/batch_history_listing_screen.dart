import 'package:turf/screens/owner/payout_batch_history_module/view/batch_history_transfer_view_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:turf/screens/owner/payout_batch_history_module/controller/batch_history_listing_controller.dart';
import 'package:turf/screens/owner/payout_batch_history_module/model/batch_history_model.dart';

class PayoutHistorySection extends StatelessWidget {
  final Map<String, dynamic>? _beneficiaryData;

  const PayoutHistorySection(
      {Key? key, required Map<String, dynamic>? beneficiaryData})
      : _beneficiaryData = beneficiaryData,
        super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Initialize controller with beneId
    final beneId = _beneficiaryData?['bene_id'] ?? '';
    final controller = Get.put(BatchHistoryListingController(beneId: beneId),
        permanent: false);

    // Trigger fetch once when widget builds
    controller.fetchTransfersByBeneId();

    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      if (controller.transferList.isEmpty) {
        return _buildEmptyState(theme, colors);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payout History',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.transferList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, index) =>
                _buildPayoutItem(controller.transferList[index], theme, colors),
          ),
        ],
      );
    });
  }

  Widget _buildEmptyState(ThemeData theme, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.history,
            size: 48,
            color: colors.onSurface.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No payout history yet',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSurface.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayoutItem(
    TransferDataModel transfer,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final status = transfer.status.isNotEmpty ? transfer.status : 'PENDING';
    final statusColor = status == 'SUCCESS'
        ? colors.primary
        : status == 'REJECTED' || status == 'FAILED'
            ? colors.error
            : colors.secondary;

    final formattedDate = transfer.addedOn.isNotEmpty
        ? DateFormat('MMM dd, yyyy · hh:mm a')
            .format(DateTime.tryParse(transfer.addedOn) ?? DateTime.now())
        : 'Unknown Date';

    return GestureDetector(
      onTap: () {
        // Navigate to detailed view
        Get.to(() => BatchHistoryTransferViewScreen(transfer: transfer));
      },
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outline.withOpacity(0.1)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Amount + Status row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '₹${transfer.transferAmount.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface,
                    ),
                  ),
                  Chip(
                    backgroundColor: statusColor.withOpacity(0.1),
                    label: Text(
                      status,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Date
              Text(
                formattedDate,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurface.withOpacity(0.6),
                ),
              ),

              // Transfer ID
              if (transfer.transferId.isNotEmpty)
                Text(
                  'ID: ${transfer.transferId}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withOpacity(0.6),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
