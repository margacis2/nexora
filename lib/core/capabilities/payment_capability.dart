/// Future capability contract for provider-agnostic, hand-off based payments.
///
/// Design invariants (v0.1.1+):
/// - NEXORA never handles, stores, or transmits raw card data.
/// - Only signed mini-apps with explicit per-transaction user confirmation may
///   invoke a future implementation.
/// - The manifest permission id `payments` stays RESERVED and REJECTED in v0.1.1.
abstract interface class PaymentCapability {
  Future<bool> isAvailable();

  Future<PaymentHandOffResult> requestHandOff(PaymentHandOffRequest request);
}

class PaymentHandOffRequest {
  const PaymentHandOffRequest({
    required this.appId,
    required this.merchantName,
    required this.amountMinor,
    required this.currencyCode,
    required this.referenceId,
  });

  final String appId;
  final String merchantName;
  final int amountMinor;
  final String currencyCode;
  final String referenceId;
}

class PaymentHandOffResult {
  const PaymentHandOffResult({
    required this.success,
    this.errorCode,
    this.message,
  });

  final bool success;
  final String? errorCode;
  final String? message;
}

/// Default v0.1.1 stub — payments are intentionally disabled.
class NotImplementedPaymentCapability implements PaymentCapability {
  const NotImplementedPaymentCapability();

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<PaymentHandOffResult> requestHandOff(
    PaymentHandOffRequest request,
  ) async {
    return const PaymentHandOffResult(
      success: false,
      errorCode: 'NOT_IMPLEMENTED',
      message: 'Payments are reserved and disabled in NEXORA v0.1.1.',
    );
  }
}
