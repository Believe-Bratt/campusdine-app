class ApiResponse<T> {
  final String status;
  final String message;
  final T? data;

  ApiResponse({
    required this.status,
    required this.message,
    this.data,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json)? fromJsonT,
  ) {
    String status = 'error';
    if (json.containsKey('status')) {
      if (json['status'] is bool) {
        status = json['status'] == true ? 'success' : 'error';
      } else if (json['status'] is String) {
        status = json['status'];
      }
    } else {
      // Default to success if no status is present but we got here
      status = 'success';
    }

    return ApiResponse<T>(
      status: status,
      message: json['message'] is String ? json['message'] : (json['message']?.toString() ?? ''),
      data: fromJsonT != null ? fromJsonT(json.containsKey('data') ? json['data'] : json) : null,
    );
  }

  bool get isSuccess => 
      status.toLowerCase() == 'success' || 
      status.toLowerCase() == 'true' || 
      status.toLowerCase() == 'active';
}
