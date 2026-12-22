import 'package:flutter/foundation.dart';
import '../models/book_model.dart';
import '../services/books_api_service.dart';

class BooksProvider extends ChangeNotifier {
  final BooksApiService _apiService = BooksApiService();

  List<BookModel> books = [];
  bool isLoading = false;
  String? errorMessage;
  BooksApiErrorType? errorType;
  String lastQuery = '';

  Future<void> searchBooks(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return;

    lastQuery = cleanQuery;
    isLoading = true;
    errorMessage = null;
    errorType = null;
    books = [];
    notifyListeners();

    try {
      books = await _apiService.searchBooks(cleanQuery);
    } on BooksApiException catch (error) {
      errorType = error.type;
      errorMessage = error.message;
    } catch (_) {
      errorType = BooksApiErrorType.general;
      errorMessage = 'Something went wrong. Please try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retrySearch() async {
    if (lastQuery.isNotEmpty) {
      await searchBooks(lastQuery);
    }
  }
}
