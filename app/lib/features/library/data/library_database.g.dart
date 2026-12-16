// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_database.dart';

// ignore_for_file: type=lint
class $TagTemplatesTable extends TagTemplates
    with TableInfo<$TagTemplatesTable, TemplateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sportMeta = const VerificationMeta('sport');
  @override
  late final GeneratedColumn<String> sport = GeneratedColumn<String>(
    'sport',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _builtInMeta = const VerificationMeta(
    'builtIn',
  );
  @override
  late final GeneratedColumn<bool> builtIn = GeneratedColumn<bool>(
    'built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(TemplateSpec.schemaVersion),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    sport,
    builtIn,
    schemaVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tag_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<TemplateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('sport')) {
      context.handle(
        _sportMeta,
        sport.isAcceptableOrUnknown(data['sport']!, _sportMeta),
      );
    } else if (isInserting) {
      context.missing(_sportMeta);
    }
    if (data.containsKey('built_in')) {
      context.handle(
        _builtInMeta,
        builtIn.isAcceptableOrUnknown(data['built_in']!, _builtInMeta),
      );
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TemplateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      sport: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sport'],
      )!,
      builtIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}built_in'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
    );
  }

  @override
  $TagTemplatesTable createAlias(String alias) {
    return $TagTemplatesTable(attachedDatabase, alias);
  }
}

class TemplateRow extends DataClass implements Insertable<TemplateRow> {
  final String id;

  /// Null for a built-in template (localized by id).
  final String? name;
  final String sport;
  final bool builtIn;
  final int schemaVersion;
  const TemplateRow({
    required this.id,
    this.name,
    required this.sport,
    required this.builtIn,
    required this.schemaVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['sport'] = Variable<String>(sport);
    map['built_in'] = Variable<bool>(builtIn);
    map['schema_version'] = Variable<int>(schemaVersion);
    return map;
  }

  TagTemplatesCompanion toCompanion(bool nullToAbsent) {
    return TagTemplatesCompanion(
      id: Value(id),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      sport: Value(sport),
      builtIn: Value(builtIn),
      schemaVersion: Value(schemaVersion),
    );
  }

  factory TemplateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String?>(json['name']),
      sport: serializer.fromJson<String>(json['sport']),
      builtIn: serializer.fromJson<bool>(json['builtIn']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String?>(name),
      'sport': serializer.toJson<String>(sport),
      'builtIn': serializer.toJson<bool>(builtIn),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
    };
  }

  TemplateRow copyWith({
    String? id,
    Value<String?> name = const Value.absent(),
    String? sport,
    bool? builtIn,
    int? schemaVersion,
  }) => TemplateRow(
    id: id ?? this.id,
    name: name.present ? name.value : this.name,
    sport: sport ?? this.sport,
    builtIn: builtIn ?? this.builtIn,
    schemaVersion: schemaVersion ?? this.schemaVersion,
  );
  TemplateRow copyWithCompanion(TagTemplatesCompanion data) {
    return TemplateRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      sport: data.sport.present ? data.sport.value : this.sport,
      builtIn: data.builtIn.present ? data.builtIn.value : this.builtIn,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sport: $sport, ')
          ..write('builtIn: $builtIn, ')
          ..write('schemaVersion: $schemaVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, sport, builtIn, schemaVersion);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.sport == this.sport &&
          other.builtIn == this.builtIn &&
          other.schemaVersion == this.schemaVersion);
}

class TagTemplatesCompanion extends UpdateCompanion<TemplateRow> {
  final Value<String> id;
  final Value<String?> name;
  final Value<String> sport;
  final Value<bool> builtIn;
  final Value<int> schemaVersion;
  final Value<int> rowid;
  const TagTemplatesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.sport = const Value.absent(),
    this.builtIn = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagTemplatesCompanion.insert({
    required String id,
    this.name = const Value.absent(),
    required String sport,
    this.builtIn = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sport = Value(sport);
  static Insertable<TemplateRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? sport,
    Expression<bool>? builtIn,
    Expression<int>? schemaVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (sport != null) 'sport': sport,
      if (builtIn != null) 'built_in': builtIn,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagTemplatesCompanion copyWith({
    Value<String>? id,
    Value<String?>? name,
    Value<String>? sport,
    Value<bool>? builtIn,
    Value<int>? schemaVersion,
    Value<int>? rowid,
  }) {
    return TagTemplatesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      sport: sport ?? this.sport,
      builtIn: builtIn ?? this.builtIn,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sport.present) {
      map['sport'] = Variable<String>(sport.value);
    }
    if (builtIn.present) {
      map['built_in'] = Variable<bool>(builtIn.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sport: $sport, ')
          ..write('builtIn: $builtIn, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions
    with TableInfo<$SessionsTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SessionType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SessionType>($SessionsTable.$convertertype);
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tag_templates (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorIdMeta = const VerificationMeta(
    'authorId',
  );
  @override
  late final GeneratedColumn<String> authorId = GeneratedColumn<String>(
    'author_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
    'team_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    startedAt,
    templateId,
    author,
    authorId,
    clubId,
    teamId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('author_id')) {
      context.handle(
        _authorIdMeta,
        authorId.isAcceptableOrUnknown(data['author_id']!, _authorIdMeta),
      );
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    }
    if (data.containsKey('team_id')) {
      context.handle(
        _teamIdMeta,
        teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: $SessionsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      ),
      authorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_id'],
      ),
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      ),
      teamId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team_id'],
      ),
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SessionType, String, String> $convertertype =
      const EnumNameConverter<SessionType>(SessionType.values);
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String id;
  final String name;
  final SessionType type;
  final DateTime startedAt;
  final String? templateId;

  /// Default author (analyst label) of the device that created the session; null for old sessions.
  final String? author;

  /// Stable analyst id of that device, for merging sessions from several taggers.
  final String? authorId;

  /// Club and team the session belongs to (opaque ids; teams live in the team catalogue, so no FK).
  final String? clubId;
  final String? teamId;
  const SessionRow({
    required this.id,
    required this.name,
    required this.type,
    required this.startedAt,
    this.templateId,
    this.author,
    this.authorId,
    this.clubId,
    this.teamId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['type'] = Variable<String>($SessionsTable.$convertertype.toSql(type));
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    if (!nullToAbsent || authorId != null) {
      map['author_id'] = Variable<String>(authorId);
    }
    if (!nullToAbsent || clubId != null) {
      map['club_id'] = Variable<String>(clubId);
    }
    if (!nullToAbsent || teamId != null) {
      map['team_id'] = Variable<String>(teamId);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      startedAt: Value(startedAt),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      author: author == null && nullToAbsent
          ? const Value.absent()
          : Value(author),
      authorId: authorId == null && nullToAbsent
          ? const Value.absent()
          : Value(authorId),
      clubId: clubId == null && nullToAbsent
          ? const Value.absent()
          : Value(clubId),
      teamId: teamId == null && nullToAbsent
          ? const Value.absent()
          : Value(teamId),
    );
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: $SessionsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      author: serializer.fromJson<String?>(json['author']),
      authorId: serializer.fromJson<String?>(json['authorId']),
      clubId: serializer.fromJson<String?>(json['clubId']),
      teamId: serializer.fromJson<String?>(json['teamId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(
        $SessionsTable.$convertertype.toJson(type),
      ),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'templateId': serializer.toJson<String?>(templateId),
      'author': serializer.toJson<String?>(author),
      'authorId': serializer.toJson<String?>(authorId),
      'clubId': serializer.toJson<String?>(clubId),
      'teamId': serializer.toJson<String?>(teamId),
    };
  }

  SessionRow copyWith({
    String? id,
    String? name,
    SessionType? type,
    DateTime? startedAt,
    Value<String?> templateId = const Value.absent(),
    Value<String?> author = const Value.absent(),
    Value<String?> authorId = const Value.absent(),
    Value<String?> clubId = const Value.absent(),
    Value<String?> teamId = const Value.absent(),
  }) => SessionRow(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    startedAt: startedAt ?? this.startedAt,
    templateId: templateId.present ? templateId.value : this.templateId,
    author: author.present ? author.value : this.author,
    authorId: authorId.present ? authorId.value : this.authorId,
    clubId: clubId.present ? clubId.value : this.clubId,
    teamId: teamId.present ? teamId.value : this.teamId,
  );
  SessionRow copyWithCompanion(SessionsCompanion data) {
    return SessionRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      author: data.author.present ? data.author.value : this.author,
      authorId: data.authorId.present ? data.authorId.value : this.authorId,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('startedAt: $startedAt, ')
          ..write('templateId: $templateId, ')
          ..write('author: $author, ')
          ..write('authorId: $authorId, ')
          ..write('clubId: $clubId, ')
          ..write('teamId: $teamId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    startedAt,
    templateId,
    author,
    authorId,
    clubId,
    teamId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.startedAt == this.startedAt &&
          other.templateId == this.templateId &&
          other.author == this.author &&
          other.authorId == this.authorId &&
          other.clubId == this.clubId &&
          other.teamId == this.teamId);
}

class SessionsCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<SessionType> type;
  final Value<DateTime> startedAt;
  final Value<String?> templateId;
  final Value<String?> author;
  final Value<String?> authorId;
  final Value<String?> clubId;
  final Value<String?> teamId;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.templateId = const Value.absent(),
    this.author = const Value.absent(),
    this.authorId = const Value.absent(),
    this.clubId = const Value.absent(),
    this.teamId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required String name,
    required SessionType type,
    required DateTime startedAt,
    this.templateId = const Value.absent(),
    this.author = const Value.absent(),
    this.authorId = const Value.absent(),
    this.clubId = const Value.absent(),
    this.teamId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       type = Value(type),
       startedAt = Value(startedAt);
  static Insertable<SessionRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<DateTime>? startedAt,
    Expression<String>? templateId,
    Expression<String>? author,
    Expression<String>? authorId,
    Expression<String>? clubId,
    Expression<String>? teamId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (startedAt != null) 'started_at': startedAt,
      if (templateId != null) 'template_id': templateId,
      if (author != null) 'author': author,
      if (authorId != null) 'author_id': authorId,
      if (clubId != null) 'club_id': clubId,
      if (teamId != null) 'team_id': teamId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<SessionType>? type,
    Value<DateTime>? startedAt,
    Value<String?>? templateId,
    Value<String?>? author,
    Value<String?>? authorId,
    Value<String?>? clubId,
    Value<String?>? teamId,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      startedAt: startedAt ?? this.startedAt,
      templateId: templateId ?? this.templateId,
      author: author ?? this.author,
      authorId: authorId ?? this.authorId,
      clubId: clubId ?? this.clubId,
      teamId: teamId ?? this.teamId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $SessionsTable.$convertertype.toSql(type.value),
      );
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (authorId.present) {
      map['author_id'] = Variable<String>(authorId.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('startedAt: $startedAt, ')
          ..write('templateId: $templateId, ')
          ..write('author: $author, ')
          ..write('authorId: $authorId, ')
          ..write('clubId: $clubId, ')
          ..write('teamId: $teamId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagsTable extends Tags with TableInfo<$TagsTable, TagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tag_templates (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    templateId,
    name,
    color,
    position,
    archived,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
    );
  }

  @override
  $TagsTable createAlias(String alias) {
    return $TagsTable(attachedDatabase, alias);
  }
}

class TagRow extends DataClass implements Insertable<TagRow> {
  final String id;
  final String templateId;

  /// Null for a built-in tag (localized by id).
  final String? name;
  final int color;
  final int position;

  /// Deleted from its template: no longer offered, but clips tagged with it keep showing it.
  final bool archived;
  const TagRow({
    required this.id,
    required this.templateId,
    this.name,
    required this.color,
    required this.position,
    required this.archived,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    map['color'] = Variable<int>(color);
    map['position'] = Variable<int>(position);
    map['archived'] = Variable<bool>(archived);
    return map;
  }

  TagsCompanion toCompanion(bool nullToAbsent) {
    return TagsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      color: Value(color),
      position: Value(position),
      archived: Value(archived),
    );
  }

  factory TagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      name: serializer.fromJson<String?>(json['name']),
      color: serializer.fromJson<int>(json['color']),
      position: serializer.fromJson<int>(json['position']),
      archived: serializer.fromJson<bool>(json['archived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'name': serializer.toJson<String?>(name),
      'color': serializer.toJson<int>(color),
      'position': serializer.toJson<int>(position),
      'archived': serializer.toJson<bool>(archived),
    };
  }

  TagRow copyWith({
    String? id,
    String? templateId,
    Value<String?> name = const Value.absent(),
    int? color,
    int? position,
    bool? archived,
  }) => TagRow(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    name: name.present ? name.value : this.name,
    color: color ?? this.color,
    position: position ?? this.position,
    archived: archived ?? this.archived,
  );
  TagRow copyWithCompanion(TagsCompanion data) {
    return TagRow(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      name: data.name.present ? data.name.value : this.name,
      color: data.color.present ? data.color.value : this.color,
      position: data.position.present ? data.position.value : this.position,
      archived: data.archived.present ? data.archived.value : this.archived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('position: $position, ')
          ..write('archived: $archived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, templateId, name, color, position, archived);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.name == this.name &&
          other.color == this.color &&
          other.position == this.position &&
          other.archived == this.archived);
}

class TagsCompanion extends UpdateCompanion<TagRow> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<String?> name;
  final Value<int> color;
  final Value<int> position;
  final Value<bool> archived;
  final Value<int> rowid;
  const TagsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.position = const Value.absent(),
    this.archived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagsCompanion.insert({
    required String id,
    required String templateId,
    this.name = const Value.absent(),
    required int color,
    required int position,
    this.archived = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       templateId = Value(templateId),
       color = Value(color),
       position = Value(position);
  static Insertable<TagRow> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? name,
    Expression<int>? color,
    Expression<int>? position,
    Expression<bool>? archived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (position != null) 'position': position,
      if (archived != null) 'archived': archived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<String?>? name,
    Value<int>? color,
    Value<int>? position,
    Value<bool>? archived,
    Value<int>? rowid,
  }) {
    return TagsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      color: color ?? this.color,
      position: position ?? this.position,
      archived: archived ?? this.archived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('position: $position, ')
          ..write('archived: $archived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClipsTable extends Clips with TableInfo<$ClipsTable, ClipRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _requestIdMeta = const VerificationMeta(
    'requestId',
  );
  @override
  late final GeneratedColumn<String> requestId = GeneratedColumn<String>(
    'request_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cameraIdMeta = const VerificationMeta(
    'cameraId',
  );
  @override
  late final GeneratedColumn<String> cameraId = GeneratedColumn<String>(
    'camera_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _requestedAtMeta = const VerificationMeta(
    'requestedAt',
  );
  @override
  late final GeneratedColumn<DateTime> requestedAt = GeneratedColumn<DateTime>(
    'requested_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cameraTimeMeta = const VerificationMeta(
    'cameraTime',
  );
  @override
  late final GeneratedColumn<DateTime> cameraTime = GeneratedColumn<DateTime>(
    'camera_time',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trimStartMsMeta = const VerificationMeta(
    'trimStartMs',
  );
  @override
  late final GeneratedColumn<int> trimStartMs = GeneratedColumn<int>(
    'trim_start_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trimEndMsMeta = const VerificationMeta(
    'trimEndMs',
  );
  @override
  late final GeneratedColumn<int> trimEndMs = GeneratedColumn<int>(
    'trim_end_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorNameMeta = const VerificationMeta(
    'authorName',
  );
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
    'author_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClubRole?, String> authorRole =
      GeneratedColumn<String>(
        'author_role',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ClubRole?>($ClipsTable.$converterauthorRolen);
  static const VerificationMeta _authorDeviceIdMeta = const VerificationMeta(
    'authorDeviceId',
  );
  @override
  late final GeneratedColumn<String> authorDeviceId = GeneratedColumn<String>(
    'author_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourcePublishedIdMeta = const VerificationMeta(
    'sourcePublishedId',
  );
  @override
  late final GeneratedColumn<String> sourcePublishedId =
      GeneratedColumn<String>(
        'source_published_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sourceSha256Meta = const VerificationMeta(
    'sourceSha256',
  );
  @override
  late final GeneratedColumn<String> sourceSha256 = GeneratedColumn<String>(
    'source_sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _importedAtMeta = const VerificationMeta(
    'importedAt',
  );
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
    'imported_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    requestId,
    cameraId,
    requestedAt,
    cameraTime,
    durationMs,
    filePath,
    sizeBytes,
    sha256,
    title,
    notes,
    trimStartMs,
    trimEndMs,
    authorName,
    authorRole,
    authorDeviceId,
    createdAt,
    updatedAt,
    sourcePublishedId,
    sourceSha256,
    importedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clips';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClipRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('request_id')) {
      context.handle(
        _requestIdMeta,
        requestId.isAcceptableOrUnknown(data['request_id']!, _requestIdMeta),
      );
    }
    if (data.containsKey('camera_id')) {
      context.handle(
        _cameraIdMeta,
        cameraId.isAcceptableOrUnknown(data['camera_id']!, _cameraIdMeta),
      );
    }
    if (data.containsKey('requested_at')) {
      context.handle(
        _requestedAtMeta,
        requestedAt.isAcceptableOrUnknown(
          data['requested_at']!,
          _requestedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestedAtMeta);
    }
    if (data.containsKey('camera_time')) {
      context.handle(
        _cameraTimeMeta,
        cameraTime.isAcceptableOrUnknown(data['camera_time']!, _cameraTimeMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('trim_start_ms')) {
      context.handle(
        _trimStartMsMeta,
        trimStartMs.isAcceptableOrUnknown(
          data['trim_start_ms']!,
          _trimStartMsMeta,
        ),
      );
    }
    if (data.containsKey('trim_end_ms')) {
      context.handle(
        _trimEndMsMeta,
        trimEndMs.isAcceptableOrUnknown(data['trim_end_ms']!, _trimEndMsMeta),
      );
    }
    if (data.containsKey('author_name')) {
      context.handle(
        _authorNameMeta,
        authorName.isAcceptableOrUnknown(data['author_name']!, _authorNameMeta),
      );
    }
    if (data.containsKey('author_device_id')) {
      context.handle(
        _authorDeviceIdMeta,
        authorDeviceId.isAcceptableOrUnknown(
          data['author_device_id']!,
          _authorDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('source_published_id')) {
      context.handle(
        _sourcePublishedIdMeta,
        sourcePublishedId.isAcceptableOrUnknown(
          data['source_published_id']!,
          _sourcePublishedIdMeta,
        ),
      );
    }
    if (data.containsKey('source_sha256')) {
      context.handle(
        _sourceSha256Meta,
        sourceSha256.isAcceptableOrUnknown(
          data['source_sha256']!,
          _sourceSha256Meta,
        ),
      );
    }
    if (data.containsKey('imported_at')) {
      context.handle(
        _importedAtMeta,
        importedAt.isAcceptableOrUnknown(data['imported_at']!, _importedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClipRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClipRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      requestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_id'],
      ),
      cameraId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}camera_id'],
      ),
      requestedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}requested_at'],
      )!,
      cameraTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}camera_time'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      trimStartMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trim_start_ms'],
      ),
      trimEndMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trim_end_ms'],
      ),
      authorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_name'],
      ),
      authorRole: $ClipsTable.$converterauthorRolen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}author_role'],
        ),
      ),
      authorDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_device_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      sourcePublishedId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_published_id'],
      ),
      sourceSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_sha256'],
      ),
      importedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}imported_at'],
      ),
    );
  }

  @override
  $ClipsTable createAlias(String alias) {
    return $ClipsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ClubRole, String, String> $converterauthorRole =
      const EnumNameConverter<ClubRole>(ClubRole.values);
  static JsonTypeConverter2<ClubRole?, String?, String?> $converterauthorRolen =
      JsonTypeConverter2.asNullable($converterauthorRole);
}

class ClipRow extends DataClass implements Insertable<ClipRow> {
  /// The Camera's clip id.
  final String id;
  final String sessionId;

  /// The Viewer's save request; the live screen tags a clip by it before the clip id is known.
  final String? requestId;
  final String? cameraId;
  final DateTime requestedAt;

  /// Camera wall-clock time of the save.
  final DateTime? cameraTime;
  final int? durationMs;
  final String filePath;
  final int sizeBytes;
  final String? sha256;
  final String? title;
  final String? notes;

  /// v0.2, non-destructive trim.
  final int? trimStartMs;
  final int? trimEndMs;

  /// Who tagged/captured the clip (null for clips from before authorship; see [Sessions.author]).
  final String? authorName;
  final ClubRole? authorRole;
  final String? authorDeviceId;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// v10, provenance of a copy imported from the public library for editing (null: own clip).
  final String? sourcePublishedId;
  final String? sourceSha256;
  final DateTime? importedAt;
  const ClipRow({
    required this.id,
    required this.sessionId,
    this.requestId,
    this.cameraId,
    required this.requestedAt,
    this.cameraTime,
    this.durationMs,
    required this.filePath,
    required this.sizeBytes,
    this.sha256,
    this.title,
    this.notes,
    this.trimStartMs,
    this.trimEndMs,
    this.authorName,
    this.authorRole,
    this.authorDeviceId,
    required this.createdAt,
    required this.updatedAt,
    this.sourcePublishedId,
    this.sourceSha256,
    this.importedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    if (!nullToAbsent || requestId != null) {
      map['request_id'] = Variable<String>(requestId);
    }
    if (!nullToAbsent || cameraId != null) {
      map['camera_id'] = Variable<String>(cameraId);
    }
    map['requested_at'] = Variable<DateTime>(requestedAt);
    if (!nullToAbsent || cameraTime != null) {
      map['camera_time'] = Variable<DateTime>(cameraTime);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['file_path'] = Variable<String>(filePath);
    map['size_bytes'] = Variable<int>(sizeBytes);
    if (!nullToAbsent || sha256 != null) {
      map['sha256'] = Variable<String>(sha256);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || trimStartMs != null) {
      map['trim_start_ms'] = Variable<int>(trimStartMs);
    }
    if (!nullToAbsent || trimEndMs != null) {
      map['trim_end_ms'] = Variable<int>(trimEndMs);
    }
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    if (!nullToAbsent || authorRole != null) {
      map['author_role'] = Variable<String>(
        $ClipsTable.$converterauthorRolen.toSql(authorRole),
      );
    }
    if (!nullToAbsent || authorDeviceId != null) {
      map['author_device_id'] = Variable<String>(authorDeviceId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || sourcePublishedId != null) {
      map['source_published_id'] = Variable<String>(sourcePublishedId);
    }
    if (!nullToAbsent || sourceSha256 != null) {
      map['source_sha256'] = Variable<String>(sourceSha256);
    }
    if (!nullToAbsent || importedAt != null) {
      map['imported_at'] = Variable<DateTime>(importedAt);
    }
    return map;
  }

  ClipsCompanion toCompanion(bool nullToAbsent) {
    return ClipsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      requestId: requestId == null && nullToAbsent
          ? const Value.absent()
          : Value(requestId),
      cameraId: cameraId == null && nullToAbsent
          ? const Value.absent()
          : Value(cameraId),
      requestedAt: Value(requestedAt),
      cameraTime: cameraTime == null && nullToAbsent
          ? const Value.absent()
          : Value(cameraTime),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      filePath: Value(filePath),
      sizeBytes: Value(sizeBytes),
      sha256: sha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(sha256),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      trimStartMs: trimStartMs == null && nullToAbsent
          ? const Value.absent()
          : Value(trimStartMs),
      trimEndMs: trimEndMs == null && nullToAbsent
          ? const Value.absent()
          : Value(trimEndMs),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      authorRole: authorRole == null && nullToAbsent
          ? const Value.absent()
          : Value(authorRole),
      authorDeviceId: authorDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(authorDeviceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      sourcePublishedId: sourcePublishedId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourcePublishedId),
      sourceSha256: sourceSha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceSha256),
      importedAt: importedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(importedAt),
    );
  }

  factory ClipRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClipRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      requestId: serializer.fromJson<String?>(json['requestId']),
      cameraId: serializer.fromJson<String?>(json['cameraId']),
      requestedAt: serializer.fromJson<DateTime>(json['requestedAt']),
      cameraTime: serializer.fromJson<DateTime?>(json['cameraTime']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      filePath: serializer.fromJson<String>(json['filePath']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      sha256: serializer.fromJson<String?>(json['sha256']),
      title: serializer.fromJson<String?>(json['title']),
      notes: serializer.fromJson<String?>(json['notes']),
      trimStartMs: serializer.fromJson<int?>(json['trimStartMs']),
      trimEndMs: serializer.fromJson<int?>(json['trimEndMs']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      authorRole: $ClipsTable.$converterauthorRolen.fromJson(
        serializer.fromJson<String?>(json['authorRole']),
      ),
      authorDeviceId: serializer.fromJson<String?>(json['authorDeviceId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      sourcePublishedId: serializer.fromJson<String?>(
        json['sourcePublishedId'],
      ),
      sourceSha256: serializer.fromJson<String?>(json['sourceSha256']),
      importedAt: serializer.fromJson<DateTime?>(json['importedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'requestId': serializer.toJson<String?>(requestId),
      'cameraId': serializer.toJson<String?>(cameraId),
      'requestedAt': serializer.toJson<DateTime>(requestedAt),
      'cameraTime': serializer.toJson<DateTime?>(cameraTime),
      'durationMs': serializer.toJson<int?>(durationMs),
      'filePath': serializer.toJson<String>(filePath),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'sha256': serializer.toJson<String?>(sha256),
      'title': serializer.toJson<String?>(title),
      'notes': serializer.toJson<String?>(notes),
      'trimStartMs': serializer.toJson<int?>(trimStartMs),
      'trimEndMs': serializer.toJson<int?>(trimEndMs),
      'authorName': serializer.toJson<String?>(authorName),
      'authorRole': serializer.toJson<String?>(
        $ClipsTable.$converterauthorRolen.toJson(authorRole),
      ),
      'authorDeviceId': serializer.toJson<String?>(authorDeviceId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'sourcePublishedId': serializer.toJson<String?>(sourcePublishedId),
      'sourceSha256': serializer.toJson<String?>(sourceSha256),
      'importedAt': serializer.toJson<DateTime?>(importedAt),
    };
  }

  ClipRow copyWith({
    String? id,
    String? sessionId,
    Value<String?> requestId = const Value.absent(),
    Value<String?> cameraId = const Value.absent(),
    DateTime? requestedAt,
    Value<DateTime?> cameraTime = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    String? filePath,
    int? sizeBytes,
    Value<String?> sha256 = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<int?> trimStartMs = const Value.absent(),
    Value<int?> trimEndMs = const Value.absent(),
    Value<String?> authorName = const Value.absent(),
    Value<ClubRole?> authorRole = const Value.absent(),
    Value<String?> authorDeviceId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> sourcePublishedId = const Value.absent(),
    Value<String?> sourceSha256 = const Value.absent(),
    Value<DateTime?> importedAt = const Value.absent(),
  }) => ClipRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    requestId: requestId.present ? requestId.value : this.requestId,
    cameraId: cameraId.present ? cameraId.value : this.cameraId,
    requestedAt: requestedAt ?? this.requestedAt,
    cameraTime: cameraTime.present ? cameraTime.value : this.cameraTime,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    filePath: filePath ?? this.filePath,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    sha256: sha256.present ? sha256.value : this.sha256,
    title: title.present ? title.value : this.title,
    notes: notes.present ? notes.value : this.notes,
    trimStartMs: trimStartMs.present ? trimStartMs.value : this.trimStartMs,
    trimEndMs: trimEndMs.present ? trimEndMs.value : this.trimEndMs,
    authorName: authorName.present ? authorName.value : this.authorName,
    authorRole: authorRole.present ? authorRole.value : this.authorRole,
    authorDeviceId: authorDeviceId.present
        ? authorDeviceId.value
        : this.authorDeviceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    sourcePublishedId: sourcePublishedId.present
        ? sourcePublishedId.value
        : this.sourcePublishedId,
    sourceSha256: sourceSha256.present ? sourceSha256.value : this.sourceSha256,
    importedAt: importedAt.present ? importedAt.value : this.importedAt,
  );
  ClipRow copyWithCompanion(ClipsCompanion data) {
    return ClipRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      requestId: data.requestId.present ? data.requestId.value : this.requestId,
      cameraId: data.cameraId.present ? data.cameraId.value : this.cameraId,
      requestedAt: data.requestedAt.present
          ? data.requestedAt.value
          : this.requestedAt,
      cameraTime: data.cameraTime.present
          ? data.cameraTime.value
          : this.cameraTime,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      title: data.title.present ? data.title.value : this.title,
      notes: data.notes.present ? data.notes.value : this.notes,
      trimStartMs: data.trimStartMs.present
          ? data.trimStartMs.value
          : this.trimStartMs,
      trimEndMs: data.trimEndMs.present ? data.trimEndMs.value : this.trimEndMs,
      authorName: data.authorName.present
          ? data.authorName.value
          : this.authorName,
      authorRole: data.authorRole.present
          ? data.authorRole.value
          : this.authorRole,
      authorDeviceId: data.authorDeviceId.present
          ? data.authorDeviceId.value
          : this.authorDeviceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      sourcePublishedId: data.sourcePublishedId.present
          ? data.sourcePublishedId.value
          : this.sourcePublishedId,
      sourceSha256: data.sourceSha256.present
          ? data.sourceSha256.value
          : this.sourceSha256,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClipRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('requestId: $requestId, ')
          ..write('cameraId: $cameraId, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('cameraTime: $cameraTime, ')
          ..write('durationMs: $durationMs, ')
          ..write('filePath: $filePath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('sha256: $sha256, ')
          ..write('title: $title, ')
          ..write('notes: $notes, ')
          ..write('trimStartMs: $trimStartMs, ')
          ..write('trimEndMs: $trimEndMs, ')
          ..write('authorName: $authorName, ')
          ..write('authorRole: $authorRole, ')
          ..write('authorDeviceId: $authorDeviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sourcePublishedId: $sourcePublishedId, ')
          ..write('sourceSha256: $sourceSha256, ')
          ..write('importedAt: $importedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sessionId,
    requestId,
    cameraId,
    requestedAt,
    cameraTime,
    durationMs,
    filePath,
    sizeBytes,
    sha256,
    title,
    notes,
    trimStartMs,
    trimEndMs,
    authorName,
    authorRole,
    authorDeviceId,
    createdAt,
    updatedAt,
    sourcePublishedId,
    sourceSha256,
    importedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClipRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.requestId == this.requestId &&
          other.cameraId == this.cameraId &&
          other.requestedAt == this.requestedAt &&
          other.cameraTime == this.cameraTime &&
          other.durationMs == this.durationMs &&
          other.filePath == this.filePath &&
          other.sizeBytes == this.sizeBytes &&
          other.sha256 == this.sha256 &&
          other.title == this.title &&
          other.notes == this.notes &&
          other.trimStartMs == this.trimStartMs &&
          other.trimEndMs == this.trimEndMs &&
          other.authorName == this.authorName &&
          other.authorRole == this.authorRole &&
          other.authorDeviceId == this.authorDeviceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.sourcePublishedId == this.sourcePublishedId &&
          other.sourceSha256 == this.sourceSha256 &&
          other.importedAt == this.importedAt);
}

class ClipsCompanion extends UpdateCompanion<ClipRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String?> requestId;
  final Value<String?> cameraId;
  final Value<DateTime> requestedAt;
  final Value<DateTime?> cameraTime;
  final Value<int?> durationMs;
  final Value<String> filePath;
  final Value<int> sizeBytes;
  final Value<String?> sha256;
  final Value<String?> title;
  final Value<String?> notes;
  final Value<int?> trimStartMs;
  final Value<int?> trimEndMs;
  final Value<String?> authorName;
  final Value<ClubRole?> authorRole;
  final Value<String?> authorDeviceId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> sourcePublishedId;
  final Value<String?> sourceSha256;
  final Value<DateTime?> importedAt;
  final Value<int> rowid;
  const ClipsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.requestId = const Value.absent(),
    this.cameraId = const Value.absent(),
    this.requestedAt = const Value.absent(),
    this.cameraTime = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.filePath = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.title = const Value.absent(),
    this.notes = const Value.absent(),
    this.trimStartMs = const Value.absent(),
    this.trimEndMs = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.authorDeviceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.sourcePublishedId = const Value.absent(),
    this.sourceSha256 = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClipsCompanion.insert({
    required String id,
    required String sessionId,
    this.requestId = const Value.absent(),
    this.cameraId = const Value.absent(),
    required DateTime requestedAt,
    this.cameraTime = const Value.absent(),
    this.durationMs = const Value.absent(),
    required String filePath,
    required int sizeBytes,
    this.sha256 = const Value.absent(),
    this.title = const Value.absent(),
    this.notes = const Value.absent(),
    this.trimStartMs = const Value.absent(),
    this.trimEndMs = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.authorDeviceId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.sourcePublishedId = const Value.absent(),
    this.sourceSha256 = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       requestedAt = Value(requestedAt),
       filePath = Value(filePath),
       sizeBytes = Value(sizeBytes),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ClipRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? requestId,
    Expression<String>? cameraId,
    Expression<DateTime>? requestedAt,
    Expression<DateTime>? cameraTime,
    Expression<int>? durationMs,
    Expression<String>? filePath,
    Expression<int>? sizeBytes,
    Expression<String>? sha256,
    Expression<String>? title,
    Expression<String>? notes,
    Expression<int>? trimStartMs,
    Expression<int>? trimEndMs,
    Expression<String>? authorName,
    Expression<String>? authorRole,
    Expression<String>? authorDeviceId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? sourcePublishedId,
    Expression<String>? sourceSha256,
    Expression<DateTime>? importedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (requestId != null) 'request_id': requestId,
      if (cameraId != null) 'camera_id': cameraId,
      if (requestedAt != null) 'requested_at': requestedAt,
      if (cameraTime != null) 'camera_time': cameraTime,
      if (durationMs != null) 'duration_ms': durationMs,
      if (filePath != null) 'file_path': filePath,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (sha256 != null) 'sha256': sha256,
      if (title != null) 'title': title,
      if (notes != null) 'notes': notes,
      if (trimStartMs != null) 'trim_start_ms': trimStartMs,
      if (trimEndMs != null) 'trim_end_ms': trimEndMs,
      if (authorName != null) 'author_name': authorName,
      if (authorRole != null) 'author_role': authorRole,
      if (authorDeviceId != null) 'author_device_id': authorDeviceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (sourcePublishedId != null) 'source_published_id': sourcePublishedId,
      if (sourceSha256 != null) 'source_sha256': sourceSha256,
      if (importedAt != null) 'imported_at': importedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClipsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String?>? requestId,
    Value<String?>? cameraId,
    Value<DateTime>? requestedAt,
    Value<DateTime?>? cameraTime,
    Value<int?>? durationMs,
    Value<String>? filePath,
    Value<int>? sizeBytes,
    Value<String?>? sha256,
    Value<String?>? title,
    Value<String?>? notes,
    Value<int?>? trimStartMs,
    Value<int?>? trimEndMs,
    Value<String?>? authorName,
    Value<ClubRole?>? authorRole,
    Value<String?>? authorDeviceId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? sourcePublishedId,
    Value<String?>? sourceSha256,
    Value<DateTime?>? importedAt,
    Value<int>? rowid,
  }) {
    return ClipsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      requestId: requestId ?? this.requestId,
      cameraId: cameraId ?? this.cameraId,
      requestedAt: requestedAt ?? this.requestedAt,
      cameraTime: cameraTime ?? this.cameraTime,
      durationMs: durationMs ?? this.durationMs,
      filePath: filePath ?? this.filePath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      sha256: sha256 ?? this.sha256,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      trimStartMs: trimStartMs ?? this.trimStartMs,
      trimEndMs: trimEndMs ?? this.trimEndMs,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      authorDeviceId: authorDeviceId ?? this.authorDeviceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sourcePublishedId: sourcePublishedId ?? this.sourcePublishedId,
      sourceSha256: sourceSha256 ?? this.sourceSha256,
      importedAt: importedAt ?? this.importedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (requestId.present) {
      map['request_id'] = Variable<String>(requestId.value);
    }
    if (cameraId.present) {
      map['camera_id'] = Variable<String>(cameraId.value);
    }
    if (requestedAt.present) {
      map['requested_at'] = Variable<DateTime>(requestedAt.value);
    }
    if (cameraTime.present) {
      map['camera_time'] = Variable<DateTime>(cameraTime.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (trimStartMs.present) {
      map['trim_start_ms'] = Variable<int>(trimStartMs.value);
    }
    if (trimEndMs.present) {
      map['trim_end_ms'] = Variable<int>(trimEndMs.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (authorRole.present) {
      map['author_role'] = Variable<String>(
        $ClipsTable.$converterauthorRolen.toSql(authorRole.value),
      );
    }
    if (authorDeviceId.present) {
      map['author_device_id'] = Variable<String>(authorDeviceId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (sourcePublishedId.present) {
      map['source_published_id'] = Variable<String>(sourcePublishedId.value);
    }
    if (sourceSha256.present) {
      map['source_sha256'] = Variable<String>(sourceSha256.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClipsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('requestId: $requestId, ')
          ..write('cameraId: $cameraId, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('cameraTime: $cameraTime, ')
          ..write('durationMs: $durationMs, ')
          ..write('filePath: $filePath, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('sha256: $sha256, ')
          ..write('title: $title, ')
          ..write('notes: $notes, ')
          ..write('trimStartMs: $trimStartMs, ')
          ..write('trimEndMs: $trimEndMs, ')
          ..write('authorName: $authorName, ')
          ..write('authorRole: $authorRole, ')
          ..write('authorDeviceId: $authorDeviceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sourcePublishedId: $sourcePublishedId, ')
          ..write('sourceSha256: $sourceSha256, ')
          ..write('importedAt: $importedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClipTagsTable extends ClipTags
    with TableInfo<$ClipTagsTable, ClipTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClipTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clipIdMeta = const VerificationMeta('clipId');
  @override
  late final GeneratedColumn<String> clipId = GeneratedColumn<String>(
    'clip_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES clips (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorNameMeta = const VerificationMeta(
    'authorName',
  );
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
    'author_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClubRole?, String> authorRole =
      GeneratedColumn<String>(
        'author_role',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ClubRole?>($ClipTagsTable.$converterauthorRolen);
  static const VerificationMeta _authorDeviceIdMeta = const VerificationMeta(
    'authorDeviceId',
  );
  @override
  late final GeneratedColumn<String> authorDeviceId = GeneratedColumn<String>(
    'author_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hostSeqMeta = const VerificationMeta(
    'hostSeq',
  );
  @override
  late final GeneratedColumn<int> hostSeq = GeneratedColumn<int>(
    'host_seq',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clipId,
    tagId,
    authorName,
    authorRole,
    authorDeviceId,
    eventId,
    hostSeq,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clip_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClipTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('clip_id')) {
      context.handle(
        _clipIdMeta,
        clipId.isAcceptableOrUnknown(data['clip_id']!, _clipIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clipIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    if (data.containsKey('author_name')) {
      context.handle(
        _authorNameMeta,
        authorName.isAcceptableOrUnknown(data['author_name']!, _authorNameMeta),
      );
    }
    if (data.containsKey('author_device_id')) {
      context.handle(
        _authorDeviceIdMeta,
        authorDeviceId.isAcceptableOrUnknown(
          data['author_device_id']!,
          _authorDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    }
    if (data.containsKey('host_seq')) {
      context.handle(
        _hostSeqMeta,
        hostSeq.isAcceptableOrUnknown(data['host_seq']!, _hostSeqMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clipId, tagId};
  @override
  ClipTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClipTagRow(
      clipId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clip_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
      authorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_name'],
      ),
      authorRole: $ClipTagsTable.$converterauthorRolen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}author_role'],
        ),
      ),
      authorDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_device_id'],
      ),
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      ),
      hostSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}host_seq'],
      ),
    );
  }

  @override
  $ClipTagsTable createAlias(String alias) {
    return $ClipTagsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ClubRole, String, String> $converterauthorRole =
      const EnumNameConverter<ClubRole>(ClubRole.values);
  static JsonTypeConverter2<ClubRole?, String?, String?> $converterauthorRolen =
      JsonTypeConverter2.asNullable($converterauthorRole);
}

class ClipTagRow extends DataClass implements Insertable<ClipTagRow> {
  final String clipId;
  final String tagId;

  /// Who applied the tag (multi-tagger flows fill these; null for tags written on this device alone).
  final String? authorName;
  final ClubRole? authorRole;
  final String? authorDeviceId;

  /// Id of the tagging event and its order on the host, to merge taggers (unique when not null).
  final String? eventId;
  final int? hostSeq;
  const ClipTagRow({
    required this.clipId,
    required this.tagId,
    this.authorName,
    this.authorRole,
    this.authorDeviceId,
    this.eventId,
    this.hostSeq,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['clip_id'] = Variable<String>(clipId);
    map['tag_id'] = Variable<String>(tagId);
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    if (!nullToAbsent || authorRole != null) {
      map['author_role'] = Variable<String>(
        $ClipTagsTable.$converterauthorRolen.toSql(authorRole),
      );
    }
    if (!nullToAbsent || authorDeviceId != null) {
      map['author_device_id'] = Variable<String>(authorDeviceId);
    }
    if (!nullToAbsent || eventId != null) {
      map['event_id'] = Variable<String>(eventId);
    }
    if (!nullToAbsent || hostSeq != null) {
      map['host_seq'] = Variable<int>(hostSeq);
    }
    return map;
  }

  ClipTagsCompanion toCompanion(bool nullToAbsent) {
    return ClipTagsCompanion(
      clipId: Value(clipId),
      tagId: Value(tagId),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      authorRole: authorRole == null && nullToAbsent
          ? const Value.absent()
          : Value(authorRole),
      authorDeviceId: authorDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(authorDeviceId),
      eventId: eventId == null && nullToAbsent
          ? const Value.absent()
          : Value(eventId),
      hostSeq: hostSeq == null && nullToAbsent
          ? const Value.absent()
          : Value(hostSeq),
    );
  }

  factory ClipTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClipTagRow(
      clipId: serializer.fromJson<String>(json['clipId']),
      tagId: serializer.fromJson<String>(json['tagId']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      authorRole: $ClipTagsTable.$converterauthorRolen.fromJson(
        serializer.fromJson<String?>(json['authorRole']),
      ),
      authorDeviceId: serializer.fromJson<String?>(json['authorDeviceId']),
      eventId: serializer.fromJson<String?>(json['eventId']),
      hostSeq: serializer.fromJson<int?>(json['hostSeq']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clipId': serializer.toJson<String>(clipId),
      'tagId': serializer.toJson<String>(tagId),
      'authorName': serializer.toJson<String?>(authorName),
      'authorRole': serializer.toJson<String?>(
        $ClipTagsTable.$converterauthorRolen.toJson(authorRole),
      ),
      'authorDeviceId': serializer.toJson<String?>(authorDeviceId),
      'eventId': serializer.toJson<String?>(eventId),
      'hostSeq': serializer.toJson<int?>(hostSeq),
    };
  }

  ClipTagRow copyWith({
    String? clipId,
    String? tagId,
    Value<String?> authorName = const Value.absent(),
    Value<ClubRole?> authorRole = const Value.absent(),
    Value<String?> authorDeviceId = const Value.absent(),
    Value<String?> eventId = const Value.absent(),
    Value<int?> hostSeq = const Value.absent(),
  }) => ClipTagRow(
    clipId: clipId ?? this.clipId,
    tagId: tagId ?? this.tagId,
    authorName: authorName.present ? authorName.value : this.authorName,
    authorRole: authorRole.present ? authorRole.value : this.authorRole,
    authorDeviceId: authorDeviceId.present
        ? authorDeviceId.value
        : this.authorDeviceId,
    eventId: eventId.present ? eventId.value : this.eventId,
    hostSeq: hostSeq.present ? hostSeq.value : this.hostSeq,
  );
  ClipTagRow copyWithCompanion(ClipTagsCompanion data) {
    return ClipTagRow(
      clipId: data.clipId.present ? data.clipId.value : this.clipId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
      authorName: data.authorName.present
          ? data.authorName.value
          : this.authorName,
      authorRole: data.authorRole.present
          ? data.authorRole.value
          : this.authorRole,
      authorDeviceId: data.authorDeviceId.present
          ? data.authorDeviceId.value
          : this.authorDeviceId,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      hostSeq: data.hostSeq.present ? data.hostSeq.value : this.hostSeq,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClipTagRow(')
          ..write('clipId: $clipId, ')
          ..write('tagId: $tagId, ')
          ..write('authorName: $authorName, ')
          ..write('authorRole: $authorRole, ')
          ..write('authorDeviceId: $authorDeviceId, ')
          ..write('eventId: $eventId, ')
          ..write('hostSeq: $hostSeq')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clipId,
    tagId,
    authorName,
    authorRole,
    authorDeviceId,
    eventId,
    hostSeq,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClipTagRow &&
          other.clipId == this.clipId &&
          other.tagId == this.tagId &&
          other.authorName == this.authorName &&
          other.authorRole == this.authorRole &&
          other.authorDeviceId == this.authorDeviceId &&
          other.eventId == this.eventId &&
          other.hostSeq == this.hostSeq);
}

class ClipTagsCompanion extends UpdateCompanion<ClipTagRow> {
  final Value<String> clipId;
  final Value<String> tagId;
  final Value<String?> authorName;
  final Value<ClubRole?> authorRole;
  final Value<String?> authorDeviceId;
  final Value<String?> eventId;
  final Value<int?> hostSeq;
  final Value<int> rowid;
  const ClipTagsCompanion({
    this.clipId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.authorDeviceId = const Value.absent(),
    this.eventId = const Value.absent(),
    this.hostSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClipTagsCompanion.insert({
    required String clipId,
    required String tagId,
    this.authorName = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.authorDeviceId = const Value.absent(),
    this.eventId = const Value.absent(),
    this.hostSeq = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clipId = Value(clipId),
       tagId = Value(tagId);
  static Insertable<ClipTagRow> custom({
    Expression<String>? clipId,
    Expression<String>? tagId,
    Expression<String>? authorName,
    Expression<String>? authorRole,
    Expression<String>? authorDeviceId,
    Expression<String>? eventId,
    Expression<int>? hostSeq,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clipId != null) 'clip_id': clipId,
      if (tagId != null) 'tag_id': tagId,
      if (authorName != null) 'author_name': authorName,
      if (authorRole != null) 'author_role': authorRole,
      if (authorDeviceId != null) 'author_device_id': authorDeviceId,
      if (eventId != null) 'event_id': eventId,
      if (hostSeq != null) 'host_seq': hostSeq,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClipTagsCompanion copyWith({
    Value<String>? clipId,
    Value<String>? tagId,
    Value<String?>? authorName,
    Value<ClubRole?>? authorRole,
    Value<String?>? authorDeviceId,
    Value<String?>? eventId,
    Value<int?>? hostSeq,
    Value<int>? rowid,
  }) {
    return ClipTagsCompanion(
      clipId: clipId ?? this.clipId,
      tagId: tagId ?? this.tagId,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      authorDeviceId: authorDeviceId ?? this.authorDeviceId,
      eventId: eventId ?? this.eventId,
      hostSeq: hostSeq ?? this.hostSeq,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clipId.present) {
      map['clip_id'] = Variable<String>(clipId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (authorRole.present) {
      map['author_role'] = Variable<String>(
        $ClipTagsTable.$converterauthorRolen.toSql(authorRole.value),
      );
    }
    if (authorDeviceId.present) {
      map['author_device_id'] = Variable<String>(authorDeviceId.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (hostSeq.present) {
      map['host_seq'] = Variable<int>(hostSeq.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClipTagsCompanion(')
          ..write('clipId: $clipId, ')
          ..write('tagId: $tagId, ')
          ..write('authorName: $authorName, ')
          ..write('authorRole: $authorRole, ')
          ..write('authorDeviceId: $authorDeviceId, ')
          ..write('eventId: $eventId, ')
          ..write('hostSeq: $hostSeq, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ClubsTable extends Clubs with TableInfo<$ClubsTable, ClubRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClubsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publicFolderIdMeta = const VerificationMeta(
    'publicFolderId',
  );
  @override
  late final GeneratedColumn<String> publicFolderId = GeneratedColumn<String>(
    'public_folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publicFolderNameMeta = const VerificationMeta(
    'publicFolderName',
  );
  @override
  late final GeneratedColumn<String> publicFolderName = GeneratedColumn<String>(
    'public_folder_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    createdAt,
    publicFolderId,
    publicFolderName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clubs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClubRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('public_folder_id')) {
      context.handle(
        _publicFolderIdMeta,
        publicFolderId.isAcceptableOrUnknown(
          data['public_folder_id']!,
          _publicFolderIdMeta,
        ),
      );
    }
    if (data.containsKey('public_folder_name')) {
      context.handle(
        _publicFolderNameMeta,
        publicFolderName.isAcceptableOrUnknown(
          data['public_folder_name']!,
          _publicFolderNameMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClubRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClubRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      publicFolderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_folder_id'],
      ),
      publicFolderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_folder_name'],
      ),
    );
  }

  @override
  $ClubsTable createAlias(String alias) {
    return $ClubsTable(attachedDatabase, alias);
  }
}

class ClubRow extends DataClass implements Insertable<ClubRow> {
  final String id;
  final String name;
  final DateTime createdAt;

  /// The shared Google Drive folder of the club's public library (null: not linked on this device).
  final String? publicFolderId;
  final String? publicFolderName;
  const ClubRow({
    required this.id,
    required this.name,
    required this.createdAt,
    this.publicFolderId,
    this.publicFolderName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || publicFolderId != null) {
      map['public_folder_id'] = Variable<String>(publicFolderId);
    }
    if (!nullToAbsent || publicFolderName != null) {
      map['public_folder_name'] = Variable<String>(publicFolderName);
    }
    return map;
  }

  ClubsCompanion toCompanion(bool nullToAbsent) {
    return ClubsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      publicFolderId: publicFolderId == null && nullToAbsent
          ? const Value.absent()
          : Value(publicFolderId),
      publicFolderName: publicFolderName == null && nullToAbsent
          ? const Value.absent()
          : Value(publicFolderName),
    );
  }

  factory ClubRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ClubRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      publicFolderId: serializer.fromJson<String?>(json['publicFolderId']),
      publicFolderName: serializer.fromJson<String?>(json['publicFolderName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'publicFolderId': serializer.toJson<String?>(publicFolderId),
      'publicFolderName': serializer.toJson<String?>(publicFolderName),
    };
  }

  ClubRow copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    Value<String?> publicFolderId = const Value.absent(),
    Value<String?> publicFolderName = const Value.absent(),
  }) => ClubRow(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    publicFolderId: publicFolderId.present
        ? publicFolderId.value
        : this.publicFolderId,
    publicFolderName: publicFolderName.present
        ? publicFolderName.value
        : this.publicFolderName,
  );
  ClubRow copyWithCompanion(ClubsCompanion data) {
    return ClubRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      publicFolderId: data.publicFolderId.present
          ? data.publicFolderId.value
          : this.publicFolderId,
      publicFolderName: data.publicFolderName.present
          ? data.publicFolderName.value
          : this.publicFolderName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ClubRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('publicFolderId: $publicFolderId, ')
          ..write('publicFolderName: $publicFolderName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, createdAt, publicFolderId, publicFolderName);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ClubRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.publicFolderId == this.publicFolderId &&
          other.publicFolderName == this.publicFolderName);
}

class ClubsCompanion extends UpdateCompanion<ClubRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<String?> publicFolderId;
  final Value<String?> publicFolderName;
  final Value<int> rowid;
  const ClubsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.publicFolderId = const Value.absent(),
    this.publicFolderName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ClubsCompanion.insert({
    required String id,
    required String name,
    required DateTime createdAt,
    this.publicFolderId = const Value.absent(),
    this.publicFolderName = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<ClubRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<String>? publicFolderId,
    Expression<String>? publicFolderName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (publicFolderId != null) 'public_folder_id': publicFolderId,
      if (publicFolderName != null) 'public_folder_name': publicFolderName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ClubsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<String?>? publicFolderId,
    Value<String?>? publicFolderName,
    Value<int>? rowid,
  }) {
    return ClubsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      publicFolderId: publicFolderId ?? this.publicFolderId,
      publicFolderName: publicFolderName ?? this.publicFolderName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (publicFolderId.present) {
      map['public_folder_id'] = Variable<String>(publicFolderId.value);
    }
    if (publicFolderName.present) {
      map['public_folder_name'] = Variable<String>(publicFolderName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClubsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('publicFolderId: $publicFolderId, ')
          ..write('publicFolderName: $publicFolderName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CoachProfilesTable extends CoachProfiles
    with TableInfo<$CoachProfilesTable, CoachProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoachProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _analystIdMeta = const VerificationMeta(
    'analystId',
  );
  @override
  late final GeneratedColumn<String> analystId = GeneratedColumn<String>(
    'analyst_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clubId,
    fullName,
    analystId,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'coach_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoachProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clubIdMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('analyst_id')) {
      context.handle(
        _analystIdMeta,
        analystId.isAcceptableOrUnknown(data['analyst_id']!, _analystIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CoachProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoachProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      analystId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}analyst_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CoachProfilesTable createAlias(String alias) {
    return $CoachProfilesTable(attachedDatabase, alias);
  }
}

class CoachProfileRow extends DataClass implements Insertable<CoachProfileRow> {
  final String id;
  final String clubId;
  final String fullName;
  final String? analystId;
  final DateTime createdAt;
  const CoachProfileRow({
    required this.id,
    required this.clubId,
    required this.fullName,
    this.analystId,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['club_id'] = Variable<String>(clubId);
    map['full_name'] = Variable<String>(fullName);
    if (!nullToAbsent || analystId != null) {
      map['analyst_id'] = Variable<String>(analystId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CoachProfilesCompanion toCompanion(bool nullToAbsent) {
    return CoachProfilesCompanion(
      id: Value(id),
      clubId: Value(clubId),
      fullName: Value(fullName),
      analystId: analystId == null && nullToAbsent
          ? const Value.absent()
          : Value(analystId),
      createdAt: Value(createdAt),
    );
  }

  factory CoachProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoachProfileRow(
      id: serializer.fromJson<String>(json['id']),
      clubId: serializer.fromJson<String>(json['clubId']),
      fullName: serializer.fromJson<String>(json['fullName']),
      analystId: serializer.fromJson<String?>(json['analystId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'clubId': serializer.toJson<String>(clubId),
      'fullName': serializer.toJson<String>(fullName),
      'analystId': serializer.toJson<String?>(analystId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CoachProfileRow copyWith({
    String? id,
    String? clubId,
    String? fullName,
    Value<String?> analystId = const Value.absent(),
    DateTime? createdAt,
  }) => CoachProfileRow(
    id: id ?? this.id,
    clubId: clubId ?? this.clubId,
    fullName: fullName ?? this.fullName,
    analystId: analystId.present ? analystId.value : this.analystId,
    createdAt: createdAt ?? this.createdAt,
  );
  CoachProfileRow copyWithCompanion(CoachProfilesCompanion data) {
    return CoachProfileRow(
      id: data.id.present ? data.id.value : this.id,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      analystId: data.analystId.present ? data.analystId.value : this.analystId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoachProfileRow(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('fullName: $fullName, ')
          ..write('analystId: $analystId, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, clubId, fullName, analystId, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoachProfileRow &&
          other.id == this.id &&
          other.clubId == this.clubId &&
          other.fullName == this.fullName &&
          other.analystId == this.analystId &&
          other.createdAt == this.createdAt);
}

class CoachProfilesCompanion extends UpdateCompanion<CoachProfileRow> {
  final Value<String> id;
  final Value<String> clubId;
  final Value<String> fullName;
  final Value<String?> analystId;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const CoachProfilesCompanion({
    this.id = const Value.absent(),
    this.clubId = const Value.absent(),
    this.fullName = const Value.absent(),
    this.analystId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CoachProfilesCompanion.insert({
    required String id,
    required String clubId,
    required String fullName,
    this.analystId = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       clubId = Value(clubId),
       fullName = Value(fullName),
       createdAt = Value(createdAt);
  static Insertable<CoachProfileRow> custom({
    Expression<String>? id,
    Expression<String>? clubId,
    Expression<String>? fullName,
    Expression<String>? analystId,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clubId != null) 'club_id': clubId,
      if (fullName != null) 'full_name': fullName,
      if (analystId != null) 'analyst_id': analystId,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CoachProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? clubId,
    Value<String>? fullName,
    Value<String?>? analystId,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return CoachProfilesCompanion(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      fullName: fullName ?? this.fullName,
      analystId: analystId ?? this.analystId,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (analystId.present) {
      map['analyst_id'] = Variable<String>(analystId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoachProfilesCompanion(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('fullName: $fullName, ')
          ..write('analystId: $analystId, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TeamAssignmentsTable extends TeamAssignments
    with TableInfo<$TeamAssignmentsTable, TeamAssignmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TeamAssignmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coachIdMeta = const VerificationMeta(
    'coachId',
  );
  @override
  late final GeneratedColumn<String> coachId = GeneratedColumn<String>(
    'coach_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
    'team_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClubRole, String> role =
      GeneratedColumn<String>(
        'role',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ClubRole>($TeamAssignmentsTable.$converterrole);
  @override
  List<GeneratedColumn> get $columns => [id, clubId, coachId, teamId, role];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'team_assignments';
  @override
  VerificationContext validateIntegrity(
    Insertable<TeamAssignmentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clubIdMeta);
    }
    if (data.containsKey('coach_id')) {
      context.handle(
        _coachIdMeta,
        coachId.isAcceptableOrUnknown(data['coach_id']!, _coachIdMeta),
      );
    } else if (isInserting) {
      context.missing(_coachIdMeta);
    }
    if (data.containsKey('team_id')) {
      context.handle(
        _teamIdMeta,
        teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {coachId, teamId, role},
  ];
  @override
  TeamAssignmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TeamAssignmentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      )!,
      coachId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}coach_id'],
      )!,
      teamId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team_id'],
      ),
      role: $TeamAssignmentsTable.$converterrole.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}role'],
        )!,
      ),
    );
  }

  @override
  $TeamAssignmentsTable createAlias(String alias) {
    return $TeamAssignmentsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ClubRole, String, String> $converterrole =
      const EnumNameConverter<ClubRole>(ClubRole.values);
}

class TeamAssignmentRow extends DataClass
    implements Insertable<TeamAssignmentRow> {
  final String id;
  final String clubId;
  final String coachId;
  final String? teamId;
  final ClubRole role;
  const TeamAssignmentRow({
    required this.id,
    required this.clubId,
    required this.coachId,
    this.teamId,
    required this.role,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['club_id'] = Variable<String>(clubId);
    map['coach_id'] = Variable<String>(coachId);
    if (!nullToAbsent || teamId != null) {
      map['team_id'] = Variable<String>(teamId);
    }
    {
      map['role'] = Variable<String>(
        $TeamAssignmentsTable.$converterrole.toSql(role),
      );
    }
    return map;
  }

  TeamAssignmentsCompanion toCompanion(bool nullToAbsent) {
    return TeamAssignmentsCompanion(
      id: Value(id),
      clubId: Value(clubId),
      coachId: Value(coachId),
      teamId: teamId == null && nullToAbsent
          ? const Value.absent()
          : Value(teamId),
      role: Value(role),
    );
  }

  factory TeamAssignmentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TeamAssignmentRow(
      id: serializer.fromJson<String>(json['id']),
      clubId: serializer.fromJson<String>(json['clubId']),
      coachId: serializer.fromJson<String>(json['coachId']),
      teamId: serializer.fromJson<String?>(json['teamId']),
      role: $TeamAssignmentsTable.$converterrole.fromJson(
        serializer.fromJson<String>(json['role']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'clubId': serializer.toJson<String>(clubId),
      'coachId': serializer.toJson<String>(coachId),
      'teamId': serializer.toJson<String?>(teamId),
      'role': serializer.toJson<String>(
        $TeamAssignmentsTable.$converterrole.toJson(role),
      ),
    };
  }

  TeamAssignmentRow copyWith({
    String? id,
    String? clubId,
    String? coachId,
    Value<String?> teamId = const Value.absent(),
    ClubRole? role,
  }) => TeamAssignmentRow(
    id: id ?? this.id,
    clubId: clubId ?? this.clubId,
    coachId: coachId ?? this.coachId,
    teamId: teamId.present ? teamId.value : this.teamId,
    role: role ?? this.role,
  );
  TeamAssignmentRow copyWithCompanion(TeamAssignmentsCompanion data) {
    return TeamAssignmentRow(
      id: data.id.present ? data.id.value : this.id,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      coachId: data.coachId.present ? data.coachId.value : this.coachId,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      role: data.role.present ? data.role.value : this.role,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TeamAssignmentRow(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('coachId: $coachId, ')
          ..write('teamId: $teamId, ')
          ..write('role: $role')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, clubId, coachId, teamId, role);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TeamAssignmentRow &&
          other.id == this.id &&
          other.clubId == this.clubId &&
          other.coachId == this.coachId &&
          other.teamId == this.teamId &&
          other.role == this.role);
}

class TeamAssignmentsCompanion extends UpdateCompanion<TeamAssignmentRow> {
  final Value<String> id;
  final Value<String> clubId;
  final Value<String> coachId;
  final Value<String?> teamId;
  final Value<ClubRole> role;
  final Value<int> rowid;
  const TeamAssignmentsCompanion({
    this.id = const Value.absent(),
    this.clubId = const Value.absent(),
    this.coachId = const Value.absent(),
    this.teamId = const Value.absent(),
    this.role = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TeamAssignmentsCompanion.insert({
    required String id,
    required String clubId,
    required String coachId,
    this.teamId = const Value.absent(),
    required ClubRole role,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       clubId = Value(clubId),
       coachId = Value(coachId),
       role = Value(role);
  static Insertable<TeamAssignmentRow> custom({
    Expression<String>? id,
    Expression<String>? clubId,
    Expression<String>? coachId,
    Expression<String>? teamId,
    Expression<String>? role,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clubId != null) 'club_id': clubId,
      if (coachId != null) 'coach_id': coachId,
      if (teamId != null) 'team_id': teamId,
      if (role != null) 'role': role,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TeamAssignmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? clubId,
    Value<String>? coachId,
    Value<String?>? teamId,
    Value<ClubRole>? role,
    Value<int>? rowid,
  }) {
    return TeamAssignmentsCompanion(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      coachId: coachId ?? this.coachId,
      teamId: teamId ?? this.teamId,
      role: role ?? this.role,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (coachId.present) {
      map['coach_id'] = Variable<String>(coachId.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(
        $TeamAssignmentsTable.$converterrole.toSql(role.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TeamAssignmentsCompanion(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('coachId: $coachId, ')
          ..write('teamId: $teamId, ')
          ..write('role: $role, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TeamsTable extends Teams with TableInfo<$TeamsTable, TeamRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TeamsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seasonMeta = const VerificationMeta('season');
  @override
  late final GeneratedColumn<String> season = GeneratedColumn<String>(
    'season',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genderMeta = const VerificationMeta('gender');
  @override
  late final GeneratedColumn<String> gender = GeneratedColumn<String>(
    'gender',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _driveFolderIdMeta = const VerificationMeta(
    'driveFolderId',
  );
  @override
  late final GeneratedColumn<String> driveFolderId = GeneratedColumn<String>(
    'drive_folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _driveFolderNameMeta = const VerificationMeta(
    'driveFolderName',
  );
  @override
  late final GeneratedColumn<String> driveFolderName = GeneratedColumn<String>(
    'drive_folder_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clubId,
    name,
    category,
    season,
    createdAt,
    gender,
    driveFolderId,
    driveFolderName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'teams';
  @override
  VerificationContext validateIntegrity(
    Insertable<TeamRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('season')) {
      context.handle(
        _seasonMeta,
        season.isAcceptableOrUnknown(data['season']!, _seasonMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('gender')) {
      context.handle(
        _genderMeta,
        gender.isAcceptableOrUnknown(data['gender']!, _genderMeta),
      );
    }
    if (data.containsKey('drive_folder_id')) {
      context.handle(
        _driveFolderIdMeta,
        driveFolderId.isAcceptableOrUnknown(
          data['drive_folder_id']!,
          _driveFolderIdMeta,
        ),
      );
    }
    if (data.containsKey('drive_folder_name')) {
      context.handle(
        _driveFolderNameMeta,
        driveFolderName.isAcceptableOrUnknown(
          data['drive_folder_name']!,
          _driveFolderNameMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TeamRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TeamRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      season: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}season'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      gender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gender'],
      ),
      driveFolderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_folder_id'],
      ),
      driveFolderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_folder_name'],
      ),
    );
  }

  @override
  $TeamsTable createAlias(String alias) {
    return $TeamsTable(attachedDatabase, alias);
  }
}

class TeamRow extends DataClass implements Insertable<TeamRow> {
  final String id;
  final String? clubId;
  final String name;

  /// Free-text age/level category ("Juvenil", "Senior"...).
  final String? category;
  final String? season;
  final DateTime createdAt;

  /// v10: 'male' | 'female' | 'mixed'; and the team's folder in the club's Drive.
  final String? gender;
  final String? driveFolderId;
  final String? driveFolderName;
  const TeamRow({
    required this.id,
    this.clubId,
    required this.name,
    this.category,
    this.season,
    required this.createdAt,
    this.gender,
    this.driveFolderId,
    this.driveFolderName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || clubId != null) {
      map['club_id'] = Variable<String>(clubId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || season != null) {
      map['season'] = Variable<String>(season);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || gender != null) {
      map['gender'] = Variable<String>(gender);
    }
    if (!nullToAbsent || driveFolderId != null) {
      map['drive_folder_id'] = Variable<String>(driveFolderId);
    }
    if (!nullToAbsent || driveFolderName != null) {
      map['drive_folder_name'] = Variable<String>(driveFolderName);
    }
    return map;
  }

  TeamsCompanion toCompanion(bool nullToAbsent) {
    return TeamsCompanion(
      id: Value(id),
      clubId: clubId == null && nullToAbsent
          ? const Value.absent()
          : Value(clubId),
      name: Value(name),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      season: season == null && nullToAbsent
          ? const Value.absent()
          : Value(season),
      createdAt: Value(createdAt),
      gender: gender == null && nullToAbsent
          ? const Value.absent()
          : Value(gender),
      driveFolderId: driveFolderId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFolderId),
      driveFolderName: driveFolderName == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFolderName),
    );
  }

  factory TeamRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TeamRow(
      id: serializer.fromJson<String>(json['id']),
      clubId: serializer.fromJson<String?>(json['clubId']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String?>(json['category']),
      season: serializer.fromJson<String?>(json['season']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      gender: serializer.fromJson<String?>(json['gender']),
      driveFolderId: serializer.fromJson<String?>(json['driveFolderId']),
      driveFolderName: serializer.fromJson<String?>(json['driveFolderName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'clubId': serializer.toJson<String?>(clubId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String?>(category),
      'season': serializer.toJson<String?>(season),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'gender': serializer.toJson<String?>(gender),
      'driveFolderId': serializer.toJson<String?>(driveFolderId),
      'driveFolderName': serializer.toJson<String?>(driveFolderName),
    };
  }

  TeamRow copyWith({
    String? id,
    Value<String?> clubId = const Value.absent(),
    String? name,
    Value<String?> category = const Value.absent(),
    Value<String?> season = const Value.absent(),
    DateTime? createdAt,
    Value<String?> gender = const Value.absent(),
    Value<String?> driveFolderId = const Value.absent(),
    Value<String?> driveFolderName = const Value.absent(),
  }) => TeamRow(
    id: id ?? this.id,
    clubId: clubId.present ? clubId.value : this.clubId,
    name: name ?? this.name,
    category: category.present ? category.value : this.category,
    season: season.present ? season.value : this.season,
    createdAt: createdAt ?? this.createdAt,
    gender: gender.present ? gender.value : this.gender,
    driveFolderId: driveFolderId.present
        ? driveFolderId.value
        : this.driveFolderId,
    driveFolderName: driveFolderName.present
        ? driveFolderName.value
        : this.driveFolderName,
  );
  TeamRow copyWithCompanion(TeamsCompanion data) {
    return TeamRow(
      id: data.id.present ? data.id.value : this.id,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      season: data.season.present ? data.season.value : this.season,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      gender: data.gender.present ? data.gender.value : this.gender,
      driveFolderId: data.driveFolderId.present
          ? data.driveFolderId.value
          : this.driveFolderId,
      driveFolderName: data.driveFolderName.present
          ? data.driveFolderName.value
          : this.driveFolderName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TeamRow(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('season: $season, ')
          ..write('createdAt: $createdAt, ')
          ..write('gender: $gender, ')
          ..write('driveFolderId: $driveFolderId, ')
          ..write('driveFolderName: $driveFolderName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    clubId,
    name,
    category,
    season,
    createdAt,
    gender,
    driveFolderId,
    driveFolderName,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TeamRow &&
          other.id == this.id &&
          other.clubId == this.clubId &&
          other.name == this.name &&
          other.category == this.category &&
          other.season == this.season &&
          other.createdAt == this.createdAt &&
          other.gender == this.gender &&
          other.driveFolderId == this.driveFolderId &&
          other.driveFolderName == this.driveFolderName);
}

class TeamsCompanion extends UpdateCompanion<TeamRow> {
  final Value<String> id;
  final Value<String?> clubId;
  final Value<String> name;
  final Value<String?> category;
  final Value<String?> season;
  final Value<DateTime> createdAt;
  final Value<String?> gender;
  final Value<String?> driveFolderId;
  final Value<String?> driveFolderName;
  final Value<int> rowid;
  const TeamsCompanion({
    this.id = const Value.absent(),
    this.clubId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.season = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.gender = const Value.absent(),
    this.driveFolderId = const Value.absent(),
    this.driveFolderName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TeamsCompanion.insert({
    required String id,
    this.clubId = const Value.absent(),
    required String name,
    this.category = const Value.absent(),
    this.season = const Value.absent(),
    required DateTime createdAt,
    this.gender = const Value.absent(),
    this.driveFolderId = const Value.absent(),
    this.driveFolderName = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<TeamRow> custom({
    Expression<String>? id,
    Expression<String>? clubId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? season,
    Expression<DateTime>? createdAt,
    Expression<String>? gender,
    Expression<String>? driveFolderId,
    Expression<String>? driveFolderName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clubId != null) 'club_id': clubId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (season != null) 'season': season,
      if (createdAt != null) 'created_at': createdAt,
      if (gender != null) 'gender': gender,
      if (driveFolderId != null) 'drive_folder_id': driveFolderId,
      if (driveFolderName != null) 'drive_folder_name': driveFolderName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TeamsCompanion copyWith({
    Value<String>? id,
    Value<String?>? clubId,
    Value<String>? name,
    Value<String?>? category,
    Value<String?>? season,
    Value<DateTime>? createdAt,
    Value<String?>? gender,
    Value<String?>? driveFolderId,
    Value<String?>? driveFolderName,
    Value<int>? rowid,
  }) {
    return TeamsCompanion(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      name: name ?? this.name,
      category: category ?? this.category,
      season: season ?? this.season,
      createdAt: createdAt ?? this.createdAt,
      gender: gender ?? this.gender,
      driveFolderId: driveFolderId ?? this.driveFolderId,
      driveFolderName: driveFolderName ?? this.driveFolderName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (season.present) {
      map['season'] = Variable<String>(season.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (gender.present) {
      map['gender'] = Variable<String>(gender.value);
    }
    if (driveFolderId.present) {
      map['drive_folder_id'] = Variable<String>(driveFolderId.value);
    }
    if (driveFolderName.present) {
      map['drive_folder_name'] = Variable<String>(driveFolderName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TeamsCompanion(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('season: $season, ')
          ..write('createdAt: $createdAt, ')
          ..write('gender: $gender, ')
          ..write('driveFolderId: $driveFolderId, ')
          ..write('driveFolderName: $driveFolderName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PublishedClipsTable extends PublishedClips
    with TableInfo<$PublishedClipsTable, PublishedClipRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PublishedClipsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clipIdMeta = const VerificationMeta('clipId');
  @override
  late final GeneratedColumn<String> clipId = GeneratedColumn<String>(
    'clip_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
    'team_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _teamNameMeta = const VerificationMeta(
    'teamName',
  );
  @override
  late final GeneratedColumn<String> teamName = GeneratedColumn<String>(
    'team_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectionNameMeta = const VerificationMeta(
    'collectionName',
  );
  @override
  late final GeneratedColumn<String> collectionName = GeneratedColumn<String>(
    'collection_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectionKindMeta = const VerificationMeta(
    'collectionKind',
  );
  @override
  late final GeneratedColumn<String> collectionKind = GeneratedColumn<String>(
    'collection_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trimStartMsMeta = const VerificationMeta(
    'trimStartMs',
  );
  @override
  late final GeneratedColumn<int> trimStartMs = GeneratedColumn<int>(
    'trim_start_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trimEndMsMeta = const VerificationMeta(
    'trimEndMs',
  );
  @override
  late final GeneratedColumn<int> trimEndMs = GeneratedColumn<int>(
    'trim_end_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorNameMeta = const VerificationMeta(
    'authorName',
  );
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
    'author_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClubRole?, String> authorRole =
      GeneratedColumn<String>(
        'author_role',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ClubRole?>($PublishedClipsTable.$converterauthorRolen);
  static const VerificationMeta _authorDeviceIdMeta = const VerificationMeta(
    'authorDeviceId',
  );
  @override
  late final GeneratedColumn<String> authorDeviceId = GeneratedColumn<String>(
    'author_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta(
    'publishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _videoFileIdMeta = const VerificationMeta(
    'videoFileId',
  );
  @override
  late final GeneratedColumn<String> videoFileId = GeneratedColumn<String>(
    'video_file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metaFileIdMeta = const VerificationMeta(
    'metaFileId',
  );
  @override
  late final GeneratedColumn<String> metaFileId = GeneratedColumn<String>(
    'meta_file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _downloadedMeta = const VerificationMeta(
    'downloaded',
  );
  @override
  late final GeneratedColumn<bool> downloaded = GeneratedColumn<bool>(
    'downloaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("downloaded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _localClipIdMeta = const VerificationMeta(
    'localClipId',
  );
  @override
  late final GeneratedColumn<String> localClipId = GeneratedColumn<String>(
    'local_clip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localPathMeta = const VerificationMeta(
    'localPath',
  );
  @override
  late final GeneratedColumn<String> localPath = GeneratedColumn<String>(
    'local_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thumbFileIdMeta = const VerificationMeta(
    'thumbFileId',
  );
  @override
  late final GeneratedColumn<String> thumbFileId = GeneratedColumn<String>(
    'thumb_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('video'),
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _webViewLinkMeta = const VerificationMeta(
    'webViewLink',
  );
  @override
  late final GeneratedColumn<String> webViewLink = GeneratedColumn<String>(
    'web_view_link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('team'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clipId,
    clubId,
    teamId,
    teamName,
    category,
    title,
    notes,
    collectionName,
    collectionKind,
    trimStartMs,
    trimEndMs,
    durationMs,
    authorName,
    authorRole,
    authorDeviceId,
    tagsJson,
    publishedAt,
    videoFileId,
    metaFileId,
    sha256,
    sizeBytes,
    downloaded,
    localClipId,
    localPath,
    thumbFileId,
    collectionId,
    kind,
    mimeType,
    webViewLink,
    scope,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'published_clips';
  @override
  VerificationContext validateIntegrity(
    Insertable<PublishedClipRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('clip_id')) {
      context.handle(
        _clipIdMeta,
        clipId.isAcceptableOrUnknown(data['clip_id']!, _clipIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clipIdMeta);
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    }
    if (data.containsKey('team_id')) {
      context.handle(
        _teamIdMeta,
        teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta),
      );
    }
    if (data.containsKey('team_name')) {
      context.handle(
        _teamNameMeta,
        teamName.isAcceptableOrUnknown(data['team_name']!, _teamNameMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('collection_name')) {
      context.handle(
        _collectionNameMeta,
        collectionName.isAcceptableOrUnknown(
          data['collection_name']!,
          _collectionNameMeta,
        ),
      );
    }
    if (data.containsKey('collection_kind')) {
      context.handle(
        _collectionKindMeta,
        collectionKind.isAcceptableOrUnknown(
          data['collection_kind']!,
          _collectionKindMeta,
        ),
      );
    }
    if (data.containsKey('trim_start_ms')) {
      context.handle(
        _trimStartMsMeta,
        trimStartMs.isAcceptableOrUnknown(
          data['trim_start_ms']!,
          _trimStartMsMeta,
        ),
      );
    }
    if (data.containsKey('trim_end_ms')) {
      context.handle(
        _trimEndMsMeta,
        trimEndMs.isAcceptableOrUnknown(data['trim_end_ms']!, _trimEndMsMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('author_name')) {
      context.handle(
        _authorNameMeta,
        authorName.isAcceptableOrUnknown(data['author_name']!, _authorNameMeta),
      );
    }
    if (data.containsKey('author_device_id')) {
      context.handle(
        _authorDeviceIdMeta,
        authorDeviceId.isAcceptableOrUnknown(
          data['author_device_id']!,
          _authorDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(
          data['published_at']!,
          _publishedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_publishedAtMeta);
    }
    if (data.containsKey('video_file_id')) {
      context.handle(
        _videoFileIdMeta,
        videoFileId.isAcceptableOrUnknown(
          data['video_file_id']!,
          _videoFileIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_videoFileIdMeta);
    }
    if (data.containsKey('meta_file_id')) {
      context.handle(
        _metaFileIdMeta,
        metaFileId.isAcceptableOrUnknown(
          data['meta_file_id']!,
          _metaFileIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_metaFileIdMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('downloaded')) {
      context.handle(
        _downloadedMeta,
        downloaded.isAcceptableOrUnknown(data['downloaded']!, _downloadedMeta),
      );
    }
    if (data.containsKey('local_clip_id')) {
      context.handle(
        _localClipIdMeta,
        localClipId.isAcceptableOrUnknown(
          data['local_clip_id']!,
          _localClipIdMeta,
        ),
      );
    }
    if (data.containsKey('local_path')) {
      context.handle(
        _localPathMeta,
        localPath.isAcceptableOrUnknown(data['local_path']!, _localPathMeta),
      );
    }
    if (data.containsKey('thumb_file_id')) {
      context.handle(
        _thumbFileIdMeta,
        thumbFileId.isAcceptableOrUnknown(
          data['thumb_file_id']!,
          _thumbFileIdMeta,
        ),
      );
    }
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('web_view_link')) {
      context.handle(
        _webViewLinkMeta,
        webViewLink.isAcceptableOrUnknown(
          data['web_view_link']!,
          _webViewLinkMeta,
        ),
      );
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PublishedClipRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PublishedClipRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      clipId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clip_id'],
      )!,
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      ),
      teamId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team_id'],
      ),
      teamName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team_name'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      collectionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_name'],
      ),
      collectionKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_kind'],
      ),
      trimStartMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trim_start_ms'],
      ),
      trimEndMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trim_end_ms'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      authorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_name'],
      ),
      authorRole: $PublishedClipsTable.$converterauthorRolen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}author_role'],
        ),
      ),
      authorDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_device_id'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}published_at'],
      )!,
      videoFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}video_file_id'],
      )!,
      metaFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meta_file_id'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
      downloaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}downloaded'],
      )!,
      localClipId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_clip_id'],
      ),
      localPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_path'],
      ),
      thumbFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumb_file_id'],
      ),
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      webViewLink: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}web_view_link'],
      ),
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
    );
  }

  @override
  $PublishedClipsTable createAlias(String alias) {
    return $PublishedClipsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ClubRole, String, String> $converterauthorRole =
      const EnumNameConverter<ClubRole>(ClubRole.values);
  static JsonTypeConverter2<ClubRole?, String?, String?> $converterauthorRolen =
      JsonTypeConverter2.asNullable($converterauthorRole);
}

class PublishedClipRow extends DataClass
    implements Insertable<PublishedClipRow> {
  final String id;
  final String clipId;
  final String? clubId;
  final String? teamId;
  final String? teamName;
  final String? category;
  final String title;
  final String? notes;

  /// What it was published with: a session or a recopilación (null: the clip alone).
  final String? collectionName;
  final String? collectionKind;
  final int? trimStartMs;
  final int? trimEndMs;
  final int? durationMs;
  final String? authorName;
  final ClubRole? authorRole;
  final String? authorDeviceId;

  /// JSON list of `{name, color, authorName, authorRole}`.
  final String tagsJson;
  final DateTime publishedAt;
  final String videoFileId;
  final String metaFileId;
  final String? sha256;
  final int? sizeBytes;
  final bool downloaded;
  final String? localClipId;
  final String? localPath;

  /// Drive file id of the published `<key>.thumb.jpg` (null: published without one).
  final String? thumbFileId;

  /// Stable id of the collection it was published with (null for metas that predate it).
  final String? collectionId;

  /// v10: 'video' | 'document' | 'image'. For a document [videoFileId] is the file id and
  /// [metaFileId] is ''.
  final String kind;
  final String? mimeType;
  final String? webViewLink;

  /// v10: 'team' | 'club' | 'resource'.
  final String scope;
  const PublishedClipRow({
    required this.id,
    required this.clipId,
    this.clubId,
    this.teamId,
    this.teamName,
    this.category,
    required this.title,
    this.notes,
    this.collectionName,
    this.collectionKind,
    this.trimStartMs,
    this.trimEndMs,
    this.durationMs,
    this.authorName,
    this.authorRole,
    this.authorDeviceId,
    required this.tagsJson,
    required this.publishedAt,
    required this.videoFileId,
    required this.metaFileId,
    this.sha256,
    this.sizeBytes,
    required this.downloaded,
    this.localClipId,
    this.localPath,
    this.thumbFileId,
    this.collectionId,
    required this.kind,
    this.mimeType,
    this.webViewLink,
    required this.scope,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['clip_id'] = Variable<String>(clipId);
    if (!nullToAbsent || clubId != null) {
      map['club_id'] = Variable<String>(clubId);
    }
    if (!nullToAbsent || teamId != null) {
      map['team_id'] = Variable<String>(teamId);
    }
    if (!nullToAbsent || teamName != null) {
      map['team_name'] = Variable<String>(teamName);
    }
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || collectionName != null) {
      map['collection_name'] = Variable<String>(collectionName);
    }
    if (!nullToAbsent || collectionKind != null) {
      map['collection_kind'] = Variable<String>(collectionKind);
    }
    if (!nullToAbsent || trimStartMs != null) {
      map['trim_start_ms'] = Variable<int>(trimStartMs);
    }
    if (!nullToAbsent || trimEndMs != null) {
      map['trim_end_ms'] = Variable<int>(trimEndMs);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    if (!nullToAbsent || authorRole != null) {
      map['author_role'] = Variable<String>(
        $PublishedClipsTable.$converterauthorRolen.toSql(authorRole),
      );
    }
    if (!nullToAbsent || authorDeviceId != null) {
      map['author_device_id'] = Variable<String>(authorDeviceId);
    }
    map['tags_json'] = Variable<String>(tagsJson);
    map['published_at'] = Variable<DateTime>(publishedAt);
    map['video_file_id'] = Variable<String>(videoFileId);
    map['meta_file_id'] = Variable<String>(metaFileId);
    if (!nullToAbsent || sha256 != null) {
      map['sha256'] = Variable<String>(sha256);
    }
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    map['downloaded'] = Variable<bool>(downloaded);
    if (!nullToAbsent || localClipId != null) {
      map['local_clip_id'] = Variable<String>(localClipId);
    }
    if (!nullToAbsent || localPath != null) {
      map['local_path'] = Variable<String>(localPath);
    }
    if (!nullToAbsent || thumbFileId != null) {
      map['thumb_file_id'] = Variable<String>(thumbFileId);
    }
    if (!nullToAbsent || collectionId != null) {
      map['collection_id'] = Variable<String>(collectionId);
    }
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || webViewLink != null) {
      map['web_view_link'] = Variable<String>(webViewLink);
    }
    map['scope'] = Variable<String>(scope);
    return map;
  }

  PublishedClipsCompanion toCompanion(bool nullToAbsent) {
    return PublishedClipsCompanion(
      id: Value(id),
      clipId: Value(clipId),
      clubId: clubId == null && nullToAbsent
          ? const Value.absent()
          : Value(clubId),
      teamId: teamId == null && nullToAbsent
          ? const Value.absent()
          : Value(teamId),
      teamName: teamName == null && nullToAbsent
          ? const Value.absent()
          : Value(teamName),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      title: Value(title),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      collectionName: collectionName == null && nullToAbsent
          ? const Value.absent()
          : Value(collectionName),
      collectionKind: collectionKind == null && nullToAbsent
          ? const Value.absent()
          : Value(collectionKind),
      trimStartMs: trimStartMs == null && nullToAbsent
          ? const Value.absent()
          : Value(trimStartMs),
      trimEndMs: trimEndMs == null && nullToAbsent
          ? const Value.absent()
          : Value(trimEndMs),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      authorRole: authorRole == null && nullToAbsent
          ? const Value.absent()
          : Value(authorRole),
      authorDeviceId: authorDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(authorDeviceId),
      tagsJson: Value(tagsJson),
      publishedAt: Value(publishedAt),
      videoFileId: Value(videoFileId),
      metaFileId: Value(metaFileId),
      sha256: sha256 == null && nullToAbsent
          ? const Value.absent()
          : Value(sha256),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      downloaded: Value(downloaded),
      localClipId: localClipId == null && nullToAbsent
          ? const Value.absent()
          : Value(localClipId),
      localPath: localPath == null && nullToAbsent
          ? const Value.absent()
          : Value(localPath),
      thumbFileId: thumbFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbFileId),
      collectionId: collectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(collectionId),
      kind: Value(kind),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      webViewLink: webViewLink == null && nullToAbsent
          ? const Value.absent()
          : Value(webViewLink),
      scope: Value(scope),
    );
  }

  factory PublishedClipRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PublishedClipRow(
      id: serializer.fromJson<String>(json['id']),
      clipId: serializer.fromJson<String>(json['clipId']),
      clubId: serializer.fromJson<String?>(json['clubId']),
      teamId: serializer.fromJson<String?>(json['teamId']),
      teamName: serializer.fromJson<String?>(json['teamName']),
      category: serializer.fromJson<String?>(json['category']),
      title: serializer.fromJson<String>(json['title']),
      notes: serializer.fromJson<String?>(json['notes']),
      collectionName: serializer.fromJson<String?>(json['collectionName']),
      collectionKind: serializer.fromJson<String?>(json['collectionKind']),
      trimStartMs: serializer.fromJson<int?>(json['trimStartMs']),
      trimEndMs: serializer.fromJson<int?>(json['trimEndMs']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      authorRole: $PublishedClipsTable.$converterauthorRolen.fromJson(
        serializer.fromJson<String?>(json['authorRole']),
      ),
      authorDeviceId: serializer.fromJson<String?>(json['authorDeviceId']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      publishedAt: serializer.fromJson<DateTime>(json['publishedAt']),
      videoFileId: serializer.fromJson<String>(json['videoFileId']),
      metaFileId: serializer.fromJson<String>(json['metaFileId']),
      sha256: serializer.fromJson<String?>(json['sha256']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      downloaded: serializer.fromJson<bool>(json['downloaded']),
      localClipId: serializer.fromJson<String?>(json['localClipId']),
      localPath: serializer.fromJson<String?>(json['localPath']),
      thumbFileId: serializer.fromJson<String?>(json['thumbFileId']),
      collectionId: serializer.fromJson<String?>(json['collectionId']),
      kind: serializer.fromJson<String>(json['kind']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      webViewLink: serializer.fromJson<String?>(json['webViewLink']),
      scope: serializer.fromJson<String>(json['scope']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'clipId': serializer.toJson<String>(clipId),
      'clubId': serializer.toJson<String?>(clubId),
      'teamId': serializer.toJson<String?>(teamId),
      'teamName': serializer.toJson<String?>(teamName),
      'category': serializer.toJson<String?>(category),
      'title': serializer.toJson<String>(title),
      'notes': serializer.toJson<String?>(notes),
      'collectionName': serializer.toJson<String?>(collectionName),
      'collectionKind': serializer.toJson<String?>(collectionKind),
      'trimStartMs': serializer.toJson<int?>(trimStartMs),
      'trimEndMs': serializer.toJson<int?>(trimEndMs),
      'durationMs': serializer.toJson<int?>(durationMs),
      'authorName': serializer.toJson<String?>(authorName),
      'authorRole': serializer.toJson<String?>(
        $PublishedClipsTable.$converterauthorRolen.toJson(authorRole),
      ),
      'authorDeviceId': serializer.toJson<String?>(authorDeviceId),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'publishedAt': serializer.toJson<DateTime>(publishedAt),
      'videoFileId': serializer.toJson<String>(videoFileId),
      'metaFileId': serializer.toJson<String>(metaFileId),
      'sha256': serializer.toJson<String?>(sha256),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'downloaded': serializer.toJson<bool>(downloaded),
      'localClipId': serializer.toJson<String?>(localClipId),
      'localPath': serializer.toJson<String?>(localPath),
      'thumbFileId': serializer.toJson<String?>(thumbFileId),
      'collectionId': serializer.toJson<String?>(collectionId),
      'kind': serializer.toJson<String>(kind),
      'mimeType': serializer.toJson<String?>(mimeType),
      'webViewLink': serializer.toJson<String?>(webViewLink),
      'scope': serializer.toJson<String>(scope),
    };
  }

  PublishedClipRow copyWith({
    String? id,
    String? clipId,
    Value<String?> clubId = const Value.absent(),
    Value<String?> teamId = const Value.absent(),
    Value<String?> teamName = const Value.absent(),
    Value<String?> category = const Value.absent(),
    String? title,
    Value<String?> notes = const Value.absent(),
    Value<String?> collectionName = const Value.absent(),
    Value<String?> collectionKind = const Value.absent(),
    Value<int?> trimStartMs = const Value.absent(),
    Value<int?> trimEndMs = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> authorName = const Value.absent(),
    Value<ClubRole?> authorRole = const Value.absent(),
    Value<String?> authorDeviceId = const Value.absent(),
    String? tagsJson,
    DateTime? publishedAt,
    String? videoFileId,
    String? metaFileId,
    Value<String?> sha256 = const Value.absent(),
    Value<int?> sizeBytes = const Value.absent(),
    bool? downloaded,
    Value<String?> localClipId = const Value.absent(),
    Value<String?> localPath = const Value.absent(),
    Value<String?> thumbFileId = const Value.absent(),
    Value<String?> collectionId = const Value.absent(),
    String? kind,
    Value<String?> mimeType = const Value.absent(),
    Value<String?> webViewLink = const Value.absent(),
    String? scope,
  }) => PublishedClipRow(
    id: id ?? this.id,
    clipId: clipId ?? this.clipId,
    clubId: clubId.present ? clubId.value : this.clubId,
    teamId: teamId.present ? teamId.value : this.teamId,
    teamName: teamName.present ? teamName.value : this.teamName,
    category: category.present ? category.value : this.category,
    title: title ?? this.title,
    notes: notes.present ? notes.value : this.notes,
    collectionName: collectionName.present
        ? collectionName.value
        : this.collectionName,
    collectionKind: collectionKind.present
        ? collectionKind.value
        : this.collectionKind,
    trimStartMs: trimStartMs.present ? trimStartMs.value : this.trimStartMs,
    trimEndMs: trimEndMs.present ? trimEndMs.value : this.trimEndMs,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    authorName: authorName.present ? authorName.value : this.authorName,
    authorRole: authorRole.present ? authorRole.value : this.authorRole,
    authorDeviceId: authorDeviceId.present
        ? authorDeviceId.value
        : this.authorDeviceId,
    tagsJson: tagsJson ?? this.tagsJson,
    publishedAt: publishedAt ?? this.publishedAt,
    videoFileId: videoFileId ?? this.videoFileId,
    metaFileId: metaFileId ?? this.metaFileId,
    sha256: sha256.present ? sha256.value : this.sha256,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    downloaded: downloaded ?? this.downloaded,
    localClipId: localClipId.present ? localClipId.value : this.localClipId,
    localPath: localPath.present ? localPath.value : this.localPath,
    thumbFileId: thumbFileId.present ? thumbFileId.value : this.thumbFileId,
    collectionId: collectionId.present ? collectionId.value : this.collectionId,
    kind: kind ?? this.kind,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    webViewLink: webViewLink.present ? webViewLink.value : this.webViewLink,
    scope: scope ?? this.scope,
  );
  PublishedClipRow copyWithCompanion(PublishedClipsCompanion data) {
    return PublishedClipRow(
      id: data.id.present ? data.id.value : this.id,
      clipId: data.clipId.present ? data.clipId.value : this.clipId,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      teamName: data.teamName.present ? data.teamName.value : this.teamName,
      category: data.category.present ? data.category.value : this.category,
      title: data.title.present ? data.title.value : this.title,
      notes: data.notes.present ? data.notes.value : this.notes,
      collectionName: data.collectionName.present
          ? data.collectionName.value
          : this.collectionName,
      collectionKind: data.collectionKind.present
          ? data.collectionKind.value
          : this.collectionKind,
      trimStartMs: data.trimStartMs.present
          ? data.trimStartMs.value
          : this.trimStartMs,
      trimEndMs: data.trimEndMs.present ? data.trimEndMs.value : this.trimEndMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      authorName: data.authorName.present
          ? data.authorName.value
          : this.authorName,
      authorRole: data.authorRole.present
          ? data.authorRole.value
          : this.authorRole,
      authorDeviceId: data.authorDeviceId.present
          ? data.authorDeviceId.value
          : this.authorDeviceId,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      publishedAt: data.publishedAt.present
          ? data.publishedAt.value
          : this.publishedAt,
      videoFileId: data.videoFileId.present
          ? data.videoFileId.value
          : this.videoFileId,
      metaFileId: data.metaFileId.present
          ? data.metaFileId.value
          : this.metaFileId,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      downloaded: data.downloaded.present
          ? data.downloaded.value
          : this.downloaded,
      localClipId: data.localClipId.present
          ? data.localClipId.value
          : this.localClipId,
      localPath: data.localPath.present ? data.localPath.value : this.localPath,
      thumbFileId: data.thumbFileId.present
          ? data.thumbFileId.value
          : this.thumbFileId,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      kind: data.kind.present ? data.kind.value : this.kind,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      webViewLink: data.webViewLink.present
          ? data.webViewLink.value
          : this.webViewLink,
      scope: data.scope.present ? data.scope.value : this.scope,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PublishedClipRow(')
          ..write('id: $id, ')
          ..write('clipId: $clipId, ')
          ..write('clubId: $clubId, ')
          ..write('teamId: $teamId, ')
          ..write('teamName: $teamName, ')
          ..write('category: $category, ')
          ..write('title: $title, ')
          ..write('notes: $notes, ')
          ..write('collectionName: $collectionName, ')
          ..write('collectionKind: $collectionKind, ')
          ..write('trimStartMs: $trimStartMs, ')
          ..write('trimEndMs: $trimEndMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('authorName: $authorName, ')
          ..write('authorRole: $authorRole, ')
          ..write('authorDeviceId: $authorDeviceId, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('videoFileId: $videoFileId, ')
          ..write('metaFileId: $metaFileId, ')
          ..write('sha256: $sha256, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('downloaded: $downloaded, ')
          ..write('localClipId: $localClipId, ')
          ..write('localPath: $localPath, ')
          ..write('thumbFileId: $thumbFileId, ')
          ..write('collectionId: $collectionId, ')
          ..write('kind: $kind, ')
          ..write('mimeType: $mimeType, ')
          ..write('webViewLink: $webViewLink, ')
          ..write('scope: $scope')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    clipId,
    clubId,
    teamId,
    teamName,
    category,
    title,
    notes,
    collectionName,
    collectionKind,
    trimStartMs,
    trimEndMs,
    durationMs,
    authorName,
    authorRole,
    authorDeviceId,
    tagsJson,
    publishedAt,
    videoFileId,
    metaFileId,
    sha256,
    sizeBytes,
    downloaded,
    localClipId,
    localPath,
    thumbFileId,
    collectionId,
    kind,
    mimeType,
    webViewLink,
    scope,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PublishedClipRow &&
          other.id == this.id &&
          other.clipId == this.clipId &&
          other.clubId == this.clubId &&
          other.teamId == this.teamId &&
          other.teamName == this.teamName &&
          other.category == this.category &&
          other.title == this.title &&
          other.notes == this.notes &&
          other.collectionName == this.collectionName &&
          other.collectionKind == this.collectionKind &&
          other.trimStartMs == this.trimStartMs &&
          other.trimEndMs == this.trimEndMs &&
          other.durationMs == this.durationMs &&
          other.authorName == this.authorName &&
          other.authorRole == this.authorRole &&
          other.authorDeviceId == this.authorDeviceId &&
          other.tagsJson == this.tagsJson &&
          other.publishedAt == this.publishedAt &&
          other.videoFileId == this.videoFileId &&
          other.metaFileId == this.metaFileId &&
          other.sha256 == this.sha256 &&
          other.sizeBytes == this.sizeBytes &&
          other.downloaded == this.downloaded &&
          other.localClipId == this.localClipId &&
          other.localPath == this.localPath &&
          other.thumbFileId == this.thumbFileId &&
          other.collectionId == this.collectionId &&
          other.kind == this.kind &&
          other.mimeType == this.mimeType &&
          other.webViewLink == this.webViewLink &&
          other.scope == this.scope);
}

class PublishedClipsCompanion extends UpdateCompanion<PublishedClipRow> {
  final Value<String> id;
  final Value<String> clipId;
  final Value<String?> clubId;
  final Value<String?> teamId;
  final Value<String?> teamName;
  final Value<String?> category;
  final Value<String> title;
  final Value<String?> notes;
  final Value<String?> collectionName;
  final Value<String?> collectionKind;
  final Value<int?> trimStartMs;
  final Value<int?> trimEndMs;
  final Value<int?> durationMs;
  final Value<String?> authorName;
  final Value<ClubRole?> authorRole;
  final Value<String?> authorDeviceId;
  final Value<String> tagsJson;
  final Value<DateTime> publishedAt;
  final Value<String> videoFileId;
  final Value<String> metaFileId;
  final Value<String?> sha256;
  final Value<int?> sizeBytes;
  final Value<bool> downloaded;
  final Value<String?> localClipId;
  final Value<String?> localPath;
  final Value<String?> thumbFileId;
  final Value<String?> collectionId;
  final Value<String> kind;
  final Value<String?> mimeType;
  final Value<String?> webViewLink;
  final Value<String> scope;
  final Value<int> rowid;
  const PublishedClipsCompanion({
    this.id = const Value.absent(),
    this.clipId = const Value.absent(),
    this.clubId = const Value.absent(),
    this.teamId = const Value.absent(),
    this.teamName = const Value.absent(),
    this.category = const Value.absent(),
    this.title = const Value.absent(),
    this.notes = const Value.absent(),
    this.collectionName = const Value.absent(),
    this.collectionKind = const Value.absent(),
    this.trimStartMs = const Value.absent(),
    this.trimEndMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.authorDeviceId = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.videoFileId = const Value.absent(),
    this.metaFileId = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.localClipId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.thumbFileId = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.kind = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.webViewLink = const Value.absent(),
    this.scope = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PublishedClipsCompanion.insert({
    required String id,
    required String clipId,
    this.clubId = const Value.absent(),
    this.teamId = const Value.absent(),
    this.teamName = const Value.absent(),
    this.category = const Value.absent(),
    required String title,
    this.notes = const Value.absent(),
    this.collectionName = const Value.absent(),
    this.collectionKind = const Value.absent(),
    this.trimStartMs = const Value.absent(),
    this.trimEndMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.authorName = const Value.absent(),
    this.authorRole = const Value.absent(),
    this.authorDeviceId = const Value.absent(),
    this.tagsJson = const Value.absent(),
    required DateTime publishedAt,
    required String videoFileId,
    required String metaFileId,
    this.sha256 = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.localClipId = const Value.absent(),
    this.localPath = const Value.absent(),
    this.thumbFileId = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.kind = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.webViewLink = const Value.absent(),
    this.scope = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       clipId = Value(clipId),
       title = Value(title),
       publishedAt = Value(publishedAt),
       videoFileId = Value(videoFileId),
       metaFileId = Value(metaFileId);
  static Insertable<PublishedClipRow> custom({
    Expression<String>? id,
    Expression<String>? clipId,
    Expression<String>? clubId,
    Expression<String>? teamId,
    Expression<String>? teamName,
    Expression<String>? category,
    Expression<String>? title,
    Expression<String>? notes,
    Expression<String>? collectionName,
    Expression<String>? collectionKind,
    Expression<int>? trimStartMs,
    Expression<int>? trimEndMs,
    Expression<int>? durationMs,
    Expression<String>? authorName,
    Expression<String>? authorRole,
    Expression<String>? authorDeviceId,
    Expression<String>? tagsJson,
    Expression<DateTime>? publishedAt,
    Expression<String>? videoFileId,
    Expression<String>? metaFileId,
    Expression<String>? sha256,
    Expression<int>? sizeBytes,
    Expression<bool>? downloaded,
    Expression<String>? localClipId,
    Expression<String>? localPath,
    Expression<String>? thumbFileId,
    Expression<String>? collectionId,
    Expression<String>? kind,
    Expression<String>? mimeType,
    Expression<String>? webViewLink,
    Expression<String>? scope,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clipId != null) 'clip_id': clipId,
      if (clubId != null) 'club_id': clubId,
      if (teamId != null) 'team_id': teamId,
      if (teamName != null) 'team_name': teamName,
      if (category != null) 'category': category,
      if (title != null) 'title': title,
      if (notes != null) 'notes': notes,
      if (collectionName != null) 'collection_name': collectionName,
      if (collectionKind != null) 'collection_kind': collectionKind,
      if (trimStartMs != null) 'trim_start_ms': trimStartMs,
      if (trimEndMs != null) 'trim_end_ms': trimEndMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (authorName != null) 'author_name': authorName,
      if (authorRole != null) 'author_role': authorRole,
      if (authorDeviceId != null) 'author_device_id': authorDeviceId,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (publishedAt != null) 'published_at': publishedAt,
      if (videoFileId != null) 'video_file_id': videoFileId,
      if (metaFileId != null) 'meta_file_id': metaFileId,
      if (sha256 != null) 'sha256': sha256,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (downloaded != null) 'downloaded': downloaded,
      if (localClipId != null) 'local_clip_id': localClipId,
      if (localPath != null) 'local_path': localPath,
      if (thumbFileId != null) 'thumb_file_id': thumbFileId,
      if (collectionId != null) 'collection_id': collectionId,
      if (kind != null) 'kind': kind,
      if (mimeType != null) 'mime_type': mimeType,
      if (webViewLink != null) 'web_view_link': webViewLink,
      if (scope != null) 'scope': scope,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PublishedClipsCompanion copyWith({
    Value<String>? id,
    Value<String>? clipId,
    Value<String?>? clubId,
    Value<String?>? teamId,
    Value<String?>? teamName,
    Value<String?>? category,
    Value<String>? title,
    Value<String?>? notes,
    Value<String?>? collectionName,
    Value<String?>? collectionKind,
    Value<int?>? trimStartMs,
    Value<int?>? trimEndMs,
    Value<int?>? durationMs,
    Value<String?>? authorName,
    Value<ClubRole?>? authorRole,
    Value<String?>? authorDeviceId,
    Value<String>? tagsJson,
    Value<DateTime>? publishedAt,
    Value<String>? videoFileId,
    Value<String>? metaFileId,
    Value<String?>? sha256,
    Value<int?>? sizeBytes,
    Value<bool>? downloaded,
    Value<String?>? localClipId,
    Value<String?>? localPath,
    Value<String?>? thumbFileId,
    Value<String?>? collectionId,
    Value<String>? kind,
    Value<String?>? mimeType,
    Value<String?>? webViewLink,
    Value<String>? scope,
    Value<int>? rowid,
  }) {
    return PublishedClipsCompanion(
      id: id ?? this.id,
      clipId: clipId ?? this.clipId,
      clubId: clubId ?? this.clubId,
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      category: category ?? this.category,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      collectionName: collectionName ?? this.collectionName,
      collectionKind: collectionKind ?? this.collectionKind,
      trimStartMs: trimStartMs ?? this.trimStartMs,
      trimEndMs: trimEndMs ?? this.trimEndMs,
      durationMs: durationMs ?? this.durationMs,
      authorName: authorName ?? this.authorName,
      authorRole: authorRole ?? this.authorRole,
      authorDeviceId: authorDeviceId ?? this.authorDeviceId,
      tagsJson: tagsJson ?? this.tagsJson,
      publishedAt: publishedAt ?? this.publishedAt,
      videoFileId: videoFileId ?? this.videoFileId,
      metaFileId: metaFileId ?? this.metaFileId,
      sha256: sha256 ?? this.sha256,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      downloaded: downloaded ?? this.downloaded,
      localClipId: localClipId ?? this.localClipId,
      localPath: localPath ?? this.localPath,
      thumbFileId: thumbFileId ?? this.thumbFileId,
      collectionId: collectionId ?? this.collectionId,
      kind: kind ?? this.kind,
      mimeType: mimeType ?? this.mimeType,
      webViewLink: webViewLink ?? this.webViewLink,
      scope: scope ?? this.scope,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (clipId.present) {
      map['clip_id'] = Variable<String>(clipId.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (teamName.present) {
      map['team_name'] = Variable<String>(teamName.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (collectionName.present) {
      map['collection_name'] = Variable<String>(collectionName.value);
    }
    if (collectionKind.present) {
      map['collection_kind'] = Variable<String>(collectionKind.value);
    }
    if (trimStartMs.present) {
      map['trim_start_ms'] = Variable<int>(trimStartMs.value);
    }
    if (trimEndMs.present) {
      map['trim_end_ms'] = Variable<int>(trimEndMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (authorRole.present) {
      map['author_role'] = Variable<String>(
        $PublishedClipsTable.$converterauthorRolen.toSql(authorRole.value),
      );
    }
    if (authorDeviceId.present) {
      map['author_device_id'] = Variable<String>(authorDeviceId.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (videoFileId.present) {
      map['video_file_id'] = Variable<String>(videoFileId.value);
    }
    if (metaFileId.present) {
      map['meta_file_id'] = Variable<String>(metaFileId.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (downloaded.present) {
      map['downloaded'] = Variable<bool>(downloaded.value);
    }
    if (localClipId.present) {
      map['local_clip_id'] = Variable<String>(localClipId.value);
    }
    if (localPath.present) {
      map['local_path'] = Variable<String>(localPath.value);
    }
    if (thumbFileId.present) {
      map['thumb_file_id'] = Variable<String>(thumbFileId.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (webViewLink.present) {
      map['web_view_link'] = Variable<String>(webViewLink.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PublishedClipsCompanion(')
          ..write('id: $id, ')
          ..write('clipId: $clipId, ')
          ..write('clubId: $clubId, ')
          ..write('teamId: $teamId, ')
          ..write('teamName: $teamName, ')
          ..write('category: $category, ')
          ..write('title: $title, ')
          ..write('notes: $notes, ')
          ..write('collectionName: $collectionName, ')
          ..write('collectionKind: $collectionKind, ')
          ..write('trimStartMs: $trimStartMs, ')
          ..write('trimEndMs: $trimEndMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('authorName: $authorName, ')
          ..write('authorRole: $authorRole, ')
          ..write('authorDeviceId: $authorDeviceId, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('videoFileId: $videoFileId, ')
          ..write('metaFileId: $metaFileId, ')
          ..write('sha256: $sha256, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('downloaded: $downloaded, ')
          ..write('localClipId: $localClipId, ')
          ..write('localPath: $localPath, ')
          ..write('thumbFileId: $thumbFileId, ')
          ..write('collectionId: $collectionId, ')
          ..write('kind: $kind, ')
          ..write('mimeType: $mimeType, ')
          ..write('webViewLink: $webViewLink, ')
          ..write('scope: $scope, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ContentLinksTable extends ContentLinks
    with TableInfo<$ContentLinksTable, ContentLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContentLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fromIdMeta = const VerificationMeta('fromId');
  @override
  late final GeneratedColumn<String> fromId = GeneratedColumn<String>(
    'from_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toIdMeta = const VerificationMeta('toId');
  @override
  late final GeneratedColumn<String> toId = GeneratedColumn<String>(
    'to_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorNameMeta = const VerificationMeta(
    'authorName',
  );
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
    'author_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<String> folderId = GeneratedColumn<String>(
    'folder_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clubId,
    fromId,
    toId,
    kind,
    createdAt,
    authorName,
    folderId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'content_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContentLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    }
    if (data.containsKey('from_id')) {
      context.handle(
        _fromIdMeta,
        fromId.isAcceptableOrUnknown(data['from_id']!, _fromIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fromIdMeta);
    }
    if (data.containsKey('to_id')) {
      context.handle(
        _toIdMeta,
        toId.isAcceptableOrUnknown(data['to_id']!, _toIdMeta),
      );
    } else if (isInserting) {
      context.missing(_toIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('author_name')) {
      context.handle(
        _authorNameMeta,
        authorName.isAcceptableOrUnknown(data['author_name']!, _authorNameMeta),
      );
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ContentLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContentLinkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      ),
      fromId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_id'],
      )!,
      toId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      authorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_name'],
      ),
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_id'],
      ),
    );
  }

  @override
  $ContentLinksTable createAlias(String alias) {
    return $ContentLinksTable(attachedDatabase, alias);
  }
}

class ContentLinkRow extends DataClass implements Insertable<ContentLinkRow> {
  final String id;
  final String? clubId;
  final String fromId;
  final String toId;

  /// 'document' | 'video' | 'session'.
  final String kind;
  final DateTime createdAt;
  final String? authorName;

  /// Drive folder whose `_links.json` holds this link.
  final String? folderId;
  const ContentLinkRow({
    required this.id,
    this.clubId,
    required this.fromId,
    required this.toId,
    required this.kind,
    required this.createdAt,
    this.authorName,
    this.folderId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || clubId != null) {
      map['club_id'] = Variable<String>(clubId);
    }
    map['from_id'] = Variable<String>(fromId);
    map['to_id'] = Variable<String>(toId);
    map['kind'] = Variable<String>(kind);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    if (!nullToAbsent || folderId != null) {
      map['folder_id'] = Variable<String>(folderId);
    }
    return map;
  }

  ContentLinksCompanion toCompanion(bool nullToAbsent) {
    return ContentLinksCompanion(
      id: Value(id),
      clubId: clubId == null && nullToAbsent
          ? const Value.absent()
          : Value(clubId),
      fromId: Value(fromId),
      toId: Value(toId),
      kind: Value(kind),
      createdAt: Value(createdAt),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      folderId: folderId == null && nullToAbsent
          ? const Value.absent()
          : Value(folderId),
    );
  }

  factory ContentLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContentLinkRow(
      id: serializer.fromJson<String>(json['id']),
      clubId: serializer.fromJson<String?>(json['clubId']),
      fromId: serializer.fromJson<String>(json['fromId']),
      toId: serializer.fromJson<String>(json['toId']),
      kind: serializer.fromJson<String>(json['kind']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      folderId: serializer.fromJson<String?>(json['folderId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'clubId': serializer.toJson<String?>(clubId),
      'fromId': serializer.toJson<String>(fromId),
      'toId': serializer.toJson<String>(toId),
      'kind': serializer.toJson<String>(kind),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'authorName': serializer.toJson<String?>(authorName),
      'folderId': serializer.toJson<String?>(folderId),
    };
  }

  ContentLinkRow copyWith({
    String? id,
    Value<String?> clubId = const Value.absent(),
    String? fromId,
    String? toId,
    String? kind,
    DateTime? createdAt,
    Value<String?> authorName = const Value.absent(),
    Value<String?> folderId = const Value.absent(),
  }) => ContentLinkRow(
    id: id ?? this.id,
    clubId: clubId.present ? clubId.value : this.clubId,
    fromId: fromId ?? this.fromId,
    toId: toId ?? this.toId,
    kind: kind ?? this.kind,
    createdAt: createdAt ?? this.createdAt,
    authorName: authorName.present ? authorName.value : this.authorName,
    folderId: folderId.present ? folderId.value : this.folderId,
  );
  ContentLinkRow copyWithCompanion(ContentLinksCompanion data) {
    return ContentLinkRow(
      id: data.id.present ? data.id.value : this.id,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      fromId: data.fromId.present ? data.fromId.value : this.fromId,
      toId: data.toId.present ? data.toId.value : this.toId,
      kind: data.kind.present ? data.kind.value : this.kind,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      authorName: data.authorName.present
          ? data.authorName.value
          : this.authorName,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContentLinkRow(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('fromId: $fromId, ')
          ..write('toId: $toId, ')
          ..write('kind: $kind, ')
          ..write('createdAt: $createdAt, ')
          ..write('authorName: $authorName, ')
          ..write('folderId: $folderId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    clubId,
    fromId,
    toId,
    kind,
    createdAt,
    authorName,
    folderId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContentLinkRow &&
          other.id == this.id &&
          other.clubId == this.clubId &&
          other.fromId == this.fromId &&
          other.toId == this.toId &&
          other.kind == this.kind &&
          other.createdAt == this.createdAt &&
          other.authorName == this.authorName &&
          other.folderId == this.folderId);
}

class ContentLinksCompanion extends UpdateCompanion<ContentLinkRow> {
  final Value<String> id;
  final Value<String?> clubId;
  final Value<String> fromId;
  final Value<String> toId;
  final Value<String> kind;
  final Value<DateTime> createdAt;
  final Value<String?> authorName;
  final Value<String?> folderId;
  final Value<int> rowid;
  const ContentLinksCompanion({
    this.id = const Value.absent(),
    this.clubId = const Value.absent(),
    this.fromId = const Value.absent(),
    this.toId = const Value.absent(),
    this.kind = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.authorName = const Value.absent(),
    this.folderId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContentLinksCompanion.insert({
    required String id,
    this.clubId = const Value.absent(),
    required String fromId,
    required String toId,
    required String kind,
    required DateTime createdAt,
    this.authorName = const Value.absent(),
    this.folderId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       fromId = Value(fromId),
       toId = Value(toId),
       kind = Value(kind),
       createdAt = Value(createdAt);
  static Insertable<ContentLinkRow> custom({
    Expression<String>? id,
    Expression<String>? clubId,
    Expression<String>? fromId,
    Expression<String>? toId,
    Expression<String>? kind,
    Expression<DateTime>? createdAt,
    Expression<String>? authorName,
    Expression<String>? folderId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clubId != null) 'club_id': clubId,
      if (fromId != null) 'from_id': fromId,
      if (toId != null) 'to_id': toId,
      if (kind != null) 'kind': kind,
      if (createdAt != null) 'created_at': createdAt,
      if (authorName != null) 'author_name': authorName,
      if (folderId != null) 'folder_id': folderId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContentLinksCompanion copyWith({
    Value<String>? id,
    Value<String?>? clubId,
    Value<String>? fromId,
    Value<String>? toId,
    Value<String>? kind,
    Value<DateTime>? createdAt,
    Value<String?>? authorName,
    Value<String?>? folderId,
    Value<int>? rowid,
  }) {
    return ContentLinksCompanion(
      id: id ?? this.id,
      clubId: clubId ?? this.clubId,
      fromId: fromId ?? this.fromId,
      toId: toId ?? this.toId,
      kind: kind ?? this.kind,
      createdAt: createdAt ?? this.createdAt,
      authorName: authorName ?? this.authorName,
      folderId: folderId ?? this.folderId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (fromId.present) {
      map['from_id'] = Variable<String>(fromId.value);
    }
    if (toId.present) {
      map['to_id'] = Variable<String>(toId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<String>(folderId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContentLinksCompanion(')
          ..write('id: $id, ')
          ..write('clubId: $clubId, ')
          ..write('fromId: $fromId, ')
          ..write('toId: $toId, ')
          ..write('kind: $kind, ')
          ..write('createdAt: $createdAt, ')
          ..write('authorName: $authorName, ')
          ..write('folderId: $folderId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncEntriesTable extends SyncEntries
    with TableInfo<$SyncEntriesTable, SyncEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncIdMeta = const VerificationMeta('syncId');
  @override
  late final GeneratedColumn<String> syncId = GeneratedColumn<String>(
    'sync_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUpdatedAtMeta = const VerificationMeta(
    'baseUpdatedAt',
  );
  @override
  late final GeneratedColumn<int> baseUpdatedAt = GeneratedColumn<int>(
    'base_updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseDeviceIdMeta = const VerificationMeta(
    'baseDeviceId',
  );
  @override
  late final GeneratedColumn<String> baseDeviceId = GeneratedColumn<String>(
    'base_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    collection,
    syncId,
    contentHash,
    updatedAt,
    deletedAt,
    deviceId,
    baseUpdatedAt,
    baseDeviceId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionMeta);
    }
    if (data.containsKey('sync_id')) {
      context.handle(
        _syncIdMeta,
        syncId.isAcceptableOrUnknown(data['sync_id']!, _syncIdMeta),
      );
    } else if (isInserting) {
      context.missing(_syncIdMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('base_updated_at')) {
      context.handle(
        _baseUpdatedAtMeta,
        baseUpdatedAt.isAcceptableOrUnknown(
          data['base_updated_at']!,
          _baseUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('base_device_id')) {
      context.handle(
        _baseDeviceIdMeta,
        baseDeviceId.isAcceptableOrUnknown(
          data['base_device_id']!,
          _baseDeviceIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collection, syncId};
  @override
  SyncEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncEntryRow(
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      syncId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_id'],
      )!,
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      baseUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_updated_at'],
      ),
      baseDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_device_id'],
      ),
    );
  }

  @override
  $SyncEntriesTable createAlias(String alias) {
    return $SyncEntriesTable(attachedDatabase, alias);
  }
}

class SyncEntryRow extends DataClass implements Insertable<SyncEntryRow> {
  final String collection;
  final String syncId;
  final String contentHash;

  /// Epoch milliseconds UTC. 0 for untouched built-in rows.
  final int updatedAt;

  /// Non-null: the record was deleted on some device (tombstone).
  final int? deletedAt;
  final String deviceId;

  /// Stamp of the version the account held at the last sync (null: never synced). An entry whose
  /// stamp differs from it was changed here since.
  final int? baseUpdatedAt;
  final String? baseDeviceId;
  const SyncEntryRow({
    required this.collection,
    required this.syncId,
    required this.contentHash,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.baseUpdatedAt,
    this.baseDeviceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection'] = Variable<String>(collection);
    map['sync_id'] = Variable<String>(syncId);
    map['content_hash'] = Variable<String>(contentHash);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || baseUpdatedAt != null) {
      map['base_updated_at'] = Variable<int>(baseUpdatedAt);
    }
    if (!nullToAbsent || baseDeviceId != null) {
      map['base_device_id'] = Variable<String>(baseDeviceId);
    }
    return map;
  }

  SyncEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncEntriesCompanion(
      collection: Value(collection),
      syncId: Value(syncId),
      contentHash: Value(contentHash),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      baseUpdatedAt: baseUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUpdatedAt),
      baseDeviceId: baseDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(baseDeviceId),
    );
  }

  factory SyncEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncEntryRow(
      collection: serializer.fromJson<String>(json['collection']),
      syncId: serializer.fromJson<String>(json['syncId']),
      contentHash: serializer.fromJson<String>(json['contentHash']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      baseUpdatedAt: serializer.fromJson<int?>(json['baseUpdatedAt']),
      baseDeviceId: serializer.fromJson<String?>(json['baseDeviceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collection': serializer.toJson<String>(collection),
      'syncId': serializer.toJson<String>(syncId),
      'contentHash': serializer.toJson<String>(contentHash),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'baseUpdatedAt': serializer.toJson<int?>(baseUpdatedAt),
      'baseDeviceId': serializer.toJson<String?>(baseDeviceId),
    };
  }

  SyncEntryRow copyWith({
    String? collection,
    String? syncId,
    String? contentHash,
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<int?> baseUpdatedAt = const Value.absent(),
    Value<String?> baseDeviceId = const Value.absent(),
  }) => SyncEntryRow(
    collection: collection ?? this.collection,
    syncId: syncId ?? this.syncId,
    contentHash: contentHash ?? this.contentHash,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    baseUpdatedAt: baseUpdatedAt.present
        ? baseUpdatedAt.value
        : this.baseUpdatedAt,
    baseDeviceId: baseDeviceId.present ? baseDeviceId.value : this.baseDeviceId,
  );
  SyncEntryRow copyWithCompanion(SyncEntriesCompanion data) {
    return SyncEntryRow(
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      syncId: data.syncId.present ? data.syncId.value : this.syncId,
      contentHash: data.contentHash.present
          ? data.contentHash.value
          : this.contentHash,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      baseUpdatedAt: data.baseUpdatedAt.present
          ? data.baseUpdatedAt.value
          : this.baseUpdatedAt,
      baseDeviceId: data.baseDeviceId.present
          ? data.baseDeviceId.value
          : this.baseDeviceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncEntryRow(')
          ..write('collection: $collection, ')
          ..write('syncId: $syncId, ')
          ..write('contentHash: $contentHash, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('baseUpdatedAt: $baseUpdatedAt, ')
          ..write('baseDeviceId: $baseDeviceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    collection,
    syncId,
    contentHash,
    updatedAt,
    deletedAt,
    deviceId,
    baseUpdatedAt,
    baseDeviceId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncEntryRow &&
          other.collection == this.collection &&
          other.syncId == this.syncId &&
          other.contentHash == this.contentHash &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.baseUpdatedAt == this.baseUpdatedAt &&
          other.baseDeviceId == this.baseDeviceId);
}

class SyncEntriesCompanion extends UpdateCompanion<SyncEntryRow> {
  final Value<String> collection;
  final Value<String> syncId;
  final Value<String> contentHash;
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<String> deviceId;
  final Value<int?> baseUpdatedAt;
  final Value<String?> baseDeviceId;
  final Value<int> rowid;
  const SyncEntriesCompanion({
    this.collection = const Value.absent(),
    this.syncId = const Value.absent(),
    this.contentHash = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.baseUpdatedAt = const Value.absent(),
    this.baseDeviceId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncEntriesCompanion.insert({
    required String collection,
    required String syncId,
    required String contentHash,
    required int updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.baseUpdatedAt = const Value.absent(),
    this.baseDeviceId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : collection = Value(collection),
       syncId = Value(syncId),
       contentHash = Value(contentHash),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId);
  static Insertable<SyncEntryRow> custom({
    Expression<String>? collection,
    Expression<String>? syncId,
    Expression<String>? contentHash,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<int>? baseUpdatedAt,
    Expression<String>? baseDeviceId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collection != null) 'collection': collection,
      if (syncId != null) 'sync_id': syncId,
      if (contentHash != null) 'content_hash': contentHash,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (baseUpdatedAt != null) 'base_updated_at': baseUpdatedAt,
      if (baseDeviceId != null) 'base_device_id': baseDeviceId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncEntriesCompanion copyWith({
    Value<String>? collection,
    Value<String>? syncId,
    Value<String>? contentHash,
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<String>? deviceId,
    Value<int?>? baseUpdatedAt,
    Value<String?>? baseDeviceId,
    Value<int>? rowid,
  }) {
    return SyncEntriesCompanion(
      collection: collection ?? this.collection,
      syncId: syncId ?? this.syncId,
      contentHash: contentHash ?? this.contentHash,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      baseUpdatedAt: baseUpdatedAt ?? this.baseUpdatedAt,
      baseDeviceId: baseDeviceId ?? this.baseDeviceId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (syncId.present) {
      map['sync_id'] = Variable<String>(syncId.value);
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (baseUpdatedAt.present) {
      map['base_updated_at'] = Variable<int>(baseUpdatedAt.value);
    }
    if (baseDeviceId.present) {
      map['base_device_id'] = Variable<String>(baseDeviceId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncEntriesCompanion(')
          ..write('collection: $collection, ')
          ..write('syncId: $syncId, ')
          ..write('contentHash: $contentHash, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('baseUpdatedAt: $baseUpdatedAt, ')
          ..write('baseDeviceId: $baseDeviceId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncRemoteStateTable extends SyncRemoteState
    with TableInfo<$SyncRemoteStateTable, SyncRemoteStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncRemoteStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _headRevisionIdMeta = const VerificationMeta(
    'headRevisionId',
  );
  @override
  late final GeneratedColumn<String> headRevisionId = GeneratedColumn<String>(
    'head_revision_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncAtMeta = const VerificationMeta(
    'lastSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncAt = GeneratedColumn<DateTime>(
    'last_sync_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    fileName,
    fileId,
    headRevisionId,
    lastSyncAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_remote_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncRemoteStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('head_revision_id')) {
      context.handle(
        _headRevisionIdMeta,
        headRevisionId.isAcceptableOrUnknown(
          data['head_revision_id']!,
          _headRevisionIdMeta,
        ),
      );
    }
    if (data.containsKey('last_sync_at')) {
      context.handle(
        _lastSyncAtMeta,
        lastSyncAt.isAcceptableOrUnknown(
          data['last_sync_at']!,
          _lastSyncAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, fileName};
  @override
  SyncRemoteStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncRemoteStateRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      headRevisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}head_revision_id'],
      ),
      lastSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_sync_at'],
      ),
    );
  }

  @override
  $SyncRemoteStateTable createAlias(String alias) {
    return $SyncRemoteStateTable(attachedDatabase, alias);
  }
}

class SyncRemoteStateRow extends DataClass
    implements Insertable<SyncRemoteStateRow> {
  final String accountId;
  final String fileName;
  final String fileId;
  final String? headRevisionId;
  final DateTime? lastSyncAt;
  const SyncRemoteStateRow({
    required this.accountId,
    required this.fileName,
    required this.fileId,
    this.headRevisionId,
    this.lastSyncAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['file_name'] = Variable<String>(fileName);
    map['file_id'] = Variable<String>(fileId);
    if (!nullToAbsent || headRevisionId != null) {
      map['head_revision_id'] = Variable<String>(headRevisionId);
    }
    if (!nullToAbsent || lastSyncAt != null) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt);
    }
    return map;
  }

  SyncRemoteStateCompanion toCompanion(bool nullToAbsent) {
    return SyncRemoteStateCompanion(
      accountId: Value(accountId),
      fileName: Value(fileName),
      fileId: Value(fileId),
      headRevisionId: headRevisionId == null && nullToAbsent
          ? const Value.absent()
          : Value(headRevisionId),
      lastSyncAt: lastSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncAt),
    );
  }

  factory SyncRemoteStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncRemoteStateRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      fileName: serializer.fromJson<String>(json['fileName']),
      fileId: serializer.fromJson<String>(json['fileId']),
      headRevisionId: serializer.fromJson<String?>(json['headRevisionId']),
      lastSyncAt: serializer.fromJson<DateTime?>(json['lastSyncAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'fileName': serializer.toJson<String>(fileName),
      'fileId': serializer.toJson<String>(fileId),
      'headRevisionId': serializer.toJson<String?>(headRevisionId),
      'lastSyncAt': serializer.toJson<DateTime?>(lastSyncAt),
    };
  }

  SyncRemoteStateRow copyWith({
    String? accountId,
    String? fileName,
    String? fileId,
    Value<String?> headRevisionId = const Value.absent(),
    Value<DateTime?> lastSyncAt = const Value.absent(),
  }) => SyncRemoteStateRow(
    accountId: accountId ?? this.accountId,
    fileName: fileName ?? this.fileName,
    fileId: fileId ?? this.fileId,
    headRevisionId: headRevisionId.present
        ? headRevisionId.value
        : this.headRevisionId,
    lastSyncAt: lastSyncAt.present ? lastSyncAt.value : this.lastSyncAt,
  );
  SyncRemoteStateRow copyWithCompanion(SyncRemoteStateCompanion data) {
    return SyncRemoteStateRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      headRevisionId: data.headRevisionId.present
          ? data.headRevisionId.value
          : this.headRevisionId,
      lastSyncAt: data.lastSyncAt.present
          ? data.lastSyncAt.value
          : this.lastSyncAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncRemoteStateRow(')
          ..write('accountId: $accountId, ')
          ..write('fileName: $fileName, ')
          ..write('fileId: $fileId, ')
          ..write('headRevisionId: $headRevisionId, ')
          ..write('lastSyncAt: $lastSyncAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountId, fileName, fileId, headRevisionId, lastSyncAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncRemoteStateRow &&
          other.accountId == this.accountId &&
          other.fileName == this.fileName &&
          other.fileId == this.fileId &&
          other.headRevisionId == this.headRevisionId &&
          other.lastSyncAt == this.lastSyncAt);
}

class SyncRemoteStateCompanion extends UpdateCompanion<SyncRemoteStateRow> {
  final Value<String> accountId;
  final Value<String> fileName;
  final Value<String> fileId;
  final Value<String?> headRevisionId;
  final Value<DateTime?> lastSyncAt;
  final Value<int> rowid;
  const SyncRemoteStateCompanion({
    this.accountId = const Value.absent(),
    this.fileName = const Value.absent(),
    this.fileId = const Value.absent(),
    this.headRevisionId = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncRemoteStateCompanion.insert({
    required String accountId,
    required String fileName,
    required String fileId,
    this.headRevisionId = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       fileName = Value(fileName),
       fileId = Value(fileId);
  static Insertable<SyncRemoteStateRow> custom({
    Expression<String>? accountId,
    Expression<String>? fileName,
    Expression<String>? fileId,
    Expression<String>? headRevisionId,
    Expression<DateTime>? lastSyncAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (fileName != null) 'file_name': fileName,
      if (fileId != null) 'file_id': fileId,
      if (headRevisionId != null) 'head_revision_id': headRevisionId,
      if (lastSyncAt != null) 'last_sync_at': lastSyncAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncRemoteStateCompanion copyWith({
    Value<String>? accountId,
    Value<String>? fileName,
    Value<String>? fileId,
    Value<String?>? headRevisionId,
    Value<DateTime?>? lastSyncAt,
    Value<int>? rowid,
  }) {
    return SyncRemoteStateCompanion(
      accountId: accountId ?? this.accountId,
      fileName: fileName ?? this.fileName,
      fileId: fileId ?? this.fileId,
      headRevisionId: headRevisionId ?? this.headRevisionId,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (headRevisionId.present) {
      map['head_revision_id'] = Variable<String>(headRevisionId.value);
    }
    if (lastSyncAt.present) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncRemoteStateCompanion(')
          ..write('accountId: $accountId, ')
          ..write('fileName: $fileName, ')
          ..write('fileId: $fileId, ')
          ..write('headRevisionId: $headRevisionId, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaAssetsTable extends MediaAssets
    with TableInfo<$MediaAssetsTable, MediaAssetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaAssetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clipIdMeta = const VerificationMeta('clipId');
  @override
  late final GeneratedColumn<String> clipId = GeneratedColumn<String>(
    'clip_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _driveFileIdMeta = const VerificationMeta(
    'driveFileId',
  );
  @override
  late final GeneratedColumn<String> driveFileId = GeneratedColumn<String>(
    'drive_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadedAtMeta = const VerificationMeta(
    'uploadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> uploadedAt = GeneratedColumn<DateTime>(
    'uploaded_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    clipId,
    driveFileId,
    sizeBytes,
    state,
    error,
    uploadedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_assets';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaAssetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('clip_id')) {
      context.handle(
        _clipIdMeta,
        clipId.isAcceptableOrUnknown(data['clip_id']!, _clipIdMeta),
      );
    } else if (isInserting) {
      context.missing(_clipIdMeta);
    }
    if (data.containsKey('drive_file_id')) {
      context.handle(
        _driveFileIdMeta,
        driveFileId.isAcceptableOrUnknown(
          data['drive_file_id']!,
          _driveFileIdMeta,
        ),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('uploaded_at')) {
      context.handle(
        _uploadedAtMeta,
        uploadedAt.isAcceptableOrUnknown(data['uploaded_at']!, _uploadedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clipId};
  @override
  MediaAssetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaAssetRow(
      clipId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}clip_id'],
      )!,
      driveFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_file_id'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      uploadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}uploaded_at'],
      ),
    );
  }

  @override
  $MediaAssetsTable createAlias(String alias) {
    return $MediaAssetsTable(attachedDatabase, alias);
  }
}

class MediaAssetRow extends DataClass implements Insertable<MediaAssetRow> {
  final String clipId;
  final String? driveFileId;
  final int sizeBytes;
  final String state;
  final String? error;
  final DateTime? uploadedAt;
  const MediaAssetRow({
    required this.clipId,
    this.driveFileId,
    required this.sizeBytes,
    required this.state,
    this.error,
    this.uploadedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['clip_id'] = Variable<String>(clipId);
    if (!nullToAbsent || driveFileId != null) {
      map['drive_file_id'] = Variable<String>(driveFileId);
    }
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    if (!nullToAbsent || uploadedAt != null) {
      map['uploaded_at'] = Variable<DateTime>(uploadedAt);
    }
    return map;
  }

  MediaAssetsCompanion toCompanion(bool nullToAbsent) {
    return MediaAssetsCompanion(
      clipId: Value(clipId),
      driveFileId: driveFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveFileId),
      sizeBytes: Value(sizeBytes),
      state: Value(state),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      uploadedAt: uploadedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadedAt),
    );
  }

  factory MediaAssetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaAssetRow(
      clipId: serializer.fromJson<String>(json['clipId']),
      driveFileId: serializer.fromJson<String?>(json['driveFileId']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      state: serializer.fromJson<String>(json['state']),
      error: serializer.fromJson<String?>(json['error']),
      uploadedAt: serializer.fromJson<DateTime?>(json['uploadedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clipId': serializer.toJson<String>(clipId),
      'driveFileId': serializer.toJson<String?>(driveFileId),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'state': serializer.toJson<String>(state),
      'error': serializer.toJson<String?>(error),
      'uploadedAt': serializer.toJson<DateTime?>(uploadedAt),
    };
  }

  MediaAssetRow copyWith({
    String? clipId,
    Value<String?> driveFileId = const Value.absent(),
    int? sizeBytes,
    String? state,
    Value<String?> error = const Value.absent(),
    Value<DateTime?> uploadedAt = const Value.absent(),
  }) => MediaAssetRow(
    clipId: clipId ?? this.clipId,
    driveFileId: driveFileId.present ? driveFileId.value : this.driveFileId,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    state: state ?? this.state,
    error: error.present ? error.value : this.error,
    uploadedAt: uploadedAt.present ? uploadedAt.value : this.uploadedAt,
  );
  MediaAssetRow copyWithCompanion(MediaAssetsCompanion data) {
    return MediaAssetRow(
      clipId: data.clipId.present ? data.clipId.value : this.clipId,
      driveFileId: data.driveFileId.present
          ? data.driveFileId.value
          : this.driveFileId,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      state: data.state.present ? data.state.value : this.state,
      error: data.error.present ? data.error.value : this.error,
      uploadedAt: data.uploadedAt.present
          ? data.uploadedAt.value
          : this.uploadedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaAssetRow(')
          ..write('clipId: $clipId, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('state: $state, ')
          ..write('error: $error, ')
          ..write('uploadedAt: $uploadedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(clipId, driveFileId, sizeBytes, state, error, uploadedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaAssetRow &&
          other.clipId == this.clipId &&
          other.driveFileId == this.driveFileId &&
          other.sizeBytes == this.sizeBytes &&
          other.state == this.state &&
          other.error == this.error &&
          other.uploadedAt == this.uploadedAt);
}

class MediaAssetsCompanion extends UpdateCompanion<MediaAssetRow> {
  final Value<String> clipId;
  final Value<String?> driveFileId;
  final Value<int> sizeBytes;
  final Value<String> state;
  final Value<String?> error;
  final Value<DateTime?> uploadedAt;
  final Value<int> rowid;
  const MediaAssetsCompanion({
    this.clipId = const Value.absent(),
    this.driveFileId = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.state = const Value.absent(),
    this.error = const Value.absent(),
    this.uploadedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaAssetsCompanion.insert({
    required String clipId,
    this.driveFileId = const Value.absent(),
    required int sizeBytes,
    required String state,
    this.error = const Value.absent(),
    this.uploadedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clipId = Value(clipId),
       sizeBytes = Value(sizeBytes),
       state = Value(state);
  static Insertable<MediaAssetRow> custom({
    Expression<String>? clipId,
    Expression<String>? driveFileId,
    Expression<int>? sizeBytes,
    Expression<String>? state,
    Expression<String>? error,
    Expression<DateTime>? uploadedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clipId != null) 'clip_id': clipId,
      if (driveFileId != null) 'drive_file_id': driveFileId,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (state != null) 'state': state,
      if (error != null) 'error': error,
      if (uploadedAt != null) 'uploaded_at': uploadedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaAssetsCompanion copyWith({
    Value<String>? clipId,
    Value<String?>? driveFileId,
    Value<int>? sizeBytes,
    Value<String>? state,
    Value<String?>? error,
    Value<DateTime?>? uploadedAt,
    Value<int>? rowid,
  }) {
    return MediaAssetsCompanion(
      clipId: clipId ?? this.clipId,
      driveFileId: driveFileId ?? this.driveFileId,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      state: state ?? this.state,
      error: error ?? this.error,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clipId.present) {
      map['clip_id'] = Variable<String>(clipId.value);
    }
    if (driveFileId.present) {
      map['drive_file_id'] = Variable<String>(driveFileId.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (uploadedAt.present) {
      map['uploaded_at'] = Variable<DateTime>(uploadedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaAssetsCompanion(')
          ..write('clipId: $clipId, ')
          ..write('driveFileId: $driveFileId, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('state: $state, ')
          ..write('error: $error, ')
          ..write('uploadedAt: $uploadedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LinkedMomentsTable extends LinkedMoments
    with TableInfo<$LinkedMomentsTable, LinkedMomentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LinkedMomentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceRefMeta = const VerificationMeta(
    'sourceRef',
  );
  @override
  late final GeneratedColumn<String> sourceRef = GeneratedColumn<String>(
    'source_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMsMeta = const VerificationMeta(
    'startMs',
  );
  @override
  late final GeneratedColumn<int> startMs = GeneratedColumn<int>(
    'start_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMsMeta = const VerificationMeta('endMs');
  @override
  late final GeneratedColumn<int> endMs = GeneratedColumn<int>(
    'end_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagIdsJsonMeta = const VerificationMeta(
    'tagIdsJson',
  );
  @override
  late final GeneratedColumn<String> tagIdsJson = GeneratedColumn<String>(
    'tag_ids_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _authorNameMeta = const VerificationMeta(
    'authorName',
  );
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
    'author_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _instantMsMeta = const VerificationMeta(
    'instantMs',
  );
  @override
  late final GeneratedColumn<int> instantMs = GeneratedColumn<int>(
    'instant_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preMsMeta = const VerificationMeta('preMs');
  @override
  late final GeneratedColumn<int> preMs = GeneratedColumn<int>(
    'pre_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _postMsMeta = const VerificationMeta('postMs');
  @override
  late final GeneratedColumn<int> postMs = GeneratedColumn<int>(
    'post_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adjustMsMeta = const VerificationMeta(
    'adjustMs',
  );
  @override
  late final GeneratedColumn<int> adjustMs = GeneratedColumn<int>(
    'adjust_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _periodMeta = const VerificationMeta('period');
  @override
  late final GeneratedColumn<int> period = GeneratedColumn<int>(
    'period',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _playerIdsJsonMeta = const VerificationMeta(
    'playerIdsJson',
  );
  @override
  late final GeneratedColumn<String> playerIdsJson = GeneratedColumn<String>(
    'player_ids_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<String> rating = GeneratedColumn<String>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taggedAtEpochMsMeta = const VerificationMeta(
    'taggedAtEpochMs',
  );
  @override
  late final GeneratedColumn<int> taggedAtEpochMs = GeneratedColumn<int>(
    'tagged_at_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    sourceType,
    sourceRef,
    startMs,
    endMs,
    title,
    tagIdsJson,
    authorName,
    createdAt,
    updatedAt,
    instantMs,
    preMs,
    postMs,
    adjustMs,
    period,
    playerIdsJson,
    rating,
    note,
    taggedAtEpochMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'linked_moments';
  @override
  VerificationContext validateIntegrity(
    Insertable<LinkedMomentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('source_ref')) {
      context.handle(
        _sourceRefMeta,
        sourceRef.isAcceptableOrUnknown(data['source_ref']!, _sourceRefMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceRefMeta);
    }
    if (data.containsKey('start_ms')) {
      context.handle(
        _startMsMeta,
        startMs.isAcceptableOrUnknown(data['start_ms']!, _startMsMeta),
      );
    } else if (isInserting) {
      context.missing(_startMsMeta);
    }
    if (data.containsKey('end_ms')) {
      context.handle(
        _endMsMeta,
        endMs.isAcceptableOrUnknown(data['end_ms']!, _endMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endMsMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('tag_ids_json')) {
      context.handle(
        _tagIdsJsonMeta,
        tagIdsJson.isAcceptableOrUnknown(
          data['tag_ids_json']!,
          _tagIdsJsonMeta,
        ),
      );
    }
    if (data.containsKey('author_name')) {
      context.handle(
        _authorNameMeta,
        authorName.isAcceptableOrUnknown(data['author_name']!, _authorNameMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('instant_ms')) {
      context.handle(
        _instantMsMeta,
        instantMs.isAcceptableOrUnknown(data['instant_ms']!, _instantMsMeta),
      );
    }
    if (data.containsKey('pre_ms')) {
      context.handle(
        _preMsMeta,
        preMs.isAcceptableOrUnknown(data['pre_ms']!, _preMsMeta),
      );
    }
    if (data.containsKey('post_ms')) {
      context.handle(
        _postMsMeta,
        postMs.isAcceptableOrUnknown(data['post_ms']!, _postMsMeta),
      );
    }
    if (data.containsKey('adjust_ms')) {
      context.handle(
        _adjustMsMeta,
        adjustMs.isAcceptableOrUnknown(data['adjust_ms']!, _adjustMsMeta),
      );
    }
    if (data.containsKey('period')) {
      context.handle(
        _periodMeta,
        period.isAcceptableOrUnknown(data['period']!, _periodMeta),
      );
    }
    if (data.containsKey('player_ids_json')) {
      context.handle(
        _playerIdsJsonMeta,
        playerIdsJson.isAcceptableOrUnknown(
          data['player_ids_json']!,
          _playerIdsJsonMeta,
        ),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('tagged_at_epoch_ms')) {
      context.handle(
        _taggedAtEpochMsMeta,
        taggedAtEpochMs.isAcceptableOrUnknown(
          data['tagged_at_epoch_ms']!,
          _taggedAtEpochMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LinkedMomentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LinkedMomentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      sourceRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_ref'],
      )!,
      startMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_ms'],
      )!,
      endMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_ms'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      tagIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_ids_json'],
      )!,
      authorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      instantMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}instant_ms'],
      ),
      preMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pre_ms'],
      ),
      postMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}post_ms'],
      ),
      adjustMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}adjust_ms'],
      ),
      period: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}period'],
      ),
      playerIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}player_ids_json'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rating'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      taggedAtEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tagged_at_epoch_ms'],
      ),
    );
  }

  @override
  $LinkedMomentsTable createAlias(String alias) {
    return $LinkedMomentsTable(attachedDatabase, alias);
  }
}

class LinkedMomentRow extends DataClass implements Insertable<LinkedMomentRow> {
  final String id;
  final String sessionId;

  /// 'youtube' or 'live' (see [youtubeSourceType] and [liveSourceType]).
  final String sourceType;

  /// The video id; for a live mark, the project id.
  final String sourceRef;
  final int startMs;
  final int endMs;
  final String? title;

  /// JSON list of tag ids.
  final String tagIdsJson;
  final String? authorName;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// The marked instant (video position, or time since the kickoff): [startMs] and [endMs] are
  /// derived from it.
  final int? instantMs;
  final int? preMs;
  final int? postMs;

  /// Fine tuning on the video, kept when synchronizing again.
  final int? adjustMs;

  /// Half of the match, 1 or 2.
  final int? period;

  /// JSON list of player ids; a clip takes the first one.
  final String? playerIdsJson;

  /// A `ClipRating` name.
  final String? rating;
  final String? note;

  /// Wall-clock time of the tap, milliseconds since epoch.
  final int? taggedAtEpochMs;
  const LinkedMomentRow({
    required this.id,
    required this.sessionId,
    required this.sourceType,
    required this.sourceRef,
    required this.startMs,
    required this.endMs,
    this.title,
    required this.tagIdsJson,
    this.authorName,
    required this.createdAt,
    required this.updatedAt,
    this.instantMs,
    this.preMs,
    this.postMs,
    this.adjustMs,
    this.period,
    this.playerIdsJson,
    this.rating,
    this.note,
    this.taggedAtEpochMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['source_type'] = Variable<String>(sourceType);
    map['source_ref'] = Variable<String>(sourceRef);
    map['start_ms'] = Variable<int>(startMs);
    map['end_ms'] = Variable<int>(endMs);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['tag_ids_json'] = Variable<String>(tagIdsJson);
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || instantMs != null) {
      map['instant_ms'] = Variable<int>(instantMs);
    }
    if (!nullToAbsent || preMs != null) {
      map['pre_ms'] = Variable<int>(preMs);
    }
    if (!nullToAbsent || postMs != null) {
      map['post_ms'] = Variable<int>(postMs);
    }
    if (!nullToAbsent || adjustMs != null) {
      map['adjust_ms'] = Variable<int>(adjustMs);
    }
    if (!nullToAbsent || period != null) {
      map['period'] = Variable<int>(period);
    }
    if (!nullToAbsent || playerIdsJson != null) {
      map['player_ids_json'] = Variable<String>(playerIdsJson);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<String>(rating);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || taggedAtEpochMs != null) {
      map['tagged_at_epoch_ms'] = Variable<int>(taggedAtEpochMs);
    }
    return map;
  }

  LinkedMomentsCompanion toCompanion(bool nullToAbsent) {
    return LinkedMomentsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      sourceType: Value(sourceType),
      sourceRef: Value(sourceRef),
      startMs: Value(startMs),
      endMs: Value(endMs),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      tagIdsJson: Value(tagIdsJson),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      instantMs: instantMs == null && nullToAbsent
          ? const Value.absent()
          : Value(instantMs),
      preMs: preMs == null && nullToAbsent
          ? const Value.absent()
          : Value(preMs),
      postMs: postMs == null && nullToAbsent
          ? const Value.absent()
          : Value(postMs),
      adjustMs: adjustMs == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustMs),
      period: period == null && nullToAbsent
          ? const Value.absent()
          : Value(period),
      playerIdsJson: playerIdsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(playerIdsJson),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      taggedAtEpochMs: taggedAtEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(taggedAtEpochMs),
    );
  }

  factory LinkedMomentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LinkedMomentRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      sourceRef: serializer.fromJson<String>(json['sourceRef']),
      startMs: serializer.fromJson<int>(json['startMs']),
      endMs: serializer.fromJson<int>(json['endMs']),
      title: serializer.fromJson<String?>(json['title']),
      tagIdsJson: serializer.fromJson<String>(json['tagIdsJson']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      instantMs: serializer.fromJson<int?>(json['instantMs']),
      preMs: serializer.fromJson<int?>(json['preMs']),
      postMs: serializer.fromJson<int?>(json['postMs']),
      adjustMs: serializer.fromJson<int?>(json['adjustMs']),
      period: serializer.fromJson<int?>(json['period']),
      playerIdsJson: serializer.fromJson<String?>(json['playerIdsJson']),
      rating: serializer.fromJson<String?>(json['rating']),
      note: serializer.fromJson<String?>(json['note']),
      taggedAtEpochMs: serializer.fromJson<int?>(json['taggedAtEpochMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'sourceType': serializer.toJson<String>(sourceType),
      'sourceRef': serializer.toJson<String>(sourceRef),
      'startMs': serializer.toJson<int>(startMs),
      'endMs': serializer.toJson<int>(endMs),
      'title': serializer.toJson<String?>(title),
      'tagIdsJson': serializer.toJson<String>(tagIdsJson),
      'authorName': serializer.toJson<String?>(authorName),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'instantMs': serializer.toJson<int?>(instantMs),
      'preMs': serializer.toJson<int?>(preMs),
      'postMs': serializer.toJson<int?>(postMs),
      'adjustMs': serializer.toJson<int?>(adjustMs),
      'period': serializer.toJson<int?>(period),
      'playerIdsJson': serializer.toJson<String?>(playerIdsJson),
      'rating': serializer.toJson<String?>(rating),
      'note': serializer.toJson<String?>(note),
      'taggedAtEpochMs': serializer.toJson<int?>(taggedAtEpochMs),
    };
  }

  LinkedMomentRow copyWith({
    String? id,
    String? sessionId,
    String? sourceType,
    String? sourceRef,
    int? startMs,
    int? endMs,
    Value<String?> title = const Value.absent(),
    String? tagIdsJson,
    Value<String?> authorName = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<int?> instantMs = const Value.absent(),
    Value<int?> preMs = const Value.absent(),
    Value<int?> postMs = const Value.absent(),
    Value<int?> adjustMs = const Value.absent(),
    Value<int?> period = const Value.absent(),
    Value<String?> playerIdsJson = const Value.absent(),
    Value<String?> rating = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<int?> taggedAtEpochMs = const Value.absent(),
  }) => LinkedMomentRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    sourceType: sourceType ?? this.sourceType,
    sourceRef: sourceRef ?? this.sourceRef,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    title: title.present ? title.value : this.title,
    tagIdsJson: tagIdsJson ?? this.tagIdsJson,
    authorName: authorName.present ? authorName.value : this.authorName,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    instantMs: instantMs.present ? instantMs.value : this.instantMs,
    preMs: preMs.present ? preMs.value : this.preMs,
    postMs: postMs.present ? postMs.value : this.postMs,
    adjustMs: adjustMs.present ? adjustMs.value : this.adjustMs,
    period: period.present ? period.value : this.period,
    playerIdsJson: playerIdsJson.present
        ? playerIdsJson.value
        : this.playerIdsJson,
    rating: rating.present ? rating.value : this.rating,
    note: note.present ? note.value : this.note,
    taggedAtEpochMs: taggedAtEpochMs.present
        ? taggedAtEpochMs.value
        : this.taggedAtEpochMs,
  );
  LinkedMomentRow copyWithCompanion(LinkedMomentsCompanion data) {
    return LinkedMomentRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      sourceRef: data.sourceRef.present ? data.sourceRef.value : this.sourceRef,
      startMs: data.startMs.present ? data.startMs.value : this.startMs,
      endMs: data.endMs.present ? data.endMs.value : this.endMs,
      title: data.title.present ? data.title.value : this.title,
      tagIdsJson: data.tagIdsJson.present
          ? data.tagIdsJson.value
          : this.tagIdsJson,
      authorName: data.authorName.present
          ? data.authorName.value
          : this.authorName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      instantMs: data.instantMs.present ? data.instantMs.value : this.instantMs,
      preMs: data.preMs.present ? data.preMs.value : this.preMs,
      postMs: data.postMs.present ? data.postMs.value : this.postMs,
      adjustMs: data.adjustMs.present ? data.adjustMs.value : this.adjustMs,
      period: data.period.present ? data.period.value : this.period,
      playerIdsJson: data.playerIdsJson.present
          ? data.playerIdsJson.value
          : this.playerIdsJson,
      rating: data.rating.present ? data.rating.value : this.rating,
      note: data.note.present ? data.note.value : this.note,
      taggedAtEpochMs: data.taggedAtEpochMs.present
          ? data.taggedAtEpochMs.value
          : this.taggedAtEpochMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LinkedMomentRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('sourceType: $sourceType, ')
          ..write('sourceRef: $sourceRef, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('title: $title, ')
          ..write('tagIdsJson: $tagIdsJson, ')
          ..write('authorName: $authorName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('instantMs: $instantMs, ')
          ..write('preMs: $preMs, ')
          ..write('postMs: $postMs, ')
          ..write('adjustMs: $adjustMs, ')
          ..write('period: $period, ')
          ..write('playerIdsJson: $playerIdsJson, ')
          ..write('rating: $rating, ')
          ..write('note: $note, ')
          ..write('taggedAtEpochMs: $taggedAtEpochMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    sourceType,
    sourceRef,
    startMs,
    endMs,
    title,
    tagIdsJson,
    authorName,
    createdAt,
    updatedAt,
    instantMs,
    preMs,
    postMs,
    adjustMs,
    period,
    playerIdsJson,
    rating,
    note,
    taggedAtEpochMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LinkedMomentRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.sourceType == this.sourceType &&
          other.sourceRef == this.sourceRef &&
          other.startMs == this.startMs &&
          other.endMs == this.endMs &&
          other.title == this.title &&
          other.tagIdsJson == this.tagIdsJson &&
          other.authorName == this.authorName &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.instantMs == this.instantMs &&
          other.preMs == this.preMs &&
          other.postMs == this.postMs &&
          other.adjustMs == this.adjustMs &&
          other.period == this.period &&
          other.playerIdsJson == this.playerIdsJson &&
          other.rating == this.rating &&
          other.note == this.note &&
          other.taggedAtEpochMs == this.taggedAtEpochMs);
}

class LinkedMomentsCompanion extends UpdateCompanion<LinkedMomentRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> sourceType;
  final Value<String> sourceRef;
  final Value<int> startMs;
  final Value<int> endMs;
  final Value<String?> title;
  final Value<String> tagIdsJson;
  final Value<String?> authorName;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int?> instantMs;
  final Value<int?> preMs;
  final Value<int?> postMs;
  final Value<int?> adjustMs;
  final Value<int?> period;
  final Value<String?> playerIdsJson;
  final Value<String?> rating;
  final Value<String?> note;
  final Value<int?> taggedAtEpochMs;
  final Value<int> rowid;
  const LinkedMomentsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.sourceRef = const Value.absent(),
    this.startMs = const Value.absent(),
    this.endMs = const Value.absent(),
    this.title = const Value.absent(),
    this.tagIdsJson = const Value.absent(),
    this.authorName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.instantMs = const Value.absent(),
    this.preMs = const Value.absent(),
    this.postMs = const Value.absent(),
    this.adjustMs = const Value.absent(),
    this.period = const Value.absent(),
    this.playerIdsJson = const Value.absent(),
    this.rating = const Value.absent(),
    this.note = const Value.absent(),
    this.taggedAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LinkedMomentsCompanion.insert({
    required String id,
    required String sessionId,
    required String sourceType,
    required String sourceRef,
    required int startMs,
    required int endMs,
    this.title = const Value.absent(),
    this.tagIdsJson = const Value.absent(),
    this.authorName = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.instantMs = const Value.absent(),
    this.preMs = const Value.absent(),
    this.postMs = const Value.absent(),
    this.adjustMs = const Value.absent(),
    this.period = const Value.absent(),
    this.playerIdsJson = const Value.absent(),
    this.rating = const Value.absent(),
    this.note = const Value.absent(),
    this.taggedAtEpochMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       sourceType = Value(sourceType),
       sourceRef = Value(sourceRef),
       startMs = Value(startMs),
       endMs = Value(endMs),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<LinkedMomentRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? sourceType,
    Expression<String>? sourceRef,
    Expression<int>? startMs,
    Expression<int>? endMs,
    Expression<String>? title,
    Expression<String>? tagIdsJson,
    Expression<String>? authorName,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? instantMs,
    Expression<int>? preMs,
    Expression<int>? postMs,
    Expression<int>? adjustMs,
    Expression<int>? period,
    Expression<String>? playerIdsJson,
    Expression<String>? rating,
    Expression<String>? note,
    Expression<int>? taggedAtEpochMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (sourceType != null) 'source_type': sourceType,
      if (sourceRef != null) 'source_ref': sourceRef,
      if (startMs != null) 'start_ms': startMs,
      if (endMs != null) 'end_ms': endMs,
      if (title != null) 'title': title,
      if (tagIdsJson != null) 'tag_ids_json': tagIdsJson,
      if (authorName != null) 'author_name': authorName,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (instantMs != null) 'instant_ms': instantMs,
      if (preMs != null) 'pre_ms': preMs,
      if (postMs != null) 'post_ms': postMs,
      if (adjustMs != null) 'adjust_ms': adjustMs,
      if (period != null) 'period': period,
      if (playerIdsJson != null) 'player_ids_json': playerIdsJson,
      if (rating != null) 'rating': rating,
      if (note != null) 'note': note,
      if (taggedAtEpochMs != null) 'tagged_at_epoch_ms': taggedAtEpochMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LinkedMomentsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? sourceType,
    Value<String>? sourceRef,
    Value<int>? startMs,
    Value<int>? endMs,
    Value<String?>? title,
    Value<String>? tagIdsJson,
    Value<String?>? authorName,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int?>? instantMs,
    Value<int?>? preMs,
    Value<int?>? postMs,
    Value<int?>? adjustMs,
    Value<int?>? period,
    Value<String?>? playerIdsJson,
    Value<String?>? rating,
    Value<String?>? note,
    Value<int?>? taggedAtEpochMs,
    Value<int>? rowid,
  }) {
    return LinkedMomentsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      sourceType: sourceType ?? this.sourceType,
      sourceRef: sourceRef ?? this.sourceRef,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      title: title ?? this.title,
      tagIdsJson: tagIdsJson ?? this.tagIdsJson,
      authorName: authorName ?? this.authorName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      instantMs: instantMs ?? this.instantMs,
      preMs: preMs ?? this.preMs,
      postMs: postMs ?? this.postMs,
      adjustMs: adjustMs ?? this.adjustMs,
      period: period ?? this.period,
      playerIdsJson: playerIdsJson ?? this.playerIdsJson,
      rating: rating ?? this.rating,
      note: note ?? this.note,
      taggedAtEpochMs: taggedAtEpochMs ?? this.taggedAtEpochMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (sourceRef.present) {
      map['source_ref'] = Variable<String>(sourceRef.value);
    }
    if (startMs.present) {
      map['start_ms'] = Variable<int>(startMs.value);
    }
    if (endMs.present) {
      map['end_ms'] = Variable<int>(endMs.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (tagIdsJson.present) {
      map['tag_ids_json'] = Variable<String>(tagIdsJson.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (instantMs.present) {
      map['instant_ms'] = Variable<int>(instantMs.value);
    }
    if (preMs.present) {
      map['pre_ms'] = Variable<int>(preMs.value);
    }
    if (postMs.present) {
      map['post_ms'] = Variable<int>(postMs.value);
    }
    if (adjustMs.present) {
      map['adjust_ms'] = Variable<int>(adjustMs.value);
    }
    if (period.present) {
      map['period'] = Variable<int>(period.value);
    }
    if (playerIdsJson.present) {
      map['player_ids_json'] = Variable<String>(playerIdsJson.value);
    }
    if (rating.present) {
      map['rating'] = Variable<String>(rating.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (taggedAtEpochMs.present) {
      map['tagged_at_epoch_ms'] = Variable<int>(taggedAtEpochMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LinkedMomentsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('sourceType: $sourceType, ')
          ..write('sourceRef: $sourceRef, ')
          ..write('startMs: $startMs, ')
          ..write('endMs: $endMs, ')
          ..write('title: $title, ')
          ..write('tagIdsJson: $tagIdsJson, ')
          ..write('authorName: $authorName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('instantMs: $instantMs, ')
          ..write('preMs: $preMs, ')
          ..write('postMs: $postMs, ')
          ..write('adjustMs: $adjustMs, ')
          ..write('period: $period, ')
          ..write('playerIdsJson: $playerIdsJson, ')
          ..write('rating: $rating, ')
          ..write('note: $note, ')
          ..write('taggedAtEpochMs: $taggedAtEpochMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AnalysisProjectsTable extends AnalysisProjects
    with TableInfo<$AnalysisProjectsTable, AnalysisProjectRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnalysisProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AnalysisKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AnalysisKind>($AnalysisProjectsTable.$converterkind);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _videoIdMeta = const VerificationMeta(
    'videoId',
  );
  @override
  late final GeneratedColumn<String> videoId = GeneratedColumn<String>(
    'video_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _teamIdMeta = const VerificationMeta('teamId');
  @override
  late final GeneratedColumn<String> teamId = GeneratedColumn<String>(
    'team_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _opponentMeta = const VerificationMeta(
    'opponent',
  );
  @override
  late final GeneratedColumn<String> opponent = GeneratedColumn<String>(
    'opponent',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clubIdMeta = const VerificationMeta('clubId');
  @override
  late final GeneratedColumn<String> clubId = GeneratedColumn<String>(
    'club_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _authorNameMeta = const VerificationMeta(
    'authorName',
  );
  @override
  late final GeneratedColumn<String> authorName = GeneratedColumn<String>(
    'author_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerDeviceIdMeta = const VerificationMeta(
    'ownerDeviceId',
  );
  @override
  late final GeneratedColumn<String> ownerDeviceId = GeneratedColumn<String>(
    'owner_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _kickoffEpochMsMeta = const VerificationMeta(
    'kickoffEpochMs',
  );
  @override
  late final GeneratedColumn<int> kickoffEpochMs = GeneratedColumn<int>(
    'kickoff_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _firstHalfEndEpochMsMeta =
      const VerificationMeta('firstHalfEndEpochMs');
  @override
  late final GeneratedColumn<int> firstHalfEndEpochMs = GeneratedColumn<int>(
    'first_half_end_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secondHalfKickoffEpochMsMeta =
      const VerificationMeta('secondHalfKickoffEpochMs');
  @override
  late final GeneratedColumn<int> secondHalfKickoffEpochMs =
      GeneratedColumn<int>(
        'second_half_kickoff_epoch_ms',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _matchEndEpochMsMeta = const VerificationMeta(
    'matchEndEpochMs',
  );
  @override
  late final GeneratedColumn<int> matchEndEpochMs = GeneratedColumn<int>(
    'match_end_epoch_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _halfDurationMsMeta = const VerificationMeta(
    'halfDurationMs',
  );
  @override
  late final GeneratedColumn<int> halfDurationMs = GeneratedColumn<int>(
    'half_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorFirstMsMeta = const VerificationMeta(
    'anchorFirstMs',
  );
  @override
  late final GeneratedColumn<int> anchorFirstMs = GeneratedColumn<int>(
    'anchor_first_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorSecondMsMeta = const VerificationMeta(
    'anchorSecondMs',
  );
  @override
  late final GeneratedColumn<int> anchorSecondMs = GeneratedColumn<int>(
    'anchor_second_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastPositionMsMeta = const VerificationMeta(
    'lastPositionMs',
  );
  @override
  late final GeneratedColumn<int> lastPositionMs = GeneratedColumn<int>(
    'last_position_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isMatchActiveMeta = const VerificationMeta(
    'isMatchActive',
  );
  @override
  late final GeneratedColumn<bool> isMatchActive = GeneratedColumn<bool>(
    'is_match_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_match_active" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodCountMeta = const VerificationMeta(
    'periodCount',
  );
  @override
  late final GeneratedColumn<int> periodCount = GeneratedColumn<int>(
    'period_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extraPeriodsJsonMeta = const VerificationMeta(
    'extraPeriodsJson',
  );
  @override
  late final GeneratedColumn<String> extraPeriodsJson = GeneratedColumn<String>(
    'extra_periods_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _extraAnchorsJsonMeta = const VerificationMeta(
    'extraAnchorsJson',
  );
  @override
  late final GeneratedColumn<String> extraAnchorsJson = GeneratedColumn<String>(
    'extra_anchors_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<VideoSyncMode?, String> syncMode =
      GeneratedColumn<String>(
        'sync_mode',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<VideoSyncMode?>(
        $AnalysisProjectsTable.$convertersyncModen,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    title,
    videoId,
    url,
    teamId,
    opponent,
    clubId,
    authorName,
    ownerDeviceId,
    kickoffEpochMs,
    firstHalfEndEpochMs,
    secondHalfKickoffEpochMs,
    matchEndEpochMs,
    halfDurationMs,
    anchorFirstMs,
    anchorSecondMs,
    lastPositionMs,
    isMatchActive,
    createdAt,
    updatedAt,
    periodCount,
    extraPeriodsJson,
    extraAnchorsJson,
    syncMode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'analysis_projects';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnalysisProjectRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('video_id')) {
      context.handle(
        _videoIdMeta,
        videoId.isAcceptableOrUnknown(data['video_id']!, _videoIdMeta),
      );
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    }
    if (data.containsKey('team_id')) {
      context.handle(
        _teamIdMeta,
        teamId.isAcceptableOrUnknown(data['team_id']!, _teamIdMeta),
      );
    }
    if (data.containsKey('opponent')) {
      context.handle(
        _opponentMeta,
        opponent.isAcceptableOrUnknown(data['opponent']!, _opponentMeta),
      );
    }
    if (data.containsKey('club_id')) {
      context.handle(
        _clubIdMeta,
        clubId.isAcceptableOrUnknown(data['club_id']!, _clubIdMeta),
      );
    }
    if (data.containsKey('author_name')) {
      context.handle(
        _authorNameMeta,
        authorName.isAcceptableOrUnknown(data['author_name']!, _authorNameMeta),
      );
    }
    if (data.containsKey('owner_device_id')) {
      context.handle(
        _ownerDeviceIdMeta,
        ownerDeviceId.isAcceptableOrUnknown(
          data['owner_device_id']!,
          _ownerDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('kickoff_epoch_ms')) {
      context.handle(
        _kickoffEpochMsMeta,
        kickoffEpochMs.isAcceptableOrUnknown(
          data['kickoff_epoch_ms']!,
          _kickoffEpochMsMeta,
        ),
      );
    }
    if (data.containsKey('first_half_end_epoch_ms')) {
      context.handle(
        _firstHalfEndEpochMsMeta,
        firstHalfEndEpochMs.isAcceptableOrUnknown(
          data['first_half_end_epoch_ms']!,
          _firstHalfEndEpochMsMeta,
        ),
      );
    }
    if (data.containsKey('second_half_kickoff_epoch_ms')) {
      context.handle(
        _secondHalfKickoffEpochMsMeta,
        secondHalfKickoffEpochMs.isAcceptableOrUnknown(
          data['second_half_kickoff_epoch_ms']!,
          _secondHalfKickoffEpochMsMeta,
        ),
      );
    }
    if (data.containsKey('match_end_epoch_ms')) {
      context.handle(
        _matchEndEpochMsMeta,
        matchEndEpochMs.isAcceptableOrUnknown(
          data['match_end_epoch_ms']!,
          _matchEndEpochMsMeta,
        ),
      );
    }
    if (data.containsKey('half_duration_ms')) {
      context.handle(
        _halfDurationMsMeta,
        halfDurationMs.isAcceptableOrUnknown(
          data['half_duration_ms']!,
          _halfDurationMsMeta,
        ),
      );
    }
    if (data.containsKey('anchor_first_ms')) {
      context.handle(
        _anchorFirstMsMeta,
        anchorFirstMs.isAcceptableOrUnknown(
          data['anchor_first_ms']!,
          _anchorFirstMsMeta,
        ),
      );
    }
    if (data.containsKey('anchor_second_ms')) {
      context.handle(
        _anchorSecondMsMeta,
        anchorSecondMs.isAcceptableOrUnknown(
          data['anchor_second_ms']!,
          _anchorSecondMsMeta,
        ),
      );
    }
    if (data.containsKey('last_position_ms')) {
      context.handle(
        _lastPositionMsMeta,
        lastPositionMs.isAcceptableOrUnknown(
          data['last_position_ms']!,
          _lastPositionMsMeta,
        ),
      );
    }
    if (data.containsKey('is_match_active')) {
      context.handle(
        _isMatchActiveMeta,
        isMatchActive.isAcceptableOrUnknown(
          data['is_match_active']!,
          _isMatchActiveMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('period_count')) {
      context.handle(
        _periodCountMeta,
        periodCount.isAcceptableOrUnknown(
          data['period_count']!,
          _periodCountMeta,
        ),
      );
    }
    if (data.containsKey('extra_periods_json')) {
      context.handle(
        _extraPeriodsJsonMeta,
        extraPeriodsJson.isAcceptableOrUnknown(
          data['extra_periods_json']!,
          _extraPeriodsJsonMeta,
        ),
      );
    }
    if (data.containsKey('extra_anchors_json')) {
      context.handle(
        _extraAnchorsJsonMeta,
        extraAnchorsJson.isAcceptableOrUnknown(
          data['extra_anchors_json']!,
          _extraAnchorsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AnalysisProjectRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnalysisProjectRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: $AnalysisProjectsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      videoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}video_id'],
      ),
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      ),
      teamId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team_id'],
      ),
      opponent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}opponent'],
      ),
      clubId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}club_id'],
      ),
      authorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_name'],
      ),
      ownerDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_device_id'],
      ),
      kickoffEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}kickoff_epoch_ms'],
      ),
      firstHalfEndEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_half_end_epoch_ms'],
      ),
      secondHalfKickoffEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}second_half_kickoff_epoch_ms'],
      ),
      matchEndEpochMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}match_end_epoch_ms'],
      ),
      halfDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}half_duration_ms'],
      ),
      anchorFirstMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}anchor_first_ms'],
      ),
      anchorSecondMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}anchor_second_ms'],
      ),
      lastPositionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_position_ms'],
      ),
      isMatchActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_match_active'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      periodCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}period_count'],
      ),
      extraPeriodsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extra_periods_json'],
      ),
      extraAnchorsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extra_anchors_json'],
      ),
      syncMode: $AnalysisProjectsTable.$convertersyncModen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_mode'],
        ),
      ),
    );
  }

  @override
  $AnalysisProjectsTable createAlias(String alias) {
    return $AnalysisProjectsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AnalysisKind, String, String> $converterkind =
      const EnumNameConverter<AnalysisKind>(AnalysisKind.values);
  static JsonTypeConverter2<VideoSyncMode, String, String> $convertersyncMode =
      const EnumNameConverter<VideoSyncMode>(VideoSyncMode.values);
  static JsonTypeConverter2<VideoSyncMode?, String?, String?>
  $convertersyncModen = JsonTypeConverter2.asNullable($convertersyncMode);
}

class AnalysisProjectRow extends DataClass
    implements Insertable<AnalysisProjectRow> {
  final String id;
  final AnalysisKind kind;
  final String title;

  /// The video; a live project has none until it is linked to one.
  final String? videoId;
  final String? url;

  /// Opaque id of the team (see [Teams]).
  final String? teamId;
  final String? opponent;
  final String? clubId;
  final String? authorName;

  /// Install that runs the live clock (only it may resume the match).
  final String? ownerDeviceId;

  /// Live match clock: wall-clock milliseconds since epoch.
  final int? kickoffEpochMs;
  final int? firstHalfEndEpochMs;
  final int? secondHalfKickoffEpochMs;
  final int? matchEndEpochMs;

  /// Length of each period (see [periodCount]); null in a free match.
  final int? halfDurationMs;

  /// Video position of each kickoff, set when synchronizing a live project with its video.
  /// Periods 1 and 2 only; the rest are in [extraAnchorsJson].
  final int? anchorFirstMs;
  final int? anchorSecondMs;

  /// Where the player was left on this device (never synced).
  final int? lastPositionMs;
  final bool isMatchActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Expected periods; null in older matches (two halves), 0 in a free match.
  final int? periodCount;

  /// The end of the second period and the periods from the third on:
  /// `[{"n":2,"e":ms},{"n":3,"s":ms,"e":ms}]` (epoch ms). See `project_periods.dart`.
  final String? extraPeriodsJson;

  /// Video position of the periods from the third on: `{"3":ms}`.
  final String? extraAnchorsJson;

  /// How the linked video was recorded; null: not chosen (see `videoSyncModeOf`).
  final VideoSyncMode? syncMode;
  const AnalysisProjectRow({
    required this.id,
    required this.kind,
    required this.title,
    this.videoId,
    this.url,
    this.teamId,
    this.opponent,
    this.clubId,
    this.authorName,
    this.ownerDeviceId,
    this.kickoffEpochMs,
    this.firstHalfEndEpochMs,
    this.secondHalfKickoffEpochMs,
    this.matchEndEpochMs,
    this.halfDurationMs,
    this.anchorFirstMs,
    this.anchorSecondMs,
    this.lastPositionMs,
    required this.isMatchActive,
    required this.createdAt,
    required this.updatedAt,
    this.periodCount,
    this.extraPeriodsJson,
    this.extraAnchorsJson,
    this.syncMode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['kind'] = Variable<String>(
        $AnalysisProjectsTable.$converterkind.toSql(kind),
      );
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || videoId != null) {
      map['video_id'] = Variable<String>(videoId);
    }
    if (!nullToAbsent || url != null) {
      map['url'] = Variable<String>(url);
    }
    if (!nullToAbsent || teamId != null) {
      map['team_id'] = Variable<String>(teamId);
    }
    if (!nullToAbsent || opponent != null) {
      map['opponent'] = Variable<String>(opponent);
    }
    if (!nullToAbsent || clubId != null) {
      map['club_id'] = Variable<String>(clubId);
    }
    if (!nullToAbsent || authorName != null) {
      map['author_name'] = Variable<String>(authorName);
    }
    if (!nullToAbsent || ownerDeviceId != null) {
      map['owner_device_id'] = Variable<String>(ownerDeviceId);
    }
    if (!nullToAbsent || kickoffEpochMs != null) {
      map['kickoff_epoch_ms'] = Variable<int>(kickoffEpochMs);
    }
    if (!nullToAbsent || firstHalfEndEpochMs != null) {
      map['first_half_end_epoch_ms'] = Variable<int>(firstHalfEndEpochMs);
    }
    if (!nullToAbsent || secondHalfKickoffEpochMs != null) {
      map['second_half_kickoff_epoch_ms'] = Variable<int>(
        secondHalfKickoffEpochMs,
      );
    }
    if (!nullToAbsent || matchEndEpochMs != null) {
      map['match_end_epoch_ms'] = Variable<int>(matchEndEpochMs);
    }
    if (!nullToAbsent || halfDurationMs != null) {
      map['half_duration_ms'] = Variable<int>(halfDurationMs);
    }
    if (!nullToAbsent || anchorFirstMs != null) {
      map['anchor_first_ms'] = Variable<int>(anchorFirstMs);
    }
    if (!nullToAbsent || anchorSecondMs != null) {
      map['anchor_second_ms'] = Variable<int>(anchorSecondMs);
    }
    if (!nullToAbsent || lastPositionMs != null) {
      map['last_position_ms'] = Variable<int>(lastPositionMs);
    }
    map['is_match_active'] = Variable<bool>(isMatchActive);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || periodCount != null) {
      map['period_count'] = Variable<int>(periodCount);
    }
    if (!nullToAbsent || extraPeriodsJson != null) {
      map['extra_periods_json'] = Variable<String>(extraPeriodsJson);
    }
    if (!nullToAbsent || extraAnchorsJson != null) {
      map['extra_anchors_json'] = Variable<String>(extraAnchorsJson);
    }
    if (!nullToAbsent || syncMode != null) {
      map['sync_mode'] = Variable<String>(
        $AnalysisProjectsTable.$convertersyncModen.toSql(syncMode),
      );
    }
    return map;
  }

  AnalysisProjectsCompanion toCompanion(bool nullToAbsent) {
    return AnalysisProjectsCompanion(
      id: Value(id),
      kind: Value(kind),
      title: Value(title),
      videoId: videoId == null && nullToAbsent
          ? const Value.absent()
          : Value(videoId),
      url: url == null && nullToAbsent ? const Value.absent() : Value(url),
      teamId: teamId == null && nullToAbsent
          ? const Value.absent()
          : Value(teamId),
      opponent: opponent == null && nullToAbsent
          ? const Value.absent()
          : Value(opponent),
      clubId: clubId == null && nullToAbsent
          ? const Value.absent()
          : Value(clubId),
      authorName: authorName == null && nullToAbsent
          ? const Value.absent()
          : Value(authorName),
      ownerDeviceId: ownerDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerDeviceId),
      kickoffEpochMs: kickoffEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(kickoffEpochMs),
      firstHalfEndEpochMs: firstHalfEndEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(firstHalfEndEpochMs),
      secondHalfKickoffEpochMs: secondHalfKickoffEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(secondHalfKickoffEpochMs),
      matchEndEpochMs: matchEndEpochMs == null && nullToAbsent
          ? const Value.absent()
          : Value(matchEndEpochMs),
      halfDurationMs: halfDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(halfDurationMs),
      anchorFirstMs: anchorFirstMs == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorFirstMs),
      anchorSecondMs: anchorSecondMs == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorSecondMs),
      lastPositionMs: lastPositionMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPositionMs),
      isMatchActive: Value(isMatchActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      periodCount: periodCount == null && nullToAbsent
          ? const Value.absent()
          : Value(periodCount),
      extraPeriodsJson: extraPeriodsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(extraPeriodsJson),
      extraAnchorsJson: extraAnchorsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(extraAnchorsJson),
      syncMode: syncMode == null && nullToAbsent
          ? const Value.absent()
          : Value(syncMode),
    );
  }

  factory AnalysisProjectRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnalysisProjectRow(
      id: serializer.fromJson<String>(json['id']),
      kind: $AnalysisProjectsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      title: serializer.fromJson<String>(json['title']),
      videoId: serializer.fromJson<String?>(json['videoId']),
      url: serializer.fromJson<String?>(json['url']),
      teamId: serializer.fromJson<String?>(json['teamId']),
      opponent: serializer.fromJson<String?>(json['opponent']),
      clubId: serializer.fromJson<String?>(json['clubId']),
      authorName: serializer.fromJson<String?>(json['authorName']),
      ownerDeviceId: serializer.fromJson<String?>(json['ownerDeviceId']),
      kickoffEpochMs: serializer.fromJson<int?>(json['kickoffEpochMs']),
      firstHalfEndEpochMs: serializer.fromJson<int?>(
        json['firstHalfEndEpochMs'],
      ),
      secondHalfKickoffEpochMs: serializer.fromJson<int?>(
        json['secondHalfKickoffEpochMs'],
      ),
      matchEndEpochMs: serializer.fromJson<int?>(json['matchEndEpochMs']),
      halfDurationMs: serializer.fromJson<int?>(json['halfDurationMs']),
      anchorFirstMs: serializer.fromJson<int?>(json['anchorFirstMs']),
      anchorSecondMs: serializer.fromJson<int?>(json['anchorSecondMs']),
      lastPositionMs: serializer.fromJson<int?>(json['lastPositionMs']),
      isMatchActive: serializer.fromJson<bool>(json['isMatchActive']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      periodCount: serializer.fromJson<int?>(json['periodCount']),
      extraPeriodsJson: serializer.fromJson<String?>(json['extraPeriodsJson']),
      extraAnchorsJson: serializer.fromJson<String?>(json['extraAnchorsJson']),
      syncMode: $AnalysisProjectsTable.$convertersyncModen.fromJson(
        serializer.fromJson<String?>(json['syncMode']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(
        $AnalysisProjectsTable.$converterkind.toJson(kind),
      ),
      'title': serializer.toJson<String>(title),
      'videoId': serializer.toJson<String?>(videoId),
      'url': serializer.toJson<String?>(url),
      'teamId': serializer.toJson<String?>(teamId),
      'opponent': serializer.toJson<String?>(opponent),
      'clubId': serializer.toJson<String?>(clubId),
      'authorName': serializer.toJson<String?>(authorName),
      'ownerDeviceId': serializer.toJson<String?>(ownerDeviceId),
      'kickoffEpochMs': serializer.toJson<int?>(kickoffEpochMs),
      'firstHalfEndEpochMs': serializer.toJson<int?>(firstHalfEndEpochMs),
      'secondHalfKickoffEpochMs': serializer.toJson<int?>(
        secondHalfKickoffEpochMs,
      ),
      'matchEndEpochMs': serializer.toJson<int?>(matchEndEpochMs),
      'halfDurationMs': serializer.toJson<int?>(halfDurationMs),
      'anchorFirstMs': serializer.toJson<int?>(anchorFirstMs),
      'anchorSecondMs': serializer.toJson<int?>(anchorSecondMs),
      'lastPositionMs': serializer.toJson<int?>(lastPositionMs),
      'isMatchActive': serializer.toJson<bool>(isMatchActive),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'periodCount': serializer.toJson<int?>(periodCount),
      'extraPeriodsJson': serializer.toJson<String?>(extraPeriodsJson),
      'extraAnchorsJson': serializer.toJson<String?>(extraAnchorsJson),
      'syncMode': serializer.toJson<String?>(
        $AnalysisProjectsTable.$convertersyncModen.toJson(syncMode),
      ),
    };
  }

  AnalysisProjectRow copyWith({
    String? id,
    AnalysisKind? kind,
    String? title,
    Value<String?> videoId = const Value.absent(),
    Value<String?> url = const Value.absent(),
    Value<String?> teamId = const Value.absent(),
    Value<String?> opponent = const Value.absent(),
    Value<String?> clubId = const Value.absent(),
    Value<String?> authorName = const Value.absent(),
    Value<String?> ownerDeviceId = const Value.absent(),
    Value<int?> kickoffEpochMs = const Value.absent(),
    Value<int?> firstHalfEndEpochMs = const Value.absent(),
    Value<int?> secondHalfKickoffEpochMs = const Value.absent(),
    Value<int?> matchEndEpochMs = const Value.absent(),
    Value<int?> halfDurationMs = const Value.absent(),
    Value<int?> anchorFirstMs = const Value.absent(),
    Value<int?> anchorSecondMs = const Value.absent(),
    Value<int?> lastPositionMs = const Value.absent(),
    bool? isMatchActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<int?> periodCount = const Value.absent(),
    Value<String?> extraPeriodsJson = const Value.absent(),
    Value<String?> extraAnchorsJson = const Value.absent(),
    Value<VideoSyncMode?> syncMode = const Value.absent(),
  }) => AnalysisProjectRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    videoId: videoId.present ? videoId.value : this.videoId,
    url: url.present ? url.value : this.url,
    teamId: teamId.present ? teamId.value : this.teamId,
    opponent: opponent.present ? opponent.value : this.opponent,
    clubId: clubId.present ? clubId.value : this.clubId,
    authorName: authorName.present ? authorName.value : this.authorName,
    ownerDeviceId: ownerDeviceId.present
        ? ownerDeviceId.value
        : this.ownerDeviceId,
    kickoffEpochMs: kickoffEpochMs.present
        ? kickoffEpochMs.value
        : this.kickoffEpochMs,
    firstHalfEndEpochMs: firstHalfEndEpochMs.present
        ? firstHalfEndEpochMs.value
        : this.firstHalfEndEpochMs,
    secondHalfKickoffEpochMs: secondHalfKickoffEpochMs.present
        ? secondHalfKickoffEpochMs.value
        : this.secondHalfKickoffEpochMs,
    matchEndEpochMs: matchEndEpochMs.present
        ? matchEndEpochMs.value
        : this.matchEndEpochMs,
    halfDurationMs: halfDurationMs.present
        ? halfDurationMs.value
        : this.halfDurationMs,
    anchorFirstMs: anchorFirstMs.present
        ? anchorFirstMs.value
        : this.anchorFirstMs,
    anchorSecondMs: anchorSecondMs.present
        ? anchorSecondMs.value
        : this.anchorSecondMs,
    lastPositionMs: lastPositionMs.present
        ? lastPositionMs.value
        : this.lastPositionMs,
    isMatchActive: isMatchActive ?? this.isMatchActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    periodCount: periodCount.present ? periodCount.value : this.periodCount,
    extraPeriodsJson: extraPeriodsJson.present
        ? extraPeriodsJson.value
        : this.extraPeriodsJson,
    extraAnchorsJson: extraAnchorsJson.present
        ? extraAnchorsJson.value
        : this.extraAnchorsJson,
    syncMode: syncMode.present ? syncMode.value : this.syncMode,
  );
  AnalysisProjectRow copyWithCompanion(AnalysisProjectsCompanion data) {
    return AnalysisProjectRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      videoId: data.videoId.present ? data.videoId.value : this.videoId,
      url: data.url.present ? data.url.value : this.url,
      teamId: data.teamId.present ? data.teamId.value : this.teamId,
      opponent: data.opponent.present ? data.opponent.value : this.opponent,
      clubId: data.clubId.present ? data.clubId.value : this.clubId,
      authorName: data.authorName.present
          ? data.authorName.value
          : this.authorName,
      ownerDeviceId: data.ownerDeviceId.present
          ? data.ownerDeviceId.value
          : this.ownerDeviceId,
      kickoffEpochMs: data.kickoffEpochMs.present
          ? data.kickoffEpochMs.value
          : this.kickoffEpochMs,
      firstHalfEndEpochMs: data.firstHalfEndEpochMs.present
          ? data.firstHalfEndEpochMs.value
          : this.firstHalfEndEpochMs,
      secondHalfKickoffEpochMs: data.secondHalfKickoffEpochMs.present
          ? data.secondHalfKickoffEpochMs.value
          : this.secondHalfKickoffEpochMs,
      matchEndEpochMs: data.matchEndEpochMs.present
          ? data.matchEndEpochMs.value
          : this.matchEndEpochMs,
      halfDurationMs: data.halfDurationMs.present
          ? data.halfDurationMs.value
          : this.halfDurationMs,
      anchorFirstMs: data.anchorFirstMs.present
          ? data.anchorFirstMs.value
          : this.anchorFirstMs,
      anchorSecondMs: data.anchorSecondMs.present
          ? data.anchorSecondMs.value
          : this.anchorSecondMs,
      lastPositionMs: data.lastPositionMs.present
          ? data.lastPositionMs.value
          : this.lastPositionMs,
      isMatchActive: data.isMatchActive.present
          ? data.isMatchActive.value
          : this.isMatchActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      periodCount: data.periodCount.present
          ? data.periodCount.value
          : this.periodCount,
      extraPeriodsJson: data.extraPeriodsJson.present
          ? data.extraPeriodsJson.value
          : this.extraPeriodsJson,
      extraAnchorsJson: data.extraAnchorsJson.present
          ? data.extraAnchorsJson.value
          : this.extraAnchorsJson,
      syncMode: data.syncMode.present ? data.syncMode.value : this.syncMode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnalysisProjectRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('videoId: $videoId, ')
          ..write('url: $url, ')
          ..write('teamId: $teamId, ')
          ..write('opponent: $opponent, ')
          ..write('clubId: $clubId, ')
          ..write('authorName: $authorName, ')
          ..write('ownerDeviceId: $ownerDeviceId, ')
          ..write('kickoffEpochMs: $kickoffEpochMs, ')
          ..write('firstHalfEndEpochMs: $firstHalfEndEpochMs, ')
          ..write('secondHalfKickoffEpochMs: $secondHalfKickoffEpochMs, ')
          ..write('matchEndEpochMs: $matchEndEpochMs, ')
          ..write('halfDurationMs: $halfDurationMs, ')
          ..write('anchorFirstMs: $anchorFirstMs, ')
          ..write('anchorSecondMs: $anchorSecondMs, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('isMatchActive: $isMatchActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('periodCount: $periodCount, ')
          ..write('extraPeriodsJson: $extraPeriodsJson, ')
          ..write('extraAnchorsJson: $extraAnchorsJson, ')
          ..write('syncMode: $syncMode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    kind,
    title,
    videoId,
    url,
    teamId,
    opponent,
    clubId,
    authorName,
    ownerDeviceId,
    kickoffEpochMs,
    firstHalfEndEpochMs,
    secondHalfKickoffEpochMs,
    matchEndEpochMs,
    halfDurationMs,
    anchorFirstMs,
    anchorSecondMs,
    lastPositionMs,
    isMatchActive,
    createdAt,
    updatedAt,
    periodCount,
    extraPeriodsJson,
    extraAnchorsJson,
    syncMode,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnalysisProjectRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.videoId == this.videoId &&
          other.url == this.url &&
          other.teamId == this.teamId &&
          other.opponent == this.opponent &&
          other.clubId == this.clubId &&
          other.authorName == this.authorName &&
          other.ownerDeviceId == this.ownerDeviceId &&
          other.kickoffEpochMs == this.kickoffEpochMs &&
          other.firstHalfEndEpochMs == this.firstHalfEndEpochMs &&
          other.secondHalfKickoffEpochMs == this.secondHalfKickoffEpochMs &&
          other.matchEndEpochMs == this.matchEndEpochMs &&
          other.halfDurationMs == this.halfDurationMs &&
          other.anchorFirstMs == this.anchorFirstMs &&
          other.anchorSecondMs == this.anchorSecondMs &&
          other.lastPositionMs == this.lastPositionMs &&
          other.isMatchActive == this.isMatchActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.periodCount == this.periodCount &&
          other.extraPeriodsJson == this.extraPeriodsJson &&
          other.extraAnchorsJson == this.extraAnchorsJson &&
          other.syncMode == this.syncMode);
}

class AnalysisProjectsCompanion extends UpdateCompanion<AnalysisProjectRow> {
  final Value<String> id;
  final Value<AnalysisKind> kind;
  final Value<String> title;
  final Value<String?> videoId;
  final Value<String?> url;
  final Value<String?> teamId;
  final Value<String?> opponent;
  final Value<String?> clubId;
  final Value<String?> authorName;
  final Value<String?> ownerDeviceId;
  final Value<int?> kickoffEpochMs;
  final Value<int?> firstHalfEndEpochMs;
  final Value<int?> secondHalfKickoffEpochMs;
  final Value<int?> matchEndEpochMs;
  final Value<int?> halfDurationMs;
  final Value<int?> anchorFirstMs;
  final Value<int?> anchorSecondMs;
  final Value<int?> lastPositionMs;
  final Value<bool> isMatchActive;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int?> periodCount;
  final Value<String?> extraPeriodsJson;
  final Value<String?> extraAnchorsJson;
  final Value<VideoSyncMode?> syncMode;
  final Value<int> rowid;
  const AnalysisProjectsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.videoId = const Value.absent(),
    this.url = const Value.absent(),
    this.teamId = const Value.absent(),
    this.opponent = const Value.absent(),
    this.clubId = const Value.absent(),
    this.authorName = const Value.absent(),
    this.ownerDeviceId = const Value.absent(),
    this.kickoffEpochMs = const Value.absent(),
    this.firstHalfEndEpochMs = const Value.absent(),
    this.secondHalfKickoffEpochMs = const Value.absent(),
    this.matchEndEpochMs = const Value.absent(),
    this.halfDurationMs = const Value.absent(),
    this.anchorFirstMs = const Value.absent(),
    this.anchorSecondMs = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.isMatchActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.periodCount = const Value.absent(),
    this.extraPeriodsJson = const Value.absent(),
    this.extraAnchorsJson = const Value.absent(),
    this.syncMode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AnalysisProjectsCompanion.insert({
    required String id,
    required AnalysisKind kind,
    required String title,
    this.videoId = const Value.absent(),
    this.url = const Value.absent(),
    this.teamId = const Value.absent(),
    this.opponent = const Value.absent(),
    this.clubId = const Value.absent(),
    this.authorName = const Value.absent(),
    this.ownerDeviceId = const Value.absent(),
    this.kickoffEpochMs = const Value.absent(),
    this.firstHalfEndEpochMs = const Value.absent(),
    this.secondHalfKickoffEpochMs = const Value.absent(),
    this.matchEndEpochMs = const Value.absent(),
    this.halfDurationMs = const Value.absent(),
    this.anchorFirstMs = const Value.absent(),
    this.anchorSecondMs = const Value.absent(),
    this.lastPositionMs = const Value.absent(),
    this.isMatchActive = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.periodCount = const Value.absent(),
    this.extraPeriodsJson = const Value.absent(),
    this.extraAnchorsJson = const Value.absent(),
    this.syncMode = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<AnalysisProjectRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? videoId,
    Expression<String>? url,
    Expression<String>? teamId,
    Expression<String>? opponent,
    Expression<String>? clubId,
    Expression<String>? authorName,
    Expression<String>? ownerDeviceId,
    Expression<int>? kickoffEpochMs,
    Expression<int>? firstHalfEndEpochMs,
    Expression<int>? secondHalfKickoffEpochMs,
    Expression<int>? matchEndEpochMs,
    Expression<int>? halfDurationMs,
    Expression<int>? anchorFirstMs,
    Expression<int>? anchorSecondMs,
    Expression<int>? lastPositionMs,
    Expression<bool>? isMatchActive,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? periodCount,
    Expression<String>? extraPeriodsJson,
    Expression<String>? extraAnchorsJson,
    Expression<String>? syncMode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (videoId != null) 'video_id': videoId,
      if (url != null) 'url': url,
      if (teamId != null) 'team_id': teamId,
      if (opponent != null) 'opponent': opponent,
      if (clubId != null) 'club_id': clubId,
      if (authorName != null) 'author_name': authorName,
      if (ownerDeviceId != null) 'owner_device_id': ownerDeviceId,
      if (kickoffEpochMs != null) 'kickoff_epoch_ms': kickoffEpochMs,
      if (firstHalfEndEpochMs != null)
        'first_half_end_epoch_ms': firstHalfEndEpochMs,
      if (secondHalfKickoffEpochMs != null)
        'second_half_kickoff_epoch_ms': secondHalfKickoffEpochMs,
      if (matchEndEpochMs != null) 'match_end_epoch_ms': matchEndEpochMs,
      if (halfDurationMs != null) 'half_duration_ms': halfDurationMs,
      if (anchorFirstMs != null) 'anchor_first_ms': anchorFirstMs,
      if (anchorSecondMs != null) 'anchor_second_ms': anchorSecondMs,
      if (lastPositionMs != null) 'last_position_ms': lastPositionMs,
      if (isMatchActive != null) 'is_match_active': isMatchActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (periodCount != null) 'period_count': periodCount,
      if (extraPeriodsJson != null) 'extra_periods_json': extraPeriodsJson,
      if (extraAnchorsJson != null) 'extra_anchors_json': extraAnchorsJson,
      if (syncMode != null) 'sync_mode': syncMode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AnalysisProjectsCompanion copyWith({
    Value<String>? id,
    Value<AnalysisKind>? kind,
    Value<String>? title,
    Value<String?>? videoId,
    Value<String?>? url,
    Value<String?>? teamId,
    Value<String?>? opponent,
    Value<String?>? clubId,
    Value<String?>? authorName,
    Value<String?>? ownerDeviceId,
    Value<int?>? kickoffEpochMs,
    Value<int?>? firstHalfEndEpochMs,
    Value<int?>? secondHalfKickoffEpochMs,
    Value<int?>? matchEndEpochMs,
    Value<int?>? halfDurationMs,
    Value<int?>? anchorFirstMs,
    Value<int?>? anchorSecondMs,
    Value<int?>? lastPositionMs,
    Value<bool>? isMatchActive,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int?>? periodCount,
    Value<String?>? extraPeriodsJson,
    Value<String?>? extraAnchorsJson,
    Value<VideoSyncMode?>? syncMode,
    Value<int>? rowid,
  }) {
    return AnalysisProjectsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      videoId: videoId ?? this.videoId,
      url: url ?? this.url,
      teamId: teamId ?? this.teamId,
      opponent: opponent ?? this.opponent,
      clubId: clubId ?? this.clubId,
      authorName: authorName ?? this.authorName,
      ownerDeviceId: ownerDeviceId ?? this.ownerDeviceId,
      kickoffEpochMs: kickoffEpochMs ?? this.kickoffEpochMs,
      firstHalfEndEpochMs: firstHalfEndEpochMs ?? this.firstHalfEndEpochMs,
      secondHalfKickoffEpochMs:
          secondHalfKickoffEpochMs ?? this.secondHalfKickoffEpochMs,
      matchEndEpochMs: matchEndEpochMs ?? this.matchEndEpochMs,
      halfDurationMs: halfDurationMs ?? this.halfDurationMs,
      anchorFirstMs: anchorFirstMs ?? this.anchorFirstMs,
      anchorSecondMs: anchorSecondMs ?? this.anchorSecondMs,
      lastPositionMs: lastPositionMs ?? this.lastPositionMs,
      isMatchActive: isMatchActive ?? this.isMatchActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      periodCount: periodCount ?? this.periodCount,
      extraPeriodsJson: extraPeriodsJson ?? this.extraPeriodsJson,
      extraAnchorsJson: extraAnchorsJson ?? this.extraAnchorsJson,
      syncMode: syncMode ?? this.syncMode,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $AnalysisProjectsTable.$converterkind.toSql(kind.value),
      );
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (videoId.present) {
      map['video_id'] = Variable<String>(videoId.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (teamId.present) {
      map['team_id'] = Variable<String>(teamId.value);
    }
    if (opponent.present) {
      map['opponent'] = Variable<String>(opponent.value);
    }
    if (clubId.present) {
      map['club_id'] = Variable<String>(clubId.value);
    }
    if (authorName.present) {
      map['author_name'] = Variable<String>(authorName.value);
    }
    if (ownerDeviceId.present) {
      map['owner_device_id'] = Variable<String>(ownerDeviceId.value);
    }
    if (kickoffEpochMs.present) {
      map['kickoff_epoch_ms'] = Variable<int>(kickoffEpochMs.value);
    }
    if (firstHalfEndEpochMs.present) {
      map['first_half_end_epoch_ms'] = Variable<int>(firstHalfEndEpochMs.value);
    }
    if (secondHalfKickoffEpochMs.present) {
      map['second_half_kickoff_epoch_ms'] = Variable<int>(
        secondHalfKickoffEpochMs.value,
      );
    }
    if (matchEndEpochMs.present) {
      map['match_end_epoch_ms'] = Variable<int>(matchEndEpochMs.value);
    }
    if (halfDurationMs.present) {
      map['half_duration_ms'] = Variable<int>(halfDurationMs.value);
    }
    if (anchorFirstMs.present) {
      map['anchor_first_ms'] = Variable<int>(anchorFirstMs.value);
    }
    if (anchorSecondMs.present) {
      map['anchor_second_ms'] = Variable<int>(anchorSecondMs.value);
    }
    if (lastPositionMs.present) {
      map['last_position_ms'] = Variable<int>(lastPositionMs.value);
    }
    if (isMatchActive.present) {
      map['is_match_active'] = Variable<bool>(isMatchActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (periodCount.present) {
      map['period_count'] = Variable<int>(periodCount.value);
    }
    if (extraPeriodsJson.present) {
      map['extra_periods_json'] = Variable<String>(extraPeriodsJson.value);
    }
    if (extraAnchorsJson.present) {
      map['extra_anchors_json'] = Variable<String>(extraAnchorsJson.value);
    }
    if (syncMode.present) {
      map['sync_mode'] = Variable<String>(
        $AnalysisProjectsTable.$convertersyncModen.toSql(syncMode.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnalysisProjectsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('videoId: $videoId, ')
          ..write('url: $url, ')
          ..write('teamId: $teamId, ')
          ..write('opponent: $opponent, ')
          ..write('clubId: $clubId, ')
          ..write('authorName: $authorName, ')
          ..write('ownerDeviceId: $ownerDeviceId, ')
          ..write('kickoffEpochMs: $kickoffEpochMs, ')
          ..write('firstHalfEndEpochMs: $firstHalfEndEpochMs, ')
          ..write('secondHalfKickoffEpochMs: $secondHalfKickoffEpochMs, ')
          ..write('matchEndEpochMs: $matchEndEpochMs, ')
          ..write('halfDurationMs: $halfDurationMs, ')
          ..write('anchorFirstMs: $anchorFirstMs, ')
          ..write('anchorSecondMs: $anchorSecondMs, ')
          ..write('lastPositionMs: $lastPositionMs, ')
          ..write('isMatchActive: $isMatchActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('periodCount: $periodCount, ')
          ..write('extraPeriodsJson: $extraPeriodsJson, ')
          ..write('extraAnchorsJson: $extraAnchorsJson, ')
          ..write('syncMode: $syncMode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LibraryDatabase extends GeneratedDatabase {
  _$LibraryDatabase(QueryExecutor e) : super(e);
  $LibraryDatabaseManager get managers => $LibraryDatabaseManager(this);
  late final $TagTemplatesTable tagTemplates = $TagTemplatesTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $TagsTable tags = $TagsTable(this);
  late final $ClipsTable clips = $ClipsTable(this);
  late final $ClipTagsTable clipTags = $ClipTagsTable(this);
  late final $ClubsTable clubs = $ClubsTable(this);
  late final $CoachProfilesTable coachProfiles = $CoachProfilesTable(this);
  late final $TeamAssignmentsTable teamAssignments = $TeamAssignmentsTable(
    this,
  );
  late final $TeamsTable teams = $TeamsTable(this);
  late final $PublishedClipsTable publishedClips = $PublishedClipsTable(this);
  late final $ContentLinksTable contentLinks = $ContentLinksTable(this);
  late final $SyncEntriesTable syncEntries = $SyncEntriesTable(this);
  late final $SyncRemoteStateTable syncRemoteState = $SyncRemoteStateTable(
    this,
  );
  late final $MediaAssetsTable mediaAssets = $MediaAssetsTable(this);
  late final $LinkedMomentsTable linkedMoments = $LinkedMomentsTable(this);
  late final $AnalysisProjectsTable analysisProjects = $AnalysisProjectsTable(
    this,
  );
  late final Index clipTagsEventId = Index(
    'clip_tags_event_id',
    'CREATE UNIQUE INDEX clip_tags_event_id ON clip_tags (event_id)',
  );
  late final Index publishedClipsScopeTeam = Index(
    'published_clips_scope_team',
    'CREATE INDEX published_clips_scope_team ON published_clips (scope, team_id)',
  );
  late final Index publishedClipsKind = Index(
    'published_clips_kind',
    'CREATE INDEX published_clips_kind ON published_clips (kind)',
  );
  late final Index contentLinksFrom = Index(
    'content_links_from',
    'CREATE INDEX content_links_from ON content_links (from_id)',
  );
  late final Index contentLinksTo = Index(
    'content_links_to',
    'CREATE INDEX content_links_to ON content_links (to_id)',
  );
  late final Index linkedMomentsSource = Index(
    'linked_moments_source',
    'CREATE INDEX linked_moments_source ON linked_moments (source_ref)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    tagTemplates,
    sessions,
    tags,
    clips,
    clipTags,
    clubs,
    coachProfiles,
    teamAssignments,
    teams,
    publishedClips,
    contentLinks,
    syncEntries,
    syncRemoteState,
    mediaAssets,
    linkedMoments,
    analysisProjects,
    clipTagsEventId,
    publishedClipsScopeTeam,
    publishedClipsKind,
    contentLinksFrom,
    contentLinksTo,
    linkedMomentsSource,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tag_templates',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tag_templates',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('tags', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('clips', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'clips',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('clip_tags', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$TagTemplatesTableCreateCompanionBuilder =
    TagTemplatesCompanion Function({
      required String id,
      Value<String?> name,
      required String sport,
      Value<bool> builtIn,
      Value<int> schemaVersion,
      Value<int> rowid,
    });
typedef $$TagTemplatesTableUpdateCompanionBuilder =
    TagTemplatesCompanion Function({
      Value<String> id,
      Value<String?> name,
      Value<String> sport,
      Value<bool> builtIn,
      Value<int> schemaVersion,
      Value<int> rowid,
    });

final class $$TagTemplatesTableReferences
    extends BaseReferences<_$LibraryDatabase, $TagTemplatesTable, TemplateRow> {
  $$TagTemplatesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SessionsTable, List<SessionRow>>
  _sessionsRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.sessions,
    aliasName: 'tag_templates__id__sessions__template_id',
  );

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TagsTable, List<TagRow>> _tagsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tags,
    aliasName: 'tag_templates__id__tags__template_id',
  );

  $$TagsTableProcessedTableManager get tagsRefs {
    final manager = $$TagsTableTableManager(
      $_db,
      $_db.tags,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_tagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TagTemplatesTableFilterComposer
    extends Composer<_$LibraryDatabase, $TagTemplatesTable> {
  $$TagTemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get builtIn => $composableBuilder(
    column: $table.builtIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionsRefs(
    Expression<bool> Function($$SessionsTableFilterComposer f) f,
  ) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tagsRefs(
    Expression<bool> Function($$TagsTableFilterComposer f) f,
  ) {
    final $$TagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableFilterComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagTemplatesTableOrderingComposer
    extends Composer<_$LibraryDatabase, $TagTemplatesTable> {
  $$TagTemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get builtIn => $composableBuilder(
    column: $table.builtIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TagTemplatesTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $TagTemplatesTable> {
  $$TagTemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get sport =>
      $composableBuilder(column: $table.sport, builder: (column) => column);

  GeneratedColumn<bool> get builtIn =>
      $composableBuilder(column: $table.builtIn, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  Expression<T> sessionsRefs<T extends Object>(
    Expression<T> Function($$SessionsTableAnnotationComposer a) f,
  ) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tagsRefs<T extends Object>(
    Expression<T> Function($$TagsTableAnnotationComposer a) f,
  ) {
    final $$TagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tags,
      getReferencedColumn: (t) => t.templateId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagsTableAnnotationComposer(
            $db: $db,
            $table: $db.tags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TagTemplatesTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $TagTemplatesTable,
          TemplateRow,
          $$TagTemplatesTableFilterComposer,
          $$TagTemplatesTableOrderingComposer,
          $$TagTemplatesTableAnnotationComposer,
          $$TagTemplatesTableCreateCompanionBuilder,
          $$TagTemplatesTableUpdateCompanionBuilder,
          (TemplateRow, $$TagTemplatesTableReferences),
          TemplateRow,
          PrefetchHooks Function({bool sessionsRefs, bool tagsRefs})
        > {
  $$TagTemplatesTableTableManager(
    _$LibraryDatabase db,
    $TagTemplatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String> sport = const Value.absent(),
                Value<bool> builtIn = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagTemplatesCompanion(
                id: id,
                name: name,
                sport: sport,
                builtIn: builtIn,
                schemaVersion: schemaVersion,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> name = const Value.absent(),
                required String sport,
                Value<bool> builtIn = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagTemplatesCompanion.insert(
                id: id,
                name: name,
                sport: sport,
                builtIn: builtIn,
                schemaVersion: schemaVersion,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$TagTemplatesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionsRefs = false, tagsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (sessionsRefs) db.sessions,
                if (tagsRefs) db.tags,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (sessionsRefs)
                    await $_getPrefetchedData<
                      TemplateRow,
                      $TagTemplatesTable,
                      SessionRow
                    >(
                      currentTable: table,
                      referencedTable: $$TagTemplatesTableReferences
                          ._sessionsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TagTemplatesTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.templateId == item.id),
                      typedResults: items,
                    ),
                  if (tagsRefs)
                    await $_getPrefetchedData<
                      TemplateRow,
                      $TagTemplatesTable,
                      TagRow
                    >(
                      currentTable: table,
                      referencedTable: $$TagTemplatesTableReferences
                          ._tagsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TagTemplatesTableReferences(db, table, p0).tagsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.templateId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TagTemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $TagTemplatesTable,
      TemplateRow,
      $$TagTemplatesTableFilterComposer,
      $$TagTemplatesTableOrderingComposer,
      $$TagTemplatesTableAnnotationComposer,
      $$TagTemplatesTableCreateCompanionBuilder,
      $$TagTemplatesTableUpdateCompanionBuilder,
      (TemplateRow, $$TagTemplatesTableReferences),
      TemplateRow,
      PrefetchHooks Function({bool sessionsRefs, bool tagsRefs})
    >;
typedef $$SessionsTableCreateCompanionBuilder =
    SessionsCompanion Function({
      required String id,
      required String name,
      required SessionType type,
      required DateTime startedAt,
      Value<String?> templateId,
      Value<String?> author,
      Value<String?> authorId,
      Value<String?> clubId,
      Value<String?> teamId,
      Value<int> rowid,
    });
typedef $$SessionsTableUpdateCompanionBuilder =
    SessionsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<SessionType> type,
      Value<DateTime> startedAt,
      Value<String?> templateId,
      Value<String?> author,
      Value<String?> authorId,
      Value<String?> clubId,
      Value<String?> teamId,
      Value<int> rowid,
    });

final class $$SessionsTableReferences
    extends BaseReferences<_$LibraryDatabase, $SessionsTable, SessionRow> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TagTemplatesTable _templateIdTable(_$LibraryDatabase db) =>
      db.tagTemplates.createAlias('sessions__template_id__tag_templates__id');

  $$TagTemplatesTableProcessedTableManager? get templateId {
    final $_column = $_itemColumn<String>('template_id');
    if ($_column == null) return null;
    final manager = $$TagTemplatesTableTableManager(
      $_db,
      $_db.tagTemplates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ClipsTable, List<ClipRow>> _clipsRefsTable(
    _$LibraryDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.clips,
    aliasName: 'sessions__id__clips__session_id',
  );

  $$ClipsTableProcessedTableManager get clipsRefs {
    final manager = $$ClipsTableTableManager(
      $_db,
      $_db.clips,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_clipsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionsTableFilterComposer
    extends Composer<_$LibraryDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SessionType, SessionType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnFilters(column),
  );

  $$TagTemplatesTableFilterComposer get templateId {
    final $$TagTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.tagTemplates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.tagTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> clipsRefs(
    Expression<bool> Function($$ClipsTableFilterComposer f) f,
  ) {
    final $$ClipsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.clips,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipsTableFilterComposer(
            $db: $db,
            $table: $db.clips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorId => $composableBuilder(
    column: $table.authorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnOrderings(column),
  );

  $$TagTemplatesTableOrderingComposer get templateId {
    final $$TagTemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.tagTemplates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagTemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.tagTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SessionType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get authorId =>
      $composableBuilder(column: $table.authorId, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  $$TagTemplatesTableAnnotationComposer get templateId {
    final $$TagTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.tagTemplates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.tagTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> clipsRefs<T extends Object>(
    Expression<T> Function($$ClipsTableAnnotationComposer a) f,
  ) {
    final $$ClipsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.clips,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipsTableAnnotationComposer(
            $db: $db,
            $table: $db.clips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SessionsTable,
          SessionRow,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (SessionRow, $$SessionsTableReferences),
          SessionRow,
          PrefetchHooks Function({bool templateId, bool clipsRefs})
        > {
  $$SessionsTableTableManager(_$LibraryDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<SessionType> type = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> authorId = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                name: name,
                type: type,
                startedAt: startedAt,
                templateId: templateId,
                author: author,
                authorId: authorId,
                clubId: clubId,
                teamId: teamId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required SessionType type,
                required DateTime startedAt,
                Value<String?> templateId = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> authorId = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                name: name,
                type: type,
                startedAt: startedAt,
                templateId: templateId,
                author: author,
                authorId: authorId,
                clubId: clubId,
                teamId: teamId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({templateId = false, clipsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (clipsRefs) db.clips],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (templateId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.templateId,
                                referencedTable: $$SessionsTableReferences
                                    ._templateIdTable(db),
                                referencedColumn: $$SessionsTableReferences
                                    ._templateIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (clipsRefs)
                    await $_getPrefetchedData<
                      SessionRow,
                      $SessionsTable,
                      ClipRow
                    >(
                      currentTable: table,
                      referencedTable: $$SessionsTableReferences
                          ._clipsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SessionsTableReferences(db, table, p0).clipsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.sessionId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SessionsTable,
      SessionRow,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (SessionRow, $$SessionsTableReferences),
      SessionRow,
      PrefetchHooks Function({bool templateId, bool clipsRefs})
    >;
typedef $$TagsTableCreateCompanionBuilder =
    TagsCompanion Function({
      required String id,
      required String templateId,
      Value<String?> name,
      required int color,
      required int position,
      Value<bool> archived,
      Value<int> rowid,
    });
typedef $$TagsTableUpdateCompanionBuilder =
    TagsCompanion Function({
      Value<String> id,
      Value<String> templateId,
      Value<String?> name,
      Value<int> color,
      Value<int> position,
      Value<bool> archived,
      Value<int> rowid,
    });

final class $$TagsTableReferences
    extends BaseReferences<_$LibraryDatabase, $TagsTable, TagRow> {
  $$TagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TagTemplatesTable _templateIdTable(_$LibraryDatabase db) =>
      db.tagTemplates.createAlias('tags__template_id__tag_templates__id');

  $$TagTemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$TagTemplatesTableTableManager(
      $_db,
      $_db.tagTemplates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TagsTableFilterComposer
    extends Composer<_$LibraryDatabase, $TagsTable> {
  $$TagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  $$TagTemplatesTableFilterComposer get templateId {
    final $$TagTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.tagTemplates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.tagTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $TagsTable> {
  $$TagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  $$TagTemplatesTableOrderingComposer get templateId {
    final $$TagTemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.tagTemplates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagTemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.tagTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $TagsTable> {
  $$TagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  $$TagTemplatesTableAnnotationComposer get templateId {
    final $$TagTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.tagTemplates,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.tagTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $TagsTable,
          TagRow,
          $$TagsTableFilterComposer,
          $$TagsTableOrderingComposer,
          $$TagsTableAnnotationComposer,
          $$TagsTableCreateCompanionBuilder,
          $$TagsTableUpdateCompanionBuilder,
          (TagRow, $$TagsTableReferences),
          TagRow,
          PrefetchHooks Function({bool templateId})
        > {
  $$TagsTableTableManager(_$LibraryDatabase db, $TagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion(
                id: id,
                templateId: templateId,
                name: name,
                color: color,
                position: position,
                archived: archived,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String templateId,
                Value<String?> name = const Value.absent(),
                required int color,
                required int position,
                Value<bool> archived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TagsCompanion.insert(
                id: id,
                templateId: templateId,
                name: name,
                color: color,
                position: position,
                archived: archived,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$TagsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({templateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (templateId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.templateId,
                                referencedTable: $$TagsTableReferences
                                    ._templateIdTable(db),
                                referencedColumn: $$TagsTableReferences
                                    ._templateIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TagsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $TagsTable,
      TagRow,
      $$TagsTableFilterComposer,
      $$TagsTableOrderingComposer,
      $$TagsTableAnnotationComposer,
      $$TagsTableCreateCompanionBuilder,
      $$TagsTableUpdateCompanionBuilder,
      (TagRow, $$TagsTableReferences),
      TagRow,
      PrefetchHooks Function({bool templateId})
    >;
typedef $$ClipsTableCreateCompanionBuilder =
    ClipsCompanion Function({
      required String id,
      required String sessionId,
      Value<String?> requestId,
      Value<String?> cameraId,
      required DateTime requestedAt,
      Value<DateTime?> cameraTime,
      Value<int?> durationMs,
      required String filePath,
      required int sizeBytes,
      Value<String?> sha256,
      Value<String?> title,
      Value<String?> notes,
      Value<int?> trimStartMs,
      Value<int?> trimEndMs,
      Value<String?> authorName,
      Value<ClubRole?> authorRole,
      Value<String?> authorDeviceId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<String?> sourcePublishedId,
      Value<String?> sourceSha256,
      Value<DateTime?> importedAt,
      Value<int> rowid,
    });
typedef $$ClipsTableUpdateCompanionBuilder =
    ClipsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String?> requestId,
      Value<String?> cameraId,
      Value<DateTime> requestedAt,
      Value<DateTime?> cameraTime,
      Value<int?> durationMs,
      Value<String> filePath,
      Value<int> sizeBytes,
      Value<String?> sha256,
      Value<String?> title,
      Value<String?> notes,
      Value<int?> trimStartMs,
      Value<int?> trimEndMs,
      Value<String?> authorName,
      Value<ClubRole?> authorRole,
      Value<String?> authorDeviceId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> sourcePublishedId,
      Value<String?> sourceSha256,
      Value<DateTime?> importedAt,
      Value<int> rowid,
    });

final class $$ClipsTableReferences
    extends BaseReferences<_$LibraryDatabase, $ClipsTable, ClipRow> {
  $$ClipsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$LibraryDatabase db) =>
      db.sessions.createAlias('clips__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ClipTagsTable, List<ClipTagRow>>
  _clipTagsRefsTable(_$LibraryDatabase db) => MultiTypedResultKey.fromTable(
    db.clipTags,
    aliasName: 'clips__id__clip_tags__clip_id',
  );

  $$ClipTagsTableProcessedTableManager get clipTagsRefs {
    final manager = $$ClipTagsTableTableManager(
      $_db,
      $_db.clipTags,
    ).filter((f) => f.clipId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_clipTagsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ClipsTableFilterComposer
    extends Composer<_$LibraryDatabase, $ClipsTable> {
  $$ClipsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestId => $composableBuilder(
    column: $table.requestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cameraId => $composableBuilder(
    column: $table.cameraId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cameraTime => $composableBuilder(
    column: $table.cameraTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trimStartMs => $composableBuilder(
    column: $table.trimStartMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trimEndMs => $composableBuilder(
    column: $table.trimEndMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ClubRole?, ClubRole, String> get authorRole =>
      $composableBuilder(
        column: $table.authorRole,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePublishedId => $composableBuilder(
    column: $table.sourcePublishedId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceSha256 => $composableBuilder(
    column: $table.sourceSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> clipTagsRefs(
    Expression<bool> Function($$ClipTagsTableFilterComposer f) f,
  ) {
    final $$ClipTagsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.clipTags,
      getReferencedColumn: (t) => t.clipId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipTagsTableFilterComposer(
            $db: $db,
            $table: $db.clipTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClipsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $ClipsTable> {
  $$ClipsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestId => $composableBuilder(
    column: $table.requestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cameraId => $composableBuilder(
    column: $table.cameraId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cameraTime => $composableBuilder(
    column: $table.cameraTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trimStartMs => $composableBuilder(
    column: $table.trimStartMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trimEndMs => $composableBuilder(
    column: $table.trimEndMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorRole => $composableBuilder(
    column: $table.authorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePublishedId => $composableBuilder(
    column: $table.sourcePublishedId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceSha256 => $composableBuilder(
    column: $table.sourceSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClipsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $ClipsTable> {
  $$ClipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get requestId =>
      $composableBuilder(column: $table.requestId, builder: (column) => column);

  GeneratedColumn<String> get cameraId =>
      $composableBuilder(column: $table.cameraId, builder: (column) => column);

  GeneratedColumn<DateTime> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cameraTime => $composableBuilder(
    column: $table.cameraTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get trimStartMs => $composableBuilder(
    column: $table.trimStartMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trimEndMs =>
      $composableBuilder(column: $table.trimEndMs, builder: (column) => column);

  GeneratedColumn<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ClubRole?, String> get authorRole =>
      $composableBuilder(
        column: $table.authorRole,
        builder: (column) => column,
      );

  GeneratedColumn<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get sourcePublishedId => $composableBuilder(
    column: $table.sourcePublishedId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceSha256 => $composableBuilder(
    column: $table.sourceSha256,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => column,
  );

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> clipTagsRefs<T extends Object>(
    Expression<T> Function($$ClipTagsTableAnnotationComposer a) f,
  ) {
    final $$ClipTagsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.clipTags,
      getReferencedColumn: (t) => t.clipId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipTagsTableAnnotationComposer(
            $db: $db,
            $table: $db.clipTags,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClipsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $ClipsTable,
          ClipRow,
          $$ClipsTableFilterComposer,
          $$ClipsTableOrderingComposer,
          $$ClipsTableAnnotationComposer,
          $$ClipsTableCreateCompanionBuilder,
          $$ClipsTableUpdateCompanionBuilder,
          (ClipRow, $$ClipsTableReferences),
          ClipRow,
          PrefetchHooks Function({bool sessionId, bool clipTagsRefs})
        > {
  $$ClipsTableTableManager(_$LibraryDatabase db, $ClipsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String?> requestId = const Value.absent(),
                Value<String?> cameraId = const Value.absent(),
                Value<DateTime> requestedAt = const Value.absent(),
                Value<DateTime?> cameraTime = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String?> sha256 = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> trimStartMs = const Value.absent(),
                Value<int?> trimEndMs = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<ClubRole?> authorRole = const Value.absent(),
                Value<String?> authorDeviceId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> sourcePublishedId = const Value.absent(),
                Value<String?> sourceSha256 = const Value.absent(),
                Value<DateTime?> importedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClipsCompanion(
                id: id,
                sessionId: sessionId,
                requestId: requestId,
                cameraId: cameraId,
                requestedAt: requestedAt,
                cameraTime: cameraTime,
                durationMs: durationMs,
                filePath: filePath,
                sizeBytes: sizeBytes,
                sha256: sha256,
                title: title,
                notes: notes,
                trimStartMs: trimStartMs,
                trimEndMs: trimEndMs,
                authorName: authorName,
                authorRole: authorRole,
                authorDeviceId: authorDeviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sourcePublishedId: sourcePublishedId,
                sourceSha256: sourceSha256,
                importedAt: importedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                Value<String?> requestId = const Value.absent(),
                Value<String?> cameraId = const Value.absent(),
                required DateTime requestedAt,
                Value<DateTime?> cameraTime = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                required String filePath,
                required int sizeBytes,
                Value<String?> sha256 = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> trimStartMs = const Value.absent(),
                Value<int?> trimEndMs = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<ClubRole?> authorRole = const Value.absent(),
                Value<String?> authorDeviceId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<String?> sourcePublishedId = const Value.absent(),
                Value<String?> sourceSha256 = const Value.absent(),
                Value<DateTime?> importedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClipsCompanion.insert(
                id: id,
                sessionId: sessionId,
                requestId: requestId,
                cameraId: cameraId,
                requestedAt: requestedAt,
                cameraTime: cameraTime,
                durationMs: durationMs,
                filePath: filePath,
                sizeBytes: sizeBytes,
                sha256: sha256,
                title: title,
                notes: notes,
                trimStartMs: trimStartMs,
                trimEndMs: trimEndMs,
                authorName: authorName,
                authorRole: authorRole,
                authorDeviceId: authorDeviceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sourcePublishedId: sourcePublishedId,
                sourceSha256: sourceSha256,
                importedAt: importedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable(table), $$ClipsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false, clipTagsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (clipTagsRefs) db.clipTags],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable: $$ClipsTableReferences
                                    ._sessionIdTable(db),
                                referencedColumn: $$ClipsTableReferences
                                    ._sessionIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (clipTagsRefs)
                    await $_getPrefetchedData<ClipRow, $ClipsTable, ClipTagRow>(
                      currentTable: table,
                      referencedTable: $$ClipsTableReferences
                          ._clipTagsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ClipsTableReferences(db, table, p0).clipTagsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.clipId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ClipsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $ClipsTable,
      ClipRow,
      $$ClipsTableFilterComposer,
      $$ClipsTableOrderingComposer,
      $$ClipsTableAnnotationComposer,
      $$ClipsTableCreateCompanionBuilder,
      $$ClipsTableUpdateCompanionBuilder,
      (ClipRow, $$ClipsTableReferences),
      ClipRow,
      PrefetchHooks Function({bool sessionId, bool clipTagsRefs})
    >;
typedef $$ClipTagsTableCreateCompanionBuilder =
    ClipTagsCompanion Function({
      required String clipId,
      required String tagId,
      Value<String?> authorName,
      Value<ClubRole?> authorRole,
      Value<String?> authorDeviceId,
      Value<String?> eventId,
      Value<int?> hostSeq,
      Value<int> rowid,
    });
typedef $$ClipTagsTableUpdateCompanionBuilder =
    ClipTagsCompanion Function({
      Value<String> clipId,
      Value<String> tagId,
      Value<String?> authorName,
      Value<ClubRole?> authorRole,
      Value<String?> authorDeviceId,
      Value<String?> eventId,
      Value<int?> hostSeq,
      Value<int> rowid,
    });

final class $$ClipTagsTableReferences
    extends BaseReferences<_$LibraryDatabase, $ClipTagsTable, ClipTagRow> {
  $$ClipTagsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ClipsTable _clipIdTable(_$LibraryDatabase db) =>
      db.clips.createAlias('clip_tags__clip_id__clips__id');

  $$ClipsTableProcessedTableManager get clipId {
    final $_column = $_itemColumn<String>('clip_id')!;

    final manager = $$ClipsTableTableManager(
      $_db,
      $_db.clips,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_clipIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ClipTagsTableFilterComposer
    extends Composer<_$LibraryDatabase, $ClipTagsTable> {
  $$ClipTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get tagId => $composableBuilder(
    column: $table.tagId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ClubRole?, ClubRole, String> get authorRole =>
      $composableBuilder(
        column: $table.authorRole,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hostSeq => $composableBuilder(
    column: $table.hostSeq,
    builder: (column) => ColumnFilters(column),
  );

  $$ClipsTableFilterComposer get clipId {
    final $$ClipsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clipId,
      referencedTable: $db.clips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipsTableFilterComposer(
            $db: $db,
            $table: $db.clips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClipTagsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $ClipTagsTable> {
  $$ClipTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get tagId => $composableBuilder(
    column: $table.tagId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorRole => $composableBuilder(
    column: $table.authorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hostSeq => $composableBuilder(
    column: $table.hostSeq,
    builder: (column) => ColumnOrderings(column),
  );

  $$ClipsTableOrderingComposer get clipId {
    final $$ClipsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clipId,
      referencedTable: $db.clips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipsTableOrderingComposer(
            $db: $db,
            $table: $db.clips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClipTagsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $ClipTagsTable> {
  $$ClipTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get tagId =>
      $composableBuilder(column: $table.tagId, builder: (column) => column);

  GeneratedColumn<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ClubRole?, String> get authorRole =>
      $composableBuilder(
        column: $table.authorRole,
        builder: (column) => column,
      );

  GeneratedColumn<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<int> get hostSeq =>
      $composableBuilder(column: $table.hostSeq, builder: (column) => column);

  $$ClipsTableAnnotationComposer get clipId {
    final $$ClipsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clipId,
      referencedTable: $db.clips,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClipsTableAnnotationComposer(
            $db: $db,
            $table: $db.clips,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClipTagsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $ClipTagsTable,
          ClipTagRow,
          $$ClipTagsTableFilterComposer,
          $$ClipTagsTableOrderingComposer,
          $$ClipTagsTableAnnotationComposer,
          $$ClipTagsTableCreateCompanionBuilder,
          $$ClipTagsTableUpdateCompanionBuilder,
          (ClipTagRow, $$ClipTagsTableReferences),
          ClipTagRow,
          PrefetchHooks Function({bool clipId})
        > {
  $$ClipTagsTableTableManager(_$LibraryDatabase db, $ClipTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClipTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClipTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClipTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clipId = const Value.absent(),
                Value<String> tagId = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<ClubRole?> authorRole = const Value.absent(),
                Value<String?> authorDeviceId = const Value.absent(),
                Value<String?> eventId = const Value.absent(),
                Value<int?> hostSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClipTagsCompanion(
                clipId: clipId,
                tagId: tagId,
                authorName: authorName,
                authorRole: authorRole,
                authorDeviceId: authorDeviceId,
                eventId: eventId,
                hostSeq: hostSeq,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clipId,
                required String tagId,
                Value<String?> authorName = const Value.absent(),
                Value<ClubRole?> authorRole = const Value.absent(),
                Value<String?> authorDeviceId = const Value.absent(),
                Value<String?> eventId = const Value.absent(),
                Value<int?> hostSeq = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClipTagsCompanion.insert(
                clipId: clipId,
                tagId: tagId,
                authorName: authorName,
                authorRole: authorRole,
                authorDeviceId: authorDeviceId,
                eventId: eventId,
                hostSeq: hostSeq,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ClipTagsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({clipId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (clipId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.clipId,
                                referencedTable: $$ClipTagsTableReferences
                                    ._clipIdTable(db),
                                referencedColumn: $$ClipTagsTableReferences
                                    ._clipIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ClipTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $ClipTagsTable,
      ClipTagRow,
      $$ClipTagsTableFilterComposer,
      $$ClipTagsTableOrderingComposer,
      $$ClipTagsTableAnnotationComposer,
      $$ClipTagsTableCreateCompanionBuilder,
      $$ClipTagsTableUpdateCompanionBuilder,
      (ClipTagRow, $$ClipTagsTableReferences),
      ClipTagRow,
      PrefetchHooks Function({bool clipId})
    >;
typedef $$ClubsTableCreateCompanionBuilder =
    ClubsCompanion Function({
      required String id,
      required String name,
      required DateTime createdAt,
      Value<String?> publicFolderId,
      Value<String?> publicFolderName,
      Value<int> rowid,
    });
typedef $$ClubsTableUpdateCompanionBuilder =
    ClubsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<DateTime> createdAt,
      Value<String?> publicFolderId,
      Value<String?> publicFolderName,
      Value<int> rowid,
    });

class $$ClubsTableFilterComposer
    extends Composer<_$LibraryDatabase, $ClubsTable> {
  $$ClubsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publicFolderId => $composableBuilder(
    column: $table.publicFolderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publicFolderName => $composableBuilder(
    column: $table.publicFolderName,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClubsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $ClubsTable> {
  $$ClubsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publicFolderId => $composableBuilder(
    column: $table.publicFolderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publicFolderName => $composableBuilder(
    column: $table.publicFolderName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClubsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $ClubsTable> {
  $$ClubsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get publicFolderId => $composableBuilder(
    column: $table.publicFolderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get publicFolderName => $composableBuilder(
    column: $table.publicFolderName,
    builder: (column) => column,
  );
}

class $$ClubsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $ClubsTable,
          ClubRow,
          $$ClubsTableFilterComposer,
          $$ClubsTableOrderingComposer,
          $$ClubsTableAnnotationComposer,
          $$ClubsTableCreateCompanionBuilder,
          $$ClubsTableUpdateCompanionBuilder,
          (ClubRow, BaseReferences<_$LibraryDatabase, $ClubsTable, ClubRow>),
          ClubRow,
          PrefetchHooks Function()
        > {
  $$ClubsTableTableManager(_$LibraryDatabase db, $ClubsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClubsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClubsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClubsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> publicFolderId = const Value.absent(),
                Value<String?> publicFolderName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClubsCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                publicFolderId: publicFolderId,
                publicFolderName: publicFolderName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required DateTime createdAt,
                Value<String?> publicFolderId = const Value.absent(),
                Value<String?> publicFolderName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ClubsCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                publicFolderId: publicFolderId,
                publicFolderName: publicFolderName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ClubsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $ClubsTable,
      ClubRow,
      $$ClubsTableFilterComposer,
      $$ClubsTableOrderingComposer,
      $$ClubsTableAnnotationComposer,
      $$ClubsTableCreateCompanionBuilder,
      $$ClubsTableUpdateCompanionBuilder,
      (ClubRow, BaseReferences<_$LibraryDatabase, $ClubsTable, ClubRow>),
      ClubRow,
      PrefetchHooks Function()
    >;
typedef $$CoachProfilesTableCreateCompanionBuilder =
    CoachProfilesCompanion Function({
      required String id,
      required String clubId,
      required String fullName,
      Value<String?> analystId,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$CoachProfilesTableUpdateCompanionBuilder =
    CoachProfilesCompanion Function({
      Value<String> id,
      Value<String> clubId,
      Value<String> fullName,
      Value<String?> analystId,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$CoachProfilesTableFilterComposer
    extends Composer<_$LibraryDatabase, $CoachProfilesTable> {
  $$CoachProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get analystId => $composableBuilder(
    column: $table.analystId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CoachProfilesTableOrderingComposer
    extends Composer<_$LibraryDatabase, $CoachProfilesTable> {
  $$CoachProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get analystId => $composableBuilder(
    column: $table.analystId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoachProfilesTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $CoachProfilesTable> {
  $$CoachProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get analystId =>
      $composableBuilder(column: $table.analystId, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CoachProfilesTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $CoachProfilesTable,
          CoachProfileRow,
          $$CoachProfilesTableFilterComposer,
          $$CoachProfilesTableOrderingComposer,
          $$CoachProfilesTableAnnotationComposer,
          $$CoachProfilesTableCreateCompanionBuilder,
          $$CoachProfilesTableUpdateCompanionBuilder,
          (
            CoachProfileRow,
            BaseReferences<
              _$LibraryDatabase,
              $CoachProfilesTable,
              CoachProfileRow
            >,
          ),
          CoachProfileRow,
          PrefetchHooks Function()
        > {
  $$CoachProfilesTableTableManager(
    _$LibraryDatabase db,
    $CoachProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoachProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoachProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoachProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> clubId = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String?> analystId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CoachProfilesCompanion(
                id: id,
                clubId: clubId,
                fullName: fullName,
                analystId: analystId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String clubId,
                required String fullName,
                Value<String?> analystId = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => CoachProfilesCompanion.insert(
                id: id,
                clubId: clubId,
                fullName: fullName,
                analystId: analystId,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CoachProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $CoachProfilesTable,
      CoachProfileRow,
      $$CoachProfilesTableFilterComposer,
      $$CoachProfilesTableOrderingComposer,
      $$CoachProfilesTableAnnotationComposer,
      $$CoachProfilesTableCreateCompanionBuilder,
      $$CoachProfilesTableUpdateCompanionBuilder,
      (
        CoachProfileRow,
        BaseReferences<_$LibraryDatabase, $CoachProfilesTable, CoachProfileRow>,
      ),
      CoachProfileRow,
      PrefetchHooks Function()
    >;
typedef $$TeamAssignmentsTableCreateCompanionBuilder =
    TeamAssignmentsCompanion Function({
      required String id,
      required String clubId,
      required String coachId,
      Value<String?> teamId,
      required ClubRole role,
      Value<int> rowid,
    });
typedef $$TeamAssignmentsTableUpdateCompanionBuilder =
    TeamAssignmentsCompanion Function({
      Value<String> id,
      Value<String> clubId,
      Value<String> coachId,
      Value<String?> teamId,
      Value<ClubRole> role,
      Value<int> rowid,
    });

class $$TeamAssignmentsTableFilterComposer
    extends Composer<_$LibraryDatabase, $TeamAssignmentsTable> {
  $$TeamAssignmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coachId => $composableBuilder(
    column: $table.coachId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ClubRole, ClubRole, String> get role =>
      $composableBuilder(
        column: $table.role,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$TeamAssignmentsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $TeamAssignmentsTable> {
  $$TeamAssignmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coachId => $composableBuilder(
    column: $table.coachId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TeamAssignmentsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $TeamAssignmentsTable> {
  $$TeamAssignmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get coachId =>
      $composableBuilder(column: $table.coachId, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ClubRole, String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);
}

class $$TeamAssignmentsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $TeamAssignmentsTable,
          TeamAssignmentRow,
          $$TeamAssignmentsTableFilterComposer,
          $$TeamAssignmentsTableOrderingComposer,
          $$TeamAssignmentsTableAnnotationComposer,
          $$TeamAssignmentsTableCreateCompanionBuilder,
          $$TeamAssignmentsTableUpdateCompanionBuilder,
          (
            TeamAssignmentRow,
            BaseReferences<
              _$LibraryDatabase,
              $TeamAssignmentsTable,
              TeamAssignmentRow
            >,
          ),
          TeamAssignmentRow,
          PrefetchHooks Function()
        > {
  $$TeamAssignmentsTableTableManager(
    _$LibraryDatabase db,
    $TeamAssignmentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TeamAssignmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TeamAssignmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TeamAssignmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> clubId = const Value.absent(),
                Value<String> coachId = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<ClubRole> role = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TeamAssignmentsCompanion(
                id: id,
                clubId: clubId,
                coachId: coachId,
                teamId: teamId,
                role: role,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String clubId,
                required String coachId,
                Value<String?> teamId = const Value.absent(),
                required ClubRole role,
                Value<int> rowid = const Value.absent(),
              }) => TeamAssignmentsCompanion.insert(
                id: id,
                clubId: clubId,
                coachId: coachId,
                teamId: teamId,
                role: role,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TeamAssignmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $TeamAssignmentsTable,
      TeamAssignmentRow,
      $$TeamAssignmentsTableFilterComposer,
      $$TeamAssignmentsTableOrderingComposer,
      $$TeamAssignmentsTableAnnotationComposer,
      $$TeamAssignmentsTableCreateCompanionBuilder,
      $$TeamAssignmentsTableUpdateCompanionBuilder,
      (
        TeamAssignmentRow,
        BaseReferences<
          _$LibraryDatabase,
          $TeamAssignmentsTable,
          TeamAssignmentRow
        >,
      ),
      TeamAssignmentRow,
      PrefetchHooks Function()
    >;
typedef $$TeamsTableCreateCompanionBuilder =
    TeamsCompanion Function({
      required String id,
      Value<String?> clubId,
      required String name,
      Value<String?> category,
      Value<String?> season,
      required DateTime createdAt,
      Value<String?> gender,
      Value<String?> driveFolderId,
      Value<String?> driveFolderName,
      Value<int> rowid,
    });
typedef $$TeamsTableUpdateCompanionBuilder =
    TeamsCompanion Function({
      Value<String> id,
      Value<String?> clubId,
      Value<String> name,
      Value<String?> category,
      Value<String?> season,
      Value<DateTime> createdAt,
      Value<String?> gender,
      Value<String?> driveFolderId,
      Value<String?> driveFolderName,
      Value<int> rowid,
    });

class $$TeamsTableFilterComposer
    extends Composer<_$LibraryDatabase, $TeamsTable> {
  $$TeamsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get season => $composableBuilder(
    column: $table.season,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveFolderId => $composableBuilder(
    column: $table.driveFolderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveFolderName => $composableBuilder(
    column: $table.driveFolderName,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TeamsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $TeamsTable> {
  $$TeamsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get season => $composableBuilder(
    column: $table.season,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveFolderId => $composableBuilder(
    column: $table.driveFolderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveFolderName => $composableBuilder(
    column: $table.driveFolderName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TeamsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $TeamsTable> {
  $$TeamsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get season =>
      $composableBuilder(column: $table.season, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get gender =>
      $composableBuilder(column: $table.gender, builder: (column) => column);

  GeneratedColumn<String> get driveFolderId => $composableBuilder(
    column: $table.driveFolderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get driveFolderName => $composableBuilder(
    column: $table.driveFolderName,
    builder: (column) => column,
  );
}

class $$TeamsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $TeamsTable,
          TeamRow,
          $$TeamsTableFilterComposer,
          $$TeamsTableOrderingComposer,
          $$TeamsTableAnnotationComposer,
          $$TeamsTableCreateCompanionBuilder,
          $$TeamsTableUpdateCompanionBuilder,
          (TeamRow, BaseReferences<_$LibraryDatabase, $TeamsTable, TeamRow>),
          TeamRow,
          PrefetchHooks Function()
        > {
  $$TeamsTableTableManager(_$LibraryDatabase db, $TeamsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TeamsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TeamsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TeamsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String?> season = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> gender = const Value.absent(),
                Value<String?> driveFolderId = const Value.absent(),
                Value<String?> driveFolderName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TeamsCompanion(
                id: id,
                clubId: clubId,
                name: name,
                category: category,
                season: season,
                createdAt: createdAt,
                gender: gender,
                driveFolderId: driveFolderId,
                driveFolderName: driveFolderName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> clubId = const Value.absent(),
                required String name,
                Value<String?> category = const Value.absent(),
                Value<String?> season = const Value.absent(),
                required DateTime createdAt,
                Value<String?> gender = const Value.absent(),
                Value<String?> driveFolderId = const Value.absent(),
                Value<String?> driveFolderName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TeamsCompanion.insert(
                id: id,
                clubId: clubId,
                name: name,
                category: category,
                season: season,
                createdAt: createdAt,
                gender: gender,
                driveFolderId: driveFolderId,
                driveFolderName: driveFolderName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TeamsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $TeamsTable,
      TeamRow,
      $$TeamsTableFilterComposer,
      $$TeamsTableOrderingComposer,
      $$TeamsTableAnnotationComposer,
      $$TeamsTableCreateCompanionBuilder,
      $$TeamsTableUpdateCompanionBuilder,
      (TeamRow, BaseReferences<_$LibraryDatabase, $TeamsTable, TeamRow>),
      TeamRow,
      PrefetchHooks Function()
    >;
typedef $$PublishedClipsTableCreateCompanionBuilder =
    PublishedClipsCompanion Function({
      required String id,
      required String clipId,
      Value<String?> clubId,
      Value<String?> teamId,
      Value<String?> teamName,
      Value<String?> category,
      required String title,
      Value<String?> notes,
      Value<String?> collectionName,
      Value<String?> collectionKind,
      Value<int?> trimStartMs,
      Value<int?> trimEndMs,
      Value<int?> durationMs,
      Value<String?> authorName,
      Value<ClubRole?> authorRole,
      Value<String?> authorDeviceId,
      Value<String> tagsJson,
      required DateTime publishedAt,
      required String videoFileId,
      required String metaFileId,
      Value<String?> sha256,
      Value<int?> sizeBytes,
      Value<bool> downloaded,
      Value<String?> localClipId,
      Value<String?> localPath,
      Value<String?> thumbFileId,
      Value<String?> collectionId,
      Value<String> kind,
      Value<String?> mimeType,
      Value<String?> webViewLink,
      Value<String> scope,
      Value<int> rowid,
    });
typedef $$PublishedClipsTableUpdateCompanionBuilder =
    PublishedClipsCompanion Function({
      Value<String> id,
      Value<String> clipId,
      Value<String?> clubId,
      Value<String?> teamId,
      Value<String?> teamName,
      Value<String?> category,
      Value<String> title,
      Value<String?> notes,
      Value<String?> collectionName,
      Value<String?> collectionKind,
      Value<int?> trimStartMs,
      Value<int?> trimEndMs,
      Value<int?> durationMs,
      Value<String?> authorName,
      Value<ClubRole?> authorRole,
      Value<String?> authorDeviceId,
      Value<String> tagsJson,
      Value<DateTime> publishedAt,
      Value<String> videoFileId,
      Value<String> metaFileId,
      Value<String?> sha256,
      Value<int?> sizeBytes,
      Value<bool> downloaded,
      Value<String?> localClipId,
      Value<String?> localPath,
      Value<String?> thumbFileId,
      Value<String?> collectionId,
      Value<String> kind,
      Value<String?> mimeType,
      Value<String?> webViewLink,
      Value<String> scope,
      Value<int> rowid,
    });

class $$PublishedClipsTableFilterComposer
    extends Composer<_$LibraryDatabase, $PublishedClipsTable> {
  $$PublishedClipsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clipId => $composableBuilder(
    column: $table.clipId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get teamName => $composableBuilder(
    column: $table.teamName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionName => $composableBuilder(
    column: $table.collectionName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionKind => $composableBuilder(
    column: $table.collectionKind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trimStartMs => $composableBuilder(
    column: $table.trimStartMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trimEndMs => $composableBuilder(
    column: $table.trimEndMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ClubRole?, ClubRole, String> get authorRole =>
      $composableBuilder(
        column: $table.authorRole,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get videoFileId => $composableBuilder(
    column: $table.videoFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metaFileId => $composableBuilder(
    column: $table.metaFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localClipId => $composableBuilder(
    column: $table.localClipId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbFileId => $composableBuilder(
    column: $table.thumbFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get webViewLink => $composableBuilder(
    column: $table.webViewLink,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PublishedClipsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $PublishedClipsTable> {
  $$PublishedClipsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clipId => $composableBuilder(
    column: $table.clipId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get teamName => $composableBuilder(
    column: $table.teamName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionName => $composableBuilder(
    column: $table.collectionName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionKind => $composableBuilder(
    column: $table.collectionKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trimStartMs => $composableBuilder(
    column: $table.trimStartMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trimEndMs => $composableBuilder(
    column: $table.trimEndMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorRole => $composableBuilder(
    column: $table.authorRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get videoFileId => $composableBuilder(
    column: $table.videoFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metaFileId => $composableBuilder(
    column: $table.metaFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localClipId => $composableBuilder(
    column: $table.localClipId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localPath => $composableBuilder(
    column: $table.localPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbFileId => $composableBuilder(
    column: $table.thumbFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get webViewLink => $composableBuilder(
    column: $table.webViewLink,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PublishedClipsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $PublishedClipsTable> {
  $$PublishedClipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clipId =>
      $composableBuilder(column: $table.clipId, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get teamName =>
      $composableBuilder(column: $table.teamName, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get collectionName => $composableBuilder(
    column: $table.collectionName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get collectionKind => $composableBuilder(
    column: $table.collectionKind,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trimStartMs => $composableBuilder(
    column: $table.trimStartMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get trimEndMs =>
      $composableBuilder(column: $table.trimEndMs, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ClubRole?, String> get authorRole =>
      $composableBuilder(
        column: $table.authorRole,
        builder: (column) => column,
      );

  GeneratedColumn<String> get authorDeviceId => $composableBuilder(
    column: $table.authorDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get videoFileId => $composableBuilder(
    column: $table.videoFileId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metaFileId => $composableBuilder(
    column: $table.metaFileId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<bool> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localClipId => $composableBuilder(
    column: $table.localClipId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localPath =>
      $composableBuilder(column: $table.localPath, builder: (column) => column);

  GeneratedColumn<String> get thumbFileId => $composableBuilder(
    column: $table.thumbFileId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<String> get webViewLink => $composableBuilder(
    column: $table.webViewLink,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);
}

class $$PublishedClipsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $PublishedClipsTable,
          PublishedClipRow,
          $$PublishedClipsTableFilterComposer,
          $$PublishedClipsTableOrderingComposer,
          $$PublishedClipsTableAnnotationComposer,
          $$PublishedClipsTableCreateCompanionBuilder,
          $$PublishedClipsTableUpdateCompanionBuilder,
          (
            PublishedClipRow,
            BaseReferences<
              _$LibraryDatabase,
              $PublishedClipsTable,
              PublishedClipRow
            >,
          ),
          PublishedClipRow,
          PrefetchHooks Function()
        > {
  $$PublishedClipsTableTableManager(
    _$LibraryDatabase db,
    $PublishedClipsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PublishedClipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PublishedClipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PublishedClipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> clipId = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<String?> teamName = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> collectionName = const Value.absent(),
                Value<String?> collectionKind = const Value.absent(),
                Value<int?> trimStartMs = const Value.absent(),
                Value<int?> trimEndMs = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<ClubRole?> authorRole = const Value.absent(),
                Value<String?> authorDeviceId = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<DateTime> publishedAt = const Value.absent(),
                Value<String> videoFileId = const Value.absent(),
                Value<String> metaFileId = const Value.absent(),
                Value<String?> sha256 = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<bool> downloaded = const Value.absent(),
                Value<String?> localClipId = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> thumbFileId = const Value.absent(),
                Value<String?> collectionId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<String?> webViewLink = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PublishedClipsCompanion(
                id: id,
                clipId: clipId,
                clubId: clubId,
                teamId: teamId,
                teamName: teamName,
                category: category,
                title: title,
                notes: notes,
                collectionName: collectionName,
                collectionKind: collectionKind,
                trimStartMs: trimStartMs,
                trimEndMs: trimEndMs,
                durationMs: durationMs,
                authorName: authorName,
                authorRole: authorRole,
                authorDeviceId: authorDeviceId,
                tagsJson: tagsJson,
                publishedAt: publishedAt,
                videoFileId: videoFileId,
                metaFileId: metaFileId,
                sha256: sha256,
                sizeBytes: sizeBytes,
                downloaded: downloaded,
                localClipId: localClipId,
                localPath: localPath,
                thumbFileId: thumbFileId,
                collectionId: collectionId,
                kind: kind,
                mimeType: mimeType,
                webViewLink: webViewLink,
                scope: scope,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String clipId,
                Value<String?> clubId = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<String?> teamName = const Value.absent(),
                Value<String?> category = const Value.absent(),
                required String title,
                Value<String?> notes = const Value.absent(),
                Value<String?> collectionName = const Value.absent(),
                Value<String?> collectionKind = const Value.absent(),
                Value<int?> trimStartMs = const Value.absent(),
                Value<int?> trimEndMs = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<ClubRole?> authorRole = const Value.absent(),
                Value<String?> authorDeviceId = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                required DateTime publishedAt,
                required String videoFileId,
                required String metaFileId,
                Value<String?> sha256 = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<bool> downloaded = const Value.absent(),
                Value<String?> localClipId = const Value.absent(),
                Value<String?> localPath = const Value.absent(),
                Value<String?> thumbFileId = const Value.absent(),
                Value<String?> collectionId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<String?> webViewLink = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PublishedClipsCompanion.insert(
                id: id,
                clipId: clipId,
                clubId: clubId,
                teamId: teamId,
                teamName: teamName,
                category: category,
                title: title,
                notes: notes,
                collectionName: collectionName,
                collectionKind: collectionKind,
                trimStartMs: trimStartMs,
                trimEndMs: trimEndMs,
                durationMs: durationMs,
                authorName: authorName,
                authorRole: authorRole,
                authorDeviceId: authorDeviceId,
                tagsJson: tagsJson,
                publishedAt: publishedAt,
                videoFileId: videoFileId,
                metaFileId: metaFileId,
                sha256: sha256,
                sizeBytes: sizeBytes,
                downloaded: downloaded,
                localClipId: localClipId,
                localPath: localPath,
                thumbFileId: thumbFileId,
                collectionId: collectionId,
                kind: kind,
                mimeType: mimeType,
                webViewLink: webViewLink,
                scope: scope,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PublishedClipsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $PublishedClipsTable,
      PublishedClipRow,
      $$PublishedClipsTableFilterComposer,
      $$PublishedClipsTableOrderingComposer,
      $$PublishedClipsTableAnnotationComposer,
      $$PublishedClipsTableCreateCompanionBuilder,
      $$PublishedClipsTableUpdateCompanionBuilder,
      (
        PublishedClipRow,
        BaseReferences<
          _$LibraryDatabase,
          $PublishedClipsTable,
          PublishedClipRow
        >,
      ),
      PublishedClipRow,
      PrefetchHooks Function()
    >;
typedef $$ContentLinksTableCreateCompanionBuilder =
    ContentLinksCompanion Function({
      required String id,
      Value<String?> clubId,
      required String fromId,
      required String toId,
      required String kind,
      required DateTime createdAt,
      Value<String?> authorName,
      Value<String?> folderId,
      Value<int> rowid,
    });
typedef $$ContentLinksTableUpdateCompanionBuilder =
    ContentLinksCompanion Function({
      Value<String> id,
      Value<String?> clubId,
      Value<String> fromId,
      Value<String> toId,
      Value<String> kind,
      Value<DateTime> createdAt,
      Value<String?> authorName,
      Value<String?> folderId,
      Value<int> rowid,
    });

class $$ContentLinksTableFilterComposer
    extends Composer<_$LibraryDatabase, $ContentLinksTable> {
  $$ContentLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromId => $composableBuilder(
    column: $table.fromId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toId => $composableBuilder(
    column: $table.toId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ContentLinksTableOrderingComposer
    extends Composer<_$LibraryDatabase, $ContentLinksTable> {
  $$ContentLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromId => $composableBuilder(
    column: $table.fromId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toId => $composableBuilder(
    column: $table.toId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContentLinksTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $ContentLinksTable> {
  $$ContentLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get fromId =>
      $composableBuilder(column: $table.fromId, builder: (column) => column);

  GeneratedColumn<String> get toId =>
      $composableBuilder(column: $table.toId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get folderId =>
      $composableBuilder(column: $table.folderId, builder: (column) => column);
}

class $$ContentLinksTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $ContentLinksTable,
          ContentLinkRow,
          $$ContentLinksTableFilterComposer,
          $$ContentLinksTableOrderingComposer,
          $$ContentLinksTableAnnotationComposer,
          $$ContentLinksTableCreateCompanionBuilder,
          $$ContentLinksTableUpdateCompanionBuilder,
          (
            ContentLinkRow,
            BaseReferences<
              _$LibraryDatabase,
              $ContentLinksTable,
              ContentLinkRow
            >,
          ),
          ContentLinkRow,
          PrefetchHooks Function()
        > {
  $$ContentLinksTableTableManager(
    _$LibraryDatabase db,
    $ContentLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContentLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContentLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContentLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String> fromId = const Value.absent(),
                Value<String> toId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentLinksCompanion(
                id: id,
                clubId: clubId,
                fromId: fromId,
                toId: toId,
                kind: kind,
                createdAt: createdAt,
                authorName: authorName,
                folderId: folderId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> clubId = const Value.absent(),
                required String fromId,
                required String toId,
                required String kind,
                required DateTime createdAt,
                Value<String?> authorName = const Value.absent(),
                Value<String?> folderId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentLinksCompanion.insert(
                id: id,
                clubId: clubId,
                fromId: fromId,
                toId: toId,
                kind: kind,
                createdAt: createdAt,
                authorName: authorName,
                folderId: folderId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ContentLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $ContentLinksTable,
      ContentLinkRow,
      $$ContentLinksTableFilterComposer,
      $$ContentLinksTableOrderingComposer,
      $$ContentLinksTableAnnotationComposer,
      $$ContentLinksTableCreateCompanionBuilder,
      $$ContentLinksTableUpdateCompanionBuilder,
      (
        ContentLinkRow,
        BaseReferences<_$LibraryDatabase, $ContentLinksTable, ContentLinkRow>,
      ),
      ContentLinkRow,
      PrefetchHooks Function()
    >;
typedef $$SyncEntriesTableCreateCompanionBuilder =
    SyncEntriesCompanion Function({
      required String collection,
      required String syncId,
      required String contentHash,
      required int updatedAt,
      Value<int?> deletedAt,
      required String deviceId,
      Value<int?> baseUpdatedAt,
      Value<String?> baseDeviceId,
      Value<int> rowid,
    });
typedef $$SyncEntriesTableUpdateCompanionBuilder =
    SyncEntriesCompanion Function({
      Value<String> collection,
      Value<String> syncId,
      Value<String> contentHash,
      Value<int> updatedAt,
      Value<int?> deletedAt,
      Value<String> deviceId,
      Value<int?> baseUpdatedAt,
      Value<String?> baseDeviceId,
      Value<int> rowid,
    });

class $$SyncEntriesTableFilterComposer
    extends Composer<_$LibraryDatabase, $SyncEntriesTable> {
  $$SyncEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseDeviceId => $composableBuilder(
    column: $table.baseDeviceId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncEntriesTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SyncEntriesTable> {
  $$SyncEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncId => $composableBuilder(
    column: $table.syncId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseDeviceId => $composableBuilder(
    column: $table.baseDeviceId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncEntriesTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SyncEntriesTable> {
  $$SyncEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncId =>
      $composableBuilder(column: $table.syncId, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseDeviceId => $composableBuilder(
    column: $table.baseDeviceId,
    builder: (column) => column,
  );
}

class $$SyncEntriesTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SyncEntriesTable,
          SyncEntryRow,
          $$SyncEntriesTableFilterComposer,
          $$SyncEntriesTableOrderingComposer,
          $$SyncEntriesTableAnnotationComposer,
          $$SyncEntriesTableCreateCompanionBuilder,
          $$SyncEntriesTableUpdateCompanionBuilder,
          (
            SyncEntryRow,
            BaseReferences<_$LibraryDatabase, $SyncEntriesTable, SyncEntryRow>,
          ),
          SyncEntryRow,
          PrefetchHooks Function()
        > {
  $$SyncEntriesTableTableManager(_$LibraryDatabase db, $SyncEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> collection = const Value.absent(),
                Value<String> syncId = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int?> baseUpdatedAt = const Value.absent(),
                Value<String?> baseDeviceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncEntriesCompanion(
                collection: collection,
                syncId: syncId,
                contentHash: contentHash,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                baseUpdatedAt: baseUpdatedAt,
                baseDeviceId: baseDeviceId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collection,
                required String syncId,
                required String contentHash,
                required int updatedAt,
                Value<int?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<int?> baseUpdatedAt = const Value.absent(),
                Value<String?> baseDeviceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncEntriesCompanion.insert(
                collection: collection,
                syncId: syncId,
                contentHash: contentHash,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                baseUpdatedAt: baseUpdatedAt,
                baseDeviceId: baseDeviceId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SyncEntriesTable,
      SyncEntryRow,
      $$SyncEntriesTableFilterComposer,
      $$SyncEntriesTableOrderingComposer,
      $$SyncEntriesTableAnnotationComposer,
      $$SyncEntriesTableCreateCompanionBuilder,
      $$SyncEntriesTableUpdateCompanionBuilder,
      (
        SyncEntryRow,
        BaseReferences<_$LibraryDatabase, $SyncEntriesTable, SyncEntryRow>,
      ),
      SyncEntryRow,
      PrefetchHooks Function()
    >;
typedef $$SyncRemoteStateTableCreateCompanionBuilder =
    SyncRemoteStateCompanion Function({
      required String accountId,
      required String fileName,
      required String fileId,
      Value<String?> headRevisionId,
      Value<DateTime?> lastSyncAt,
      Value<int> rowid,
    });
typedef $$SyncRemoteStateTableUpdateCompanionBuilder =
    SyncRemoteStateCompanion Function({
      Value<String> accountId,
      Value<String> fileName,
      Value<String> fileId,
      Value<String?> headRevisionId,
      Value<DateTime?> lastSyncAt,
      Value<int> rowid,
    });

class $$SyncRemoteStateTableFilterComposer
    extends Composer<_$LibraryDatabase, $SyncRemoteStateTable> {
  $$SyncRemoteStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get headRevisionId => $composableBuilder(
    column: $table.headRevisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncRemoteStateTableOrderingComposer
    extends Composer<_$LibraryDatabase, $SyncRemoteStateTable> {
  $$SyncRemoteStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get headRevisionId => $composableBuilder(
    column: $table.headRevisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncRemoteStateTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $SyncRemoteStateTable> {
  $$SyncRemoteStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get headRevisionId => $composableBuilder(
    column: $table.headRevisionId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => column,
  );
}

class $$SyncRemoteStateTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $SyncRemoteStateTable,
          SyncRemoteStateRow,
          $$SyncRemoteStateTableFilterComposer,
          $$SyncRemoteStateTableOrderingComposer,
          $$SyncRemoteStateTableAnnotationComposer,
          $$SyncRemoteStateTableCreateCompanionBuilder,
          $$SyncRemoteStateTableUpdateCompanionBuilder,
          (
            SyncRemoteStateRow,
            BaseReferences<
              _$LibraryDatabase,
              $SyncRemoteStateTable,
              SyncRemoteStateRow
            >,
          ),
          SyncRemoteStateRow,
          PrefetchHooks Function()
        > {
  $$SyncRemoteStateTableTableManager(
    _$LibraryDatabase db,
    $SyncRemoteStateTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncRemoteStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncRemoteStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncRemoteStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> fileId = const Value.absent(),
                Value<String?> headRevisionId = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncRemoteStateCompanion(
                accountId: accountId,
                fileName: fileName,
                fileId: fileId,
                headRevisionId: headRevisionId,
                lastSyncAt: lastSyncAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String fileName,
                required String fileId,
                Value<String?> headRevisionId = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncRemoteStateCompanion.insert(
                accountId: accountId,
                fileName: fileName,
                fileId: fileId,
                headRevisionId: headRevisionId,
                lastSyncAt: lastSyncAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncRemoteStateTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $SyncRemoteStateTable,
      SyncRemoteStateRow,
      $$SyncRemoteStateTableFilterComposer,
      $$SyncRemoteStateTableOrderingComposer,
      $$SyncRemoteStateTableAnnotationComposer,
      $$SyncRemoteStateTableCreateCompanionBuilder,
      $$SyncRemoteStateTableUpdateCompanionBuilder,
      (
        SyncRemoteStateRow,
        BaseReferences<
          _$LibraryDatabase,
          $SyncRemoteStateTable,
          SyncRemoteStateRow
        >,
      ),
      SyncRemoteStateRow,
      PrefetchHooks Function()
    >;
typedef $$MediaAssetsTableCreateCompanionBuilder =
    MediaAssetsCompanion Function({
      required String clipId,
      Value<String?> driveFileId,
      required int sizeBytes,
      required String state,
      Value<String?> error,
      Value<DateTime?> uploadedAt,
      Value<int> rowid,
    });
typedef $$MediaAssetsTableUpdateCompanionBuilder =
    MediaAssetsCompanion Function({
      Value<String> clipId,
      Value<String?> driveFileId,
      Value<int> sizeBytes,
      Value<String> state,
      Value<String?> error,
      Value<DateTime?> uploadedAt,
      Value<int> rowid,
    });

class $$MediaAssetsTableFilterComposer
    extends Composer<_$LibraryDatabase, $MediaAssetsTable> {
  $$MediaAssetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clipId => $composableBuilder(
    column: $table.clipId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveFileId => $composableBuilder(
    column: $table.driveFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get uploadedAt => $composableBuilder(
    column: $table.uploadedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaAssetsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $MediaAssetsTable> {
  $$MediaAssetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clipId => $composableBuilder(
    column: $table.clipId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveFileId => $composableBuilder(
    column: $table.driveFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get uploadedAt => $composableBuilder(
    column: $table.uploadedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaAssetsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $MediaAssetsTable> {
  $$MediaAssetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clipId =>
      $composableBuilder(column: $table.clipId, builder: (column) => column);

  GeneratedColumn<String> get driveFileId => $composableBuilder(
    column: $table.driveFileId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<DateTime> get uploadedAt => $composableBuilder(
    column: $table.uploadedAt,
    builder: (column) => column,
  );
}

class $$MediaAssetsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $MediaAssetsTable,
          MediaAssetRow,
          $$MediaAssetsTableFilterComposer,
          $$MediaAssetsTableOrderingComposer,
          $$MediaAssetsTableAnnotationComposer,
          $$MediaAssetsTableCreateCompanionBuilder,
          $$MediaAssetsTableUpdateCompanionBuilder,
          (
            MediaAssetRow,
            BaseReferences<_$LibraryDatabase, $MediaAssetsTable, MediaAssetRow>,
          ),
          MediaAssetRow,
          PrefetchHooks Function()
        > {
  $$MediaAssetsTableTableManager(_$LibraryDatabase db, $MediaAssetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaAssetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaAssetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaAssetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> clipId = const Value.absent(),
                Value<String?> driveFileId = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<DateTime?> uploadedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAssetsCompanion(
                clipId: clipId,
                driveFileId: driveFileId,
                sizeBytes: sizeBytes,
                state: state,
                error: error,
                uploadedAt: uploadedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clipId,
                Value<String?> driveFileId = const Value.absent(),
                required int sizeBytes,
                required String state,
                Value<String?> error = const Value.absent(),
                Value<DateTime?> uploadedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaAssetsCompanion.insert(
                clipId: clipId,
                driveFileId: driveFileId,
                sizeBytes: sizeBytes,
                state: state,
                error: error,
                uploadedAt: uploadedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaAssetsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $MediaAssetsTable,
      MediaAssetRow,
      $$MediaAssetsTableFilterComposer,
      $$MediaAssetsTableOrderingComposer,
      $$MediaAssetsTableAnnotationComposer,
      $$MediaAssetsTableCreateCompanionBuilder,
      $$MediaAssetsTableUpdateCompanionBuilder,
      (
        MediaAssetRow,
        BaseReferences<_$LibraryDatabase, $MediaAssetsTable, MediaAssetRow>,
      ),
      MediaAssetRow,
      PrefetchHooks Function()
    >;
typedef $$LinkedMomentsTableCreateCompanionBuilder =
    LinkedMomentsCompanion Function({
      required String id,
      required String sessionId,
      required String sourceType,
      required String sourceRef,
      required int startMs,
      required int endMs,
      Value<String?> title,
      Value<String> tagIdsJson,
      Value<String?> authorName,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int?> instantMs,
      Value<int?> preMs,
      Value<int?> postMs,
      Value<int?> adjustMs,
      Value<int?> period,
      Value<String?> playerIdsJson,
      Value<String?> rating,
      Value<String?> note,
      Value<int?> taggedAtEpochMs,
      Value<int> rowid,
    });
typedef $$LinkedMomentsTableUpdateCompanionBuilder =
    LinkedMomentsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> sourceType,
      Value<String> sourceRef,
      Value<int> startMs,
      Value<int> endMs,
      Value<String?> title,
      Value<String> tagIdsJson,
      Value<String?> authorName,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int?> instantMs,
      Value<int?> preMs,
      Value<int?> postMs,
      Value<int?> adjustMs,
      Value<int?> period,
      Value<String?> playerIdsJson,
      Value<String?> rating,
      Value<String?> note,
      Value<int?> taggedAtEpochMs,
      Value<int> rowid,
    });

class $$LinkedMomentsTableFilterComposer
    extends Composer<_$LibraryDatabase, $LinkedMomentsTable> {
  $$LinkedMomentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceRef => $composableBuilder(
    column: $table.sourceRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagIdsJson => $composableBuilder(
    column: $table.tagIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get instantMs => $composableBuilder(
    column: $table.instantMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get preMs => $composableBuilder(
    column: $table.preMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get postMs => $composableBuilder(
    column: $table.postMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get adjustMs => $composableBuilder(
    column: $table.adjustMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playerIdsJson => $composableBuilder(
    column: $table.playerIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taggedAtEpochMs => $composableBuilder(
    column: $table.taggedAtEpochMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LinkedMomentsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $LinkedMomentsTable> {
  $$LinkedMomentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceRef => $composableBuilder(
    column: $table.sourceRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMs => $composableBuilder(
    column: $table.startMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMs => $composableBuilder(
    column: $table.endMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagIdsJson => $composableBuilder(
    column: $table.tagIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get instantMs => $composableBuilder(
    column: $table.instantMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get preMs => $composableBuilder(
    column: $table.preMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get postMs => $composableBuilder(
    column: $table.postMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get adjustMs => $composableBuilder(
    column: $table.adjustMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get period => $composableBuilder(
    column: $table.period,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playerIdsJson => $composableBuilder(
    column: $table.playerIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taggedAtEpochMs => $composableBuilder(
    column: $table.taggedAtEpochMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LinkedMomentsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $LinkedMomentsTable> {
  $$LinkedMomentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceRef =>
      $composableBuilder(column: $table.sourceRef, builder: (column) => column);

  GeneratedColumn<int> get startMs =>
      $composableBuilder(column: $table.startMs, builder: (column) => column);

  GeneratedColumn<int> get endMs =>
      $composableBuilder(column: $table.endMs, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get tagIdsJson => $composableBuilder(
    column: $table.tagIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get instantMs =>
      $composableBuilder(column: $table.instantMs, builder: (column) => column);

  GeneratedColumn<int> get preMs =>
      $composableBuilder(column: $table.preMs, builder: (column) => column);

  GeneratedColumn<int> get postMs =>
      $composableBuilder(column: $table.postMs, builder: (column) => column);

  GeneratedColumn<int> get adjustMs =>
      $composableBuilder(column: $table.adjustMs, builder: (column) => column);

  GeneratedColumn<int> get period =>
      $composableBuilder(column: $table.period, builder: (column) => column);

  GeneratedColumn<String> get playerIdsJson => $composableBuilder(
    column: $table.playerIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get taggedAtEpochMs => $composableBuilder(
    column: $table.taggedAtEpochMs,
    builder: (column) => column,
  );
}

class $$LinkedMomentsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $LinkedMomentsTable,
          LinkedMomentRow,
          $$LinkedMomentsTableFilterComposer,
          $$LinkedMomentsTableOrderingComposer,
          $$LinkedMomentsTableAnnotationComposer,
          $$LinkedMomentsTableCreateCompanionBuilder,
          $$LinkedMomentsTableUpdateCompanionBuilder,
          (
            LinkedMomentRow,
            BaseReferences<
              _$LibraryDatabase,
              $LinkedMomentsTable,
              LinkedMomentRow
            >,
          ),
          LinkedMomentRow,
          PrefetchHooks Function()
        > {
  $$LinkedMomentsTableTableManager(
    _$LibraryDatabase db,
    $LinkedMomentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LinkedMomentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LinkedMomentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LinkedMomentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String> sourceRef = const Value.absent(),
                Value<int> startMs = const Value.absent(),
                Value<int> endMs = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String> tagIdsJson = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int?> instantMs = const Value.absent(),
                Value<int?> preMs = const Value.absent(),
                Value<int?> postMs = const Value.absent(),
                Value<int?> adjustMs = const Value.absent(),
                Value<int?> period = const Value.absent(),
                Value<String?> playerIdsJson = const Value.absent(),
                Value<String?> rating = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> taggedAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LinkedMomentsCompanion(
                id: id,
                sessionId: sessionId,
                sourceType: sourceType,
                sourceRef: sourceRef,
                startMs: startMs,
                endMs: endMs,
                title: title,
                tagIdsJson: tagIdsJson,
                authorName: authorName,
                createdAt: createdAt,
                updatedAt: updatedAt,
                instantMs: instantMs,
                preMs: preMs,
                postMs: postMs,
                adjustMs: adjustMs,
                period: period,
                playerIdsJson: playerIdsJson,
                rating: rating,
                note: note,
                taggedAtEpochMs: taggedAtEpochMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String sourceType,
                required String sourceRef,
                required int startMs,
                required int endMs,
                Value<String?> title = const Value.absent(),
                Value<String> tagIdsJson = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int?> instantMs = const Value.absent(),
                Value<int?> preMs = const Value.absent(),
                Value<int?> postMs = const Value.absent(),
                Value<int?> adjustMs = const Value.absent(),
                Value<int?> period = const Value.absent(),
                Value<String?> playerIdsJson = const Value.absent(),
                Value<String?> rating = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> taggedAtEpochMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LinkedMomentsCompanion.insert(
                id: id,
                sessionId: sessionId,
                sourceType: sourceType,
                sourceRef: sourceRef,
                startMs: startMs,
                endMs: endMs,
                title: title,
                tagIdsJson: tagIdsJson,
                authorName: authorName,
                createdAt: createdAt,
                updatedAt: updatedAt,
                instantMs: instantMs,
                preMs: preMs,
                postMs: postMs,
                adjustMs: adjustMs,
                period: period,
                playerIdsJson: playerIdsJson,
                rating: rating,
                note: note,
                taggedAtEpochMs: taggedAtEpochMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LinkedMomentsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $LinkedMomentsTable,
      LinkedMomentRow,
      $$LinkedMomentsTableFilterComposer,
      $$LinkedMomentsTableOrderingComposer,
      $$LinkedMomentsTableAnnotationComposer,
      $$LinkedMomentsTableCreateCompanionBuilder,
      $$LinkedMomentsTableUpdateCompanionBuilder,
      (
        LinkedMomentRow,
        BaseReferences<_$LibraryDatabase, $LinkedMomentsTable, LinkedMomentRow>,
      ),
      LinkedMomentRow,
      PrefetchHooks Function()
    >;
typedef $$AnalysisProjectsTableCreateCompanionBuilder =
    AnalysisProjectsCompanion Function({
      required String id,
      required AnalysisKind kind,
      required String title,
      Value<String?> videoId,
      Value<String?> url,
      Value<String?> teamId,
      Value<String?> opponent,
      Value<String?> clubId,
      Value<String?> authorName,
      Value<String?> ownerDeviceId,
      Value<int?> kickoffEpochMs,
      Value<int?> firstHalfEndEpochMs,
      Value<int?> secondHalfKickoffEpochMs,
      Value<int?> matchEndEpochMs,
      Value<int?> halfDurationMs,
      Value<int?> anchorFirstMs,
      Value<int?> anchorSecondMs,
      Value<int?> lastPositionMs,
      Value<bool> isMatchActive,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int?> periodCount,
      Value<String?> extraPeriodsJson,
      Value<String?> extraAnchorsJson,
      Value<VideoSyncMode?> syncMode,
      Value<int> rowid,
    });
typedef $$AnalysisProjectsTableUpdateCompanionBuilder =
    AnalysisProjectsCompanion Function({
      Value<String> id,
      Value<AnalysisKind> kind,
      Value<String> title,
      Value<String?> videoId,
      Value<String?> url,
      Value<String?> teamId,
      Value<String?> opponent,
      Value<String?> clubId,
      Value<String?> authorName,
      Value<String?> ownerDeviceId,
      Value<int?> kickoffEpochMs,
      Value<int?> firstHalfEndEpochMs,
      Value<int?> secondHalfKickoffEpochMs,
      Value<int?> matchEndEpochMs,
      Value<int?> halfDurationMs,
      Value<int?> anchorFirstMs,
      Value<int?> anchorSecondMs,
      Value<int?> lastPositionMs,
      Value<bool> isMatchActive,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int?> periodCount,
      Value<String?> extraPeriodsJson,
      Value<String?> extraAnchorsJson,
      Value<VideoSyncMode?> syncMode,
      Value<int> rowid,
    });

class $$AnalysisProjectsTableFilterComposer
    extends Composer<_$LibraryDatabase, $AnalysisProjectsTable> {
  $$AnalysisProjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AnalysisKind, AnalysisKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get videoId => $composableBuilder(
    column: $table.videoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opponent => $composableBuilder(
    column: $table.opponent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerDeviceId => $composableBuilder(
    column: $table.ownerDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get kickoffEpochMs => $composableBuilder(
    column: $table.kickoffEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstHalfEndEpochMs => $composableBuilder(
    column: $table.firstHalfEndEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get secondHalfKickoffEpochMs => $composableBuilder(
    column: $table.secondHalfKickoffEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get matchEndEpochMs => $composableBuilder(
    column: $table.matchEndEpochMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get halfDurationMs => $composableBuilder(
    column: $table.halfDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get anchorFirstMs => $composableBuilder(
    column: $table.anchorFirstMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get anchorSecondMs => $composableBuilder(
    column: $table.anchorSecondMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMatchActive => $composableBuilder(
    column: $table.isMatchActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get periodCount => $composableBuilder(
    column: $table.periodCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extraPeriodsJson => $composableBuilder(
    column: $table.extraPeriodsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extraAnchorsJson => $composableBuilder(
    column: $table.extraAnchorsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VideoSyncMode?, VideoSyncMode, String>
  get syncMode => $composableBuilder(
    column: $table.syncMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$AnalysisProjectsTableOrderingComposer
    extends Composer<_$LibraryDatabase, $AnalysisProjectsTable> {
  $$AnalysisProjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get videoId => $composableBuilder(
    column: $table.videoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get teamId => $composableBuilder(
    column: $table.teamId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opponent => $composableBuilder(
    column: $table.opponent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clubId => $composableBuilder(
    column: $table.clubId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerDeviceId => $composableBuilder(
    column: $table.ownerDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kickoffEpochMs => $composableBuilder(
    column: $table.kickoffEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstHalfEndEpochMs => $composableBuilder(
    column: $table.firstHalfEndEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get secondHalfKickoffEpochMs => $composableBuilder(
    column: $table.secondHalfKickoffEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get matchEndEpochMs => $composableBuilder(
    column: $table.matchEndEpochMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get halfDurationMs => $composableBuilder(
    column: $table.halfDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get anchorFirstMs => $composableBuilder(
    column: $table.anchorFirstMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get anchorSecondMs => $composableBuilder(
    column: $table.anchorSecondMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMatchActive => $composableBuilder(
    column: $table.isMatchActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get periodCount => $composableBuilder(
    column: $table.periodCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extraPeriodsJson => $composableBuilder(
    column: $table.extraPeriodsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extraAnchorsJson => $composableBuilder(
    column: $table.extraAnchorsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncMode => $composableBuilder(
    column: $table.syncMode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AnalysisProjectsTableAnnotationComposer
    extends Composer<_$LibraryDatabase, $AnalysisProjectsTable> {
  $$AnalysisProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AnalysisKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get videoId =>
      $composableBuilder(column: $table.videoId, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get teamId =>
      $composableBuilder(column: $table.teamId, builder: (column) => column);

  GeneratedColumn<String> get opponent =>
      $composableBuilder(column: $table.opponent, builder: (column) => column);

  GeneratedColumn<String> get clubId =>
      $composableBuilder(column: $table.clubId, builder: (column) => column);

  GeneratedColumn<String> get authorName => $composableBuilder(
    column: $table.authorName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerDeviceId => $composableBuilder(
    column: $table.ownerDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get kickoffEpochMs => $composableBuilder(
    column: $table.kickoffEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get firstHalfEndEpochMs => $composableBuilder(
    column: $table.firstHalfEndEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get secondHalfKickoffEpochMs => $composableBuilder(
    column: $table.secondHalfKickoffEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get matchEndEpochMs => $composableBuilder(
    column: $table.matchEndEpochMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get halfDurationMs => $composableBuilder(
    column: $table.halfDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get anchorFirstMs => $composableBuilder(
    column: $table.anchorFirstMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get anchorSecondMs => $composableBuilder(
    column: $table.anchorSecondMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastPositionMs => $composableBuilder(
    column: $table.lastPositionMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isMatchActive => $composableBuilder(
    column: $table.isMatchActive,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get periodCount => $composableBuilder(
    column: $table.periodCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extraPeriodsJson => $composableBuilder(
    column: $table.extraPeriodsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extraAnchorsJson => $composableBuilder(
    column: $table.extraAnchorsJson,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<VideoSyncMode?, String> get syncMode =>
      $composableBuilder(column: $table.syncMode, builder: (column) => column);
}

class $$AnalysisProjectsTableTableManager
    extends
        RootTableManager<
          _$LibraryDatabase,
          $AnalysisProjectsTable,
          AnalysisProjectRow,
          $$AnalysisProjectsTableFilterComposer,
          $$AnalysisProjectsTableOrderingComposer,
          $$AnalysisProjectsTableAnnotationComposer,
          $$AnalysisProjectsTableCreateCompanionBuilder,
          $$AnalysisProjectsTableUpdateCompanionBuilder,
          (
            AnalysisProjectRow,
            BaseReferences<
              _$LibraryDatabase,
              $AnalysisProjectsTable,
              AnalysisProjectRow
            >,
          ),
          AnalysisProjectRow,
          PrefetchHooks Function()
        > {
  $$AnalysisProjectsTableTableManager(
    _$LibraryDatabase db,
    $AnalysisProjectsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnalysisProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnalysisProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnalysisProjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<AnalysisKind> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> videoId = const Value.absent(),
                Value<String?> url = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<String?> opponent = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<String?> ownerDeviceId = const Value.absent(),
                Value<int?> kickoffEpochMs = const Value.absent(),
                Value<int?> firstHalfEndEpochMs = const Value.absent(),
                Value<int?> secondHalfKickoffEpochMs = const Value.absent(),
                Value<int?> matchEndEpochMs = const Value.absent(),
                Value<int?> halfDurationMs = const Value.absent(),
                Value<int?> anchorFirstMs = const Value.absent(),
                Value<int?> anchorSecondMs = const Value.absent(),
                Value<int?> lastPositionMs = const Value.absent(),
                Value<bool> isMatchActive = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int?> periodCount = const Value.absent(),
                Value<String?> extraPeriodsJson = const Value.absent(),
                Value<String?> extraAnchorsJson = const Value.absent(),
                Value<VideoSyncMode?> syncMode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnalysisProjectsCompanion(
                id: id,
                kind: kind,
                title: title,
                videoId: videoId,
                url: url,
                teamId: teamId,
                opponent: opponent,
                clubId: clubId,
                authorName: authorName,
                ownerDeviceId: ownerDeviceId,
                kickoffEpochMs: kickoffEpochMs,
                firstHalfEndEpochMs: firstHalfEndEpochMs,
                secondHalfKickoffEpochMs: secondHalfKickoffEpochMs,
                matchEndEpochMs: matchEndEpochMs,
                halfDurationMs: halfDurationMs,
                anchorFirstMs: anchorFirstMs,
                anchorSecondMs: anchorSecondMs,
                lastPositionMs: lastPositionMs,
                isMatchActive: isMatchActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                periodCount: periodCount,
                extraPeriodsJson: extraPeriodsJson,
                extraAnchorsJson: extraAnchorsJson,
                syncMode: syncMode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required AnalysisKind kind,
                required String title,
                Value<String?> videoId = const Value.absent(),
                Value<String?> url = const Value.absent(),
                Value<String?> teamId = const Value.absent(),
                Value<String?> opponent = const Value.absent(),
                Value<String?> clubId = const Value.absent(),
                Value<String?> authorName = const Value.absent(),
                Value<String?> ownerDeviceId = const Value.absent(),
                Value<int?> kickoffEpochMs = const Value.absent(),
                Value<int?> firstHalfEndEpochMs = const Value.absent(),
                Value<int?> secondHalfKickoffEpochMs = const Value.absent(),
                Value<int?> matchEndEpochMs = const Value.absent(),
                Value<int?> halfDurationMs = const Value.absent(),
                Value<int?> anchorFirstMs = const Value.absent(),
                Value<int?> anchorSecondMs = const Value.absent(),
                Value<int?> lastPositionMs = const Value.absent(),
                Value<bool> isMatchActive = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int?> periodCount = const Value.absent(),
                Value<String?> extraPeriodsJson = const Value.absent(),
                Value<String?> extraAnchorsJson = const Value.absent(),
                Value<VideoSyncMode?> syncMode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AnalysisProjectsCompanion.insert(
                id: id,
                kind: kind,
                title: title,
                videoId: videoId,
                url: url,
                teamId: teamId,
                opponent: opponent,
                clubId: clubId,
                authorName: authorName,
                ownerDeviceId: ownerDeviceId,
                kickoffEpochMs: kickoffEpochMs,
                firstHalfEndEpochMs: firstHalfEndEpochMs,
                secondHalfKickoffEpochMs: secondHalfKickoffEpochMs,
                matchEndEpochMs: matchEndEpochMs,
                halfDurationMs: halfDurationMs,
                anchorFirstMs: anchorFirstMs,
                anchorSecondMs: anchorSecondMs,
                lastPositionMs: lastPositionMs,
                isMatchActive: isMatchActive,
                createdAt: createdAt,
                updatedAt: updatedAt,
                periodCount: periodCount,
                extraPeriodsJson: extraPeriodsJson,
                extraAnchorsJson: extraAnchorsJson,
                syncMode: syncMode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AnalysisProjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$LibraryDatabase,
      $AnalysisProjectsTable,
      AnalysisProjectRow,
      $$AnalysisProjectsTableFilterComposer,
      $$AnalysisProjectsTableOrderingComposer,
      $$AnalysisProjectsTableAnnotationComposer,
      $$AnalysisProjectsTableCreateCompanionBuilder,
      $$AnalysisProjectsTableUpdateCompanionBuilder,
      (
        AnalysisProjectRow,
        BaseReferences<
          _$LibraryDatabase,
          $AnalysisProjectsTable,
          AnalysisProjectRow
        >,
      ),
      AnalysisProjectRow,
      PrefetchHooks Function()
    >;

class $LibraryDatabaseManager {
  final _$LibraryDatabase _db;
  $LibraryDatabaseManager(this._db);
  $$TagTemplatesTableTableManager get tagTemplates =>
      $$TagTemplatesTableTableManager(_db, _db.tagTemplates);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$TagsTableTableManager get tags => $$TagsTableTableManager(_db, _db.tags);
  $$ClipsTableTableManager get clips =>
      $$ClipsTableTableManager(_db, _db.clips);
  $$ClipTagsTableTableManager get clipTags =>
      $$ClipTagsTableTableManager(_db, _db.clipTags);
  $$ClubsTableTableManager get clubs =>
      $$ClubsTableTableManager(_db, _db.clubs);
  $$CoachProfilesTableTableManager get coachProfiles =>
      $$CoachProfilesTableTableManager(_db, _db.coachProfiles);
  $$TeamAssignmentsTableTableManager get teamAssignments =>
      $$TeamAssignmentsTableTableManager(_db, _db.teamAssignments);
  $$TeamsTableTableManager get teams =>
      $$TeamsTableTableManager(_db, _db.teams);
  $$PublishedClipsTableTableManager get publishedClips =>
      $$PublishedClipsTableTableManager(_db, _db.publishedClips);
  $$ContentLinksTableTableManager get contentLinks =>
      $$ContentLinksTableTableManager(_db, _db.contentLinks);
  $$SyncEntriesTableTableManager get syncEntries =>
      $$SyncEntriesTableTableManager(_db, _db.syncEntries);
  $$SyncRemoteStateTableTableManager get syncRemoteState =>
      $$SyncRemoteStateTableTableManager(_db, _db.syncRemoteState);
  $$MediaAssetsTableTableManager get mediaAssets =>
      $$MediaAssetsTableTableManager(_db, _db.mediaAssets);
  $$LinkedMomentsTableTableManager get linkedMoments =>
      $$LinkedMomentsTableTableManager(_db, _db.linkedMoments);
  $$AnalysisProjectsTableTableManager get analysisProjects =>
      $$AnalysisProjectsTableTableManager(_db, _db.analysisProjects);
}
