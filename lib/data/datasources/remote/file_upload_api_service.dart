import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../../core/network/api_client.dart';

part 'file_upload_api_service.g.dart';

/// File Upload API Service
/// 
/// Handles file upload-related API calls:
/// - Upload question image
/// - Upload solution file
@RestApi()
abstract class FileUploadApiService {
  factory FileUploadApiService(Dio dio, {String baseUrl}) =
      _FileUploadApiService;

  /// Upload question image file (for pre-upload before form submission)
  /// 
  /// Headers: Authorization token, Content-Type: multipart/form-data
  /// Request: Image file (JPG, JPEG, PNG, WEBP, max 10MB)
  /// Response: File URL and expiration info
  /// 
  /// **File Constraints:**
  /// - Allowed types: JPG, JPEG, PNG, WEBP
  /// - Max size: 10MB
  /// - Max dimensions: 4000x4000 pixels
  /// - Expires after 24 hours if not used
  /// 
  /// **Use Case:**
  /// - Pre-upload question images before creating error log
  /// - Allows preview before form submission
  /// - Use the returned `fileUrl` in the `questionImageUrl` field when creating error logs
  @POST('/files/upload-question')
  @MultiPart()
  Future<ApiResponse<FileUploadResponse>> uploadQuestionImage(
    @Part() MultipartFile file,
  );

  /// Upload solution file (image or PDF)
  /// 
  /// Headers: Authorization token, Content-Type: multipart/form-data
  /// Request: File (PDF or image, max 10MB)
  /// Response: File URL and expiration info
  /// 
  /// **File Constraints:**
  /// - Allowed types: PDF, JPG, JPEG, PNG, WEBP
  /// - Max size: 10MB
  /// - Images: Max 4000x4000 pixels
  /// - Expires after 24 hours if not used
  /// 
  /// **Use Case:**
  /// - Upload solution files for error logs
  /// - Supports both PDF and image solutions
  /// - Use the returned `fileUrl` in the `solutionFileUrl` field when creating/updating error logs
  @POST('/files/upload-solution')
  @MultiPart()
  Future<ApiResponse<FileUploadResponse>> uploadSolutionFile(
    @Part() MultipartFile file,
  );
}

/// File Upload Response Model
class FileUploadResponse {
  final String fileUrl;
  final String fileId;
  final DateTime expiresAt;

  FileUploadResponse({
    required this.fileUrl,
    required this.fileId,
    required this.expiresAt,
  });

  factory FileUploadResponse.fromJson(Map<String, dynamic> json) {
    return FileUploadResponse(
      fileUrl: json['fileUrl'] as String,
      fileId: json['fileId'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }
}
