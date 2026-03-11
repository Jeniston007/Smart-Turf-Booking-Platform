class BatchHistoryDataModel {
  final String batchTransferId;
  final String batchFormat;
  final List<TransferDataModel> transfers;

  BatchHistoryDataModel({
    required this.batchTransferId,
    required this.batchFormat,
    required this.transfers,
  });

  factory BatchHistoryDataModel.fromJson(Map<String, dynamic> json) {
    return BatchHistoryDataModel(
      batchTransferId: json['batch_transfer_id'] ?? '',
      batchFormat: json['batch_format'] ?? '',
      transfers: (json['transfers'] as List<dynamic>? ?? [])
          .map((e) => TransferDataModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'batch_transfer_id': batchTransferId,
      'batch_format': batchFormat,
      'transfers': transfers.map((e) => e.toJson()).toList(),
    };
  }
}

class TransferDataModel {
  final String addedOn;
  final Map<String, dynamic> beneficiaryDetails;
  final String beneficiaryId;
  final Map<String, dynamic> beneficiaryInstrumentDetails;
  final String bankAccountNumber;
  final String bankIfsc;
  final String cfTransferId;
  final String currency;
  final String status;
  final String statusCode;
  final String statusDescription;
  final double transferAmount;
  final String transferId;
  final String transferMode;
  final String updatedOn;

  TransferDataModel({
    required this.addedOn,
    required this.beneficiaryDetails,
    required this.beneficiaryId,
    required this.beneficiaryInstrumentDetails,
    required this.bankAccountNumber,
    required this.bankIfsc,
    required this.cfTransferId,
    required this.currency,
    required this.status,
    required this.statusCode,
    required this.statusDescription,
    required this.transferAmount,
    required this.transferId,
    required this.transferMode,
    required this.updatedOn,
  });

  factory TransferDataModel.fromJson(Map<String, dynamic> json) {
    return TransferDataModel(
      addedOn: json['added_on'] ?? '',
      beneficiaryDetails:
          (json['beneficiary_details'] as Map<String, dynamic>? ?? {}),
      beneficiaryId: json['beneficiary_details']['beneficiary_id'] ?? '',
      beneficiaryInstrumentDetails:
          (json['beneficiary_instrument_details'] as Map<String, dynamic>? ??
              {}),
      bankAccountNumber: json['beneficiary_details']['beneficiary_instrument_details']?['bank_account_number'] ?? '',
      bankIfsc: json['beneficiary_details']['beneficiary_instrument_details']?['bank_ifsc'] ?? '',
      cfTransferId: json['cf_transfer_id'] ?? '',
      currency: json['currency'] ?? '',
      status: json['status'] ?? '',
      statusCode: json['status_code'] ?? '',
      statusDescription: json['status_description'] ?? '',
      transferAmount: (json['transfer_amount'] != null)
          ? (json['transfer_amount'] as num).toDouble()
          : 0.0,
      transferId: json['transfer_id'] ?? '',
      transferMode: json['transfer_mode'] ?? '',
      updatedOn: json['updated_on'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'added_on': addedOn,
      'beneficiary_details': beneficiaryDetails,
      'beneficiary_id': beneficiaryId,
      'beneficiary_instrument_details': beneficiaryInstrumentDetails,
      'cf_transfer_id': cfTransferId,
      'currency': currency,
      'status': status,
      'status_code': statusCode,
      'status_description': statusDescription,
      'transfer_amount': transferAmount,
      'transfer_id': transferId,
      'transfer_mode': transferMode,
      'updated_on': updatedOn,
    };
  }
}
