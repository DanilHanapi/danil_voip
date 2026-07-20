import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/call_record.dart';
import '../models/contact.dart';
import '../models/message.dart';

class DatabaseService {
  DatabaseService._privateConstructor();
  static final DatabaseService instance = DatabaseService._privateConstructor();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'danil_voip.db');
    return openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE login (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            extension TEXT NOT NULL,
            password TEXT NOT NULL,
            server TEXT NOT NULL,
            registered INTEGER DEFAULT 0,
            updatedAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE call_history (
            id TEXT PRIMARY KEY,
            from_extension TEXT NOT NULL,
            to_extension TEXT NOT NULL,
            call_type TEXT NOT NULL,
            status TEXT NOT NULL,
            start_time TEXT NOT NULL,
            end_time TEXT,
            duration INTEGER
          )
        ''');

        await db.execute('''
          CREATE TABLE chat_messages (
            id TEXT PRIMARY KEY,
            from_extension TEXT NOT NULL,
            to_extension TEXT NOT NULL,
            text TEXT NOT NULL,
            timestamp TEXT NOT NULL,
            type TEXT NOT NULL,
            is_read INTEGER NOT NULL,
            status TEXT NOT NULL,
            owner_extension TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE contacts (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            extension TEXT NOT NULL UNIQUE,
            avatar TEXT,
            lastUpdated TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS contacts (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              extension TEXT NOT NULL UNIQUE,
              avatar TEXT,
              lastUpdated TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          // Add owner_extension column to chat_messages if it doesn't exist
          try {
            await db.execute('''
              ALTER TABLE chat_messages 
              ADD COLUMN owner_extension TEXT NOT NULL DEFAULT ''
            ''');
          } catch (e) {
            // Column might already exist, ignore
          }
        }
      },
    );
  }

  Future<void> init() async {
    await database;
  }

  Future<void> saveLogin(
    String extension,
    String password,
    String server, {
    bool registered = false,
  }) async {
    final db = await database;
    await db.delete('login');
    await db.insert('login', {
      'extension': extension,
      'password': password,
      'server': server,
      'registered': registered ? 1 : 0,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>?> getLastLogin() async {
    final db = await database;
    final result = await db.query('login', limit: 1);
    if (result.isEmpty) return null;
    return result.first;
  }

  Future<void> saveCallRecord(CallRecord record) async {
    final db = await database;
    await db.insert('call_history', {
      'id': record.id,
      'from_extension': record.fromExtension,
      'to_extension': record.toExtension,
      'call_type': record.type.toString().split('.').last,
      'status': record.status.toString().split('.').last,
      'start_time': record.startTime.toIso8601String(),
      'end_time': record.endTime?.toIso8601String(),
      'duration': record.duration?.inSeconds,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<CallRecord>> fetchCallHistory() async {
    final db = await database;
    final rows = await db.query('call_history', orderBy: 'start_time DESC');
    return rows
        .map(
          (json) => CallRecord.fromJson({
            'id': json['id'],
            'fromExtension': json['from_extension'],
            'toExtension': json['to_extension'],
            'type': json['call_type'],
            'status': json['status'],
            'startTime': json['start_time'],
            'endTime': json['end_time'],
            'duration': json['duration'],
          }),
        )
        .toList();
  }

  Future<void> saveMessage(Message message) async {
    final db = await database;
    await db.insert('chat_messages', {
      'id': message.id,
      'from_extension': message.fromExtension,
      'to_extension': message.toExtension,
      'text': message.text,
      'timestamp': message.timestamp.toIso8601String(),
      'type': message.type.toString().split('.').last,
      'is_read': message.isRead ? 1 : 0,
      'status': message.status,
      'owner_extension': message.ownerExtension,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Message>> fetchAllMessages(String userExtension) async {
    final db = await database;
    final rows = await db.query(
      'chat_messages',
      where: 'owner_extension = ? AND (from_extension = ? OR to_extension = ?)',
      whereArgs: [userExtension, userExtension, userExtension],
      orderBy: 'timestamp ASC',
    );
    return rows
        .map(
          (json) => Message.fromJson({
            'id': json['id'],
            'fromExtension': json['from_extension'],
            'toExtension': json['to_extension'],
            'text': json['text'],
            'timestamp': json['timestamp'],
            'type': json['type'],
            'isRead': json['is_read'] == 1,
            'status': json['status'],
            'ownerExtension': json['owner_extension'],
          }),
        )
        .toList();
  }

  Future<List<Message>> fetchMessagesBetween(
    String userExtension,
    String contactExtension,
  ) async {
    final db = await database;
    final rows = await db.query(
      'chat_messages',
      where:
          'owner_extension = ? AND ((from_extension = ? AND to_extension = ?) OR (from_extension = ? AND to_extension = ?))',
      whereArgs: [
        userExtension,
        userExtension,
        contactExtension,
        contactExtension,
        userExtension,
      ],
      orderBy: 'timestamp ASC',
    );
    return rows
        .map(
          (json) => Message.fromJson({
            'id': json['id'],
            'fromExtension': json['from_extension'],
            'toExtension': json['to_extension'],
            'text': json['text'],
            'timestamp': json['timestamp'],
            'type': json['type'],
            'isRead': json['is_read'] == 1,
            'status': json['status'],
            'ownerExtension': json['owner_extension'],
          }),
        )
        .toList();
  }

  // Contact management methods
  Future<void> saveContact(Contact contact) async {
    final db = await database;
    await db.insert('contacts', {
      'id': contact.id,
      'name': contact.name,
      'extension': contact.extension,
      'avatar': contact.avatar,
      'lastUpdated': (contact.lastUpdated ?? DateTime.now()).toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Contact>> fetchAllContacts() async {
    final db = await database;
    final rows = await db.query('contacts', orderBy: 'name ASC');
    return rows
        .map(
          (json) => Contact.fromJson({
            'id': json['id'],
            'name': json['name'],
            'extension': json['extension'],
            'avatar': json['avatar'],
            'lastUpdated': json['lastUpdated'],
          }),
        )
        .toList();
  }

  Future<Contact?> getContact(String extension) async {
    final db = await database;
    final rows = await db.query(
      'contacts',
      where: 'extension = ?',
      whereArgs: [extension],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Contact.fromJson({
      'id': rows.first['id'],
      'name': rows.first['name'],
      'extension': rows.first['extension'],
      'avatar': rows.first['avatar'],
      'lastUpdated': rows.first['lastUpdated'],
    });
  }

  Future<void> deleteContact(String contactId) async {
    final db = await database;
    await db.delete('contacts', where: 'id = ?', whereArgs: [contactId]);
  }

  Future<void> updateContact(Contact contact) async {
    final db = await database;
    await db.update(
      'contacts',
      {
        'name': contact.name,
        'extension': contact.extension,
        'avatar': contact.avatar,
        'lastUpdated': (contact.lastUpdated ?? DateTime.now())
            .toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [contact.id],
    );
  }
}
