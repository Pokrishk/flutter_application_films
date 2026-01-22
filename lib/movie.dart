class Movie {
  final int? id;
  final String title;
  final String description;
  final int? year;
  final String? genre;
  final String? imagePath;

  Movie({
    this.id,
    required this.title,
    required this.description,
    this.year,
    this.genre,
    this.imagePath,
  });

  Movie copyWith({
    int? id,
    String? title,
    String? description,
    int? year,
    String? genre,
    String? imagePath,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'year': year,
        'genre': genre,
        'imagePath': imagePath,
      };

  static Movie fromMap(Map<String, Object?> map) => Movie(
        id: map['id'] as int?,
        title: map['title'] as String,
        description: map['description'] as String,
        year: map['year'] as int?,
        genre: map['genre'] as String?,
        imagePath: map['imagePath'] as String?,
      );
}
