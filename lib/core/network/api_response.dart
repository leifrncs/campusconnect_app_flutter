// lib/core/network/api_response.dart

/// Generic wrapper for standard and paginated Laravel API JSON responses.
class ApiResponse<T> {
  final T data;
  final String? message;
  final int? currentPage;
  final int? lastPage;
  final int? total;

  const ApiResponse({
    required this.data,
    this.message,
    this.currentPage,
    this.lastPage,
    this.total,
  });

  bool get hasMore =>
      currentPage != null && lastPage != null && currentPage! < lastPage!;

  /// Parses a single-resource or collection response using [fromData].
  /// Supports both flat Laravel pagination and `JsonResource` `meta` pagination.
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic rawData) fromData,
  ) {
    final meta = json['meta'] as Map<String, dynamic>?;
    final rawPayload = json.containsKey('data') ? json['data'] : json;

    return ApiResponse<T>(
      data: fromData(rawPayload),
      message: json['message'] as String?,
      currentPage: (json['current_page'] ?? meta?['current_page']) as int?,
      lastPage: (json['last_page'] ?? meta?['last_page']) as int?,
      total: (json['total'] ?? meta?['total']) as int?,
    );
  }
}
