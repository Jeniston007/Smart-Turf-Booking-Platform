import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

class AdminPayoutHistoryScreen extends StatefulWidget {
  final String turfId;
  const AdminPayoutHistoryScreen({required this.turfId, super.key});

  @override
  State<AdminPayoutHistoryScreen> createState() =>
      _AdminPayoutHistoryScreenState();
}

class _AdminPayoutHistoryScreenState extends State<AdminPayoutHistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _response = 'Ready to initiate transfer';
  bool _isLoading = false;
  Map<String, dynamic>? _beneficiaryData;
  List<Map<String, dynamic>> _payoutHistory = [];
  List<Map<String, dynamic>> _failedPayouts = [];
  double _totalPayouts = 0.0;
  double _todayPayout = 0.0;
  double _todayPayoutProcessedAmount = 0.0;
  bool _todayPayoutProcessed = false;
  Timer? _payoutTimer;
  DateTime? _nextPayoutTime;
  int _retryAttempts = 0;
  final int _maxRetryAttempts = 3;
  Timer? _paymentCheckTimer;

  @override
  void initState() {
    super.initState();
    _initializeData();
    // Setup periodic check for new payments (every 5 minutes)
    _paymentCheckTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _fetchTodaysBookingsTotal();
    });
  }

  @override
  void dispose() {
    _payoutTimer?.cancel();
    _paymentCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _fetchBeneficiaryData();
    await _fetchPayoutHistory();
    await _fetchFailedPayouts();
    await _fetchTodaysBookingsTotal();
    await _checkIfPayoutProcessedToday();
    _setupPayoutTimer();
  }

  void _setupPayoutTimer() {
    _payoutTimer?.cancel();

    final now = DateTime.now();
    // Set payout time to 11:59 PM
    _nextPayoutTime = DateTime(now.year, now.month, now.day, 23, 59);

    if (_nextPayoutTime!.isBefore(now)) {
      _nextPayoutTime = _nextPayoutTime!.add(const Duration(days: 1));
    }

    final durationUntilPayout = _nextPayoutTime!.difference(now);

    debugPrint("⏰ Next payout scheduled for: ${_nextPayoutTime!.toLocal()}");
    debugPrint("⏳ Time remaining: $durationUntilPayout");

    _payoutTimer = Timer(durationUntilPayout, () async {
      debugPrint("🔄 Auto-payout triggered at ${DateTime.now()}");
      await _processScheduledPayout();
      _setupPayoutTimer();
    });
  }

  Future<void> _processScheduledPayout() async {
    // Calculate the amount available for payout (today's total minus already processed)
    final amountToPayout = _todayPayout - _todayPayoutProcessedAmount;

    if (amountToPayout > 0) {
      // First try to process any failed payouts
      if (_failedPayouts.isNotEmpty) {
        await _retryFailedPayouts();
      }

      // Then process today's available payout
      await initiateTransfer(amountToPayout);
    }
  }

  Future<void> _retryFailedPayouts() async {
    for (var payout in _failedPayouts) {
      if (payout['attempts'] < _maxRetryAttempts) {
        setState(() {
          _response =
              "Retrying failed payout (Attempt ${payout['attempts'] + 1}/$_maxRetryAttempts)";
        });

        final success = await _processSinglePayout(payout['amount'],
            "Retry ${payout['attempts'] + 1} for ${payout['original_transfer_id']}");

        if (success) {
          await _firestore
              .collection('PayoutFailures')
              .doc(payout['id'])
              .delete();
        } else {
          await _firestore
              .collection('PayoutFailures')
              .doc(payout['id'])
              .update({
            'attempts': payout['attempts'] + 1,
            'last_attempt': DateTime.now().toString(),
          });
        }

        await _fetchFailedPayouts();
      }
    }
  }

  Future<void> _checkIfPayoutProcessedToday() async {
    try {
      final turfDoc =
          await _firestore.collection('Turfs').doc(widget.turfId).get();
      if (turfDoc.exists) {
        final lastPayoutDateStr =
            turfDoc.data()?['last_payout_date'] as String?;
        final todayPayoutProcessed =
            turfDoc.data()?['today_payout_processed'] as bool? ?? false;
        final processedAmount =
            (turfDoc.data()?['today_payout_processed_amount'] as num?)
                    ?.toDouble() ??
                0.0;

        if (lastPayoutDateStr != null) {
          final lastPayoutDate = DateTime.parse(lastPayoutDateStr);
          final today = DateTime.now();

          if (lastPayoutDate.year == today.year &&
              lastPayoutDate.month == today.month &&
              lastPayoutDate.day == today.day) {
            setState(() {
              _todayPayoutProcessed = todayPayoutProcessed;
              _todayPayoutProcessedAmount = processedAmount;
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error checking payout status: $e");
    }
  }

  Future<void> _fetchBeneficiaryData() async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) return;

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
      }
    } catch (e) {
      debugPrint("Error fetching beneficiary data: $e");
    }
  }

  Future<void> _fetchPayoutHistory() async {
    try {
      final payouts = await _firestore
          .collection('Payouts')
          .where('turf_id', isEqualTo: widget.turfId)
          .orderBy('created_at', descending: true)
          .get();

      double total = 0;
      final history = <Map<String, dynamic>>[];

      for (var doc in payouts.docs) {
        final data = doc.data();
        if (data['amount'] != null && data['created_at'] != null) {
          final amount = (data['amount'] is num)
              ? (data['amount'] as num).toDouble()
              : double.tryParse(data['amount'].toString()) ?? 0.0;

          total += amount;

          history.add({
            'id': doc.id,
            'amount': amount,
            'status': data['status'] ?? 'UNKNOWN',
            'transfer_id': data['transfer_id'] ?? 'N/A',
            'created_at': data['created_at'],
            'beneficiary_name': data['beneficiary_name'] ?? 'N/A',
          });
        }
      }

      setState(() {
        _payoutHistory = history;
        _totalPayouts = total;
      });
    } catch (e) {
      debugPrint("Error fetching payout history: $e");
      setState(() {
        _response = "Error loading payout history";
      });
    }
  }

  Future<void> _fetchFailedPayouts() async {
    try {
      final failedPayouts = await _firestore
          .collection('PayoutFailures')
          .where('turf_id', isEqualTo: widget.turfId)
          .where('attempts', isLessThan: _maxRetryAttempts)
          .orderBy('attempts', descending: true)
          .orderBy('created_at', descending: true)
          .get();

      setState(() {
        _failedPayouts = failedPayouts.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'amount': (data['amount'] as num).toDouble(),
            'original_transfer_id': data['original_transfer_id'],
            'attempts': data['attempts'] ?? 0,
            'error': data['error'],
            'created_at': data['created_at'],
          };
        }).toList();
      });
    } catch (e) {
      debugPrint("Error fetching failed payouts: $e");
    }
  }

  Future<void> _fetchTodaysBookingsTotal() async {
    try {
      debugPrint("🔄 Fetching today's bookings...");

      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      // Get all today's bookings
      final bookings = await _firestore
          .collection('Bookings-History')
          .where("turf_id", isEqualTo: widget.turfId)
          .where("date", isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where("date",
              isLessThan: Timestamp.fromDate(startOfDay.add(Duration(days: 1))))
          .get();

      debugPrint("🔍 Found ${bookings.docs.length} bookings today");

      double total = 0.0;
      for (var doc in bookings.docs) {
        final data = doc.data();
        final paidAmount =
            double.tryParse(data['paid_amount']?.toString() ?? '0') ?? 0.0;
        final paymentStatus = data['payment_status']?.toString() ?? 'pending';

        if (paymentStatus.toLowerCase() == 'paid' || paidAmount > 0) {
          total += paidAmount;
          debugPrint("💰 Added payment: ₹$paidAmount");
        }
      }

      debugPrint("🏦 Today's total payout: ₹$total");
      debugPrint("💳 Already processed today: ₹$_todayPayoutProcessedAmount");

      setState(() {
        _todayPayout = total;
      });
    } catch (e) {
      debugPrint("❌ Error fetching today's bookings: $e");
      setState(() {
        _response = "Error loading payments: ${e.toString()}";
      });
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _isLoading = true;
      _response = "Refreshing data...";
    });
    try {
      await Future.wait([
        _fetchBeneficiaryData(),
        _fetchPayoutHistory(),
        _fetchFailedPayouts(),
        _fetchTodaysBookingsTotal(),
        _checkIfPayoutProcessedToday(),
      ]);
      setState(() {
        _response = "Data refreshed successfully";
      });
    } catch (e) {
      setState(() {
        _response = "Error refreshing data: ${e.toString()}";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _savePayoutRecord(
      String transferId, double amount, String status) async {
    try {
      await _firestore.collection('Payouts').add({
        'turf_id': widget.turfId,
        'transfer_id': transferId,
        'amount': amount,
        'status': status,
        'beneficiary_id': _beneficiaryData?['bene_id'],
        'beneficiary_name': _beneficiaryData?['account_name'],
        'account_number': _beneficiaryData?['account_number'],
        'ifsc': _beneficiaryData?['ifsc'],
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Update the processed amount (add to existing processed amount)
      final newProcessedAmount = _todayPayoutProcessedAmount + amount;

      await _firestore.collection('Turfs').doc(widget.turfId).update({
        'last_payout_date': DateTime.now().toString(),
        'today_payout_processed': true,
        'today_payout_processed_amount': newProcessedAmount,
      });

      setState(() {
        _todayPayoutProcessedAmount = newProcessedAmount;
        _todayPayoutProcessed = true;
      });
    } catch (e) {
      debugPrint("Error saving payout record: $e");
    }
  }

  Future<void> _saveFailedPayoutRecord(
      String originalTransferId, double amount, String error) async {
    try {
      final existing = await _firestore
          .collection('PayoutFailures')
          .where('original_transfer_id', isEqualTo: originalTransferId)
          .limit(1)
          .get();

      if (existing.docs.isEmpty) {
        await _firestore.collection('PayoutFailures').add({
          'turf_id': widget.turfId,
          'original_transfer_id': originalTransferId,
          'amount': amount,
          'error': error,
          'attempts': 1,
          'created_at': FieldValue.serverTimestamp(),
          'last_attempt': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore
            .collection('PayoutFailures')
            .doc(existing.docs.first.id)
            .update({
          'attempts': FieldValue.increment(1),
          'last_attempt': FieldValue.serverTimestamp(),
        });
      }

      await _fetchFailedPayouts();
    } catch (e) {
      debugPrint("Error saving failed payout record: $e");
    }
  }

  Future<bool> _processSinglePayout(double amount, String remarks) async {
    if (_beneficiaryData == null) {
      setState(() => _response = "Beneficiary details not found");
      return false;
    }

    final beneId = _beneficiaryData?['bene_id'];
    if (beneId == null || beneId.isEmpty) {
      setState(() => _response = "Beneficiary ID not configured");
      return false;
    }

    final transferId = "tx_${DateTime.now().millisecondsSinceEpoch}";
    final batchId = "batch_${DateTime.now().millisecondsSinceEpoch}";

    final url = Uri.parse(
      'https://us-central1-turf.cloudfunctions.net/initiateCashfreeBatchTransfer',
    );

    final body = {
      "batch_transfer_id": batchId,
      "transfers": [
        {
          "transfer_id": transferId,
          "transfer_amount": amount.toStringAsFixed(2),
          "transfer_mode": "banktransfer",
          "transfer_remarks": remarks,
          "beneficiary_details": {
            "beneficiary_id": beneId,
          }
        }
      ]
    };

    try {
      setState(() => _response = "Initiating transfer...");

      final response = await http
          .post(
            url,
            headers: {
              "Content-Type": "application/json",
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      final responseData = jsonDecode(response.body);
      print("💰 Transfer Response: ${jsonEncode(responseData)}");

      if (response.statusCode == 200) {
        final isSuccess = responseData['status'] == 'SUCCESS';

        if (isSuccess) {
          await _savePayoutRecord(transferId, amount, 'PENDING');
          await _fetchPayoutHistory();

          setState(() {
            _response = """✅ Transfer Initiated Successfully!
        
Amount: ₹${amount.toStringAsFixed(2)}
Beneficiary: ${_beneficiaryData?['account_name']}
Account: ${_beneficiaryData?['account_number']}
IFSC: ${_beneficiaryData?['ifsc']}

Transfer ID: $transferId
Batch ID: $batchId
Status: PENDING""";
          });
          return true;
        } else {
          final error = responseData['message'] ?? 'Unknown error';
          await _saveFailedPayoutRecord(transferId, amount, error);

          setState(() {
            _response = """❌ Transfer Failed: $error""";
          });
          return false;
        }
      } else {
        final error = responseData['message'] ?? 'HTTP ${response.statusCode}';
        await _saveFailedPayoutRecord(transferId, amount, error);

        setState(() {
          _response = """❌ Transfer Failed: $error""";
        });
        return false;
      }
    } catch (e) {
      await _saveFailedPayoutRecord(transferId, amount, e.toString());
      setState(() => _response = "⚠️ Network Error: ${e.toString()}");
      return false;
    }
  }

  Future<void> initiateTransfer(double amount) async {
    if (amount <= 0) {
      setState(() => _response = "No amount available for payout");
      return;
    }

    setState(() {
      _isLoading = true;
      _response = "Processing transfer...";
    });

    final success = await _processSinglePayout(
      amount,
      "Payout for ${DateFormat('MMM dd, yyyy').format(DateTime.now())}",
    );

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _checkForNewPayments() async {
    setState(() {
      _isLoading = true;
      _response = "Checking for new payments...";
    });

    try {
      await _fetchTodaysBookingsTotal();
      setState(() {
        _response = "Payments refreshed successfully";
      });
    } catch (e) {
      setState(() {
        _response = "Error refreshing payments: ${e.toString()}";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Widget _buildPayoutHistoryItem(Map<String, dynamic> payout) {
    Color statusColor;
    IconData statusIcon;
    switch (payout['status']) {
      case 'SUCCESS':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'FAILED':
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      case 'PENDING':
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help_outline;
    }

    final date = (payout['created_at'] as Timestamp).toDate();
    final formattedDate = DateFormat('MMM dd, yyyy hh:mm a').format(date);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: statusColor, width: 3),
        ),
      ),
      child: ListTile(
        leading: Icon(statusIcon, color: statusColor),
        title: Text(
          '₹${payout['amount'].toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: statusColor,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formattedDate),
            Text(
              payout['status'],
              style: TextStyle(color: statusColor),
            ),
          ],
        ),
        trailing: payout['transfer_id'] != null
            ? Tooltip(
                message: 'Transfer ID: ${payout['transfer_id']}',
                child: const Icon(Icons.info_outline),
              )
            : null,
      ),
    );
  }

  Widget _buildFailedPayoutItem(Map<String, dynamic> payout) {
    final date = (payout['created_at'] as Timestamp).toDate();
    final formattedDate = DateFormat('MMM dd, yyyy hh:mm a').format(date);

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: Colors.red, width: 4)),
      ),
      child: ListTile(
        leading: const Icon(Icons.error, color: Colors.red),
        title: Text(
          '₹${payout['amount'].toStringAsFixed(2)}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formattedDate),
            Text(
              'Attempt ${payout['attempts']}/$_maxRetryAttempts',
              style: const TextStyle(color: Colors.red),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (payout['error'] != null)
              Tooltip(
                message: 'Error: ${payout['error']}',
                child: const Icon(Icons.warning_amber_rounded),
              ),
            if (payout['attempts'] < _maxRetryAttempts)
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.blue),
                onPressed: () async {
                  setState(() => _isLoading = true);
                  final success = await _processSinglePayout(
                    payout['amount'],
                    "Retry attempt ${payout['attempts'] + 1} for failed payout",
                  );
                  if (success) {
                    await _firestore
                        .collection('PayoutFailures')
                        .doc(payout['id'])
                        .delete();
                    await _fetchFailedPayouts();
                  }
                  setState(() => _isLoading = false);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final availableAmount = _todayPayout - _todayPayoutProcessedAmount;
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Payout Management',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: _refreshData,
                        tooltip: 'Refresh Data',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Metrics Grid
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 4,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 2,
                    children: [
                      _buildMetricCard(
                        'Available for Payout',
                        '₹${availableAmount.toStringAsFixed(2)}',
                        Icons.account_balance_wallet,
                        Colors.blue,
                      ),
                      _buildMetricCard(
                        'Total Payouts Today',
                        '₹${_todayPayout.toStringAsFixed(2)}',
                        Icons.today,
                        Colors.green,
                      ),
                      _buildMetricCard(
                        'Processed Today',
                        '₹${_todayPayoutProcessedAmount.toStringAsFixed(2)}',
                        Icons.check_circle,
                        Colors.purple,
                      ),
                      _buildMetricCard(
                        'All Time Payouts',
                        '₹${_totalPayouts.toStringAsFixed(2)}',
                        Icons.history,
                        Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Main Content Area
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column - Payout Actions and Status
                        Expanded(
                          flex: 3,
                          child: Column(
                            children: [
                              Card(
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isDarkMode
                                        ? Colors.grey.shade800
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Payout Status',
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Icon(
                                            _todayPayoutProcessedAmount > 0
                                                ? Icons.check_circle
                                                : Icons.pending_actions,
                                            color:
                                                _todayPayoutProcessedAmount > 0
                                                    ? Colors.green
                                                    : Colors.blue,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _todayPayoutProcessedAmount > 0
                                                ? 'Payout processed today'
                                                : 'Ready for payout',
                                            style: TextStyle(
                                              color:
                                                  _todayPayoutProcessedAmount >
                                                          0
                                                      ? Colors.green
                                                      : Colors.blue,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(Icons.schedule, size: 18),
                                          const SizedBox(width: 8),
                                          Text(
                                            _nextPayoutTime != null
                                                ? 'Next auto-payout: ${DateFormat('MMM dd, hh:mm a').format(_nextPayoutTime!)}'
                                                : 'Calculating next payout time...',
                                          ),
                                        ],
                                      ),
                                      if (_failedPayouts.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            const Icon(Icons.warning,
                                                color: Colors.red, size: 18),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${_failedPayouts.length} failed payout${_failedPayouts.length > 1 ? 's' : ''} pending',
                                              style: const TextStyle(
                                                  color: Colors.red),
                                            ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      if (_response.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: _response.startsWith('✅')
                                                ? Colors.green.withOpacity(0.1)
                                                : _response.startsWith('❌')
                                                    ? Colors.red
                                                        .withOpacity(0.1)
                                                    : Colors.grey
                                                        .withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                _response.startsWith('✅')
                                                    ? Icons.check_circle
                                                    : _response.startsWith('❌')
                                                        ? Icons.error
                                                        : Icons.info,
                                                color: _response.startsWith('✅')
                                                    ? Colors.green
                                                    : _response.startsWith('❌')
                                                        ? Colors.red
                                                        : Colors.grey,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  _response,
                                                  style: TextStyle(
                                                    color: _response
                                                            .startsWith('✅')
                                                        ? Colors.green
                                                        : _response
                                                                .startsWith('❌')
                                                            ? Colors.red
                                                            : Colors.grey,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      const SizedBox(height: 16),
                                      if (availableAmount > 0)
                                        Row(
                                          children: [
                                            Expanded(
                                              child: FilledButton.icon(
                                                icon: const Icon(Icons.send),
                                                label: const Text(
                                                    'Initiate Payout Now'),
                                                style: FilledButton.styleFrom(
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 16),
                                                ),
                                                onPressed: () =>
                                                    initiateTransfer(
                                                        availableAmount),
                                              ),
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                icon: const Icon(Icons.refresh),
                                                label: const Text(
                                                    'Refresh Payments'),
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 16),
                                                ),
                                                onPressed: _checkForNewPayments,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Failed Payouts Section
                              if (_failedPayouts.isNotEmpty) ...[
                                Row(
                                  children: [
                                    Text(
                                      'Failed Payouts',
                                      style:
                                          theme.textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.red.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _failedPayouts.length.toString(),
                                        style: const TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: isDarkMode
                                          ? Colors.grey.shade800
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxHeight: 300),
                                    child: ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: _failedPayouts.length,
                                      itemBuilder: (context, index) {
                                        final payout = _failedPayouts[index];
                                        return _buildFailedPayoutItem(payout);
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        // Right Column - Payout History
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Payout History',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color:
                                          theme.primaryColor.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _payoutHistory.length.toString(),
                                      style: TextStyle(
                                        color: theme.primaryColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: isDarkMode
                                          ? Colors.grey.shade800
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                  child: _payoutHistory.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.history,
                                                size: 48,
                                                color: theme.disabledColor,
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'No payout history yet',
                                                style: theme.textTheme.bodyLarge
                                                    ?.copyWith(
                                                  color: theme.disabledColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: _payoutHistory.length,
                                          itemBuilder: (context, index) {
                                            final payout =
                                                _payoutHistory[index];
                                            return _buildPayoutHistoryItem(
                                                payout);
                                          },
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
