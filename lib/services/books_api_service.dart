import 'package:dio/dio.dart';
import '../models/book_model.dart';

enum BooksApiErrorType { timeout, offline, general }

class BooksApiException implements Exception {
  final BooksApiErrorType type;
  final String message;

  BooksApiException(this.type, this.message);
}

class BooksApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://openlibrary.org/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
    ),
  );

  Future<List<BookModel>> searchBooks(String query) async {
    try {
      final response = await _dio.get(
        'search.json',
        queryParameters: {
          'q': query.replaceAll('subject:', ''),
          'limit': 20,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];

      return docs
          .map((item) => BookModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw BooksApiException(
          BooksApiErrorType.timeout,
          'The connection timed out. Please try again.',
        );
      }

      if (error.type == DioExceptionType.connectionError) {
        throw BooksApiException(
          BooksApiErrorType.offline,
          'No internet connection. Check your network and try again.',
        );
      }

      throw BooksApiException(
        BooksApiErrorType.general,
        'Something went wrong. Please try again.',
      );
    } catch (_) {
      throw BooksApiException(
        BooksApiErrorType.general,
        'Could not load books. Please try again.',
      );
    }
  }
}
