// ignore_for_file: deprecated_member_use, depend_on_referenced_packages, unused_import

import 'dart:async';
import 'dart:convert';
import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class PayoutScreenNew extends StatefulWidget {
  final String turfId;
  final VoidCallback? onEditBeneficiary;
  const PayoutScreenNew(
      {required this.turfId, this.onEditBeneficiary, super.key});

  @override
  State<PayoutScreenNew> createState() => _PayoutScreenNewState();
}

class _PayoutScreenNewState extends State<PayoutScreenNew> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  Map<String, dynamic>? _beneficiaryData;
  List<Map<String, dynamic>> _payoutHistory = [];
  double _totalPayouts = 0.0;
  double _todayPayouts = 0.0;
  String todaysRevenue = "0.0";
  String monthlyCollection = "0.0";

  // Debug console output
  List<String> _debugLogs = [];

  StreamSubscription<QuerySnapshot>? _historySubscription;
  StreamSubscription<DocumentSnapshot>? _turfSubscription;
  StreamSubscription<QuerySnapshot>? _beneficiarySubscription;

  void _addDebugLog(String message) {
    setState(() {
      _debugLogs.insert(
          0, '${DateFormat('HH:mm:ss').format(DateTime.now())}: $message');
      if (_debugLogs.length > 20) {
        _debugLogs.removeLast();
      }
    });
    debugPrint(message);
  }

  @override
  void initState() {
    super.initState();
    _addDebugLog('Initializing PayoutScreen for turfId: ${widget.turfId}');
    _initializeData();
  }

  @override
  void dispose() {
    _historySubscription?.cancel();
    _turfSubscription?.cancel();
    _beneficiarySubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    setState(() => _isLoading = true);
    _addDebugLog('Starting data initialization...');
    await _fetchBeneficiaryData();
    _setupRealtimeListeners();
    setState(() => _isLoading = false);
    _addDebugLog('Data initialization completed');
  }

  void _setupRealtimeListeners() {
    _addDebugLog('Setting up realtime listeners...');

    // Listener for Turf revenue
    _turfSubscription = _firestore
        .collection('Turfs')
        .doc(widget.turfId)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data()!;
        setState(() {
          todaysRevenue = (data['today_revenue'] ?? 0.0).toString();
          monthlyCollection = (data['monthly_revenue'] ?? 0.0).toString();
        });
        _addDebugLog(
            'Revenue updated: Today=₹$todaysRevenue, Monthly=₹$monthlyCollection');
      } else {
        _addDebugLog('⚠️ Turf document not found: ${widget.turfId}');
      }
    }, onError: (e) {
      _addDebugLog('❌ Error in turf listener: $e');
    });

    // Listener for Beneficiary Data (real-time updates)
    _beneficiarySubscription = _firestore
        .collection('Users')
        .where('email', isEqualTo: _auth.currentUser?.email)
        .snapshots()
        .listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _beneficiaryData = snapshot.docs.first.data();
        });
        _addDebugLog('✅ Beneficiary data updated in real-time');
      }
    }, onError: (e) {
      _addDebugLog('❌ Error in beneficiary listener: $e');
    });

    // Listener for BatchHistory
    _historySubscription = _firestore
        .collection('BatchHistory')
        .orderBy('created_at', descending: true)
        .snapshots()
        .listen((snapshot) {
      double total = 0.0;
      double todayTotal = 0.0;
      final history = <Map<String, dynamic>>[];

      _addDebugLog('BatchHistory updated: ${snapshot.docs.length} records');

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final transfers = data['transfers'] as List<dynamic>? ?? [];
        final amount = transfers.fold<double>(0.0, (sum, t) {
          final transferMap = t as Map<String, dynamic>;
          return sum +
              (transferMap['transfer_amount'] as num? ?? 0.0).toDouble();
        });

        final status = data['status'] ?? 'UNKNOWN';
        double tempAmount = 0.0;
        final createdAt = (data['created_at'] as Timestamp?)?.toDate();

        if (status == 'SUCCESS' && createdAt != null) {
          tempAmount = amount;
          total += tempAmount;
          if (_isToday(createdAt)) {
            todayTotal += tempAmount;
          }
        }

        history.add({
          'id': doc.id,
          'amount': amount,
          'status': status,
          'status_description': data['status_description'] ?? '',
          'transfer_id': data['batch_transfer_id'] ?? 'N/A',
          'created_at': data['created_at'],
          'beneficiary_name': transfers.isNotEmpty
              ? (transfers[0] as Map<String, dynamic>)['beneficiary_details']
                      ['beneficiary_name'] ??
                  'N/A'
              : '',
        });
      }

      setState(() {
        _payoutHistory = history;
        _totalPayouts = total;
        _todayPayouts = todayTotal;
      });
      _addDebugLog('Payout history updated. Total amount: ₹$_totalPayouts');
    }, onError: (e) {
      _addDebugLog('❌ Error in history listener: $e');
    });
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  Future<void> _fetchBeneficiaryData() async {
    final user = _auth.currentUser;
    if (user == null) {
      _addDebugLog('⚠️ No authenticated user found');
      return;
    }

    _addDebugLog('Fetching beneficiary data for user: ${user.email}');
    try {
      final doc = await _firestore
          .collection('Users')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();

      if (doc.docs.isNotEmpty) {
        setState(() {
          _beneficiaryData = doc.docs.first.data();
        });
        _addDebugLog('✅ Beneficiary data loaded successfully');
      } else {
        _addDebugLog('⚠️ No beneficiary data found for user: ${user.email}');
      }
    } catch (e) {
      _addDebugLog('❌ Error fetching beneficiary data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.tertiary3,
        leading: const BackButtonWidget(
          color: Colors.white,
        ),
        title: Text(
          "Payouts",
          style: CustomTextStyle.titleMedium(context).copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: LoadingProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Summary Section
                  _buildSummarySection(theme, colors),
                  const SizedBox(height: 24),

                  // Beneficiary Details
                  if (_beneficiaryData != null) ...[
                    _buildBeneficiarySection(theme, colors),
                    const SizedBox(height: 24),
                  ],

                  // Payout History
                  _buildHistorySection(theme, colors),
                ],
              ),
            ),
    );
  }

  Widget _buildSummarySection(ThemeData theme, ColorScheme colors) {
    double pendingAmount = double.parse(todaysRevenue) - _todayPayouts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Summary',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold, color: colors.onSurface),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 1.4,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildSummaryCard(
              theme,
              colors,
              'Today Collection',
              double.parse(todaysRevenue),
              Icons.today,
              colors.onPrimary,
            ),
            _buildSummaryCard(
              theme,
              colors,
              'Monthly Collection',
              double.parse(monthlyCollection),
              Icons.history,
              colors.onPrimary,
            ),
            _buildSummaryCard(
              theme,
              colors,
              'Total Payouts',
              _totalPayouts,
              Icons.payments,
              colors.onPrimary,
            ),
            _buildSummaryCard(
              theme,
              colors,
              'Pending Payouts',
              pendingAmount,
              Icons.pending_actions,
              colors.onPrimary,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    ThemeData theme,
    ColorScheme colors,
    String title,
    double amount,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 0,
      color: AppColors.tertiary3,
      shadowColor: colors.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: colors.outline.withOpacity(0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Center(
              child: Text(
                '₹${amount.toStringAsFixed(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBeneficiarySection(ThemeData theme, ColorScheme colors) {
    // Extract values - PRIORITIZE NEW FIELD NAMES first
    final accountName = _beneficiaryData!['beneficiary_name'] ??
        _beneficiaryData!['account_name'] ??
        'Not provided';

    final accountNumber = _beneficiaryData!['bank_account_number'] ??
        _beneficiaryData!['account_number'] ??
        'Not provided';

    final ifscCode = _beneficiaryData!['bank_ifsc'] ??
        _beneficiaryData!['ifsc'] ??
        'Not provided';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row with title and edit button
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Beneficiary Details',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
              if (widget.onEditBeneficiary != null)
                IconButton(
                  onPressed: widget.onEditBeneficiary,
                  icon: Icon(
                    Icons.edit_outlined,
                    color: colors.primary,
                    size: 20,
                  ),
                  tooltip: 'Edit Beneficiary Details',
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: colors.primary.withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Beneficiary details card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colors.outline.withOpacity(0.1)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow(
                  theme,
                  colors,
                  'Account Name',
                  accountName,
                ),
                _buildDetailRow(
                  theme,
                  colors,
                  'Account Number',
                  accountNumber,
                ),
                _buildDetailRow(
                  theme,
                  colors,
                  'IFSC Code',
                  ifscCode,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(
    ThemeData theme,
    ColorScheme colors,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withOpacity(0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500, color: colors.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(ThemeData theme, ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payout History',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold, color: colors.onSurface),
        ),
        const SizedBox(height: 12),
        if (_payoutHistory.isEmpty)
          _buildEmptyState(theme, colors)
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _payoutHistory.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, index) =>
                _buildPayoutItem(_payoutHistory[index], theme, colors),
          ),
      ],
    );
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
    Map<String, dynamic> payout,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final status = payout['status']?.toString() ?? 'PENDING';
    final statusColor = status == 'SUCCESS'
        ? Colors.green
        : status == 'FAILED' || status == 'REJECTED'
            ? Colors.red
            : Colors.orange;

    final date = (payout['created_at'] as Timestamp).toDate();
    final formattedDate = DateFormat('MMM dd, yyyy · hh:mm a').format(date);

    return ExpansionTile(
      backgroundColor: colors.surface,
      collapsedBackgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outline.withOpacity(0.1)),
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '₹${(payout['amount'] as num).toStringAsFixed(2)}',
            style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold, color: colors.onSurface),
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
      subtitle: Text(
        formattedDate,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurface.withOpacity(0.6),
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (payout['transfer_id'] != null)
                Text(
                  'Transfer ID: ${payout['transfer_id']}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurface.withOpacity(0.6),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Beneficiary: ${payout['beneficiary_name']}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              if (payout['status_description']?.isNotEmpty ?? false)
                Text(
                  'Description: ${payout['status_description']}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
