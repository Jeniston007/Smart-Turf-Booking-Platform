import 'package:turf/screens/owner/payout_batch_history_module/model/batch_history_model.dart';
import 'package:turf/screens/owner/payout_batch_history_module/service/batch_history_service.dart';
import 'package:get/get.dart';

class BatchHistoryListingController extends GetxController {
  String beneId;
  BatchHistoryListingController({required this.beneId});
  final BatchHistoryService _batchHistoryService = BatchHistoryService();

  /// State variables
  var isLoading = false.obs;
  var transferList = <TransferDataModel>[].obs;

  /// Fetch transfers by Beneficiary ID
  Future<void> fetchTransfersByBeneId() async {
    try {
      isLoading.value = true;
      print("Fetching transfers for beneficiary ID: $beneId");

      final transfers = await _batchHistoryService.getTransfersByBeneId(beneId);

      transferList.assignAll(transfers);

      print("Fetched ${transfers.length} transfers for $beneId");
    } catch (e) {
      print("Error in fetchTransfersByBeneId: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
