class BookModel {
  final String id;
  final String title;
  final List<String> authors;
  final String description;
  final String thumbnail;
  final String publisher;
  final String publishedDate;
  final int? pageCount;
  final String previewLink;

  BookModel({
    required this.id,
    required this.title,
    required this.authors,
    required this.description,
    required this.thumbnail,
    required this.publisher,
    required this.publishedDate,
    required this.pageCount,
    required this.previewLink,
  });

  factory BookModel.fromJson(Map<String, dynamic> json) {
    final coverId = json['cover_i'];
    final thumbnail = coverId != null
        ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg'
        : '';

    final publishers = json['publisher'] as List<dynamic>?;
    final firstPublishYear = json['first_publish_year'];

    return BookModel(
      id: json['key']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled book',
      authors: (json['author_name'] as List<dynamic>?)
              ?.map((author) => author.toString())
              .toList() ??
          [],
      description: 'Open Library academic resource. First published in ${firstPublishYear ?? 'unknown year'}.',
      thumbnail: thumbnail,
      publisher: (publishers != null && publishers.isNotEmpty)
          ? publishers.first.toString()
          : 'Unknown publisher',
      publishedDate: firstPublishYear?.toString() ?? 'Unknown date',
      pageCount: json['number_of_pages_median'] is num
          ? (json['number_of_pages_median'] as num).toInt()
          : null,
      previewLink: json['key'] != null
          ? 'https://openlibrary.org${json['key']}'
          : '',
    );
  }

}
