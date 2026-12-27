import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/ticket_model.dart';

class SupportRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<Map<String, dynamic>> getTickets({int page = 1, int limit = 20}) async {
    final response = await _api.get(
      '${ApiConstants.supportTickets}/tickets',
      queryParameters: {'page': page, 'limit': limit},
    );
    final tickets = (response.data['data'] as List?)
            ?.map((e) => TicketModel.fromJson(e))
            .toList() ??
        [];
    return {'tickets': tickets, 'pagination': response.data['pagination']};
  }

  Future<TicketModel> getTicketById(String id) async {
    final response = await _api.get('${ApiConstants.supportTickets}/tickets/$id');
    return TicketModel.fromJson(response.data['data']);
  }

  Future<TicketModel> createTicket({
    required String subject,
    required String description,
    required String category,
    String priority = 'medium',
    String? orderId,
  }) async {
    final data = <String, dynamic>{
      'subject': subject,
      'description': description,
      'category': category,
      'priority': priority,
    };
    if (orderId != null && orderId.isNotEmpty) {
      data['orderId'] = orderId;
    }

    final response = await _api.post(
      '${ApiConstants.supportTickets}/tickets',
      data: data,
    );
    return TicketModel.fromJson(response.data['data']);
  }

  Future<TicketModel> replyToTicket(String ticketId, String message) async {
    final response = await _api.post(
      '${ApiConstants.supportTickets}/tickets/$ticketId/reply',
      data: {'message': message},
    );
    return TicketModel.fromJson(response.data['data']);
  }
}
