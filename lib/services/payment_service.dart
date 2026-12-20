import '../core/utils/payment_flow.dart';

abstract class PaymentService {
  GatewayDecision charge(GatewayInput input);
}

class SimulatedPaymentService implements PaymentService {
  const SimulatedPaymentService();

  @override
  GatewayDecision charge(GatewayInput input) => simulateGateway(input);
}
