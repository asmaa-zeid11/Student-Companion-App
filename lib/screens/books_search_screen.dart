import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book_model.dart';
import '../providers/books_provider.dart';
import '../services/books_api_service.dart';
import 'book_details_screen.dart';

class BooksSearchScreen extends StatefulWidget {
  const BooksSearchScreen({super.key});

  @override
  State<BooksSearchScreen> createState() => _BooksSearchScreenState();
}

class _BooksSearchScreenState extends State<BooksSearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const Color lavender = Color(0xFF6C63FF);
  static const Color skyBlue = Color(0xFF56CCF2);
  static const Color lightLavender = Color(0xFFEEF2FF);
  static const Color lightSkyBlue = Color(0xFFE0F2FE);

  final List<String> _categories = [
    'Flutter',
    'Computer Science',
    'Programming',
    'Mathematics',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String query) {
    context.read<BooksProvider>().searchBooks(query);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightLavender,
      appBar: AppBar(
        title: const Text(
          'Academic Books',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: lavender,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Find your next resource',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: lavender,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      hintText: 'Search for a book or topic...',
                      prefixIcon:
                          const Icon(Icons.search, color: lavender),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.arrow_forward,
                            color: lavender),
                        onPressed: () => _search(_searchController.text),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Quick categories',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((category) {
                      return ActionChip(
                        label: Text(category),
                        backgroundColor: lightSkyBlue,
                        side: BorderSide.none,
                        labelStyle: const TextStyle(color: lavender),
                        onPressed: () {
                          _searchController.text = category;
                          _search('subject:$category');
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<BooksProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: lavender),
                    );
                  }

                  if (provider.errorMessage != null) {
                    return _MessageState(
                      icon: provider.errorType ==
                              BooksApiErrorType.offline
                          ? Icons.wifi_off
                          : Icons.error_outline,
                      message: provider.errorMessage!,
                      buttonText: 'Retry',
                      onPressed: provider.retrySearch,
                    );
                  }

                  if (provider.books.isEmpty) {
                    return _MessageState(
                      icon: Icons.menu_book_outlined,
                      message: provider.lastQuery.isEmpty
                          ? 'Search for a book to see academic resources.'
                          : 'No books found. Try another title or topic.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: provider.books.length,
                    itemBuilder: (context, index) {
                      final BookModel book = provider.books[index];

                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(10),
                          leading: _BookCover(
                            imageUrl: book.thumbnail,
                            width: 58,
                            height: 78,
                          ),
                          title: Text(
                            book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: lavender,
                            ),
                          ),
                          subtitle: Text(
                            book.authors.isEmpty
                                ? 'Unknown author'
                                : book.authors.join(', '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: skyBlue,
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BookDetailsScreen(book: book),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookCover extends StatelessWidget {
  final String imageUrl;
  final double width;
  final double height;

  const _BookCover({
    required this.imageUrl,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: const Color(0xFFE0F2FE),
        child: const Icon(Icons.menu_book, color: Color(0xFF6C63FF)),
      );
    }

    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        width: width,
        height: height,
        color: const Color(0xFFE0F2FE),
        child: const Icon(Icons.menu_book, color: Color(0xFF6C63FF)),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? buttonText;
  final VoidCallback? onPressed;

  const _MessageState({
    required this.icon,
    required this.message,
    this.buttonText,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: const Color(0xFF56CCF2)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF6C63FF),
                fontSize: 16,
              ),
            ),
            if (buttonText != null && onPressed != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                ),
                child: Text(buttonText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
