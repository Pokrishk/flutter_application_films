import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('darkMode') ?? false;
  runApp(MyApp(initialDark: isDark));
}

class MyApp extends StatefulWidget {
  final bool initialDark;
  const MyApp({super.key, required this.initialDark});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late bool _isDark;

  @override
  void initState() {
    super.initState();
    _isDark = widget.initialDark;
  }

  Future<void> _toggleTheme(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', v);
    setState(() => _isDark = v);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(useMaterial3: true, brightness: Brightness.light),
      darkTheme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
      home: MovieListPage(
        isDark: _isDark,
        onThemeChanged: _toggleTheme,
      ),
    );
  }
}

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

class MovieDb {
  static final MovieDb instance = MovieDb._();
  MovieDb._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'movies.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
        CREATE TABLE movies(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          year INTEGER,
          genre TEXT,
          imagePath TEXT
        )
        ''');
      },
    );
    return _db!;
  }

  Future<List<Movie>> getAll() async {
    final db = await database;
    final rows = await db.query('movies', orderBy: 'id DESC');
    return rows.map(Movie.fromMap).toList();
  }

  Future<void> insert(Movie m) async {
    final db = await database;
    await db.insert('movies', m.toMap());
  }

  Future<void> update(Movie m) async {
    final db = await database;
    await db.update('movies', m.toMap(), where: 'id=?', whereArgs: [m.id]);
  }

  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('movies', where: 'id=?', whereArgs: [id]);
  }
}

class MovieListPage extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;

  const MovieListPage({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
  });

  @override
  State<MovieListPage> createState() => _MovieListPageState();
}

class _MovieListPageState extends State<MovieListPage> {
  final db = MovieDb.instance;
  late Future<List<Movie>> _future;

  @override
  void initState() {
    super.initState();
    _future = db.getAll();
  }

  void _reload() => setState(() => _future = db.getAll());

  Future<void> _openForm([Movie? movie]) async {
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => MovieFormPage(movie: movie)),
  );
  if (!mounted) return;
  _reload();
}

  Future<void> _delete(Movie m) async {
  if (m.id == null) return;
  await db.delete(m.id!);
  if (!mounted) return;
  _reload();
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Любимые фильмы'),
        actions: [
          Switch(
            value: widget.isDark,
            onChanged: widget.onThemeChanged,
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<Movie>>(
        future: _future,
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final movies = snap.data!;
          if (movies.isEmpty) {
            return const Center(child: Text('Фильмов пока нет'));
          }

          return ListView.separated(
            itemCount: movies.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, i) {
              final m = movies[i];
              return ListTile(
                leading: _thumb(m.imagePath),
                title: Text(m.title),
                subtitle: Text(
                  '${m.year ?? ''} ${m.genre ?? ''}\n${m.description}',
                ),
                isThreeLine: true,
                onTap: () => _openForm(m),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _delete(m),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _thumb(String? path) {
    if (path == null || !File(path).existsSync()) {
      return const CircleAvatar(child: Icon(Icons.movie));
    }
    return CircleAvatar(backgroundImage: FileImage(File(path)));
  }
}


class MovieFormPage extends StatefulWidget {
  final Movie? movie;
  const MovieFormPage({super.key, this.movie});

  @override
  State<MovieFormPage> createState() => _MovieFormPageState();
}

class _MovieFormPageState extends State<MovieFormPage> {
  final db = MovieDb.instance;
  final formKey = GlobalKey<FormState>();

  late TextEditingController title;
  late TextEditingController desc;
  late TextEditingController year;
  late TextEditingController genre;

  String? imagePath;

  bool get isEdit => widget.movie != null;

  @override
  void initState() {
    super.initState();
    title = TextEditingController(text: widget.movie?.title ?? '');
    desc = TextEditingController(text: widget.movie?.description ?? '');
    year = TextEditingController(text: widget.movie?.year?.toString() ?? '');
    genre = TextEditingController(text: widget.movie?.genre ?? '');
    imagePath = widget.movie?.imagePath;
  }

  Future<void> _pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x != null) setState(() => imagePath = x.path);
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    final movie = Movie(
      id: widget.movie?.id,
      title: title.text.trim(),
      description: desc.text.trim(),
      year: int.tryParse(year.text),
      genre: genre.text.trim().isEmpty ? null : genre.text.trim(),
      imagePath: imagePath,
    );

    if (isEdit) {
      await db.update(movie);
    } else {
      await db.insert(movie);
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final file =
        (imagePath != null && File(imagePath!).existsSync()) ? File(imagePath!) : null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Редактировать' : 'Добавить')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formKey,
          child: ListView(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundImage: file != null ? FileImage(file) : null,
                    child: file == null ? const Icon(Icons.movie) : null,
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _pickImage,
                    child: const Text('Выбрать картинку'),
                  )
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Название'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Введите название' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: desc,
                decoration: const InputDecoration(labelText: 'Описание'),
                validator: (v) =>
                    v == null || v.isEmpty ? 'Введите описание' : null,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: year,
                decoration: const InputDecoration(labelText: 'Год'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: genre,
                decoration: const InputDecoration(labelText: 'Жанр'),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _save,
                child: const Text('Сохранить'),
              )
            ],
          ),
        ),
      ),
    );
  }
}
