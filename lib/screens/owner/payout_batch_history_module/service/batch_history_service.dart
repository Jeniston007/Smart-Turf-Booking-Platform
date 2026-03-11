import 'package:turf/screens/owner/payout_batch_history_module/model/batch_history_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BatchHistoryService {
  final CollectionReference _batchHistoryCollection =
      FirebaseFirestore.instance.collection('BatchHistorys');

  /// Get all transfers for a given Beneficiary ID
  Future<List<TransferDataModel>> getTransfersByBeneId(String beneId) async {
    try {
      final querySnapshot = await _batchHistoryCollection.get();

      List<TransferDataModel> transfers = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final batch = BatchHistoryDataModel.fromJson(data);

        for (var transfer in batch.transfers) {
          if (transfer.beneficiaryDetails['beneficiary_id'] == beneId) {
            transfers.add(transfer);
          }
        }
      }

      return transfers;
    } catch (e) {
      print('Error fetching transfers for beneficiary ID ($beneId): $e');
      rethrow;
    }
  }

  /// Get all batch histories
  Future<List<BatchHistoryDataModel>> getAllBatchHistory() async {
    try {
      final querySnapshot = await _batchHistoryCollection.get();
      return querySnapshot.docs
          .map((doc) => BatchHistoryDataModel.fromJson(
              doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error fetching all batch histories: $e');
      rethrow;
    }
  }

  /// Get batch history by document ID
  Future<BatchHistoryDataModel?> getAllBatchHistoryById(String id) async {
    try {
      final docSnapshot = await _batchHistoryCollection.doc(id).get();
      if (docSnapshot.exists) {
        return BatchHistoryDataModel.fromJson(
            docSnapshot.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print('Error fetching batch history by ID ($id): $e');
      rethrow;
    }
  }

  /// Get batch histories by Beneficiary ID
  Future<List<BatchHistoryDataModel>> getAllBatchHistoryByBeneId(
      String beneId) async {
    try {
      final querySnapshot = await _batchHistoryCollection.get();

      // Filter docs manually since transfers is a nested array
      final result = querySnapshot.docs
          .where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final transfers = data['transfers'] as List<dynamic>? ?? [];
            return transfers.any((transfer) =>
                (transfer as Map<String, dynamic>)['beneficiary_id'] == beneId);
          })
          .map((doc) => BatchHistoryDataModel.fromJson(
              doc.data() as Map<String, dynamic>))
          .toList();

      return result;
    } catch (e) {
      print('Error fetching batch histories by beneficiary ID ($beneId): $e');
      rethrow;
    }
  }
}
