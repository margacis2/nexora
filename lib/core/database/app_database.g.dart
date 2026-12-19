// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DashboardModulesTable extends DashboardModules
    with TableInfo<$DashboardModulesTable, DashboardModule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DashboardModulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  @override
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconKeyMeta = const VerificationMeta(
    'iconKey',
  );
  @override
  late final GeneratedColumn<String> iconKey = GeneratedColumn<String>(
    'icon_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _offlineReadyMeta = const VerificationMeta(
    'offlineReady',
  );
  @override
  late final GeneratedColumn<bool> offlineReady = GeneratedColumn<bool>(
    'offline_ready',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("offline_ready" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    subtitle,
    category,
    route,
    iconKey,
    isPinned,
    isHidden,
    sortOrder,
    isBuiltIn,
    offlineReady,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dashboard_modules';
  @override
  VerificationContext validateIntegrity(
    Insertable<DashboardModule> instance, {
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
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    } else if (isInserting) {
      context.missing(_subtitleMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('route')) {
      context.handle(
        _routeMeta,
        route.isAcceptableOrUnknown(data['route']!, _routeMeta),
      );
    } else if (isInserting) {
      context.missing(_routeMeta);
    }
    if (data.containsKey('icon_key')) {
      context.handle(
        _iconKeyMeta,
        iconKey.isAcceptableOrUnknown(data['icon_key']!, _iconKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_iconKeyMeta);
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('offline_ready')) {
      context.handle(
        _offlineReadyMeta,
        offlineReady.isAcceptableOrUnknown(
          data['offline_ready']!,
          _offlineReadyMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DashboardModule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DashboardModule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      route: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route'],
      )!,
      iconKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_key'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      offlineReady: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}offline_ready'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DashboardModulesTable createAlias(String alias) {
    return $DashboardModulesTable(attachedDatabase, alias);
  }
}

class DashboardModule extends DataClass implements Insertable<DashboardModule> {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String route;
  final String iconKey;
  final bool isPinned;
  final bool isHidden;
  final int sortOrder;
  final bool isBuiltIn;
  final bool offlineReady;
  final DateTime updatedAt;
  const DashboardModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.route,
    required this.iconKey,
    required this.isPinned,
    required this.isHidden,
    required this.sortOrder,
    required this.isBuiltIn,
    required this.offlineReady,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['subtitle'] = Variable<String>(subtitle);
    map['category'] = Variable<String>(category);
    map['route'] = Variable<String>(route);
    map['icon_key'] = Variable<String>(iconKey);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['is_hidden'] = Variable<bool>(isHidden);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['offline_ready'] = Variable<bool>(offlineReady);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DashboardModulesCompanion toCompanion(bool nullToAbsent) {
    return DashboardModulesCompanion(
      id: Value(id),
      title: Value(title),
      subtitle: Value(subtitle),
      category: Value(category),
      route: Value(route),
      iconKey: Value(iconKey),
      isPinned: Value(isPinned),
      isHidden: Value(isHidden),
      sortOrder: Value(sortOrder),
      isBuiltIn: Value(isBuiltIn),
      offlineReady: Value(offlineReady),
      updatedAt: Value(updatedAt),
    );
  }

  factory DashboardModule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DashboardModule(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      subtitle: serializer.fromJson<String>(json['subtitle']),
      category: serializer.fromJson<String>(json['category']),
      route: serializer.fromJson<String>(json['route']),
      iconKey: serializer.fromJson<String>(json['iconKey']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      offlineReady: serializer.fromJson<bool>(json['offlineReady']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'subtitle': serializer.toJson<String>(subtitle),
      'category': serializer.toJson<String>(category),
      'route': serializer.toJson<String>(route),
      'iconKey': serializer.toJson<String>(iconKey),
      'isPinned': serializer.toJson<bool>(isPinned),
      'isHidden': serializer.toJson<bool>(isHidden),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'offlineReady': serializer.toJson<bool>(offlineReady),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DashboardModule copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? category,
    String? route,
    String? iconKey,
    bool? isPinned,
    bool? isHidden,
    int? sortOrder,
    bool? isBuiltIn,
    bool? offlineReady,
    DateTime? updatedAt,
  }) => DashboardModule(
    id: id ?? this.id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    category: category ?? this.category,
    route: route ?? this.route,
    iconKey: iconKey ?? this.iconKey,
    isPinned: isPinned ?? this.isPinned,
    isHidden: isHidden ?? this.isHidden,
    sortOrder: sortOrder ?? this.sortOrder,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    offlineReady: offlineReady ?? this.offlineReady,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DashboardModule copyWithCompanion(DashboardModulesCompanion data) {
    return DashboardModule(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      category: data.category.present ? data.category.value : this.category,
      route: data.route.present ? data.route.value : this.route,
      iconKey: data.iconKey.present ? data.iconKey.value : this.iconKey,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      offlineReady: data.offlineReady.present
          ? data.offlineReady.value
          : this.offlineReady,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DashboardModule(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('category: $category, ')
          ..write('route: $route, ')
          ..write('iconKey: $iconKey, ')
          ..write('isPinned: $isPinned, ')
          ..write('isHidden: $isHidden, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('offlineReady: $offlineReady, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    category,
    route,
    iconKey,
    isPinned,
    isHidden,
    sortOrder,
    isBuiltIn,
    offlineReady,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DashboardModule &&
          other.id == this.id &&
          other.title == this.title &&
          other.subtitle == this.subtitle &&
          other.category == this.category &&
          other.route == this.route &&
          other.iconKey == this.iconKey &&
          other.isPinned == this.isPinned &&
          other.isHidden == this.isHidden &&
          other.sortOrder == this.sortOrder &&
          other.isBuiltIn == this.isBuiltIn &&
          other.offlineReady == this.offlineReady &&
          other.updatedAt == this.updatedAt);
}

class DashboardModulesCompanion extends UpdateCompanion<DashboardModule> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> subtitle;
  final Value<String> category;
  final Value<String> route;
  final Value<String> iconKey;
  final Value<bool> isPinned;
  final Value<bool> isHidden;
  final Value<int> sortOrder;
  final Value<bool> isBuiltIn;
  final Value<bool> offlineReady;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DashboardModulesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.category = const Value.absent(),
    this.route = const Value.absent(),
    this.iconKey = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.offlineReady = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DashboardModulesCompanion.insert({
    required String id,
    required String title,
    required String subtitle,
    required String category,
    required String route,
    required String iconKey,
    this.isPinned = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.offlineReady = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       subtitle = Value(subtitle),
       category = Value(category),
       route = Value(route),
       iconKey = Value(iconKey),
       updatedAt = Value(updatedAt);
  static Insertable<DashboardModule> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? subtitle,
    Expression<String>? category,
    Expression<String>? route,
    Expression<String>? iconKey,
    Expression<bool>? isPinned,
    Expression<bool>? isHidden,
    Expression<int>? sortOrder,
    Expression<bool>? isBuiltIn,
    Expression<bool>? offlineReady,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (subtitle != null) 'subtitle': subtitle,
      if (category != null) 'category': category,
      if (route != null) 'route': route,
      if (iconKey != null) 'icon_key': iconKey,
      if (isPinned != null) 'is_pinned': isPinned,
      if (isHidden != null) 'is_hidden': isHidden,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (offlineReady != null) 'offline_ready': offlineReady,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DashboardModulesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? subtitle,
    Value<String>? category,
    Value<String>? route,
    Value<String>? iconKey,
    Value<bool>? isPinned,
    Value<bool>? isHidden,
    Value<int>? sortOrder,
    Value<bool>? isBuiltIn,
    Value<bool>? offlineReady,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DashboardModulesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      category: category ?? this.category,
      route: route ?? this.route,
      iconKey: iconKey ?? this.iconKey,
      isPinned: isPinned ?? this.isPinned,
      isHidden: isHidden ?? this.isHidden,
      sortOrder: sortOrder ?? this.sortOrder,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      offlineReady: offlineReady ?? this.offlineReady,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (iconKey.present) {
      map['icon_key'] = Variable<String>(iconKey.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (offlineReady.present) {
      map['offline_ready'] = Variable<bool>(offlineReady.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DashboardModulesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('category: $category, ')
          ..write('route: $route, ')
          ..write('iconKey: $iconKey, ')
          ..write('isPinned: $isPinned, ')
          ..write('isHidden: $isHidden, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('offlineReady: $offlineReady, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActivityLogsTable extends ActivityLogs
    with TableInfo<$ActivityLogsTable, ActivityLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _moduleIdMeta = const VerificationMeta(
    'moduleId',
  );
  @override
  late final GeneratedColumn<String> moduleId = GeneratedColumn<String>(
    'module_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionTitleMeta = const VerificationMeta(
    'actionTitle',
  );
  @override
  late final GeneratedColumn<String> actionTitle = GeneratedColumn<String>(
    'action_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  @override
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    moduleId,
    actionTitle,
    subtitle,
    route,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActivityLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('module_id')) {
      context.handle(
        _moduleIdMeta,
        moduleId.isAcceptableOrUnknown(data['module_id']!, _moduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_moduleIdMeta);
    }
    if (data.containsKey('action_title')) {
      context.handle(
        _actionTitleMeta,
        actionTitle.isAcceptableOrUnknown(
          data['action_title']!,
          _actionTitleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_actionTitleMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    }
    if (data.containsKey('route')) {
      context.handle(
        _routeMeta,
        route.isAcceptableOrUnknown(data['route']!, _routeMeta),
      );
    } else if (isInserting) {
      context.missing(_routeMeta);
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
  ActivityLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      moduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module_id'],
      )!,
      actionTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_title'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      )!,
      route: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ActivityLogsTable createAlias(String alias) {
    return $ActivityLogsTable(attachedDatabase, alias);
  }
}

class ActivityLog extends DataClass implements Insertable<ActivityLog> {
  final int id;
  final String moduleId;
  final String actionTitle;
  final String subtitle;
  final String route;
  final DateTime createdAt;
  const ActivityLog({
    required this.id,
    required this.moduleId,
    required this.actionTitle,
    required this.subtitle,
    required this.route,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['module_id'] = Variable<String>(moduleId);
    map['action_title'] = Variable<String>(actionTitle);
    map['subtitle'] = Variable<String>(subtitle);
    map['route'] = Variable<String>(route);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ActivityLogsCompanion toCompanion(bool nullToAbsent) {
    return ActivityLogsCompanion(
      id: Value(id),
      moduleId: Value(moduleId),
      actionTitle: Value(actionTitle),
      subtitle: Value(subtitle),
      route: Value(route),
      createdAt: Value(createdAt),
    );
  }

  factory ActivityLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityLog(
      id: serializer.fromJson<int>(json['id']),
      moduleId: serializer.fromJson<String>(json['moduleId']),
      actionTitle: serializer.fromJson<String>(json['actionTitle']),
      subtitle: serializer.fromJson<String>(json['subtitle']),
      route: serializer.fromJson<String>(json['route']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'moduleId': serializer.toJson<String>(moduleId),
      'actionTitle': serializer.toJson<String>(actionTitle),
      'subtitle': serializer.toJson<String>(subtitle),
      'route': serializer.toJson<String>(route),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ActivityLog copyWith({
    int? id,
    String? moduleId,
    String? actionTitle,
    String? subtitle,
    String? route,
    DateTime? createdAt,
  }) => ActivityLog(
    id: id ?? this.id,
    moduleId: moduleId ?? this.moduleId,
    actionTitle: actionTitle ?? this.actionTitle,
    subtitle: subtitle ?? this.subtitle,
    route: route ?? this.route,
    createdAt: createdAt ?? this.createdAt,
  );
  ActivityLog copyWithCompanion(ActivityLogsCompanion data) {
    return ActivityLog(
      id: data.id.present ? data.id.value : this.id,
      moduleId: data.moduleId.present ? data.moduleId.value : this.moduleId,
      actionTitle: data.actionTitle.present
          ? data.actionTitle.value
          : this.actionTitle,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      route: data.route.present ? data.route.value : this.route,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLog(')
          ..write('id: $id, ')
          ..write('moduleId: $moduleId, ')
          ..write('actionTitle: $actionTitle, ')
          ..write('subtitle: $subtitle, ')
          ..write('route: $route, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, moduleId, actionTitle, subtitle, route, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityLog &&
          other.id == this.id &&
          other.moduleId == this.moduleId &&
          other.actionTitle == this.actionTitle &&
          other.subtitle == this.subtitle &&
          other.route == this.route &&
          other.createdAt == this.createdAt);
}

class ActivityLogsCompanion extends UpdateCompanion<ActivityLog> {
  final Value<int> id;
  final Value<String> moduleId;
  final Value<String> actionTitle;
  final Value<String> subtitle;
  final Value<String> route;
  final Value<DateTime> createdAt;
  const ActivityLogsCompanion({
    this.id = const Value.absent(),
    this.moduleId = const Value.absent(),
    this.actionTitle = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.route = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ActivityLogsCompanion.insert({
    this.id = const Value.absent(),
    required String moduleId,
    required String actionTitle,
    this.subtitle = const Value.absent(),
    required String route,
    required DateTime createdAt,
  }) : moduleId = Value(moduleId),
       actionTitle = Value(actionTitle),
       route = Value(route),
       createdAt = Value(createdAt);
  static Insertable<ActivityLog> custom({
    Expression<int>? id,
    Expression<String>? moduleId,
    Expression<String>? actionTitle,
    Expression<String>? subtitle,
    Expression<String>? route,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (moduleId != null) 'module_id': moduleId,
      if (actionTitle != null) 'action_title': actionTitle,
      if (subtitle != null) 'subtitle': subtitle,
      if (route != null) 'route': route,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ActivityLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? moduleId,
    Value<String>? actionTitle,
    Value<String>? subtitle,
    Value<String>? route,
    Value<DateTime>? createdAt,
  }) {
    return ActivityLogsCompanion(
      id: id ?? this.id,
      moduleId: moduleId ?? this.moduleId,
      actionTitle: actionTitle ?? this.actionTitle,
      subtitle: subtitle ?? this.subtitle,
      route: route ?? this.route,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (moduleId.present) {
      map['module_id'] = Variable<String>(moduleId.value);
    }
    if (actionTitle.present) {
      map['action_title'] = Variable<String>(actionTitle.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLogsCompanion(')
          ..write('id: $id, ')
          ..write('moduleId: $moduleId, ')
          ..write('actionTitle: $actionTitle, ')
          ..write('subtitle: $subtitle, ')
          ..write('route: $route, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const AppSetting({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AppSetting copyWith({String? key, String? value, DateTime? updatedAt}) =>
      AppSetting(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $InstalledMiniAppsTable extends InstalledMiniApps
    with TableInfo<$InstalledMiniAppsTable, InstalledMiniApp> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InstalledMiniAppsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousVersionMeta = const VerificationMeta(
    'previousVersion',
  );
  @override
  late final GeneratedColumn<String> previousVersion = GeneratedColumn<String>(
    'previous_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _developerMeta = const VerificationMeta(
    'developer',
  );
  @override
  late final GeneratedColumn<String> developer = GeneratedColumn<String>(
    'developer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryMeta = const VerificationMeta('entry');
  @override
  late final GeneratedColumn<String> entry = GeneratedColumn<String>(
    'entry',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minimumHostVersionMeta =
      const VerificationMeta('minimumHostVersion');
  @override
  late final GeneratedColumn<String> minimumHostVersion =
      GeneratedColumn<String>(
        'minimum_host_version',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _permissionsJsonMeta = const VerificationMeta(
    'permissionsJson',
  );
  @override
  late final GeneratedColumn<String> permissionsJson = GeneratedColumn<String>(
    'permissions_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _networkAllowedMeta = const VerificationMeta(
    'networkAllowed',
  );
  @override
  late final GeneratedColumn<bool> networkAllowed = GeneratedColumn<bool>(
    'network_allowed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("network_allowed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _offlineCapableMeta = const VerificationMeta(
    'offlineCapable',
  );
  @override
  late final GeneratedColumn<bool> offlineCapable = GeneratedColumn<bool>(
    'offline_capable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("offline_capable" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _iconPathMeta = const VerificationMeta(
    'iconPath',
  );
  @override
  late final GeneratedColumn<String> iconPath = GeneratedColumn<String>(
    'icon_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _licenseMeta = const VerificationMeta(
    'license',
  );
  @override
  late final GeneratedColumn<String> license = GeneratedColumn<String>(
    'license',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _installPathMeta = const VerificationMeta(
    'installPath',
  );
  @override
  late final GeneratedColumn<String> installPath = GeneratedColumn<String>(
    'install_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _backupPathMeta = const VerificationMeta(
    'backupPath',
  );
  @override
  late final GeneratedColumn<String> backupPath = GeneratedColumn<String>(
    'backup_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  @override
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta(
    'sourceUrl',
  );
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manifestJsonMeta = const VerificationMeta(
    'manifestJson',
  );
  @override
  late final GeneratedColumn<String> manifestJson = GeneratedColumn<String>(
    'manifest_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _installedAtMeta = const VerificationMeta(
    'installedAt',
  );
  @override
  late final GeneratedColumn<DateTime> installedAt = GeneratedColumn<DateTime>(
    'installed_at',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    version,
    previousVersion,
    developer,
    description,
    type,
    entry,
    minimumHostVersion,
    permissionsJson,
    networkAllowed,
    offlineCapable,
    iconPath,
    license,
    installPath,
    backupPath,
    sha256,
    sourceUrl,
    manifestJson,
    isEnabled,
    installedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'installed_mini_apps';
  @override
  VerificationContext validateIntegrity(
    Insertable<InstalledMiniApp> instance, {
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
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('previous_version')) {
      context.handle(
        _previousVersionMeta,
        previousVersion.isAcceptableOrUnknown(
          data['previous_version']!,
          _previousVersionMeta,
        ),
      );
    }
    if (data.containsKey('developer')) {
      context.handle(
        _developerMeta,
        developer.isAcceptableOrUnknown(data['developer']!, _developerMeta),
      );
    } else if (isInserting) {
      context.missing(_developerMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('entry')) {
      context.handle(
        _entryMeta,
        entry.isAcceptableOrUnknown(data['entry']!, _entryMeta),
      );
    } else if (isInserting) {
      context.missing(_entryMeta);
    }
    if (data.containsKey('minimum_host_version')) {
      context.handle(
        _minimumHostVersionMeta,
        minimumHostVersion.isAcceptableOrUnknown(
          data['minimum_host_version']!,
          _minimumHostVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minimumHostVersionMeta);
    }
    if (data.containsKey('permissions_json')) {
      context.handle(
        _permissionsJsonMeta,
        permissionsJson.isAcceptableOrUnknown(
          data['permissions_json']!,
          _permissionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('network_allowed')) {
      context.handle(
        _networkAllowedMeta,
        networkAllowed.isAcceptableOrUnknown(
          data['network_allowed']!,
          _networkAllowedMeta,
        ),
      );
    }
    if (data.containsKey('offline_capable')) {
      context.handle(
        _offlineCapableMeta,
        offlineCapable.isAcceptableOrUnknown(
          data['offline_capable']!,
          _offlineCapableMeta,
        ),
      );
    }
    if (data.containsKey('icon_path')) {
      context.handle(
        _iconPathMeta,
        iconPath.isAcceptableOrUnknown(data['icon_path']!, _iconPathMeta),
      );
    }
    if (data.containsKey('license')) {
      context.handle(
        _licenseMeta,
        license.isAcceptableOrUnknown(data['license']!, _licenseMeta),
      );
    } else if (isInserting) {
      context.missing(_licenseMeta);
    }
    if (data.containsKey('install_path')) {
      context.handle(
        _installPathMeta,
        installPath.isAcceptableOrUnknown(
          data['install_path']!,
          _installPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_installPathMeta);
    }
    if (data.containsKey('backup_path')) {
      context.handle(
        _backupPathMeta,
        backupPath.isAcceptableOrUnknown(data['backup_path']!, _backupPathMeta),
      );
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    }
    if (data.containsKey('manifest_json')) {
      context.handle(
        _manifestJsonMeta,
        manifestJson.isAcceptableOrUnknown(
          data['manifest_json']!,
          _manifestJsonMeta,
        ),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('installed_at')) {
      context.handle(
        _installedAtMeta,
        installedAt.isAcceptableOrUnknown(
          data['installed_at']!,
          _installedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_installedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InstalledMiniApp map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InstalledMiniApp(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      previousVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_version'],
      ),
      developer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}developer'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      entry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry'],
      )!,
      minimumHostVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}minimum_host_version'],
      )!,
      permissionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permissions_json'],
      )!,
      networkAllowed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}network_allowed'],
      )!,
      offlineCapable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}offline_capable'],
      )!,
      iconPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_path'],
      ),
      license: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license'],
      )!,
      installPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}install_path'],
      )!,
      backupPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backup_path'],
      ),
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      ),
      manifestJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manifest_json'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      installedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}installed_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $InstalledMiniAppsTable createAlias(String alias) {
    return $InstalledMiniAppsTable(attachedDatabase, alias);
  }
}

class InstalledMiniApp extends DataClass
    implements Insertable<InstalledMiniApp> {
  final String id;
  final String name;
  final String version;
  final String? previousVersion;
  final String developer;
  final String description;
  final String type;
  final String entry;
  final String minimumHostVersion;
  final String permissionsJson;
  final bool networkAllowed;
  final bool offlineCapable;
  final String? iconPath;
  final String license;
  final String installPath;
  final String? backupPath;
  final String sha256;
  final String? sourceUrl;
  final String manifestJson;
  final bool isEnabled;
  final DateTime installedAt;
  final DateTime updatedAt;
  const InstalledMiniApp({
    required this.id,
    required this.name,
    required this.version,
    this.previousVersion,
    required this.developer,
    required this.description,
    required this.type,
    required this.entry,
    required this.minimumHostVersion,
    required this.permissionsJson,
    required this.networkAllowed,
    required this.offlineCapable,
    this.iconPath,
    required this.license,
    required this.installPath,
    this.backupPath,
    required this.sha256,
    this.sourceUrl,
    required this.manifestJson,
    required this.isEnabled,
    required this.installedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['version'] = Variable<String>(version);
    if (!nullToAbsent || previousVersion != null) {
      map['previous_version'] = Variable<String>(previousVersion);
    }
    map['developer'] = Variable<String>(developer);
    map['description'] = Variable<String>(description);
    map['type'] = Variable<String>(type);
    map['entry'] = Variable<String>(entry);
    map['minimum_host_version'] = Variable<String>(minimumHostVersion);
    map['permissions_json'] = Variable<String>(permissionsJson);
    map['network_allowed'] = Variable<bool>(networkAllowed);
    map['offline_capable'] = Variable<bool>(offlineCapable);
    if (!nullToAbsent || iconPath != null) {
      map['icon_path'] = Variable<String>(iconPath);
    }
    map['license'] = Variable<String>(license);
    map['install_path'] = Variable<String>(installPath);
    if (!nullToAbsent || backupPath != null) {
      map['backup_path'] = Variable<String>(backupPath);
    }
    map['sha256'] = Variable<String>(sha256);
    if (!nullToAbsent || sourceUrl != null) {
      map['source_url'] = Variable<String>(sourceUrl);
    }
    map['manifest_json'] = Variable<String>(manifestJson);
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['installed_at'] = Variable<DateTime>(installedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  InstalledMiniAppsCompanion toCompanion(bool nullToAbsent) {
    return InstalledMiniAppsCompanion(
      id: Value(id),
      name: Value(name),
      version: Value(version),
      previousVersion: previousVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(previousVersion),
      developer: Value(developer),
      description: Value(description),
      type: Value(type),
      entry: Value(entry),
      minimumHostVersion: Value(minimumHostVersion),
      permissionsJson: Value(permissionsJson),
      networkAllowed: Value(networkAllowed),
      offlineCapable: Value(offlineCapable),
      iconPath: iconPath == null && nullToAbsent
          ? const Value.absent()
          : Value(iconPath),
      license: Value(license),
      installPath: Value(installPath),
      backupPath: backupPath == null && nullToAbsent
          ? const Value.absent()
          : Value(backupPath),
      sha256: Value(sha256),
      sourceUrl: sourceUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceUrl),
      manifestJson: Value(manifestJson),
      isEnabled: Value(isEnabled),
      installedAt: Value(installedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory InstalledMiniApp.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InstalledMiniApp(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      version: serializer.fromJson<String>(json['version']),
      previousVersion: serializer.fromJson<String?>(json['previousVersion']),
      developer: serializer.fromJson<String>(json['developer']),
      description: serializer.fromJson<String>(json['description']),
      type: serializer.fromJson<String>(json['type']),
      entry: serializer.fromJson<String>(json['entry']),
      minimumHostVersion: serializer.fromJson<String>(
        json['minimumHostVersion'],
      ),
      permissionsJson: serializer.fromJson<String>(json['permissionsJson']),
      networkAllowed: serializer.fromJson<bool>(json['networkAllowed']),
      offlineCapable: serializer.fromJson<bool>(json['offlineCapable']),
      iconPath: serializer.fromJson<String?>(json['iconPath']),
      license: serializer.fromJson<String>(json['license']),
      installPath: serializer.fromJson<String>(json['installPath']),
      backupPath: serializer.fromJson<String?>(json['backupPath']),
      sha256: serializer.fromJson<String>(json['sha256']),
      sourceUrl: serializer.fromJson<String?>(json['sourceUrl']),
      manifestJson: serializer.fromJson<String>(json['manifestJson']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      installedAt: serializer.fromJson<DateTime>(json['installedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'version': serializer.toJson<String>(version),
      'previousVersion': serializer.toJson<String?>(previousVersion),
      'developer': serializer.toJson<String>(developer),
      'description': serializer.toJson<String>(description),
      'type': serializer.toJson<String>(type),
      'entry': serializer.toJson<String>(entry),
      'minimumHostVersion': serializer.toJson<String>(minimumHostVersion),
      'permissionsJson': serializer.toJson<String>(permissionsJson),
      'networkAllowed': serializer.toJson<bool>(networkAllowed),
      'offlineCapable': serializer.toJson<bool>(offlineCapable),
      'iconPath': serializer.toJson<String?>(iconPath),
      'license': serializer.toJson<String>(license),
      'installPath': serializer.toJson<String>(installPath),
      'backupPath': serializer.toJson<String?>(backupPath),
      'sha256': serializer.toJson<String>(sha256),
      'sourceUrl': serializer.toJson<String?>(sourceUrl),
      'manifestJson': serializer.toJson<String>(manifestJson),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'installedAt': serializer.toJson<DateTime>(installedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  InstalledMiniApp copyWith({
    String? id,
    String? name,
    String? version,
    Value<String?> previousVersion = const Value.absent(),
    String? developer,
    String? description,
    String? type,
    String? entry,
    String? minimumHostVersion,
    String? permissionsJson,
    bool? networkAllowed,
    bool? offlineCapable,
    Value<String?> iconPath = const Value.absent(),
    String? license,
    String? installPath,
    Value<String?> backupPath = const Value.absent(),
    String? sha256,
    Value<String?> sourceUrl = const Value.absent(),
    String? manifestJson,
    bool? isEnabled,
    DateTime? installedAt,
    DateTime? updatedAt,
  }) => InstalledMiniApp(
    id: id ?? this.id,
    name: name ?? this.name,
    version: version ?? this.version,
    previousVersion: previousVersion.present
        ? previousVersion.value
        : this.previousVersion,
    developer: developer ?? this.developer,
    description: description ?? this.description,
    type: type ?? this.type,
    entry: entry ?? this.entry,
    minimumHostVersion: minimumHostVersion ?? this.minimumHostVersion,
    permissionsJson: permissionsJson ?? this.permissionsJson,
    networkAllowed: networkAllowed ?? this.networkAllowed,
    offlineCapable: offlineCapable ?? this.offlineCapable,
    iconPath: iconPath.present ? iconPath.value : this.iconPath,
    license: license ?? this.license,
    installPath: installPath ?? this.installPath,
    backupPath: backupPath.present ? backupPath.value : this.backupPath,
    sha256: sha256 ?? this.sha256,
    sourceUrl: sourceUrl.present ? sourceUrl.value : this.sourceUrl,
    manifestJson: manifestJson ?? this.manifestJson,
    isEnabled: isEnabled ?? this.isEnabled,
    installedAt: installedAt ?? this.installedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  InstalledMiniApp copyWithCompanion(InstalledMiniAppsCompanion data) {
    return InstalledMiniApp(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      version: data.version.present ? data.version.value : this.version,
      previousVersion: data.previousVersion.present
          ? data.previousVersion.value
          : this.previousVersion,
      developer: data.developer.present ? data.developer.value : this.developer,
      description: data.description.present
          ? data.description.value
          : this.description,
      type: data.type.present ? data.type.value : this.type,
      entry: data.entry.present ? data.entry.value : this.entry,
      minimumHostVersion: data.minimumHostVersion.present
          ? data.minimumHostVersion.value
          : this.minimumHostVersion,
      permissionsJson: data.permissionsJson.present
          ? data.permissionsJson.value
          : this.permissionsJson,
      networkAllowed: data.networkAllowed.present
          ? data.networkAllowed.value
          : this.networkAllowed,
      offlineCapable: data.offlineCapable.present
          ? data.offlineCapable.value
          : this.offlineCapable,
      iconPath: data.iconPath.present ? data.iconPath.value : this.iconPath,
      license: data.license.present ? data.license.value : this.license,
      installPath: data.installPath.present
          ? data.installPath.value
          : this.installPath,
      backupPath: data.backupPath.present
          ? data.backupPath.value
          : this.backupPath,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      manifestJson: data.manifestJson.present
          ? data.manifestJson.value
          : this.manifestJson,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      installedAt: data.installedAt.present
          ? data.installedAt.value
          : this.installedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InstalledMiniApp(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('previousVersion: $previousVersion, ')
          ..write('developer: $developer, ')
          ..write('description: $description, ')
          ..write('type: $type, ')
          ..write('entry: $entry, ')
          ..write('minimumHostVersion: $minimumHostVersion, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('networkAllowed: $networkAllowed, ')
          ..write('offlineCapable: $offlineCapable, ')
          ..write('iconPath: $iconPath, ')
          ..write('license: $license, ')
          ..write('installPath: $installPath, ')
          ..write('backupPath: $backupPath, ')
          ..write('sha256: $sha256, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('manifestJson: $manifestJson, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('installedAt: $installedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    version,
    previousVersion,
    developer,
    description,
    type,
    entry,
    minimumHostVersion,
    permissionsJson,
    networkAllowed,
    offlineCapable,
    iconPath,
    license,
    installPath,
    backupPath,
    sha256,
    sourceUrl,
    manifestJson,
    isEnabled,
    installedAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InstalledMiniApp &&
          other.id == this.id &&
          other.name == this.name &&
          other.version == this.version &&
          other.previousVersion == this.previousVersion &&
          other.developer == this.developer &&
          other.description == this.description &&
          other.type == this.type &&
          other.entry == this.entry &&
          other.minimumHostVersion == this.minimumHostVersion &&
          other.permissionsJson == this.permissionsJson &&
          other.networkAllowed == this.networkAllowed &&
          other.offlineCapable == this.offlineCapable &&
          other.iconPath == this.iconPath &&
          other.license == this.license &&
          other.installPath == this.installPath &&
          other.backupPath == this.backupPath &&
          other.sha256 == this.sha256 &&
          other.sourceUrl == this.sourceUrl &&
          other.manifestJson == this.manifestJson &&
          other.isEnabled == this.isEnabled &&
          other.installedAt == this.installedAt &&
          other.updatedAt == this.updatedAt);
}

class InstalledMiniAppsCompanion extends UpdateCompanion<InstalledMiniApp> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> version;
  final Value<String?> previousVersion;
  final Value<String> developer;
  final Value<String> description;
  final Value<String> type;
  final Value<String> entry;
  final Value<String> minimumHostVersion;
  final Value<String> permissionsJson;
  final Value<bool> networkAllowed;
  final Value<bool> offlineCapable;
  final Value<String?> iconPath;
  final Value<String> license;
  final Value<String> installPath;
  final Value<String?> backupPath;
  final Value<String> sha256;
  final Value<String?> sourceUrl;
  final Value<String> manifestJson;
  final Value<bool> isEnabled;
  final Value<DateTime> installedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const InstalledMiniAppsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.version = const Value.absent(),
    this.previousVersion = const Value.absent(),
    this.developer = const Value.absent(),
    this.description = const Value.absent(),
    this.type = const Value.absent(),
    this.entry = const Value.absent(),
    this.minimumHostVersion = const Value.absent(),
    this.permissionsJson = const Value.absent(),
    this.networkAllowed = const Value.absent(),
    this.offlineCapable = const Value.absent(),
    this.iconPath = const Value.absent(),
    this.license = const Value.absent(),
    this.installPath = const Value.absent(),
    this.backupPath = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.manifestJson = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  InstalledMiniAppsCompanion.insert({
    required String id,
    required String name,
    required String version,
    this.previousVersion = const Value.absent(),
    required String developer,
    required String description,
    required String type,
    required String entry,
    required String minimumHostVersion,
    this.permissionsJson = const Value.absent(),
    this.networkAllowed = const Value.absent(),
    this.offlineCapable = const Value.absent(),
    this.iconPath = const Value.absent(),
    required String license,
    required String installPath,
    this.backupPath = const Value.absent(),
    required String sha256,
    this.sourceUrl = const Value.absent(),
    this.manifestJson = const Value.absent(),
    this.isEnabled = const Value.absent(),
    required DateTime installedAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       version = Value(version),
       developer = Value(developer),
       description = Value(description),
       type = Value(type),
       entry = Value(entry),
       minimumHostVersion = Value(minimumHostVersion),
       license = Value(license),
       installPath = Value(installPath),
       sha256 = Value(sha256),
       installedAt = Value(installedAt),
       updatedAt = Value(updatedAt);
  static Insertable<InstalledMiniApp> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? version,
    Expression<String>? previousVersion,
    Expression<String>? developer,
    Expression<String>? description,
    Expression<String>? type,
    Expression<String>? entry,
    Expression<String>? minimumHostVersion,
    Expression<String>? permissionsJson,
    Expression<bool>? networkAllowed,
    Expression<bool>? offlineCapable,
    Expression<String>? iconPath,
    Expression<String>? license,
    Expression<String>? installPath,
    Expression<String>? backupPath,
    Expression<String>? sha256,
    Expression<String>? sourceUrl,
    Expression<String>? manifestJson,
    Expression<bool>? isEnabled,
    Expression<DateTime>? installedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (version != null) 'version': version,
      if (previousVersion != null) 'previous_version': previousVersion,
      if (developer != null) 'developer': developer,
      if (description != null) 'description': description,
      if (type != null) 'type': type,
      if (entry != null) 'entry': entry,
      if (minimumHostVersion != null)
        'minimum_host_version': minimumHostVersion,
      if (permissionsJson != null) 'permissions_json': permissionsJson,
      if (networkAllowed != null) 'network_allowed': networkAllowed,
      if (offlineCapable != null) 'offline_capable': offlineCapable,
      if (iconPath != null) 'icon_path': iconPath,
      if (license != null) 'license': license,
      if (installPath != null) 'install_path': installPath,
      if (backupPath != null) 'backup_path': backupPath,
      if (sha256 != null) 'sha256': sha256,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (manifestJson != null) 'manifest_json': manifestJson,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (installedAt != null) 'installed_at': installedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  InstalledMiniAppsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? version,
    Value<String?>? previousVersion,
    Value<String>? developer,
    Value<String>? description,
    Value<String>? type,
    Value<String>? entry,
    Value<String>? minimumHostVersion,
    Value<String>? permissionsJson,
    Value<bool>? networkAllowed,
    Value<bool>? offlineCapable,
    Value<String?>? iconPath,
    Value<String>? license,
    Value<String>? installPath,
    Value<String?>? backupPath,
    Value<String>? sha256,
    Value<String?>? sourceUrl,
    Value<String>? manifestJson,
    Value<bool>? isEnabled,
    Value<DateTime>? installedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return InstalledMiniAppsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      version: version ?? this.version,
      previousVersion: previousVersion ?? this.previousVersion,
      developer: developer ?? this.developer,
      description: description ?? this.description,
      type: type ?? this.type,
      entry: entry ?? this.entry,
      minimumHostVersion: minimumHostVersion ?? this.minimumHostVersion,
      permissionsJson: permissionsJson ?? this.permissionsJson,
      networkAllowed: networkAllowed ?? this.networkAllowed,
      offlineCapable: offlineCapable ?? this.offlineCapable,
      iconPath: iconPath ?? this.iconPath,
      license: license ?? this.license,
      installPath: installPath ?? this.installPath,
      backupPath: backupPath ?? this.backupPath,
      sha256: sha256 ?? this.sha256,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      manifestJson: manifestJson ?? this.manifestJson,
      isEnabled: isEnabled ?? this.isEnabled,
      installedAt: installedAt ?? this.installedAt,
      updatedAt: updatedAt ?? this.updatedAt,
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
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (previousVersion.present) {
      map['previous_version'] = Variable<String>(previousVersion.value);
    }
    if (developer.present) {
      map['developer'] = Variable<String>(developer.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (entry.present) {
      map['entry'] = Variable<String>(entry.value);
    }
    if (minimumHostVersion.present) {
      map['minimum_host_version'] = Variable<String>(minimumHostVersion.value);
    }
    if (permissionsJson.present) {
      map['permissions_json'] = Variable<String>(permissionsJson.value);
    }
    if (networkAllowed.present) {
      map['network_allowed'] = Variable<bool>(networkAllowed.value);
    }
    if (offlineCapable.present) {
      map['offline_capable'] = Variable<bool>(offlineCapable.value);
    }
    if (iconPath.present) {
      map['icon_path'] = Variable<String>(iconPath.value);
    }
    if (license.present) {
      map['license'] = Variable<String>(license.value);
    }
    if (installPath.present) {
      map['install_path'] = Variable<String>(installPath.value);
    }
    if (backupPath.present) {
      map['backup_path'] = Variable<String>(backupPath.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (manifestJson.present) {
      map['manifest_json'] = Variable<String>(manifestJson.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (installedAt.present) {
      map['installed_at'] = Variable<DateTime>(installedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InstalledMiniAppsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('version: $version, ')
          ..write('previousVersion: $previousVersion, ')
          ..write('developer: $developer, ')
          ..write('description: $description, ')
          ..write('type: $type, ')
          ..write('entry: $entry, ')
          ..write('minimumHostVersion: $minimumHostVersion, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('networkAllowed: $networkAllowed, ')
          ..write('offlineCapable: $offlineCapable, ')
          ..write('iconPath: $iconPath, ')
          ..write('license: $license, ')
          ..write('installPath: $installPath, ')
          ..write('backupPath: $backupPath, ')
          ..write('sha256: $sha256, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('manifestJson: $manifestJson, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('installedAt: $installedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MiniAppStorageTable extends MiniAppStorage
    with TableInfo<$MiniAppStorageTable, MiniAppStorageData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MiniAppStorageTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appIdMeta = const VerificationMeta('appId');
  @override
  late final GeneratedColumn<String> appId = GeneratedColumn<String>(
    'app_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storageKeyMeta = const VerificationMeta(
    'storageKey',
  );
  @override
  late final GeneratedColumn<String> storageKey = GeneratedColumn<String>(
    'storage_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storageValueMeta = const VerificationMeta(
    'storageValue',
  );
  @override
  late final GeneratedColumn<String> storageValue = GeneratedColumn<String>(
    'storage_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [
    appId,
    storageKey,
    storageValue,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mini_app_storage';
  @override
  VerificationContext validateIntegrity(
    Insertable<MiniAppStorageData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app_id')) {
      context.handle(
        _appIdMeta,
        appId.isAcceptableOrUnknown(data['app_id']!, _appIdMeta),
      );
    } else if (isInserting) {
      context.missing(_appIdMeta);
    }
    if (data.containsKey('storage_key')) {
      context.handle(
        _storageKeyMeta,
        storageKey.isAcceptableOrUnknown(data['storage_key']!, _storageKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_storageKeyMeta);
    }
    if (data.containsKey('storage_value')) {
      context.handle(
        _storageValueMeta,
        storageValue.isAcceptableOrUnknown(
          data['storage_value']!,
          _storageValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_storageValueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {appId, storageKey};
  @override
  MiniAppStorageData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MiniAppStorageData(
      appId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_id'],
      )!,
      storageKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_key'],
      )!,
      storageValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}storage_value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MiniAppStorageTable createAlias(String alias) {
    return $MiniAppStorageTable(attachedDatabase, alias);
  }
}

class MiniAppStorageData extends DataClass
    implements Insertable<MiniAppStorageData> {
  final String appId;
  final String storageKey;
  final String storageValue;
  final DateTime updatedAt;
  const MiniAppStorageData({
    required this.appId,
    required this.storageKey,
    required this.storageValue,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app_id'] = Variable<String>(appId);
    map['storage_key'] = Variable<String>(storageKey);
    map['storage_value'] = Variable<String>(storageValue);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MiniAppStorageCompanion toCompanion(bool nullToAbsent) {
    return MiniAppStorageCompanion(
      appId: Value(appId),
      storageKey: Value(storageKey),
      storageValue: Value(storageValue),
      updatedAt: Value(updatedAt),
    );
  }

  factory MiniAppStorageData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MiniAppStorageData(
      appId: serializer.fromJson<String>(json['appId']),
      storageKey: serializer.fromJson<String>(json['storageKey']),
      storageValue: serializer.fromJson<String>(json['storageValue']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'appId': serializer.toJson<String>(appId),
      'storageKey': serializer.toJson<String>(storageKey),
      'storageValue': serializer.toJson<String>(storageValue),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MiniAppStorageData copyWith({
    String? appId,
    String? storageKey,
    String? storageValue,
    DateTime? updatedAt,
  }) => MiniAppStorageData(
    appId: appId ?? this.appId,
    storageKey: storageKey ?? this.storageKey,
    storageValue: storageValue ?? this.storageValue,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MiniAppStorageData copyWithCompanion(MiniAppStorageCompanion data) {
    return MiniAppStorageData(
      appId: data.appId.present ? data.appId.value : this.appId,
      storageKey: data.storageKey.present
          ? data.storageKey.value
          : this.storageKey,
      storageValue: data.storageValue.present
          ? data.storageValue.value
          : this.storageValue,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppStorageData(')
          ..write('appId: $appId, ')
          ..write('storageKey: $storageKey, ')
          ..write('storageValue: $storageValue, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(appId, storageKey, storageValue, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MiniAppStorageData &&
          other.appId == this.appId &&
          other.storageKey == this.storageKey &&
          other.storageValue == this.storageValue &&
          other.updatedAt == this.updatedAt);
}

class MiniAppStorageCompanion extends UpdateCompanion<MiniAppStorageData> {
  final Value<String> appId;
  final Value<String> storageKey;
  final Value<String> storageValue;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MiniAppStorageCompanion({
    this.appId = const Value.absent(),
    this.storageKey = const Value.absent(),
    this.storageValue = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MiniAppStorageCompanion.insert({
    required String appId,
    required String storageKey,
    required String storageValue,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : appId = Value(appId),
       storageKey = Value(storageKey),
       storageValue = Value(storageValue),
       updatedAt = Value(updatedAt);
  static Insertable<MiniAppStorageData> custom({
    Expression<String>? appId,
    Expression<String>? storageKey,
    Expression<String>? storageValue,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (appId != null) 'app_id': appId,
      if (storageKey != null) 'storage_key': storageKey,
      if (storageValue != null) 'storage_value': storageValue,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MiniAppStorageCompanion copyWith({
    Value<String>? appId,
    Value<String>? storageKey,
    Value<String>? storageValue,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MiniAppStorageCompanion(
      appId: appId ?? this.appId,
      storageKey: storageKey ?? this.storageKey,
      storageValue: storageValue ?? this.storageValue,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (appId.present) {
      map['app_id'] = Variable<String>(appId.value);
    }
    if (storageKey.present) {
      map['storage_key'] = Variable<String>(storageKey.value);
    }
    if (storageValue.present) {
      map['storage_value'] = Variable<String>(storageValue.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppStorageCompanion(')
          ..write('appId: $appId, ')
          ..write('storageKey: $storageKey, ')
          ..write('storageValue: $storageValue, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MiniAppPermissionsTable extends MiniAppPermissions
    with TableInfo<$MiniAppPermissionsTable, MiniAppPermission> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MiniAppPermissionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appIdMeta = const VerificationMeta('appId');
  @override
  late final GeneratedColumn<String> appId = GeneratedColumn<String>(
    'app_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _permissionMeta = const VerificationMeta(
    'permission',
  );
  @override
  late final GeneratedColumn<String> permission = GeneratedColumn<String>(
    'permission',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grantedMeta = const VerificationMeta(
    'granted',
  );
  @override
  late final GeneratedColumn<bool> granted = GeneratedColumn<bool>(
    'granted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("granted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  @override
  List<GeneratedColumn> get $columns => [appId, permission, granted, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mini_app_permissions';
  @override
  VerificationContext validateIntegrity(
    Insertable<MiniAppPermission> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app_id')) {
      context.handle(
        _appIdMeta,
        appId.isAcceptableOrUnknown(data['app_id']!, _appIdMeta),
      );
    } else if (isInserting) {
      context.missing(_appIdMeta);
    }
    if (data.containsKey('permission')) {
      context.handle(
        _permissionMeta,
        permission.isAcceptableOrUnknown(data['permission']!, _permissionMeta),
      );
    } else if (isInserting) {
      context.missing(_permissionMeta);
    }
    if (data.containsKey('granted')) {
      context.handle(
        _grantedMeta,
        granted.isAcceptableOrUnknown(data['granted']!, _grantedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {appId, permission};
  @override
  MiniAppPermission map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MiniAppPermission(
      appId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_id'],
      )!,
      permission: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permission'],
      )!,
      granted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}granted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MiniAppPermissionsTable createAlias(String alias) {
    return $MiniAppPermissionsTable(attachedDatabase, alias);
  }
}

class MiniAppPermission extends DataClass
    implements Insertable<MiniAppPermission> {
  final String appId;
  final String permission;
  final bool granted;
  final DateTime updatedAt;
  const MiniAppPermission({
    required this.appId,
    required this.permission,
    required this.granted,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app_id'] = Variable<String>(appId);
    map['permission'] = Variable<String>(permission);
    map['granted'] = Variable<bool>(granted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MiniAppPermissionsCompanion toCompanion(bool nullToAbsent) {
    return MiniAppPermissionsCompanion(
      appId: Value(appId),
      permission: Value(permission),
      granted: Value(granted),
      updatedAt: Value(updatedAt),
    );
  }

  factory MiniAppPermission.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MiniAppPermission(
      appId: serializer.fromJson<String>(json['appId']),
      permission: serializer.fromJson<String>(json['permission']),
      granted: serializer.fromJson<bool>(json['granted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'appId': serializer.toJson<String>(appId),
      'permission': serializer.toJson<String>(permission),
      'granted': serializer.toJson<bool>(granted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MiniAppPermission copyWith({
    String? appId,
    String? permission,
    bool? granted,
    DateTime? updatedAt,
  }) => MiniAppPermission(
    appId: appId ?? this.appId,
    permission: permission ?? this.permission,
    granted: granted ?? this.granted,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MiniAppPermission copyWithCompanion(MiniAppPermissionsCompanion data) {
    return MiniAppPermission(
      appId: data.appId.present ? data.appId.value : this.appId,
      permission: data.permission.present
          ? data.permission.value
          : this.permission,
      granted: data.granted.present ? data.granted.value : this.granted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppPermission(')
          ..write('appId: $appId, ')
          ..write('permission: $permission, ')
          ..write('granted: $granted, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(appId, permission, granted, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MiniAppPermission &&
          other.appId == this.appId &&
          other.permission == this.permission &&
          other.granted == this.granted &&
          other.updatedAt == this.updatedAt);
}

class MiniAppPermissionsCompanion extends UpdateCompanion<MiniAppPermission> {
  final Value<String> appId;
  final Value<String> permission;
  final Value<bool> granted;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MiniAppPermissionsCompanion({
    this.appId = const Value.absent(),
    this.permission = const Value.absent(),
    this.granted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MiniAppPermissionsCompanion.insert({
    required String appId,
    required String permission,
    this.granted = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : appId = Value(appId),
       permission = Value(permission),
       updatedAt = Value(updatedAt);
  static Insertable<MiniAppPermission> custom({
    Expression<String>? appId,
    Expression<String>? permission,
    Expression<bool>? granted,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (appId != null) 'app_id': appId,
      if (permission != null) 'permission': permission,
      if (granted != null) 'granted': granted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MiniAppPermissionsCompanion copyWith({
    Value<String>? appId,
    Value<String>? permission,
    Value<bool>? granted,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MiniAppPermissionsCompanion(
      appId: appId ?? this.appId,
      permission: permission ?? this.permission,
      granted: granted ?? this.granted,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (appId.present) {
      map['app_id'] = Variable<String>(appId.value);
    }
    if (permission.present) {
      map['permission'] = Variable<String>(permission.value);
    }
    if (granted.present) {
      map['granted'] = Variable<bool>(granted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppPermissionsCompanion(')
          ..write('appId: $appId, ')
          ..write('permission: $permission, ')
          ..write('granted: $granted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MiniAppPermissionGrantsTable extends MiniAppPermissionGrants
    with TableInfo<$MiniAppPermissionGrantsTable, MiniAppPermissionGrant> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MiniAppPermissionGrantsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appIdMeta = const VerificationMeta('appId');
  @override
  late final GeneratedColumn<String> appId = GeneratedColumn<String>(
    'app_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _permissionMeta = const VerificationMeta(
    'permission',
  );
  @override
  late final GeneratedColumn<String> permission = GeneratedColumn<String>(
    'permission',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ask'),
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
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
    'last_used_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    appId,
    permission,
    state,
    updatedAt,
    lastUsedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mini_app_permission_grants';
  @override
  VerificationContext validateIntegrity(
    Insertable<MiniAppPermissionGrant> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app_id')) {
      context.handle(
        _appIdMeta,
        appId.isAcceptableOrUnknown(data['app_id']!, _appIdMeta),
      );
    } else if (isInserting) {
      context.missing(_appIdMeta);
    }
    if (data.containsKey('permission')) {
      context.handle(
        _permissionMeta,
        permission.isAcceptableOrUnknown(data['permission']!, _permissionMeta),
      );
    } else if (isInserting) {
      context.missing(_permissionMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {appId, permission};
  @override
  MiniAppPermissionGrant map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MiniAppPermissionGrant(
      appId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_id'],
      )!,
      permission: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permission'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_used_at'],
      ),
    );
  }

  @override
  $MiniAppPermissionGrantsTable createAlias(String alias) {
    return $MiniAppPermissionGrantsTable(attachedDatabase, alias);
  }
}

class MiniAppPermissionGrant extends DataClass
    implements Insertable<MiniAppPermissionGrant> {
  final String appId;
  final String permission;
  final String state;
  final DateTime updatedAt;
  final DateTime? lastUsedAt;
  const MiniAppPermissionGrant({
    required this.appId,
    required this.permission,
    required this.state,
    required this.updatedAt,
    this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app_id'] = Variable<String>(appId);
    map['permission'] = Variable<String>(permission);
    map['state'] = Variable<String>(state);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || lastUsedAt != null) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    }
    return map;
  }

  MiniAppPermissionGrantsCompanion toCompanion(bool nullToAbsent) {
    return MiniAppPermissionGrantsCompanion(
      appId: Value(appId),
      permission: Value(permission),
      state: Value(state),
      updatedAt: Value(updatedAt),
      lastUsedAt: lastUsedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUsedAt),
    );
  }

  factory MiniAppPermissionGrant.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MiniAppPermissionGrant(
      appId: serializer.fromJson<String>(json['appId']),
      permission: serializer.fromJson<String>(json['permission']),
      state: serializer.fromJson<String>(json['state']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      lastUsedAt: serializer.fromJson<DateTime?>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'appId': serializer.toJson<String>(appId),
      'permission': serializer.toJson<String>(permission),
      'state': serializer.toJson<String>(state),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'lastUsedAt': serializer.toJson<DateTime?>(lastUsedAt),
    };
  }

  MiniAppPermissionGrant copyWith({
    String? appId,
    String? permission,
    String? state,
    DateTime? updatedAt,
    Value<DateTime?> lastUsedAt = const Value.absent(),
  }) => MiniAppPermissionGrant(
    appId: appId ?? this.appId,
    permission: permission ?? this.permission,
    state: state ?? this.state,
    updatedAt: updatedAt ?? this.updatedAt,
    lastUsedAt: lastUsedAt.present ? lastUsedAt.value : this.lastUsedAt,
  );
  MiniAppPermissionGrant copyWithCompanion(
    MiniAppPermissionGrantsCompanion data,
  ) {
    return MiniAppPermissionGrant(
      appId: data.appId.present ? data.appId.value : this.appId,
      permission: data.permission.present
          ? data.permission.value
          : this.permission,
      state: data.state.present ? data.state.value : this.state,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppPermissionGrant(')
          ..write('appId: $appId, ')
          ..write('permission: $permission, ')
          ..write('state: $state, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(appId, permission, state, updatedAt, lastUsedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MiniAppPermissionGrant &&
          other.appId == this.appId &&
          other.permission == this.permission &&
          other.state == this.state &&
          other.updatedAt == this.updatedAt &&
          other.lastUsedAt == this.lastUsedAt);
}

class MiniAppPermissionGrantsCompanion
    extends UpdateCompanion<MiniAppPermissionGrant> {
  final Value<String> appId;
  final Value<String> permission;
  final Value<String> state;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> lastUsedAt;
  final Value<int> rowid;
  const MiniAppPermissionGrantsCompanion({
    this.appId = const Value.absent(),
    this.permission = const Value.absent(),
    this.state = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MiniAppPermissionGrantsCompanion.insert({
    required String appId,
    required String permission,
    this.state = const Value.absent(),
    required DateTime updatedAt,
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : appId = Value(appId),
       permission = Value(permission),
       updatedAt = Value(updatedAt);
  static Insertable<MiniAppPermissionGrant> custom({
    Expression<String>? appId,
    Expression<String>? permission,
    Expression<String>? state,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? lastUsedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (appId != null) 'app_id': appId,
      if (permission != null) 'permission': permission,
      if (state != null) 'state': state,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MiniAppPermissionGrantsCompanion copyWith({
    Value<String>? appId,
    Value<String>? permission,
    Value<String>? state,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? lastUsedAt,
    Value<int>? rowid,
  }) {
    return MiniAppPermissionGrantsCompanion(
      appId: appId ?? this.appId,
      permission: permission ?? this.permission,
      state: state ?? this.state,
      updatedAt: updatedAt ?? this.updatedAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (appId.present) {
      map['app_id'] = Variable<String>(appId.value);
    }
    if (permission.present) {
      map['permission'] = Variable<String>(permission.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppPermissionGrantsCompanion(')
          ..write('appId: $appId, ')
          ..write('permission: $permission, ')
          ..write('state: $state, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MiniAppInstallLogsTable extends MiniAppInstallLogs
    with TableInfo<$MiniAppInstallLogsTable, MiniAppInstallLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MiniAppInstallLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _appIdMeta = const VerificationMeta('appId');
  @override
  late final GeneratedColumn<String> appId = GeneratedColumn<String>(
    'app_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _successMeta = const VerificationMeta(
    'success',
  );
  @override
  late final GeneratedColumn<bool> success = GeneratedColumn<bool>(
    'success',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("success" IN (0, 1))',
    ),
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    appId,
    action,
    version,
    success,
    message,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mini_app_install_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<MiniAppInstallLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('app_id')) {
      context.handle(
        _appIdMeta,
        appId.isAcceptableOrUnknown(data['app_id']!, _appIdMeta),
      );
    } else if (isInserting) {
      context.missing(_appIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('success')) {
      context.handle(
        _successMeta,
        success.isAcceptableOrUnknown(data['success']!, _successMeta),
      );
    } else if (isInserting) {
      context.missing(_successMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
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
  MiniAppInstallLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MiniAppInstallLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      appId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_id'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      success: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}success'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MiniAppInstallLogsTable createAlias(String alias) {
    return $MiniAppInstallLogsTable(attachedDatabase, alias);
  }
}

class MiniAppInstallLog extends DataClass
    implements Insertable<MiniAppInstallLog> {
  final int id;
  final String appId;
  final String action;
  final String version;
  final bool success;
  final String message;
  final DateTime createdAt;
  const MiniAppInstallLog({
    required this.id,
    required this.appId,
    required this.action,
    required this.version,
    required this.success,
    required this.message,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['app_id'] = Variable<String>(appId);
    map['action'] = Variable<String>(action);
    map['version'] = Variable<String>(version);
    map['success'] = Variable<bool>(success);
    map['message'] = Variable<String>(message);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MiniAppInstallLogsCompanion toCompanion(bool nullToAbsent) {
    return MiniAppInstallLogsCompanion(
      id: Value(id),
      appId: Value(appId),
      action: Value(action),
      version: Value(version),
      success: Value(success),
      message: Value(message),
      createdAt: Value(createdAt),
    );
  }

  factory MiniAppInstallLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MiniAppInstallLog(
      id: serializer.fromJson<int>(json['id']),
      appId: serializer.fromJson<String>(json['appId']),
      action: serializer.fromJson<String>(json['action']),
      version: serializer.fromJson<String>(json['version']),
      success: serializer.fromJson<bool>(json['success']),
      message: serializer.fromJson<String>(json['message']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'appId': serializer.toJson<String>(appId),
      'action': serializer.toJson<String>(action),
      'version': serializer.toJson<String>(version),
      'success': serializer.toJson<bool>(success),
      'message': serializer.toJson<String>(message),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MiniAppInstallLog copyWith({
    int? id,
    String? appId,
    String? action,
    String? version,
    bool? success,
    String? message,
    DateTime? createdAt,
  }) => MiniAppInstallLog(
    id: id ?? this.id,
    appId: appId ?? this.appId,
    action: action ?? this.action,
    version: version ?? this.version,
    success: success ?? this.success,
    message: message ?? this.message,
    createdAt: createdAt ?? this.createdAt,
  );
  MiniAppInstallLog copyWithCompanion(MiniAppInstallLogsCompanion data) {
    return MiniAppInstallLog(
      id: data.id.present ? data.id.value : this.id,
      appId: data.appId.present ? data.appId.value : this.appId,
      action: data.action.present ? data.action.value : this.action,
      version: data.version.present ? data.version.value : this.version,
      success: data.success.present ? data.success.value : this.success,
      message: data.message.present ? data.message.value : this.message,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppInstallLog(')
          ..write('id: $id, ')
          ..write('appId: $appId, ')
          ..write('action: $action, ')
          ..write('version: $version, ')
          ..write('success: $success, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, appId, action, version, success, message, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MiniAppInstallLog &&
          other.id == this.id &&
          other.appId == this.appId &&
          other.action == this.action &&
          other.version == this.version &&
          other.success == this.success &&
          other.message == this.message &&
          other.createdAt == this.createdAt);
}

class MiniAppInstallLogsCompanion extends UpdateCompanion<MiniAppInstallLog> {
  final Value<int> id;
  final Value<String> appId;
  final Value<String> action;
  final Value<String> version;
  final Value<bool> success;
  final Value<String> message;
  final Value<DateTime> createdAt;
  const MiniAppInstallLogsCompanion({
    this.id = const Value.absent(),
    this.appId = const Value.absent(),
    this.action = const Value.absent(),
    this.version = const Value.absent(),
    this.success = const Value.absent(),
    this.message = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MiniAppInstallLogsCompanion.insert({
    this.id = const Value.absent(),
    required String appId,
    required String action,
    required String version,
    required bool success,
    required String message,
    required DateTime createdAt,
  }) : appId = Value(appId),
       action = Value(action),
       version = Value(version),
       success = Value(success),
       message = Value(message),
       createdAt = Value(createdAt);
  static Insertable<MiniAppInstallLog> custom({
    Expression<int>? id,
    Expression<String>? appId,
    Expression<String>? action,
    Expression<String>? version,
    Expression<bool>? success,
    Expression<String>? message,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (appId != null) 'app_id': appId,
      if (action != null) 'action': action,
      if (version != null) 'version': version,
      if (success != null) 'success': success,
      if (message != null) 'message': message,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MiniAppInstallLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? appId,
    Value<String>? action,
    Value<String>? version,
    Value<bool>? success,
    Value<String>? message,
    Value<DateTime>? createdAt,
  }) {
    return MiniAppInstallLogsCompanion(
      id: id ?? this.id,
      appId: appId ?? this.appId,
      action: action ?? this.action,
      version: version ?? this.version,
      success: success ?? this.success,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (appId.present) {
      map['app_id'] = Variable<String>(appId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (success.present) {
      map['success'] = Variable<bool>(success.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppInstallLogsCompanion(')
          ..write('id: $id, ')
          ..write('appId: $appId, ')
          ..write('action: $action, ')
          ..write('version: $version, ')
          ..write('success: $success, ')
          ..write('message: $message, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $MiniAppRecentsTable extends MiniAppRecents
    with TableInfo<$MiniAppRecentsTable, MiniAppRecent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MiniAppRecentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appIdMeta = const VerificationMeta('appId');
  @override
  late final GeneratedColumn<String> appId = GeneratedColumn<String>(
    'app_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appNameMeta = const VerificationMeta(
    'appName',
  );
  @override
  late final GeneratedColumn<String> appName = GeneratedColumn<String>(
    'app_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appTypeMeta = const VerificationMeta(
    'appType',
  );
  @override
  late final GeneratedColumn<String> appType = GeneratedColumn<String>(
    'app_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconPathMeta = const VerificationMeta(
    'iconPath',
  );
  @override
  late final GeneratedColumn<String> iconPath = GeneratedColumn<String>(
    'icon_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastUrlMeta = const VerificationMeta(
    'lastUrl',
  );
  @override
  late final GeneratedColumn<String> lastUrl = GeneratedColumn<String>(
    'last_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snapshotPathMeta = const VerificationMeta(
    'snapshotPath',
  );
  @override
  late final GeneratedColumn<String> snapshotPath = GeneratedColumn<String>(
    'snapshot_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  @override
  List<GeneratedColumn> get $columns => [
    appId,
    appName,
    appType,
    iconPath,
    lastUrl,
    snapshotPath,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mini_app_recents';
  @override
  VerificationContext validateIntegrity(
    Insertable<MiniAppRecent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app_id')) {
      context.handle(
        _appIdMeta,
        appId.isAcceptableOrUnknown(data['app_id']!, _appIdMeta),
      );
    } else if (isInserting) {
      context.missing(_appIdMeta);
    }
    if (data.containsKey('app_name')) {
      context.handle(
        _appNameMeta,
        appName.isAcceptableOrUnknown(data['app_name']!, _appNameMeta),
      );
    } else if (isInserting) {
      context.missing(_appNameMeta);
    }
    if (data.containsKey('app_type')) {
      context.handle(
        _appTypeMeta,
        appType.isAcceptableOrUnknown(data['app_type']!, _appTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_appTypeMeta);
    }
    if (data.containsKey('icon_path')) {
      context.handle(
        _iconPathMeta,
        iconPath.isAcceptableOrUnknown(data['icon_path']!, _iconPathMeta),
      );
    }
    if (data.containsKey('last_url')) {
      context.handle(
        _lastUrlMeta,
        lastUrl.isAcceptableOrUnknown(data['last_url']!, _lastUrlMeta),
      );
    }
    if (data.containsKey('snapshot_path')) {
      context.handle(
        _snapshotPathMeta,
        snapshotPath.isAcceptableOrUnknown(
          data['snapshot_path']!,
          _snapshotPathMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {appId};
  @override
  MiniAppRecent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MiniAppRecent(
      appId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_id'],
      )!,
      appName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_name'],
      )!,
      appType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_type'],
      )!,
      iconPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_path'],
      ),
      lastUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_url'],
      ),
      snapshotPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_path'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MiniAppRecentsTable createAlias(String alias) {
    return $MiniAppRecentsTable(attachedDatabase, alias);
  }
}

class MiniAppRecent extends DataClass implements Insertable<MiniAppRecent> {
  final String appId;
  final String appName;
  final String appType;
  final String? iconPath;
  final String? lastUrl;
  final String? snapshotPath;
  final DateTime updatedAt;
  const MiniAppRecent({
    required this.appId,
    required this.appName,
    required this.appType,
    this.iconPath,
    this.lastUrl,
    this.snapshotPath,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app_id'] = Variable<String>(appId);
    map['app_name'] = Variable<String>(appName);
    map['app_type'] = Variable<String>(appType);
    if (!nullToAbsent || iconPath != null) {
      map['icon_path'] = Variable<String>(iconPath);
    }
    if (!nullToAbsent || lastUrl != null) {
      map['last_url'] = Variable<String>(lastUrl);
    }
    if (!nullToAbsent || snapshotPath != null) {
      map['snapshot_path'] = Variable<String>(snapshotPath);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MiniAppRecentsCompanion toCompanion(bool nullToAbsent) {
    return MiniAppRecentsCompanion(
      appId: Value(appId),
      appName: Value(appName),
      appType: Value(appType),
      iconPath: iconPath == null && nullToAbsent
          ? const Value.absent()
          : Value(iconPath),
      lastUrl: lastUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUrl),
      snapshotPath: snapshotPath == null && nullToAbsent
          ? const Value.absent()
          : Value(snapshotPath),
      updatedAt: Value(updatedAt),
    );
  }

  factory MiniAppRecent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MiniAppRecent(
      appId: serializer.fromJson<String>(json['appId']),
      appName: serializer.fromJson<String>(json['appName']),
      appType: serializer.fromJson<String>(json['appType']),
      iconPath: serializer.fromJson<String?>(json['iconPath']),
      lastUrl: serializer.fromJson<String?>(json['lastUrl']),
      snapshotPath: serializer.fromJson<String?>(json['snapshotPath']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'appId': serializer.toJson<String>(appId),
      'appName': serializer.toJson<String>(appName),
      'appType': serializer.toJson<String>(appType),
      'iconPath': serializer.toJson<String?>(iconPath),
      'lastUrl': serializer.toJson<String?>(lastUrl),
      'snapshotPath': serializer.toJson<String?>(snapshotPath),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MiniAppRecent copyWith({
    String? appId,
    String? appName,
    String? appType,
    Value<String?> iconPath = const Value.absent(),
    Value<String?> lastUrl = const Value.absent(),
    Value<String?> snapshotPath = const Value.absent(),
    DateTime? updatedAt,
  }) => MiniAppRecent(
    appId: appId ?? this.appId,
    appName: appName ?? this.appName,
    appType: appType ?? this.appType,
    iconPath: iconPath.present ? iconPath.value : this.iconPath,
    lastUrl: lastUrl.present ? lastUrl.value : this.lastUrl,
    snapshotPath: snapshotPath.present ? snapshotPath.value : this.snapshotPath,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MiniAppRecent copyWithCompanion(MiniAppRecentsCompanion data) {
    return MiniAppRecent(
      appId: data.appId.present ? data.appId.value : this.appId,
      appName: data.appName.present ? data.appName.value : this.appName,
      appType: data.appType.present ? data.appType.value : this.appType,
      iconPath: data.iconPath.present ? data.iconPath.value : this.iconPath,
      lastUrl: data.lastUrl.present ? data.lastUrl.value : this.lastUrl,
      snapshotPath: data.snapshotPath.present
          ? data.snapshotPath.value
          : this.snapshotPath,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppRecent(')
          ..write('appId: $appId, ')
          ..write('appName: $appName, ')
          ..write('appType: $appType, ')
          ..write('iconPath: $iconPath, ')
          ..write('lastUrl: $lastUrl, ')
          ..write('snapshotPath: $snapshotPath, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    appId,
    appName,
    appType,
    iconPath,
    lastUrl,
    snapshotPath,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MiniAppRecent &&
          other.appId == this.appId &&
          other.appName == this.appName &&
          other.appType == this.appType &&
          other.iconPath == this.iconPath &&
          other.lastUrl == this.lastUrl &&
          other.snapshotPath == this.snapshotPath &&
          other.updatedAt == this.updatedAt);
}

class MiniAppRecentsCompanion extends UpdateCompanion<MiniAppRecent> {
  final Value<String> appId;
  final Value<String> appName;
  final Value<String> appType;
  final Value<String?> iconPath;
  final Value<String?> lastUrl;
  final Value<String?> snapshotPath;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MiniAppRecentsCompanion({
    this.appId = const Value.absent(),
    this.appName = const Value.absent(),
    this.appType = const Value.absent(),
    this.iconPath = const Value.absent(),
    this.lastUrl = const Value.absent(),
    this.snapshotPath = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MiniAppRecentsCompanion.insert({
    required String appId,
    required String appName,
    required String appType,
    this.iconPath = const Value.absent(),
    this.lastUrl = const Value.absent(),
    this.snapshotPath = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : appId = Value(appId),
       appName = Value(appName),
       appType = Value(appType),
       updatedAt = Value(updatedAt);
  static Insertable<MiniAppRecent> custom({
    Expression<String>? appId,
    Expression<String>? appName,
    Expression<String>? appType,
    Expression<String>? iconPath,
    Expression<String>? lastUrl,
    Expression<String>? snapshotPath,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (appId != null) 'app_id': appId,
      if (appName != null) 'app_name': appName,
      if (appType != null) 'app_type': appType,
      if (iconPath != null) 'icon_path': iconPath,
      if (lastUrl != null) 'last_url': lastUrl,
      if (snapshotPath != null) 'snapshot_path': snapshotPath,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MiniAppRecentsCompanion copyWith({
    Value<String>? appId,
    Value<String>? appName,
    Value<String>? appType,
    Value<String?>? iconPath,
    Value<String?>? lastUrl,
    Value<String?>? snapshotPath,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MiniAppRecentsCompanion(
      appId: appId ?? this.appId,
      appName: appName ?? this.appName,
      appType: appType ?? this.appType,
      iconPath: iconPath ?? this.iconPath,
      lastUrl: lastUrl ?? this.lastUrl,
      snapshotPath: snapshotPath ?? this.snapshotPath,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (appId.present) {
      map['app_id'] = Variable<String>(appId.value);
    }
    if (appName.present) {
      map['app_name'] = Variable<String>(appName.value);
    }
    if (appType.present) {
      map['app_type'] = Variable<String>(appType.value);
    }
    if (iconPath.present) {
      map['icon_path'] = Variable<String>(iconPath.value);
    }
    if (lastUrl.present) {
      map['last_url'] = Variable<String>(lastUrl.value);
    }
    if (snapshotPath.present) {
      map['snapshot_path'] = Variable<String>(snapshotPath.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppRecentsCompanion(')
          ..write('appId: $appId, ')
          ..write('appName: $appName, ')
          ..write('appType: $appType, ')
          ..write('iconPath: $iconPath, ')
          ..write('lastUrl: $lastUrl, ')
          ..write('snapshotPath: $snapshotPath, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MiniAppCssOverridesTable extends MiniAppCssOverrides
    with TableInfo<$MiniAppCssOverridesTable, MiniAppCssOverride> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MiniAppCssOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _appIdMeta = const VerificationMeta('appId');
  @override
  late final GeneratedColumn<String> appId = GeneratedColumn<String>(
    'app_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cssVersionMeta = const VerificationMeta(
    'cssVersion',
  );
  @override
  late final GeneratedColumn<String> cssVersion = GeneratedColumn<String>(
    'css_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cssContentMeta = const VerificationMeta(
    'cssContent',
  );
  @override
  late final GeneratedColumn<String> cssContent = GeneratedColumn<String>(
    'css_content',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  List<GeneratedColumn> get $columns => [
    appId,
    cssVersion,
    cssContent,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mini_app_css_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<MiniAppCssOverride> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('app_id')) {
      context.handle(
        _appIdMeta,
        appId.isAcceptableOrUnknown(data['app_id']!, _appIdMeta),
      );
    } else if (isInserting) {
      context.missing(_appIdMeta);
    }
    if (data.containsKey('css_version')) {
      context.handle(
        _cssVersionMeta,
        cssVersion.isAcceptableOrUnknown(data['css_version']!, _cssVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_cssVersionMeta);
    }
    if (data.containsKey('css_content')) {
      context.handle(
        _cssContentMeta,
        cssContent.isAcceptableOrUnknown(data['css_content']!, _cssContentMeta),
      );
    } else if (isInserting) {
      context.missing(_cssContentMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {appId};
  @override
  MiniAppCssOverride map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MiniAppCssOverride(
      appId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_id'],
      )!,
      cssVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}css_version'],
      )!,
      cssContent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}css_content'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MiniAppCssOverridesTable createAlias(String alias) {
    return $MiniAppCssOverridesTable(attachedDatabase, alias);
  }
}

class MiniAppCssOverride extends DataClass
    implements Insertable<MiniAppCssOverride> {
  final String appId;
  final String cssVersion;
  final String cssContent;
  final DateTime updatedAt;
  const MiniAppCssOverride({
    required this.appId,
    required this.cssVersion,
    required this.cssContent,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['app_id'] = Variable<String>(appId);
    map['css_version'] = Variable<String>(cssVersion);
    map['css_content'] = Variable<String>(cssContent);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MiniAppCssOverridesCompanion toCompanion(bool nullToAbsent) {
    return MiniAppCssOverridesCompanion(
      appId: Value(appId),
      cssVersion: Value(cssVersion),
      cssContent: Value(cssContent),
      updatedAt: Value(updatedAt),
    );
  }

  factory MiniAppCssOverride.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MiniAppCssOverride(
      appId: serializer.fromJson<String>(json['appId']),
      cssVersion: serializer.fromJson<String>(json['cssVersion']),
      cssContent: serializer.fromJson<String>(json['cssContent']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'appId': serializer.toJson<String>(appId),
      'cssVersion': serializer.toJson<String>(cssVersion),
      'cssContent': serializer.toJson<String>(cssContent),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MiniAppCssOverride copyWith({
    String? appId,
    String? cssVersion,
    String? cssContent,
    DateTime? updatedAt,
  }) => MiniAppCssOverride(
    appId: appId ?? this.appId,
    cssVersion: cssVersion ?? this.cssVersion,
    cssContent: cssContent ?? this.cssContent,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MiniAppCssOverride copyWithCompanion(MiniAppCssOverridesCompanion data) {
    return MiniAppCssOverride(
      appId: data.appId.present ? data.appId.value : this.appId,
      cssVersion: data.cssVersion.present
          ? data.cssVersion.value
          : this.cssVersion,
      cssContent: data.cssContent.present
          ? data.cssContent.value
          : this.cssContent,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppCssOverride(')
          ..write('appId: $appId, ')
          ..write('cssVersion: $cssVersion, ')
          ..write('cssContent: $cssContent, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(appId, cssVersion, cssContent, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MiniAppCssOverride &&
          other.appId == this.appId &&
          other.cssVersion == this.cssVersion &&
          other.cssContent == this.cssContent &&
          other.updatedAt == this.updatedAt);
}

class MiniAppCssOverridesCompanion extends UpdateCompanion<MiniAppCssOverride> {
  final Value<String> appId;
  final Value<String> cssVersion;
  final Value<String> cssContent;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MiniAppCssOverridesCompanion({
    this.appId = const Value.absent(),
    this.cssVersion = const Value.absent(),
    this.cssContent = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MiniAppCssOverridesCompanion.insert({
    required String appId,
    required String cssVersion,
    required String cssContent,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : appId = Value(appId),
       cssVersion = Value(cssVersion),
       cssContent = Value(cssContent),
       updatedAt = Value(updatedAt);
  static Insertable<MiniAppCssOverride> custom({
    Expression<String>? appId,
    Expression<String>? cssVersion,
    Expression<String>? cssContent,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (appId != null) 'app_id': appId,
      if (cssVersion != null) 'css_version': cssVersion,
      if (cssContent != null) 'css_content': cssContent,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MiniAppCssOverridesCompanion copyWith({
    Value<String>? appId,
    Value<String>? cssVersion,
    Value<String>? cssContent,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MiniAppCssOverridesCompanion(
      appId: appId ?? this.appId,
      cssVersion: cssVersion ?? this.cssVersion,
      cssContent: cssContent ?? this.cssContent,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (appId.present) {
      map['app_id'] = Variable<String>(appId.value);
    }
    if (cssVersion.present) {
      map['css_version'] = Variable<String>(cssVersion.value);
    }
    if (cssContent.present) {
      map['css_content'] = Variable<String>(cssContent.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MiniAppCssOverridesCompanion(')
          ..write('appId: $appId, ')
          ..write('cssVersion: $cssVersion, ')
          ..write('cssContent: $cssContent, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RegistryCacheEntriesTable extends RegistryCacheEntries
    with TableInfo<$RegistryCacheEntriesTable, RegistryCacheEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RegistryCacheEntriesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _developerMeta = const VerificationMeta(
    'developer',
  );
  @override
  late final GeneratedColumn<String> developer = GeneratedColumn<String>(
    'developer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appTypeMeta = const VerificationMeta(
    'appType',
  );
  @override
  late final GeneratedColumn<String> appType = GeneratedColumn<String>(
    'app_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('native'),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cssVersionMeta = const VerificationMeta(
    'cssVersion',
  );
  @override
  late final GeneratedColumn<String> cssVersion = GeneratedColumn<String>(
    'css_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cssUrlMeta = const VerificationMeta('cssUrl');
  @override
  late final GeneratedColumn<String> cssUrl = GeneratedColumn<String>(
    'css_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageUrlMeta = const VerificationMeta(
    'packageUrl',
  );
  @override
  late final GeneratedColumn<String> packageUrl = GeneratedColumn<String>(
    'package_url',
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageSizeBytesMeta = const VerificationMeta(
    'packageSizeBytes',
  );
  @override
  late final GeneratedColumn<int> packageSizeBytes = GeneratedColumn<int>(
    'package_size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _permissionsJsonMeta = const VerificationMeta(
    'permissionsJson',
  );
  @override
  late final GeneratedColumn<String> permissionsJson = GeneratedColumn<String>(
    'permissions_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _networkRequiredMeta = const VerificationMeta(
    'networkRequired',
  );
  @override
  late final GeneratedColumn<bool> networkRequired = GeneratedColumn<bool>(
    'network_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("network_required" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _offlineCapableMeta = const VerificationMeta(
    'offlineCapable',
  );
  @override
  late final GeneratedColumn<bool> offlineCapable = GeneratedColumn<bool>(
    'offline_capable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("offline_capable" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _licenseMeta = const VerificationMeta(
    'license',
  );
  @override
  late final GeneratedColumn<String> license = GeneratedColumn<String>(
    'license',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceRepoMeta = const VerificationMeta(
    'sourceRepo',
  );
  @override
  late final GeneratedColumn<String> sourceRepo = GeneratedColumn<String>(
    'source_repo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _screenshotsJsonMeta = const VerificationMeta(
    'screenshotsJson',
  );
  @override
  late final GeneratedColumn<String> screenshotsJson = GeneratedColumn<String>(
    'screenshots_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _isFeaturedMeta = const VerificationMeta(
    'isFeatured',
  );
  @override
  late final GeneratedColumn<bool> isFeatured = GeneratedColumn<bool>(
    'is_featured',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_featured" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    developer,
    description,
    category,
    appType,
    version,
    cssVersion,
    cssUrl,
    packageUrl,
    sha256,
    packageSizeBytes,
    permissionsJson,
    networkRequired,
    offlineCapable,
    license,
    sourceRepo,
    screenshotsJson,
    isFeatured,
    addedAt,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'registry_cache_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<RegistryCacheEntry> instance, {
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
    if (data.containsKey('developer')) {
      context.handle(
        _developerMeta,
        developer.isAcceptableOrUnknown(data['developer']!, _developerMeta),
      );
    } else if (isInserting) {
      context.missing(_developerMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('app_type')) {
      context.handle(
        _appTypeMeta,
        appType.isAcceptableOrUnknown(data['app_type']!, _appTypeMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('css_version')) {
      context.handle(
        _cssVersionMeta,
        cssVersion.isAcceptableOrUnknown(data['css_version']!, _cssVersionMeta),
      );
    }
    if (data.containsKey('css_url')) {
      context.handle(
        _cssUrlMeta,
        cssUrl.isAcceptableOrUnknown(data['css_url']!, _cssUrlMeta),
      );
    }
    if (data.containsKey('package_url')) {
      context.handle(
        _packageUrlMeta,
        packageUrl.isAcceptableOrUnknown(data['package_url']!, _packageUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_packageUrlMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('package_size_bytes')) {
      context.handle(
        _packageSizeBytesMeta,
        packageSizeBytes.isAcceptableOrUnknown(
          data['package_size_bytes']!,
          _packageSizeBytesMeta,
        ),
      );
    }
    if (data.containsKey('permissions_json')) {
      context.handle(
        _permissionsJsonMeta,
        permissionsJson.isAcceptableOrUnknown(
          data['permissions_json']!,
          _permissionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('network_required')) {
      context.handle(
        _networkRequiredMeta,
        networkRequired.isAcceptableOrUnknown(
          data['network_required']!,
          _networkRequiredMeta,
        ),
      );
    }
    if (data.containsKey('offline_capable')) {
      context.handle(
        _offlineCapableMeta,
        offlineCapable.isAcceptableOrUnknown(
          data['offline_capable']!,
          _offlineCapableMeta,
        ),
      );
    }
    if (data.containsKey('license')) {
      context.handle(
        _licenseMeta,
        license.isAcceptableOrUnknown(data['license']!, _licenseMeta),
      );
    } else if (isInserting) {
      context.missing(_licenseMeta);
    }
    if (data.containsKey('source_repo')) {
      context.handle(
        _sourceRepoMeta,
        sourceRepo.isAcceptableOrUnknown(data['source_repo']!, _sourceRepoMeta),
      );
    }
    if (data.containsKey('screenshots_json')) {
      context.handle(
        _screenshotsJsonMeta,
        screenshotsJson.isAcceptableOrUnknown(
          data['screenshots_json']!,
          _screenshotsJsonMeta,
        ),
      );
    }
    if (data.containsKey('is_featured')) {
      context.handle(
        _isFeaturedMeta,
        isFeatured.isAcceptableOrUnknown(data['is_featured']!, _isFeaturedMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RegistryCacheEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RegistryCacheEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      developer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}developer'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      appType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_type'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      cssVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}css_version'],
      ),
      cssUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}css_url'],
      ),
      packageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_url'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      packageSizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}package_size_bytes'],
      )!,
      permissionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permissions_json'],
      )!,
      networkRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}network_required'],
      )!,
      offlineCapable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}offline_capable'],
      )!,
      license: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license'],
      )!,
      sourceRepo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_repo'],
      ),
      screenshotsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}screenshots_json'],
      )!,
      isFeatured: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_featured'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $RegistryCacheEntriesTable createAlias(String alias) {
    return $RegistryCacheEntriesTable(attachedDatabase, alias);
  }
}

class RegistryCacheEntry extends DataClass
    implements Insertable<RegistryCacheEntry> {
  final String id;
  final String name;
  final String developer;
  final String description;
  final String category;
  final String appType;
  final String version;
  final String? cssVersion;
  final String? cssUrl;
  final String packageUrl;
  final String sha256;
  final int packageSizeBytes;
  final String permissionsJson;
  final bool networkRequired;
  final bool offlineCapable;
  final String license;
  final String? sourceRepo;
  final String screenshotsJson;
  final bool isFeatured;
  final DateTime addedAt;
  final DateTime cachedAt;
  const RegistryCacheEntry({
    required this.id,
    required this.name,
    required this.developer,
    required this.description,
    required this.category,
    required this.appType,
    required this.version,
    this.cssVersion,
    this.cssUrl,
    required this.packageUrl,
    required this.sha256,
    required this.packageSizeBytes,
    required this.permissionsJson,
    required this.networkRequired,
    required this.offlineCapable,
    required this.license,
    this.sourceRepo,
    required this.screenshotsJson,
    required this.isFeatured,
    required this.addedAt,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['developer'] = Variable<String>(developer);
    map['description'] = Variable<String>(description);
    map['category'] = Variable<String>(category);
    map['app_type'] = Variable<String>(appType);
    map['version'] = Variable<String>(version);
    if (!nullToAbsent || cssVersion != null) {
      map['css_version'] = Variable<String>(cssVersion);
    }
    if (!nullToAbsent || cssUrl != null) {
      map['css_url'] = Variable<String>(cssUrl);
    }
    map['package_url'] = Variable<String>(packageUrl);
    map['sha256'] = Variable<String>(sha256);
    map['package_size_bytes'] = Variable<int>(packageSizeBytes);
    map['permissions_json'] = Variable<String>(permissionsJson);
    map['network_required'] = Variable<bool>(networkRequired);
    map['offline_capable'] = Variable<bool>(offlineCapable);
    map['license'] = Variable<String>(license);
    if (!nullToAbsent || sourceRepo != null) {
      map['source_repo'] = Variable<String>(sourceRepo);
    }
    map['screenshots_json'] = Variable<String>(screenshotsJson);
    map['is_featured'] = Variable<bool>(isFeatured);
    map['added_at'] = Variable<DateTime>(addedAt);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  RegistryCacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return RegistryCacheEntriesCompanion(
      id: Value(id),
      name: Value(name),
      developer: Value(developer),
      description: Value(description),
      category: Value(category),
      appType: Value(appType),
      version: Value(version),
      cssVersion: cssVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(cssVersion),
      cssUrl: cssUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(cssUrl),
      packageUrl: Value(packageUrl),
      sha256: Value(sha256),
      packageSizeBytes: Value(packageSizeBytes),
      permissionsJson: Value(permissionsJson),
      networkRequired: Value(networkRequired),
      offlineCapable: Value(offlineCapable),
      license: Value(license),
      sourceRepo: sourceRepo == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceRepo),
      screenshotsJson: Value(screenshotsJson),
      isFeatured: Value(isFeatured),
      addedAt: Value(addedAt),
      cachedAt: Value(cachedAt),
    );
  }

  factory RegistryCacheEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RegistryCacheEntry(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      developer: serializer.fromJson<String>(json['developer']),
      description: serializer.fromJson<String>(json['description']),
      category: serializer.fromJson<String>(json['category']),
      appType: serializer.fromJson<String>(json['appType']),
      version: serializer.fromJson<String>(json['version']),
      cssVersion: serializer.fromJson<String?>(json['cssVersion']),
      cssUrl: serializer.fromJson<String?>(json['cssUrl']),
      packageUrl: serializer.fromJson<String>(json['packageUrl']),
      sha256: serializer.fromJson<String>(json['sha256']),
      packageSizeBytes: serializer.fromJson<int>(json['packageSizeBytes']),
      permissionsJson: serializer.fromJson<String>(json['permissionsJson']),
      networkRequired: serializer.fromJson<bool>(json['networkRequired']),
      offlineCapable: serializer.fromJson<bool>(json['offlineCapable']),
      license: serializer.fromJson<String>(json['license']),
      sourceRepo: serializer.fromJson<String?>(json['sourceRepo']),
      screenshotsJson: serializer.fromJson<String>(json['screenshotsJson']),
      isFeatured: serializer.fromJson<bool>(json['isFeatured']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'developer': serializer.toJson<String>(developer),
      'description': serializer.toJson<String>(description),
      'category': serializer.toJson<String>(category),
      'appType': serializer.toJson<String>(appType),
      'version': serializer.toJson<String>(version),
      'cssVersion': serializer.toJson<String?>(cssVersion),
      'cssUrl': serializer.toJson<String?>(cssUrl),
      'packageUrl': serializer.toJson<String>(packageUrl),
      'sha256': serializer.toJson<String>(sha256),
      'packageSizeBytes': serializer.toJson<int>(packageSizeBytes),
      'permissionsJson': serializer.toJson<String>(permissionsJson),
      'networkRequired': serializer.toJson<bool>(networkRequired),
      'offlineCapable': serializer.toJson<bool>(offlineCapable),
      'license': serializer.toJson<String>(license),
      'sourceRepo': serializer.toJson<String?>(sourceRepo),
      'screenshotsJson': serializer.toJson<String>(screenshotsJson),
      'isFeatured': serializer.toJson<bool>(isFeatured),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  RegistryCacheEntry copyWith({
    String? id,
    String? name,
    String? developer,
    String? description,
    String? category,
    String? appType,
    String? version,
    Value<String?> cssVersion = const Value.absent(),
    Value<String?> cssUrl = const Value.absent(),
    String? packageUrl,
    String? sha256,
    int? packageSizeBytes,
    String? permissionsJson,
    bool? networkRequired,
    bool? offlineCapable,
    String? license,
    Value<String?> sourceRepo = const Value.absent(),
    String? screenshotsJson,
    bool? isFeatured,
    DateTime? addedAt,
    DateTime? cachedAt,
  }) => RegistryCacheEntry(
    id: id ?? this.id,
    name: name ?? this.name,
    developer: developer ?? this.developer,
    description: description ?? this.description,
    category: category ?? this.category,
    appType: appType ?? this.appType,
    version: version ?? this.version,
    cssVersion: cssVersion.present ? cssVersion.value : this.cssVersion,
    cssUrl: cssUrl.present ? cssUrl.value : this.cssUrl,
    packageUrl: packageUrl ?? this.packageUrl,
    sha256: sha256 ?? this.sha256,
    packageSizeBytes: packageSizeBytes ?? this.packageSizeBytes,
    permissionsJson: permissionsJson ?? this.permissionsJson,
    networkRequired: networkRequired ?? this.networkRequired,
    offlineCapable: offlineCapable ?? this.offlineCapable,
    license: license ?? this.license,
    sourceRepo: sourceRepo.present ? sourceRepo.value : this.sourceRepo,
    screenshotsJson: screenshotsJson ?? this.screenshotsJson,
    isFeatured: isFeatured ?? this.isFeatured,
    addedAt: addedAt ?? this.addedAt,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  RegistryCacheEntry copyWithCompanion(RegistryCacheEntriesCompanion data) {
    return RegistryCacheEntry(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      developer: data.developer.present ? data.developer.value : this.developer,
      description: data.description.present
          ? data.description.value
          : this.description,
      category: data.category.present ? data.category.value : this.category,
      appType: data.appType.present ? data.appType.value : this.appType,
      version: data.version.present ? data.version.value : this.version,
      cssVersion: data.cssVersion.present
          ? data.cssVersion.value
          : this.cssVersion,
      cssUrl: data.cssUrl.present ? data.cssUrl.value : this.cssUrl,
      packageUrl: data.packageUrl.present
          ? data.packageUrl.value
          : this.packageUrl,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      packageSizeBytes: data.packageSizeBytes.present
          ? data.packageSizeBytes.value
          : this.packageSizeBytes,
      permissionsJson: data.permissionsJson.present
          ? data.permissionsJson.value
          : this.permissionsJson,
      networkRequired: data.networkRequired.present
          ? data.networkRequired.value
          : this.networkRequired,
      offlineCapable: data.offlineCapable.present
          ? data.offlineCapable.value
          : this.offlineCapable,
      license: data.license.present ? data.license.value : this.license,
      sourceRepo: data.sourceRepo.present
          ? data.sourceRepo.value
          : this.sourceRepo,
      screenshotsJson: data.screenshotsJson.present
          ? data.screenshotsJson.value
          : this.screenshotsJson,
      isFeatured: data.isFeatured.present
          ? data.isFeatured.value
          : this.isFeatured,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RegistryCacheEntry(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('developer: $developer, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('appType: $appType, ')
          ..write('version: $version, ')
          ..write('cssVersion: $cssVersion, ')
          ..write('cssUrl: $cssUrl, ')
          ..write('packageUrl: $packageUrl, ')
          ..write('sha256: $sha256, ')
          ..write('packageSizeBytes: $packageSizeBytes, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('networkRequired: $networkRequired, ')
          ..write('offlineCapable: $offlineCapable, ')
          ..write('license: $license, ')
          ..write('sourceRepo: $sourceRepo, ')
          ..write('screenshotsJson: $screenshotsJson, ')
          ..write('isFeatured: $isFeatured, ')
          ..write('addedAt: $addedAt, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    developer,
    description,
    category,
    appType,
    version,
    cssVersion,
    cssUrl,
    packageUrl,
    sha256,
    packageSizeBytes,
    permissionsJson,
    networkRequired,
    offlineCapable,
    license,
    sourceRepo,
    screenshotsJson,
    isFeatured,
    addedAt,
    cachedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RegistryCacheEntry &&
          other.id == this.id &&
          other.name == this.name &&
          other.developer == this.developer &&
          other.description == this.description &&
          other.category == this.category &&
          other.appType == this.appType &&
          other.version == this.version &&
          other.cssVersion == this.cssVersion &&
          other.cssUrl == this.cssUrl &&
          other.packageUrl == this.packageUrl &&
          other.sha256 == this.sha256 &&
          other.packageSizeBytes == this.packageSizeBytes &&
          other.permissionsJson == this.permissionsJson &&
          other.networkRequired == this.networkRequired &&
          other.offlineCapable == this.offlineCapable &&
          other.license == this.license &&
          other.sourceRepo == this.sourceRepo &&
          other.screenshotsJson == this.screenshotsJson &&
          other.isFeatured == this.isFeatured &&
          other.addedAt == this.addedAt &&
          other.cachedAt == this.cachedAt);
}

class RegistryCacheEntriesCompanion
    extends UpdateCompanion<RegistryCacheEntry> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> developer;
  final Value<String> description;
  final Value<String> category;
  final Value<String> appType;
  final Value<String> version;
  final Value<String?> cssVersion;
  final Value<String?> cssUrl;
  final Value<String> packageUrl;
  final Value<String> sha256;
  final Value<int> packageSizeBytes;
  final Value<String> permissionsJson;
  final Value<bool> networkRequired;
  final Value<bool> offlineCapable;
  final Value<String> license;
  final Value<String?> sourceRepo;
  final Value<String> screenshotsJson;
  final Value<bool> isFeatured;
  final Value<DateTime> addedAt;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const RegistryCacheEntriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.developer = const Value.absent(),
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    this.appType = const Value.absent(),
    this.version = const Value.absent(),
    this.cssVersion = const Value.absent(),
    this.cssUrl = const Value.absent(),
    this.packageUrl = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.packageSizeBytes = const Value.absent(),
    this.permissionsJson = const Value.absent(),
    this.networkRequired = const Value.absent(),
    this.offlineCapable = const Value.absent(),
    this.license = const Value.absent(),
    this.sourceRepo = const Value.absent(),
    this.screenshotsJson = const Value.absent(),
    this.isFeatured = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RegistryCacheEntriesCompanion.insert({
    required String id,
    required String name,
    required String developer,
    required String description,
    required String category,
    this.appType = const Value.absent(),
    required String version,
    this.cssVersion = const Value.absent(),
    this.cssUrl = const Value.absent(),
    required String packageUrl,
    required String sha256,
    this.packageSizeBytes = const Value.absent(),
    this.permissionsJson = const Value.absent(),
    this.networkRequired = const Value.absent(),
    this.offlineCapable = const Value.absent(),
    required String license,
    this.sourceRepo = const Value.absent(),
    this.screenshotsJson = const Value.absent(),
    this.isFeatured = const Value.absent(),
    required DateTime addedAt,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       developer = Value(developer),
       description = Value(description),
       category = Value(category),
       version = Value(version),
       packageUrl = Value(packageUrl),
       sha256 = Value(sha256),
       license = Value(license),
       addedAt = Value(addedAt),
       cachedAt = Value(cachedAt);
  static Insertable<RegistryCacheEntry> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? developer,
    Expression<String>? description,
    Expression<String>? category,
    Expression<String>? appType,
    Expression<String>? version,
    Expression<String>? cssVersion,
    Expression<String>? cssUrl,
    Expression<String>? packageUrl,
    Expression<String>? sha256,
    Expression<int>? packageSizeBytes,
    Expression<String>? permissionsJson,
    Expression<bool>? networkRequired,
    Expression<bool>? offlineCapable,
    Expression<String>? license,
    Expression<String>? sourceRepo,
    Expression<String>? screenshotsJson,
    Expression<bool>? isFeatured,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (developer != null) 'developer': developer,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (appType != null) 'app_type': appType,
      if (version != null) 'version': version,
      if (cssVersion != null) 'css_version': cssVersion,
      if (cssUrl != null) 'css_url': cssUrl,
      if (packageUrl != null) 'package_url': packageUrl,
      if (sha256 != null) 'sha256': sha256,
      if (packageSizeBytes != null) 'package_size_bytes': packageSizeBytes,
      if (permissionsJson != null) 'permissions_json': permissionsJson,
      if (networkRequired != null) 'network_required': networkRequired,
      if (offlineCapable != null) 'offline_capable': offlineCapable,
      if (license != null) 'license': license,
      if (sourceRepo != null) 'source_repo': sourceRepo,
      if (screenshotsJson != null) 'screenshots_json': screenshotsJson,
      if (isFeatured != null) 'is_featured': isFeatured,
      if (addedAt != null) 'added_at': addedAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RegistryCacheEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? developer,
    Value<String>? description,
    Value<String>? category,
    Value<String>? appType,
    Value<String>? version,
    Value<String?>? cssVersion,
    Value<String?>? cssUrl,
    Value<String>? packageUrl,
    Value<String>? sha256,
    Value<int>? packageSizeBytes,
    Value<String>? permissionsJson,
    Value<bool>? networkRequired,
    Value<bool>? offlineCapable,
    Value<String>? license,
    Value<String?>? sourceRepo,
    Value<String>? screenshotsJson,
    Value<bool>? isFeatured,
    Value<DateTime>? addedAt,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return RegistryCacheEntriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      developer: developer ?? this.developer,
      description: description ?? this.description,
      category: category ?? this.category,
      appType: appType ?? this.appType,
      version: version ?? this.version,
      cssVersion: cssVersion ?? this.cssVersion,
      cssUrl: cssUrl ?? this.cssUrl,
      packageUrl: packageUrl ?? this.packageUrl,
      sha256: sha256 ?? this.sha256,
      packageSizeBytes: packageSizeBytes ?? this.packageSizeBytes,
      permissionsJson: permissionsJson ?? this.permissionsJson,
      networkRequired: networkRequired ?? this.networkRequired,
      offlineCapable: offlineCapable ?? this.offlineCapable,
      license: license ?? this.license,
      sourceRepo: sourceRepo ?? this.sourceRepo,
      screenshotsJson: screenshotsJson ?? this.screenshotsJson,
      isFeatured: isFeatured ?? this.isFeatured,
      addedAt: addedAt ?? this.addedAt,
      cachedAt: cachedAt ?? this.cachedAt,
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
    if (developer.present) {
      map['developer'] = Variable<String>(developer.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (appType.present) {
      map['app_type'] = Variable<String>(appType.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (cssVersion.present) {
      map['css_version'] = Variable<String>(cssVersion.value);
    }
    if (cssUrl.present) {
      map['css_url'] = Variable<String>(cssUrl.value);
    }
    if (packageUrl.present) {
      map['package_url'] = Variable<String>(packageUrl.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (packageSizeBytes.present) {
      map['package_size_bytes'] = Variable<int>(packageSizeBytes.value);
    }
    if (permissionsJson.present) {
      map['permissions_json'] = Variable<String>(permissionsJson.value);
    }
    if (networkRequired.present) {
      map['network_required'] = Variable<bool>(networkRequired.value);
    }
    if (offlineCapable.present) {
      map['offline_capable'] = Variable<bool>(offlineCapable.value);
    }
    if (license.present) {
      map['license'] = Variable<String>(license.value);
    }
    if (sourceRepo.present) {
      map['source_repo'] = Variable<String>(sourceRepo.value);
    }
    if (screenshotsJson.present) {
      map['screenshots_json'] = Variable<String>(screenshotsJson.value);
    }
    if (isFeatured.present) {
      map['is_featured'] = Variable<bool>(isFeatured.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RegistryCacheEntriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('developer: $developer, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('appType: $appType, ')
          ..write('version: $version, ')
          ..write('cssVersion: $cssVersion, ')
          ..write('cssUrl: $cssUrl, ')
          ..write('packageUrl: $packageUrl, ')
          ..write('sha256: $sha256, ')
          ..write('packageSizeBytes: $packageSizeBytes, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('networkRequired: $networkRequired, ')
          ..write('offlineCapable: $offlineCapable, ')
          ..write('license: $license, ')
          ..write('sourceRepo: $sourceRepo, ')
          ..write('screenshotsJson: $screenshotsJson, ')
          ..write('isFeatured: $isFeatured, ')
          ..write('addedAt: $addedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationEntriesTable extends NotificationEntries
    with TableInfo<$NotificationEntriesTable, NotificationEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _moduleIdMeta = const VerificationMeta(
    'moduleId',
  );
  @override
  late final GeneratedColumn<String> moduleId = GeneratedColumn<String>(
    'module_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReadMeta = const VerificationMeta('isRead');
  @override
  late final GeneratedColumn<bool> isRead = GeneratedColumn<bool>(
    'is_read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_read" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _showOnLockScreenMeta = const VerificationMeta(
    'showOnLockScreen',
  );
  @override
  late final GeneratedColumn<bool> showOnLockScreen = GeneratedColumn<bool>(
    'show_on_lock_screen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_on_lock_screen" IN (0, 1))',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    moduleId,
    title,
    body,
    route,
    isRead,
    showOnLockScreen,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('module_id')) {
      context.handle(
        _moduleIdMeta,
        moduleId.isAcceptableOrUnknown(data['module_id']!, _moduleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_moduleIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('route')) {
      context.handle(
        _routeMeta,
        route.isAcceptableOrUnknown(data['route']!, _routeMeta),
      );
    }
    if (data.containsKey('is_read')) {
      context.handle(
        _isReadMeta,
        isRead.isAcceptableOrUnknown(data['is_read']!, _isReadMeta),
      );
    }
    if (data.containsKey('show_on_lock_screen')) {
      context.handle(
        _showOnLockScreenMeta,
        showOnLockScreen.isAcceptableOrUnknown(
          data['show_on_lock_screen']!,
          _showOnLockScreenMeta,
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      moduleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}module_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      route: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route'],
      ),
      isRead: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_read'],
      )!,
      showOnLockScreen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_on_lock_screen'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NotificationEntriesTable createAlias(String alias) {
    return $NotificationEntriesTable(attachedDatabase, alias);
  }
}

class NotificationEntry extends DataClass
    implements Insertable<NotificationEntry> {
  final int id;
  final String moduleId;
  final String title;
  final String body;
  final String? route;
  final bool isRead;
  final bool showOnLockScreen;
  final DateTime createdAt;
  const NotificationEntry({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.body,
    this.route,
    required this.isRead,
    required this.showOnLockScreen,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['module_id'] = Variable<String>(moduleId);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || route != null) {
      map['route'] = Variable<String>(route);
    }
    map['is_read'] = Variable<bool>(isRead);
    map['show_on_lock_screen'] = Variable<bool>(showOnLockScreen);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  NotificationEntriesCompanion toCompanion(bool nullToAbsent) {
    return NotificationEntriesCompanion(
      id: Value(id),
      moduleId: Value(moduleId),
      title: Value(title),
      body: Value(body),
      route: route == null && nullToAbsent
          ? const Value.absent()
          : Value(route),
      isRead: Value(isRead),
      showOnLockScreen: Value(showOnLockScreen),
      createdAt: Value(createdAt),
    );
  }

  factory NotificationEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationEntry(
      id: serializer.fromJson<int>(json['id']),
      moduleId: serializer.fromJson<String>(json['moduleId']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      route: serializer.fromJson<String?>(json['route']),
      isRead: serializer.fromJson<bool>(json['isRead']),
      showOnLockScreen: serializer.fromJson<bool>(json['showOnLockScreen']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'moduleId': serializer.toJson<String>(moduleId),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'route': serializer.toJson<String?>(route),
      'isRead': serializer.toJson<bool>(isRead),
      'showOnLockScreen': serializer.toJson<bool>(showOnLockScreen),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  NotificationEntry copyWith({
    int? id,
    String? moduleId,
    String? title,
    String? body,
    Value<String?> route = const Value.absent(),
    bool? isRead,
    bool? showOnLockScreen,
    DateTime? createdAt,
  }) => NotificationEntry(
    id: id ?? this.id,
    moduleId: moduleId ?? this.moduleId,
    title: title ?? this.title,
    body: body ?? this.body,
    route: route.present ? route.value : this.route,
    isRead: isRead ?? this.isRead,
    showOnLockScreen: showOnLockScreen ?? this.showOnLockScreen,
    createdAt: createdAt ?? this.createdAt,
  );
  NotificationEntry copyWithCompanion(NotificationEntriesCompanion data) {
    return NotificationEntry(
      id: data.id.present ? data.id.value : this.id,
      moduleId: data.moduleId.present ? data.moduleId.value : this.moduleId,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      route: data.route.present ? data.route.value : this.route,
      isRead: data.isRead.present ? data.isRead.value : this.isRead,
      showOnLockScreen: data.showOnLockScreen.present
          ? data.showOnLockScreen.value
          : this.showOnLockScreen,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationEntry(')
          ..write('id: $id, ')
          ..write('moduleId: $moduleId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('route: $route, ')
          ..write('isRead: $isRead, ')
          ..write('showOnLockScreen: $showOnLockScreen, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    moduleId,
    title,
    body,
    route,
    isRead,
    showOnLockScreen,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationEntry &&
          other.id == this.id &&
          other.moduleId == this.moduleId &&
          other.title == this.title &&
          other.body == this.body &&
          other.route == this.route &&
          other.isRead == this.isRead &&
          other.showOnLockScreen == this.showOnLockScreen &&
          other.createdAt == this.createdAt);
}

class NotificationEntriesCompanion extends UpdateCompanion<NotificationEntry> {
  final Value<int> id;
  final Value<String> moduleId;
  final Value<String> title;
  final Value<String> body;
  final Value<String?> route;
  final Value<bool> isRead;
  final Value<bool> showOnLockScreen;
  final Value<DateTime> createdAt;
  const NotificationEntriesCompanion({
    this.id = const Value.absent(),
    this.moduleId = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.route = const Value.absent(),
    this.isRead = const Value.absent(),
    this.showOnLockScreen = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  NotificationEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String moduleId,
    required String title,
    required String body,
    this.route = const Value.absent(),
    this.isRead = const Value.absent(),
    this.showOnLockScreen = const Value.absent(),
    required DateTime createdAt,
  }) : moduleId = Value(moduleId),
       title = Value(title),
       body = Value(body),
       createdAt = Value(createdAt);
  static Insertable<NotificationEntry> custom({
    Expression<int>? id,
    Expression<String>? moduleId,
    Expression<String>? title,
    Expression<String>? body,
    Expression<String>? route,
    Expression<bool>? isRead,
    Expression<bool>? showOnLockScreen,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (moduleId != null) 'module_id': moduleId,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (route != null) 'route': route,
      if (isRead != null) 'is_read': isRead,
      if (showOnLockScreen != null) 'show_on_lock_screen': showOnLockScreen,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  NotificationEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? moduleId,
    Value<String>? title,
    Value<String>? body,
    Value<String?>? route,
    Value<bool>? isRead,
    Value<bool>? showOnLockScreen,
    Value<DateTime>? createdAt,
  }) {
    return NotificationEntriesCompanion(
      id: id ?? this.id,
      moduleId: moduleId ?? this.moduleId,
      title: title ?? this.title,
      body: body ?? this.body,
      route: route ?? this.route,
      isRead: isRead ?? this.isRead,
      showOnLockScreen: showOnLockScreen ?? this.showOnLockScreen,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (moduleId.present) {
      map['module_id'] = Variable<String>(moduleId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (isRead.present) {
      map['is_read'] = Variable<bool>(isRead.value);
    }
    if (showOnLockScreen.present) {
      map['show_on_lock_screen'] = Variable<bool>(showOnLockScreen.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationEntriesCompanion(')
          ..write('id: $id, ')
          ..write('moduleId: $moduleId, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('route: $route, ')
          ..write('isRead: $isRead, ')
          ..write('showOnLockScreen: $showOnLockScreen, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $NoteEntriesTable extends NoteEntries
    with TableInfo<$NoteEntriesTable, NoteEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NoteEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagsMeta = const VerificationMeta('tags');
  @override
  late final GeneratedColumn<String> tags = GeneratedColumn<String>(
    'tags',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    content,
    tags,
    isPinned,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'note_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<NoteEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('tags')) {
      context.handle(
        _tagsMeta,
        tags.isAcceptableOrUnknown(data['tags']!, _tagsMeta),
      );
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NoteEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NoteEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      tags: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $NoteEntriesTable createAlias(String alias) {
    return $NoteEntriesTable(attachedDatabase, alias);
  }
}

class NoteEntry extends DataClass implements Insertable<NoteEntry> {
  final int id;
  final String title;
  final String content;
  final String tags;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;
  const NoteEntry({
    required this.id,
    required this.title,
    required this.content,
    required this.tags,
    required this.isPinned,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['content'] = Variable<String>(content);
    map['tags'] = Variable<String>(tags);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  NoteEntriesCompanion toCompanion(bool nullToAbsent) {
    return NoteEntriesCompanion(
      id: Value(id),
      title: Value(title),
      content: Value(content),
      tags: Value(tags),
      isPinned: Value(isPinned),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory NoteEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NoteEntry(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      content: serializer.fromJson<String>(json['content']),
      tags: serializer.fromJson<String>(json['tags']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'content': serializer.toJson<String>(content),
      'tags': serializer.toJson<String>(tags),
      'isPinned': serializer.toJson<bool>(isPinned),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  NoteEntry copyWith({
    int? id,
    String? title,
    String? content,
    String? tags,
    bool? isPinned,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => NoteEntry(
    id: id ?? this.id,
    title: title ?? this.title,
    content: content ?? this.content,
    tags: tags ?? this.tags,
    isPinned: isPinned ?? this.isPinned,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  NoteEntry copyWithCompanion(NoteEntriesCompanion data) {
    return NoteEntry(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      content: data.content.present ? data.content.value : this.content,
      tags: data.tags.present ? data.tags.value : this.tags,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NoteEntry(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('tags: $tags, ')
          ..write('isPinned: $isPinned, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, title, content, tags, isPinned, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NoteEntry &&
          other.id == this.id &&
          other.title == this.title &&
          other.content == this.content &&
          other.tags == this.tags &&
          other.isPinned == this.isPinned &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class NoteEntriesCompanion extends UpdateCompanion<NoteEntry> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> content;
  final Value<String> tags;
  final Value<bool> isPinned;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const NoteEntriesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.content = const Value.absent(),
    this.tags = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  NoteEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String content,
    this.tags = const Value.absent(),
    this.isPinned = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : title = Value(title),
       content = Value(content),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NoteEntry> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? content,
    Expression<String>? tags,
    Expression<bool>? isPinned,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (content != null) 'content': content,
      if (tags != null) 'tags': tags,
      if (isPinned != null) 'is_pinned': isPinned,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  NoteEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? content,
    Value<String>? tags,
    Value<bool>? isPinned,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return NoteEntriesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      tags: tags ?? this.tags,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (tags.present) {
      map['tags'] = Variable<String>(tags.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NoteEntriesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('content: $content, ')
          ..write('tags: $tags, ')
          ..write('isPinned: $isPinned, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $CalendarEventsTable extends CalendarEvents
    with TableInfo<$CalendarEventsTable, CalendarEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<DateTime> startTime = GeneratedColumn<DateTime>(
    'start_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  @override
  late final GeneratedColumn<DateTime> endTime = GeneratedColumn<DateTime>(
    'end_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reminderMinutesMeta = const VerificationMeta(
    'reminderMinutes',
  );
  @override
  late final GeneratedColumn<int> reminderMinutes = GeneratedColumn<int>(
    'reminder_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceRuleMeta = const VerificationMeta(
    'recurrenceRule',
  );
  @override
  late final GeneratedColumn<String> recurrenceRule = GeneratedColumn<String>(
    'recurrence_rule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('general'),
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
    title,
    description,
    startTime,
    endTime,
    reminderMinutes,
    recurrenceRule,
    category,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendar_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalendarEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_startTimeMeta);
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_endTimeMeta);
    }
    if (data.containsKey('reminder_minutes')) {
      context.handle(
        _reminderMinutesMeta,
        reminderMinutes.isAcceptableOrUnknown(
          data['reminder_minutes']!,
          _reminderMinutesMeta,
        ),
      );
    }
    if (data.containsKey('recurrence_rule')) {
      context.handle(
        _recurrenceRuleMeta,
        recurrenceRule.isAcceptableOrUnknown(
          data['recurrence_rule']!,
          _recurrenceRuleMeta,
        ),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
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
  CalendarEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalendarEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_time'],
      )!,
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_time'],
      )!,
      reminderMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_minutes'],
      ),
      recurrenceRule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recurrence_rule'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CalendarEventsTable createAlias(String alias) {
    return $CalendarEventsTable(attachedDatabase, alias);
  }
}

class CalendarEvent extends DataClass implements Insertable<CalendarEvent> {
  final int id;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final int? reminderMinutes;
  final String recurrenceRule;
  final String category;
  final DateTime createdAt;
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.startTime,
    required this.endTime,
    this.reminderMinutes,
    required this.recurrenceRule,
    required this.category,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['start_time'] = Variable<DateTime>(startTime);
    map['end_time'] = Variable<DateTime>(endTime);
    if (!nullToAbsent || reminderMinutes != null) {
      map['reminder_minutes'] = Variable<int>(reminderMinutes);
    }
    map['recurrence_rule'] = Variable<String>(recurrenceRule);
    map['category'] = Variable<String>(category);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CalendarEventsCompanion toCompanion(bool nullToAbsent) {
    return CalendarEventsCompanion(
      id: Value(id),
      title: Value(title),
      description: Value(description),
      startTime: Value(startTime),
      endTime: Value(endTime),
      reminderMinutes: reminderMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderMinutes),
      recurrenceRule: Value(recurrenceRule),
      category: Value(category),
      createdAt: Value(createdAt),
    );
  }

  factory CalendarEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalendarEvent(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      startTime: serializer.fromJson<DateTime>(json['startTime']),
      endTime: serializer.fromJson<DateTime>(json['endTime']),
      reminderMinutes: serializer.fromJson<int?>(json['reminderMinutes']),
      recurrenceRule: serializer.fromJson<String>(json['recurrenceRule']),
      category: serializer.fromJson<String>(json['category']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'startTime': serializer.toJson<DateTime>(startTime),
      'endTime': serializer.toJson<DateTime>(endTime),
      'reminderMinutes': serializer.toJson<int?>(reminderMinutes),
      'recurrenceRule': serializer.toJson<String>(recurrenceRule),
      'category': serializer.toJson<String>(category),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CalendarEvent copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    Value<int?> reminderMinutes = const Value.absent(),
    String? recurrenceRule,
    String? category,
    DateTime? createdAt,
  }) => CalendarEvent(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    startTime: startTime ?? this.startTime,
    endTime: endTime ?? this.endTime,
    reminderMinutes: reminderMinutes.present
        ? reminderMinutes.value
        : this.reminderMinutes,
    recurrenceRule: recurrenceRule ?? this.recurrenceRule,
    category: category ?? this.category,
    createdAt: createdAt ?? this.createdAt,
  );
  CalendarEvent copyWithCompanion(CalendarEventsCompanion data) {
    return CalendarEvent(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      reminderMinutes: data.reminderMinutes.present
          ? data.reminderMinutes.value
          : this.reminderMinutes,
      recurrenceRule: data.recurrenceRule.present
          ? data.recurrenceRule.value
          : this.recurrenceRule,
      category: data.category.present ? data.category.value : this.category,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalendarEvent(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('reminderMinutes: $reminderMinutes, ')
          ..write('recurrenceRule: $recurrenceRule, ')
          ..write('category: $category, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    description,
    startTime,
    endTime,
    reminderMinutes,
    recurrenceRule,
    category,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalendarEvent &&
          other.id == this.id &&
          other.title == this.title &&
          other.description == this.description &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.reminderMinutes == this.reminderMinutes &&
          other.recurrenceRule == this.recurrenceRule &&
          other.category == this.category &&
          other.createdAt == this.createdAt);
}

class CalendarEventsCompanion extends UpdateCompanion<CalendarEvent> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> description;
  final Value<DateTime> startTime;
  final Value<DateTime> endTime;
  final Value<int?> reminderMinutes;
  final Value<String> recurrenceRule;
  final Value<String> category;
  final Value<DateTime> createdAt;
  const CalendarEventsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.reminderMinutes = const Value.absent(),
    this.recurrenceRule = const Value.absent(),
    this.category = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CalendarEventsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.description = const Value.absent(),
    required DateTime startTime,
    required DateTime endTime,
    this.reminderMinutes = const Value.absent(),
    this.recurrenceRule = const Value.absent(),
    this.category = const Value.absent(),
    required DateTime createdAt,
  }) : title = Value(title),
       startTime = Value(startTime),
       endTime = Value(endTime),
       createdAt = Value(createdAt);
  static Insertable<CalendarEvent> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? description,
    Expression<DateTime>? startTime,
    Expression<DateTime>? endTime,
    Expression<int>? reminderMinutes,
    Expression<String>? recurrenceRule,
    Expression<String>? category,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (reminderMinutes != null) 'reminder_minutes': reminderMinutes,
      if (recurrenceRule != null) 'recurrence_rule': recurrenceRule,
      if (category != null) 'category': category,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CalendarEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? description,
    Value<DateTime>? startTime,
    Value<DateTime>? endTime,
    Value<int?>? reminderMinutes,
    Value<String>? recurrenceRule,
    Value<String>? category,
    Value<DateTime>? createdAt,
  }) {
    return CalendarEventsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      recurrenceRule: recurrenceRule ?? this.recurrenceRule,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<DateTime>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<DateTime>(endTime.value);
    }
    if (reminderMinutes.present) {
      map['reminder_minutes'] = Variable<int>(reminderMinutes.value);
    }
    if (recurrenceRule.present) {
      map['recurrence_rule'] = Variable<String>(recurrenceRule.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarEventsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('reminderMinutes: $reminderMinutes, ')
          ..write('recurrenceRule: $recurrenceRule, ')
          ..write('category: $category, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CalendarHistoryTable extends CalendarHistory
    with TableInfo<$CalendarHistoryTable, CalendarHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
  static const VerificationMeta _targetDateMeta = const VerificationMeta(
    'targetDate',
  );
  @override
  late final GeneratedColumn<DateTime> targetDate = GeneratedColumn<DateTime>(
    'target_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _viewedAtMeta = const VerificationMeta(
    'viewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> viewedAt = GeneratedColumn<DateTime>(
    'viewed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    eventId,
    title,
    targetDate,
    viewedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendar_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalendarHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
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
    if (data.containsKey('target_date')) {
      context.handle(
        _targetDateMeta,
        targetDate.isAcceptableOrUnknown(data['target_date']!, _targetDateMeta),
      );
    } else if (isInserting) {
      context.missing(_targetDateMeta);
    }
    if (data.containsKey('viewed_at')) {
      context.handle(
        _viewedAtMeta,
        viewedAt.isAcceptableOrUnknown(data['viewed_at']!, _viewedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_viewedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CalendarHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalendarHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      targetDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}target_date'],
      )!,
      viewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}viewed_at'],
      )!,
    );
  }

  @override
  $CalendarHistoryTable createAlias(String alias) {
    return $CalendarHistoryTable(attachedDatabase, alias);
  }
}

class CalendarHistoryData extends DataClass
    implements Insertable<CalendarHistoryData> {
  final int id;
  final String kind;
  final int? eventId;
  final String title;
  final DateTime targetDate;
  final DateTime viewedAt;
  const CalendarHistoryData({
    required this.id,
    required this.kind,
    this.eventId,
    required this.title,
    required this.targetDate,
    required this.viewedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || eventId != null) {
      map['event_id'] = Variable<int>(eventId);
    }
    map['title'] = Variable<String>(title);
    map['target_date'] = Variable<DateTime>(targetDate);
    map['viewed_at'] = Variable<DateTime>(viewedAt);
    return map;
  }

  CalendarHistoryCompanion toCompanion(bool nullToAbsent) {
    return CalendarHistoryCompanion(
      id: Value(id),
      kind: Value(kind),
      eventId: eventId == null && nullToAbsent
          ? const Value.absent()
          : Value(eventId),
      title: Value(title),
      targetDate: Value(targetDate),
      viewedAt: Value(viewedAt),
    );
  }

  factory CalendarHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalendarHistoryData(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      eventId: serializer.fromJson<int?>(json['eventId']),
      title: serializer.fromJson<String>(json['title']),
      targetDate: serializer.fromJson<DateTime>(json['targetDate']),
      viewedAt: serializer.fromJson<DateTime>(json['viewedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'eventId': serializer.toJson<int?>(eventId),
      'title': serializer.toJson<String>(title),
      'targetDate': serializer.toJson<DateTime>(targetDate),
      'viewedAt': serializer.toJson<DateTime>(viewedAt),
    };
  }

  CalendarHistoryData copyWith({
    int? id,
    String? kind,
    Value<int?> eventId = const Value.absent(),
    String? title,
    DateTime? targetDate,
    DateTime? viewedAt,
  }) => CalendarHistoryData(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    eventId: eventId.present ? eventId.value : this.eventId,
    title: title ?? this.title,
    targetDate: targetDate ?? this.targetDate,
    viewedAt: viewedAt ?? this.viewedAt,
  );
  CalendarHistoryData copyWithCompanion(CalendarHistoryCompanion data) {
    return CalendarHistoryData(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      title: data.title.present ? data.title.value : this.title,
      targetDate: data.targetDate.present
          ? data.targetDate.value
          : this.targetDate,
      viewedAt: data.viewedAt.present ? data.viewedAt.value : this.viewedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalendarHistoryData(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('eventId: $eventId, ')
          ..write('title: $title, ')
          ..write('targetDate: $targetDate, ')
          ..write('viewedAt: $viewedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kind, eventId, title, targetDate, viewedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalendarHistoryData &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.eventId == this.eventId &&
          other.title == this.title &&
          other.targetDate == this.targetDate &&
          other.viewedAt == this.viewedAt);
}

class CalendarHistoryCompanion extends UpdateCompanion<CalendarHistoryData> {
  final Value<int> id;
  final Value<String> kind;
  final Value<int?> eventId;
  final Value<String> title;
  final Value<DateTime> targetDate;
  final Value<DateTime> viewedAt;
  const CalendarHistoryCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.eventId = const Value.absent(),
    this.title = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.viewedAt = const Value.absent(),
  });
  CalendarHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    this.eventId = const Value.absent(),
    required String title,
    required DateTime targetDate,
    required DateTime viewedAt,
  }) : kind = Value(kind),
       title = Value(title),
       targetDate = Value(targetDate),
       viewedAt = Value(viewedAt);
  static Insertable<CalendarHistoryData> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<int>? eventId,
    Expression<String>? title,
    Expression<DateTime>? targetDate,
    Expression<DateTime>? viewedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (eventId != null) 'event_id': eventId,
      if (title != null) 'title': title,
      if (targetDate != null) 'target_date': targetDate,
      if (viewedAt != null) 'viewed_at': viewedAt,
    });
  }

  CalendarHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<int?>? eventId,
    Value<String>? title,
    Value<DateTime>? targetDate,
    Value<DateTime>? viewedAt,
  }) {
    return CalendarHistoryCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      eventId: eventId ?? this.eventId,
      title: title ?? this.title,
      targetDate: targetDate ?? this.targetDate,
      viewedAt: viewedAt ?? this.viewedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<DateTime>(targetDate.value);
    }
    if (viewedAt.present) {
      map['viewed_at'] = Variable<DateTime>(viewedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarHistoryCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('eventId: $eventId, ')
          ..write('title: $title, ')
          ..write('targetDate: $targetDate, ')
          ..write('viewedAt: $viewedAt')
          ..write(')'))
        .toString();
  }
}

class $CalendarBookmarksTable extends CalendarBookmarks
    with TableInfo<$CalendarBookmarksTable, CalendarBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalendarBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<int> eventId = GeneratedColumn<int>(
    'event_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _targetDateMeta = const VerificationMeta(
    'targetDate',
  );
  @override
  late final GeneratedColumn<DateTime> targetDate = GeneratedColumn<DateTime>(
    'target_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    eventId,
    label,
    note,
    targetDate,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calendar_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalendarBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('target_date')) {
      context.handle(
        _targetDateMeta,
        targetDate.isAcceptableOrUnknown(data['target_date']!, _targetDateMeta),
      );
    } else if (isInserting) {
      context.missing(_targetDateMeta);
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
  CalendarBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalendarBookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}event_id'],
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      targetDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}target_date'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CalendarBookmarksTable createAlias(String alias) {
    return $CalendarBookmarksTable(attachedDatabase, alias);
  }
}

class CalendarBookmark extends DataClass
    implements Insertable<CalendarBookmark> {
  final int id;
  final String kind;
  final int? eventId;
  final String label;
  final String note;
  final DateTime targetDate;
  final DateTime createdAt;
  const CalendarBookmark({
    required this.id,
    required this.kind,
    this.eventId,
    required this.label,
    required this.note,
    required this.targetDate,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || eventId != null) {
      map['event_id'] = Variable<int>(eventId);
    }
    map['label'] = Variable<String>(label);
    map['note'] = Variable<String>(note);
    map['target_date'] = Variable<DateTime>(targetDate);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CalendarBookmarksCompanion toCompanion(bool nullToAbsent) {
    return CalendarBookmarksCompanion(
      id: Value(id),
      kind: Value(kind),
      eventId: eventId == null && nullToAbsent
          ? const Value.absent()
          : Value(eventId),
      label: Value(label),
      note: Value(note),
      targetDate: Value(targetDate),
      createdAt: Value(createdAt),
    );
  }

  factory CalendarBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalendarBookmark(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      eventId: serializer.fromJson<int?>(json['eventId']),
      label: serializer.fromJson<String>(json['label']),
      note: serializer.fromJson<String>(json['note']),
      targetDate: serializer.fromJson<DateTime>(json['targetDate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'eventId': serializer.toJson<int?>(eventId),
      'label': serializer.toJson<String>(label),
      'note': serializer.toJson<String>(note),
      'targetDate': serializer.toJson<DateTime>(targetDate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CalendarBookmark copyWith({
    int? id,
    String? kind,
    Value<int?> eventId = const Value.absent(),
    String? label,
    String? note,
    DateTime? targetDate,
    DateTime? createdAt,
  }) => CalendarBookmark(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    eventId: eventId.present ? eventId.value : this.eventId,
    label: label ?? this.label,
    note: note ?? this.note,
    targetDate: targetDate ?? this.targetDate,
    createdAt: createdAt ?? this.createdAt,
  );
  CalendarBookmark copyWithCompanion(CalendarBookmarksCompanion data) {
    return CalendarBookmark(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      label: data.label.present ? data.label.value : this.label,
      note: data.note.present ? data.note.value : this.note,
      targetDate: data.targetDate.present
          ? data.targetDate.value
          : this.targetDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalendarBookmark(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('eventId: $eventId, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('targetDate: $targetDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kind, eventId, label, note, targetDate, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalendarBookmark &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.eventId == this.eventId &&
          other.label == this.label &&
          other.note == this.note &&
          other.targetDate == this.targetDate &&
          other.createdAt == this.createdAt);
}

class CalendarBookmarksCompanion extends UpdateCompanion<CalendarBookmark> {
  final Value<int> id;
  final Value<String> kind;
  final Value<int?> eventId;
  final Value<String> label;
  final Value<String> note;
  final Value<DateTime> targetDate;
  final Value<DateTime> createdAt;
  const CalendarBookmarksCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.eventId = const Value.absent(),
    this.label = const Value.absent(),
    this.note = const Value.absent(),
    this.targetDate = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CalendarBookmarksCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    this.eventId = const Value.absent(),
    required String label,
    this.note = const Value.absent(),
    required DateTime targetDate,
    required DateTime createdAt,
  }) : kind = Value(kind),
       label = Value(label),
       targetDate = Value(targetDate),
       createdAt = Value(createdAt);
  static Insertable<CalendarBookmark> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<int>? eventId,
    Expression<String>? label,
    Expression<String>? note,
    Expression<DateTime>? targetDate,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (eventId != null) 'event_id': eventId,
      if (label != null) 'label': label,
      if (note != null) 'note': note,
      if (targetDate != null) 'target_date': targetDate,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CalendarBookmarksCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<int?>? eventId,
    Value<String>? label,
    Value<String>? note,
    Value<DateTime>? targetDate,
    Value<DateTime>? createdAt,
  }) {
    return CalendarBookmarksCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      eventId: eventId ?? this.eventId,
      label: label ?? this.label,
      note: note ?? this.note,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<int>(eventId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (targetDate.present) {
      map['target_date'] = Variable<DateTime>(targetDate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalendarBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('eventId: $eventId, ')
          ..write('label: $label, ')
          ..write('note: $note, ')
          ..write('targetDate: $targetDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ExpenseEntriesTable extends ExpenseEntries
    with TableInfo<$ExpenseEntriesTable, ExpenseEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpenseEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('USD'),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isIncomeMeta = const VerificationMeta(
    'isIncome',
  );
  @override
  late final GeneratedColumn<bool> isIncome = GeneratedColumn<bool>(
    'is_income',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_income" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    amount,
    currency,
    category,
    isIncome,
    note,
    occurredAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expense_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExpenseEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('is_income')) {
      context.handle(
        _isIncomeMeta,
        isIncome.isAcceptableOrUnknown(data['is_income']!, _isIncomeMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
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
  ExpenseEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExpenseEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      isIncome: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_income'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ExpenseEntriesTable createAlias(String alias) {
    return $ExpenseEntriesTable(attachedDatabase, alias);
  }
}

class ExpenseEntry extends DataClass implements Insertable<ExpenseEntry> {
  final int id;
  final String title;
  final double amount;
  final String currency;
  final String category;
  final bool isIncome;
  final String note;
  final DateTime occurredAt;
  final DateTime createdAt;
  const ExpenseEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.category,
    required this.isIncome,
    required this.note,
    required this.occurredAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['amount'] = Variable<double>(amount);
    map['currency'] = Variable<String>(currency);
    map['category'] = Variable<String>(category);
    map['is_income'] = Variable<bool>(isIncome);
    map['note'] = Variable<String>(note);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ExpenseEntriesCompanion toCompanion(bool nullToAbsent) {
    return ExpenseEntriesCompanion(
      id: Value(id),
      title: Value(title),
      amount: Value(amount),
      currency: Value(currency),
      category: Value(category),
      isIncome: Value(isIncome),
      note: Value(note),
      occurredAt: Value(occurredAt),
      createdAt: Value(createdAt),
    );
  }

  factory ExpenseEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExpenseEntry(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      amount: serializer.fromJson<double>(json['amount']),
      currency: serializer.fromJson<String>(json['currency']),
      category: serializer.fromJson<String>(json['category']),
      isIncome: serializer.fromJson<bool>(json['isIncome']),
      note: serializer.fromJson<String>(json['note']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'amount': serializer.toJson<double>(amount),
      'currency': serializer.toJson<String>(currency),
      'category': serializer.toJson<String>(category),
      'isIncome': serializer.toJson<bool>(isIncome),
      'note': serializer.toJson<String>(note),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ExpenseEntry copyWith({
    int? id,
    String? title,
    double? amount,
    String? currency,
    String? category,
    bool? isIncome,
    String? note,
    DateTime? occurredAt,
    DateTime? createdAt,
  }) => ExpenseEntry(
    id: id ?? this.id,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    currency: currency ?? this.currency,
    category: category ?? this.category,
    isIncome: isIncome ?? this.isIncome,
    note: note ?? this.note,
    occurredAt: occurredAt ?? this.occurredAt,
    createdAt: createdAt ?? this.createdAt,
  );
  ExpenseEntry copyWithCompanion(ExpenseEntriesCompanion data) {
    return ExpenseEntry(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      amount: data.amount.present ? data.amount.value : this.amount,
      currency: data.currency.present ? data.currency.value : this.currency,
      category: data.category.present ? data.category.value : this.category,
      isIncome: data.isIncome.present ? data.isIncome.value : this.isIncome,
      note: data.note.present ? data.note.value : this.note,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseEntry(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('category: $category, ')
          ..write('isIncome: $isIncome, ')
          ..write('note: $note, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    amount,
    currency,
    category,
    isIncome,
    note,
    occurredAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExpenseEntry &&
          other.id == this.id &&
          other.title == this.title &&
          other.amount == this.amount &&
          other.currency == this.currency &&
          other.category == this.category &&
          other.isIncome == this.isIncome &&
          other.note == this.note &&
          other.occurredAt == this.occurredAt &&
          other.createdAt == this.createdAt);
}

class ExpenseEntriesCompanion extends UpdateCompanion<ExpenseEntry> {
  final Value<int> id;
  final Value<String> title;
  final Value<double> amount;
  final Value<String> currency;
  final Value<String> category;
  final Value<bool> isIncome;
  final Value<String> note;
  final Value<DateTime> occurredAt;
  final Value<DateTime> createdAt;
  const ExpenseEntriesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.amount = const Value.absent(),
    this.currency = const Value.absent(),
    this.category = const Value.absent(),
    this.isIncome = const Value.absent(),
    this.note = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ExpenseEntriesCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required double amount,
    this.currency = const Value.absent(),
    required String category,
    this.isIncome = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime occurredAt,
    required DateTime createdAt,
  }) : title = Value(title),
       amount = Value(amount),
       category = Value(category),
       occurredAt = Value(occurredAt),
       createdAt = Value(createdAt);
  static Insertable<ExpenseEntry> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<double>? amount,
    Expression<String>? currency,
    Expression<String>? category,
    Expression<bool>? isIncome,
    Expression<String>? note,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (amount != null) 'amount': amount,
      if (currency != null) 'currency': currency,
      if (category != null) 'category': category,
      if (isIncome != null) 'is_income': isIncome,
      if (note != null) 'note': note,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ExpenseEntriesCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<double>? amount,
    Value<String>? currency,
    Value<String>? category,
    Value<bool>? isIncome,
    Value<String>? note,
    Value<DateTime>? occurredAt,
    Value<DateTime>? createdAt,
  }) {
    return ExpenseEntriesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      category: category ?? this.category,
      isIncome: isIncome ?? this.isIncome,
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (isIncome.present) {
      map['is_income'] = Variable<bool>(isIncome.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseEntriesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('amount: $amount, ')
          ..write('currency: $currency, ')
          ..write('category: $category, ')
          ..write('isIncome: $isIncome, ')
          ..write('note: $note, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BrowserBookmarksTable extends BrowserBookmarks
    with TableInfo<$BrowserBookmarksTable, BrowserBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BrowserBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _folderMeta = const VerificationMeta('folder');
  @override
  late final GeneratedColumn<String> folder = GeneratedColumn<String>(
    'folder',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('General'),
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
  List<GeneratedColumn> get $columns => [id, title, url, folder, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'browser_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<BrowserBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('folder')) {
      context.handle(
        _folderMeta,
        folder.isAcceptableOrUnknown(data['folder']!, _folderMeta),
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
  BrowserBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BrowserBookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      folder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BrowserBookmarksTable createAlias(String alias) {
    return $BrowserBookmarksTable(attachedDatabase, alias);
  }
}

class BrowserBookmark extends DataClass implements Insertable<BrowserBookmark> {
  final int id;
  final String title;
  final String url;
  final String folder;
  final DateTime createdAt;
  const BrowserBookmark({
    required this.id,
    required this.title,
    required this.url,
    required this.folder,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['url'] = Variable<String>(url);
    map['folder'] = Variable<String>(folder);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BrowserBookmarksCompanion toCompanion(bool nullToAbsent) {
    return BrowserBookmarksCompanion(
      id: Value(id),
      title: Value(title),
      url: Value(url),
      folder: Value(folder),
      createdAt: Value(createdAt),
    );
  }

  factory BrowserBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BrowserBookmark(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String>(json['url']),
      folder: serializer.fromJson<String>(json['folder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String>(url),
      'folder': serializer.toJson<String>(folder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BrowserBookmark copyWith({
    int? id,
    String? title,
    String? url,
    String? folder,
    DateTime? createdAt,
  }) => BrowserBookmark(
    id: id ?? this.id,
    title: title ?? this.title,
    url: url ?? this.url,
    folder: folder ?? this.folder,
    createdAt: createdAt ?? this.createdAt,
  );
  BrowserBookmark copyWithCompanion(BrowserBookmarksCompanion data) {
    return BrowserBookmark(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      folder: data.folder.present ? data.folder.value : this.folder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BrowserBookmark(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('folder: $folder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, url, folder, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BrowserBookmark &&
          other.id == this.id &&
          other.title == this.title &&
          other.url == this.url &&
          other.folder == this.folder &&
          other.createdAt == this.createdAt);
}

class BrowserBookmarksCompanion extends UpdateCompanion<BrowserBookmark> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> url;
  final Value<String> folder;
  final Value<DateTime> createdAt;
  const BrowserBookmarksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.folder = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BrowserBookmarksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String url,
    this.folder = const Value.absent(),
    required DateTime createdAt,
  }) : title = Value(title),
       url = Value(url),
       createdAt = Value(createdAt);
  static Insertable<BrowserBookmark> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? url,
    Expression<String>? folder,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (folder != null) 'folder': folder,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BrowserBookmarksCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? url,
    Value<String>? folder,
    Value<DateTime>? createdAt,
  }) {
    return BrowserBookmarksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      folder: folder ?? this.folder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (folder.present) {
      map['folder'] = Variable<String>(folder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BrowserBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('folder: $folder, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BrowserHistoryTable extends BrowserHistory
    with TableInfo<$BrowserHistoryTable, BrowserHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BrowserHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _visitedAtMeta = const VerificationMeta(
    'visitedAt',
  );
  @override
  late final GeneratedColumn<DateTime> visitedAt = GeneratedColumn<DateTime>(
    'visited_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, url, visitedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'browser_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<BrowserHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('visited_at')) {
      context.handle(
        _visitedAtMeta,
        visitedAt.isAcceptableOrUnknown(data['visited_at']!, _visitedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_visitedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BrowserHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BrowserHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      visitedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visited_at'],
      )!,
    );
  }

  @override
  $BrowserHistoryTable createAlias(String alias) {
    return $BrowserHistoryTable(attachedDatabase, alias);
  }
}

class BrowserHistoryData extends DataClass
    implements Insertable<BrowserHistoryData> {
  final int id;
  final String title;
  final String url;
  final DateTime visitedAt;
  const BrowserHistoryData({
    required this.id,
    required this.title,
    required this.url,
    required this.visitedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['url'] = Variable<String>(url);
    map['visited_at'] = Variable<DateTime>(visitedAt);
    return map;
  }

  BrowserHistoryCompanion toCompanion(bool nullToAbsent) {
    return BrowserHistoryCompanion(
      id: Value(id),
      title: Value(title),
      url: Value(url),
      visitedAt: Value(visitedAt),
    );
  }

  factory BrowserHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BrowserHistoryData(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String>(json['url']),
      visitedAt: serializer.fromJson<DateTime>(json['visitedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String>(url),
      'visitedAt': serializer.toJson<DateTime>(visitedAt),
    };
  }

  BrowserHistoryData copyWith({
    int? id,
    String? title,
    String? url,
    DateTime? visitedAt,
  }) => BrowserHistoryData(
    id: id ?? this.id,
    title: title ?? this.title,
    url: url ?? this.url,
    visitedAt: visitedAt ?? this.visitedAt,
  );
  BrowserHistoryData copyWithCompanion(BrowserHistoryCompanion data) {
    return BrowserHistoryData(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      visitedAt: data.visitedAt.present ? data.visitedAt.value : this.visitedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BrowserHistoryData(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('visitedAt: $visitedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, url, visitedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BrowserHistoryData &&
          other.id == this.id &&
          other.title == this.title &&
          other.url == this.url &&
          other.visitedAt == this.visitedAt);
}

class BrowserHistoryCompanion extends UpdateCompanion<BrowserHistoryData> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> url;
  final Value<DateTime> visitedAt;
  const BrowserHistoryCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.visitedAt = const Value.absent(),
  });
  BrowserHistoryCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required String url,
    required DateTime visitedAt,
  }) : title = Value(title),
       url = Value(url),
       visitedAt = Value(visitedAt);
  static Insertable<BrowserHistoryData> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? url,
    Expression<DateTime>? visitedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (visitedAt != null) 'visited_at': visitedAt,
    });
  }

  BrowserHistoryCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? url,
    Value<DateTime>? visitedAt,
  }) {
    return BrowserHistoryCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      visitedAt: visitedAt ?? this.visitedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (visitedAt.present) {
      map['visited_at'] = Variable<DateTime>(visitedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BrowserHistoryCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('visitedAt: $visitedAt')
          ..write(')'))
        .toString();
  }
}

class $MapBookmarksTable extends MapBookmarks
    with TableInfo<$MapBookmarksTable, MapBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MapBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Saved'),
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
    name,
    latitude,
    longitude,
    notes,
    category,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'map_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<MapBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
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
  MapBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MapBookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MapBookmarksTable createAlias(String alias) {
    return $MapBookmarksTable(attachedDatabase, alias);
  }
}

class MapBookmark extends DataClass implements Insertable<MapBookmark> {
  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final String notes;
  final String category;
  final DateTime createdAt;
  const MapBookmark({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.notes,
    required this.category,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['notes'] = Variable<String>(notes);
    map['category'] = Variable<String>(category);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MapBookmarksCompanion toCompanion(bool nullToAbsent) {
    return MapBookmarksCompanion(
      id: Value(id),
      name: Value(name),
      latitude: Value(latitude),
      longitude: Value(longitude),
      notes: Value(notes),
      category: Value(category),
      createdAt: Value(createdAt),
    );
  }

  factory MapBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MapBookmark(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      notes: serializer.fromJson<String>(json['notes']),
      category: serializer.fromJson<String>(json['category']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'notes': serializer.toJson<String>(notes),
      'category': serializer.toJson<String>(category),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MapBookmark copyWith({
    int? id,
    String? name,
    double? latitude,
    double? longitude,
    String? notes,
    String? category,
    DateTime? createdAt,
  }) => MapBookmark(
    id: id ?? this.id,
    name: name ?? this.name,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    notes: notes ?? this.notes,
    category: category ?? this.category,
    createdAt: createdAt ?? this.createdAt,
  );
  MapBookmark copyWithCompanion(MapBookmarksCompanion data) {
    return MapBookmark(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      notes: data.notes.present ? data.notes.value : this.notes,
      category: data.category.present ? data.category.value : this.category,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MapBookmark(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('notes: $notes, ')
          ..write('category: $category, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, latitude, longitude, notes, category, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MapBookmark &&
          other.id == this.id &&
          other.name == this.name &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.notes == this.notes &&
          other.category == this.category &&
          other.createdAt == this.createdAt);
}

class MapBookmarksCompanion extends UpdateCompanion<MapBookmark> {
  final Value<int> id;
  final Value<String> name;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<String> notes;
  final Value<String> category;
  final Value<DateTime> createdAt;
  const MapBookmarksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.notes = const Value.absent(),
    this.category = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  MapBookmarksCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required double latitude,
    required double longitude,
    this.notes = const Value.absent(),
    this.category = const Value.absent(),
    required DateTime createdAt,
  }) : name = Value(name),
       latitude = Value(latitude),
       longitude = Value(longitude),
       createdAt = Value(createdAt);
  static Insertable<MapBookmark> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? notes,
    Expression<String>? category,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (notes != null) 'notes': notes,
      if (category != null) 'category': category,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  MapBookmarksCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<String>? notes,
    Value<String>? category,
    Value<DateTime>? createdAt,
  }) {
    return MapBookmarksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      notes: notes ?? this.notes,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MapBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('notes: $notes, ')
          ..write('category: $category, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $AiProvidersTable extends AiProviders
    with TableInfo<$AiProvidersTable, AiProvider> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AiProvidersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelNameMeta = const VerificationMeta(
    'modelName',
  );
  @override
  late final GeneratedColumn<String> modelName = GeneratedColumn<String>(
    'model_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _apiKeyRefMeta = const VerificationMeta(
    'apiKeyRef',
  );
  @override
  late final GeneratedColumn<String> apiKeyRef = GeneratedColumn<String>(
    'api_key_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _requiresConsentMeta = const VerificationMeta(
    'requiresConsent',
  );
  @override
  late final GeneratedColumn<bool> requiresConsent = GeneratedColumn<bool>(
    'requires_consent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("requires_consent" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
    name,
    kind,
    baseUrl,
    modelName,
    packageName,
    apiKeyRef,
    isEnabled,
    requiresConsent,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ai_providers';
  @override
  VerificationContext validateIntegrity(
    Insertable<AiProvider> instance, {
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
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    }
    if (data.containsKey('model_name')) {
      context.handle(
        _modelNameMeta,
        modelName.isAcceptableOrUnknown(data['model_name']!, _modelNameMeta),
      );
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['package_name']!,
          _packageNameMeta,
        ),
      );
    }
    if (data.containsKey('api_key_ref')) {
      context.handle(
        _apiKeyRefMeta,
        apiKeyRef.isAcceptableOrUnknown(data['api_key_ref']!, _apiKeyRefMeta),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('requires_consent')) {
      context.handle(
        _requiresConsentMeta,
        requiresConsent.isAcceptableOrUnknown(
          data['requires_consent']!,
          _requiresConsentMeta,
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AiProvider map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AiProvider(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      ),
      modelName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_name'],
      ),
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      ),
      apiKeyRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_key_ref'],
      ),
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      requiresConsent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}requires_consent'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $AiProvidersTable createAlias(String alias) {
    return $AiProvidersTable(attachedDatabase, alias);
  }
}

class AiProvider extends DataClass implements Insertable<AiProvider> {
  final String id;
  final String name;
  final String kind;
  final String? baseUrl;
  final String? modelName;
  final String? packageName;
  final String? apiKeyRef;
  final bool isEnabled;
  final bool requiresConsent;
  final DateTime createdAt;
  const AiProvider({
    required this.id,
    required this.name,
    required this.kind,
    this.baseUrl,
    this.modelName,
    this.packageName,
    this.apiKeyRef,
    required this.isEnabled,
    required this.requiresConsent,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || baseUrl != null) {
      map['base_url'] = Variable<String>(baseUrl);
    }
    if (!nullToAbsent || modelName != null) {
      map['model_name'] = Variable<String>(modelName);
    }
    if (!nullToAbsent || packageName != null) {
      map['package_name'] = Variable<String>(packageName);
    }
    if (!nullToAbsent || apiKeyRef != null) {
      map['api_key_ref'] = Variable<String>(apiKeyRef);
    }
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['requires_consent'] = Variable<bool>(requiresConsent);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  AiProvidersCompanion toCompanion(bool nullToAbsent) {
    return AiProvidersCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      baseUrl: baseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUrl),
      modelName: modelName == null && nullToAbsent
          ? const Value.absent()
          : Value(modelName),
      packageName: packageName == null && nullToAbsent
          ? const Value.absent()
          : Value(packageName),
      apiKeyRef: apiKeyRef == null && nullToAbsent
          ? const Value.absent()
          : Value(apiKeyRef),
      isEnabled: Value(isEnabled),
      requiresConsent: Value(requiresConsent),
      createdAt: Value(createdAt),
    );
  }

  factory AiProvider.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AiProvider(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      baseUrl: serializer.fromJson<String?>(json['baseUrl']),
      modelName: serializer.fromJson<String?>(json['modelName']),
      packageName: serializer.fromJson<String?>(json['packageName']),
      apiKeyRef: serializer.fromJson<String?>(json['apiKeyRef']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      requiresConsent: serializer.fromJson<bool>(json['requiresConsent']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'baseUrl': serializer.toJson<String?>(baseUrl),
      'modelName': serializer.toJson<String?>(modelName),
      'packageName': serializer.toJson<String?>(packageName),
      'apiKeyRef': serializer.toJson<String?>(apiKeyRef),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'requiresConsent': serializer.toJson<bool>(requiresConsent),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  AiProvider copyWith({
    String? id,
    String? name,
    String? kind,
    Value<String?> baseUrl = const Value.absent(),
    Value<String?> modelName = const Value.absent(),
    Value<String?> packageName = const Value.absent(),
    Value<String?> apiKeyRef = const Value.absent(),
    bool? isEnabled,
    bool? requiresConsent,
    DateTime? createdAt,
  }) => AiProvider(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    baseUrl: baseUrl.present ? baseUrl.value : this.baseUrl,
    modelName: modelName.present ? modelName.value : this.modelName,
    packageName: packageName.present ? packageName.value : this.packageName,
    apiKeyRef: apiKeyRef.present ? apiKeyRef.value : this.apiKeyRef,
    isEnabled: isEnabled ?? this.isEnabled,
    requiresConsent: requiresConsent ?? this.requiresConsent,
    createdAt: createdAt ?? this.createdAt,
  );
  AiProvider copyWithCompanion(AiProvidersCompanion data) {
    return AiProvider(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      modelName: data.modelName.present ? data.modelName.value : this.modelName,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      apiKeyRef: data.apiKeyRef.present ? data.apiKeyRef.value : this.apiKeyRef,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      requiresConsent: data.requiresConsent.present
          ? data.requiresConsent.value
          : this.requiresConsent,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AiProvider(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('modelName: $modelName, ')
          ..write('packageName: $packageName, ')
          ..write('apiKeyRef: $apiKeyRef, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('requiresConsent: $requiresConsent, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    kind,
    baseUrl,
    modelName,
    packageName,
    apiKeyRef,
    isEnabled,
    requiresConsent,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AiProvider &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.baseUrl == this.baseUrl &&
          other.modelName == this.modelName &&
          other.packageName == this.packageName &&
          other.apiKeyRef == this.apiKeyRef &&
          other.isEnabled == this.isEnabled &&
          other.requiresConsent == this.requiresConsent &&
          other.createdAt == this.createdAt);
}

class AiProvidersCompanion extends UpdateCompanion<AiProvider> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> kind;
  final Value<String?> baseUrl;
  final Value<String?> modelName;
  final Value<String?> packageName;
  final Value<String?> apiKeyRef;
  final Value<bool> isEnabled;
  final Value<bool> requiresConsent;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const AiProvidersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.modelName = const Value.absent(),
    this.packageName = const Value.absent(),
    this.apiKeyRef = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.requiresConsent = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AiProvidersCompanion.insert({
    required String id,
    required String name,
    required String kind,
    this.baseUrl = const Value.absent(),
    this.modelName = const Value.absent(),
    this.packageName = const Value.absent(),
    this.apiKeyRef = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.requiresConsent = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       kind = Value(kind),
       createdAt = Value(createdAt);
  static Insertable<AiProvider> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? baseUrl,
    Expression<String>? modelName,
    Expression<String>? packageName,
    Expression<String>? apiKeyRef,
    Expression<bool>? isEnabled,
    Expression<bool>? requiresConsent,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (baseUrl != null) 'base_url': baseUrl,
      if (modelName != null) 'model_name': modelName,
      if (packageName != null) 'package_name': packageName,
      if (apiKeyRef != null) 'api_key_ref': apiKeyRef,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (requiresConsent != null) 'requires_consent': requiresConsent,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AiProvidersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? kind,
    Value<String?>? baseUrl,
    Value<String?>? modelName,
    Value<String?>? packageName,
    Value<String?>? apiKeyRef,
    Value<bool>? isEnabled,
    Value<bool>? requiresConsent,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return AiProvidersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      baseUrl: baseUrl ?? this.baseUrl,
      modelName: modelName ?? this.modelName,
      packageName: packageName ?? this.packageName,
      apiKeyRef: apiKeyRef ?? this.apiKeyRef,
      isEnabled: isEnabled ?? this.isEnabled,
      requiresConsent: requiresConsent ?? this.requiresConsent,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (modelName.present) {
      map['model_name'] = Variable<String>(modelName.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (apiKeyRef.present) {
      map['api_key_ref'] = Variable<String>(apiKeyRef.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (requiresConsent.present) {
      map['requires_consent'] = Variable<bool>(requiresConsent.value);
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
    return (StringBuffer('AiProvidersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('modelName: $modelName, ')
          ..write('packageName: $packageName, ')
          ..write('apiKeyRef: $apiKeyRef, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('requiresConsent: $requiresConsent, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalAiModelsTable extends LocalAiModels
    with TableInfo<$LocalAiModelsTable, LocalAiModel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalAiModelsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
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
  static const VerificationMeta _estimatedRamBytesMeta = const VerificationMeta(
    'estimatedRamBytes',
  );
  @override
  late final GeneratedColumn<int> estimatedRamBytes = GeneratedColumn<int>(
    'estimated_ram_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantizationMeta = const VerificationMeta(
    'quantization',
  );
  @override
  late final GeneratedColumn<String> quantization = GeneratedColumn<String>(
    'quantization',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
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
    name,
    filePath,
    format,
    sizeBytes,
    estimatedRamBytes,
    quantization,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_ai_models';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAiModel> instance, {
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
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('estimated_ram_bytes')) {
      context.handle(
        _estimatedRamBytesMeta,
        estimatedRamBytes.isAcceptableOrUnknown(
          data['estimated_ram_bytes']!,
          _estimatedRamBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estimatedRamBytesMeta);
    }
    if (data.containsKey('quantization')) {
      context.handle(
        _quantizationMeta,
        quantization.isAcceptableOrUnknown(
          data['quantization']!,
          _quantizationMeta,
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAiModel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAiModel(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      estimatedRamBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_ram_bytes'],
      )!,
      quantization: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quantization'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LocalAiModelsTable createAlias(String alias) {
    return $LocalAiModelsTable(attachedDatabase, alias);
  }
}

class LocalAiModel extends DataClass implements Insertable<LocalAiModel> {
  final String id;
  final String name;
  final String filePath;
  final String format;
  final int sizeBytes;
  final int estimatedRamBytes;
  final String quantization;
  final DateTime createdAt;
  const LocalAiModel({
    required this.id,
    required this.name,
    required this.filePath,
    required this.format,
    required this.sizeBytes,
    required this.estimatedRamBytes,
    required this.quantization,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['file_path'] = Variable<String>(filePath);
    map['format'] = Variable<String>(format);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['estimated_ram_bytes'] = Variable<int>(estimatedRamBytes);
    map['quantization'] = Variable<String>(quantization);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalAiModelsCompanion toCompanion(bool nullToAbsent) {
    return LocalAiModelsCompanion(
      id: Value(id),
      name: Value(name),
      filePath: Value(filePath),
      format: Value(format),
      sizeBytes: Value(sizeBytes),
      estimatedRamBytes: Value(estimatedRamBytes),
      quantization: Value(quantization),
      createdAt: Value(createdAt),
    );
  }

  factory LocalAiModel.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAiModel(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      filePath: serializer.fromJson<String>(json['filePath']),
      format: serializer.fromJson<String>(json['format']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      estimatedRamBytes: serializer.fromJson<int>(json['estimatedRamBytes']),
      quantization: serializer.fromJson<String>(json['quantization']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'filePath': serializer.toJson<String>(filePath),
      'format': serializer.toJson<String>(format),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'estimatedRamBytes': serializer.toJson<int>(estimatedRamBytes),
      'quantization': serializer.toJson<String>(quantization),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalAiModel copyWith({
    String? id,
    String? name,
    String? filePath,
    String? format,
    int? sizeBytes,
    int? estimatedRamBytes,
    String? quantization,
    DateTime? createdAt,
  }) => LocalAiModel(
    id: id ?? this.id,
    name: name ?? this.name,
    filePath: filePath ?? this.filePath,
    format: format ?? this.format,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    estimatedRamBytes: estimatedRamBytes ?? this.estimatedRamBytes,
    quantization: quantization ?? this.quantization,
    createdAt: createdAt ?? this.createdAt,
  );
  LocalAiModel copyWithCompanion(LocalAiModelsCompanion data) {
    return LocalAiModel(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      format: data.format.present ? data.format.value : this.format,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      estimatedRamBytes: data.estimatedRamBytes.present
          ? data.estimatedRamBytes.value
          : this.estimatedRamBytes,
      quantization: data.quantization.present
          ? data.quantization.value
          : this.quantization,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAiModel(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('filePath: $filePath, ')
          ..write('format: $format, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('estimatedRamBytes: $estimatedRamBytes, ')
          ..write('quantization: $quantization, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    filePath,
    format,
    sizeBytes,
    estimatedRamBytes,
    quantization,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAiModel &&
          other.id == this.id &&
          other.name == this.name &&
          other.filePath == this.filePath &&
          other.format == this.format &&
          other.sizeBytes == this.sizeBytes &&
          other.estimatedRamBytes == this.estimatedRamBytes &&
          other.quantization == this.quantization &&
          other.createdAt == this.createdAt);
}

class LocalAiModelsCompanion extends UpdateCompanion<LocalAiModel> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> filePath;
  final Value<String> format;
  final Value<int> sizeBytes;
  final Value<int> estimatedRamBytes;
  final Value<String> quantization;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalAiModelsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.filePath = const Value.absent(),
    this.format = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.estimatedRamBytes = const Value.absent(),
    this.quantization = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAiModelsCompanion.insert({
    required String id,
    required String name,
    required String filePath,
    required String format,
    required int sizeBytes,
    required int estimatedRamBytes,
    this.quantization = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       filePath = Value(filePath),
       format = Value(format),
       sizeBytes = Value(sizeBytes),
       estimatedRamBytes = Value(estimatedRamBytes),
       createdAt = Value(createdAt);
  static Insertable<LocalAiModel> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? filePath,
    Expression<String>? format,
    Expression<int>? sizeBytes,
    Expression<int>? estimatedRamBytes,
    Expression<String>? quantization,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (filePath != null) 'file_path': filePath,
      if (format != null) 'format': format,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (estimatedRamBytes != null) 'estimated_ram_bytes': estimatedRamBytes,
      if (quantization != null) 'quantization': quantization,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAiModelsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? filePath,
    Value<String>? format,
    Value<int>? sizeBytes,
    Value<int>? estimatedRamBytes,
    Value<String>? quantization,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return LocalAiModelsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      filePath: filePath ?? this.filePath,
      format: format ?? this.format,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      estimatedRamBytes: estimatedRamBytes ?? this.estimatedRamBytes,
      quantization: quantization ?? this.quantization,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (estimatedRamBytes.present) {
      map['estimated_ram_bytes'] = Variable<int>(estimatedRamBytes.value);
    }
    if (quantization.present) {
      map['quantization'] = Variable<String>(quantization.value);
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
    return (StringBuffer('LocalAiModelsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('filePath: $filePath, ')
          ..write('format: $format, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('estimatedRamBytes: $estimatedRamBytes, ')
          ..write('quantization: $quantization, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaPlaylistsTable extends MediaPlaylists
    with TableInfo<$MediaPlaylistsTable, MediaPlaylist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaPlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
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
  static const VerificationMeta _itemsJsonMeta = const VerificationMeta(
    'itemsJson',
  );
  @override
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
    'items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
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
  @override
  List<GeneratedColumn> get $columns => [id, name, itemsJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaPlaylist> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('items_json')) {
      context.handle(
        _itemsJsonMeta,
        itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MediaPlaylist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaPlaylist(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      itemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MediaPlaylistsTable createAlias(String alias) {
    return $MediaPlaylistsTable(attachedDatabase, alias);
  }
}

class MediaPlaylist extends DataClass implements Insertable<MediaPlaylist> {
  final int id;
  final String name;
  final String itemsJson;
  final DateTime updatedAt;
  const MediaPlaylist({
    required this.id,
    required this.name,
    required this.itemsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['items_json'] = Variable<String>(itemsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MediaPlaylistsCompanion toCompanion(bool nullToAbsent) {
    return MediaPlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      itemsJson: Value(itemsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory MediaPlaylist.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaPlaylist(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      itemsJson: serializer.fromJson<String>(json['itemsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'itemsJson': serializer.toJson<String>(itemsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MediaPlaylist copyWith({
    int? id,
    String? name,
    String? itemsJson,
    DateTime? updatedAt,
  }) => MediaPlaylist(
    id: id ?? this.id,
    name: name ?? this.name,
    itemsJson: itemsJson ?? this.itemsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MediaPlaylist copyWithCompanion(MediaPlaylistsCompanion data) {
    return MediaPlaylist(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaPlaylist(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, itemsJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaPlaylist &&
          other.id == this.id &&
          other.name == this.name &&
          other.itemsJson == this.itemsJson &&
          other.updatedAt == this.updatedAt);
}

class MediaPlaylistsCompanion extends UpdateCompanion<MediaPlaylist> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> itemsJson;
  final Value<DateTime> updatedAt;
  const MediaPlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MediaPlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.itemsJson = const Value.absent(),
    required DateTime updatedAt,
  }) : name = Value(name),
       updatedAt = Value(updatedAt);
  static Insertable<MediaPlaylist> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? itemsJson,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (itemsJson != null) 'items_json': itemsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MediaPlaylistsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? itemsJson,
    Value<DateTime>? updatedAt,
  }) {
    return MediaPlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      itemsJson: itemsJson ?? this.itemsJson,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaPlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $MediaPlaybackStatesTable extends MediaPlaybackStates
    with TableInfo<$MediaPlaybackStatesTable, MediaPlaybackState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaPlaybackStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  @override
  List<GeneratedColumn> get $columns => [
    uri,
    title,
    positionMs,
    durationMs,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_playback_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaPlaybackState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uri};
  @override
  MediaPlaybackState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaPlaybackState(
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MediaPlaybackStatesTable createAlias(String alias) {
    return $MediaPlaybackStatesTable(attachedDatabase, alias);
  }
}

class MediaPlaybackState extends DataClass
    implements Insertable<MediaPlaybackState> {
  final String uri;
  final String title;
  final int positionMs;
  final int durationMs;
  final DateTime updatedAt;
  const MediaPlaybackState({
    required this.uri,
    required this.title,
    required this.positionMs,
    required this.durationMs,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uri'] = Variable<String>(uri);
    map['title'] = Variable<String>(title);
    map['position_ms'] = Variable<int>(positionMs);
    map['duration_ms'] = Variable<int>(durationMs);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  MediaPlaybackStatesCompanion toCompanion(bool nullToAbsent) {
    return MediaPlaybackStatesCompanion(
      uri: Value(uri),
      title: Value(title),
      positionMs: Value(positionMs),
      durationMs: Value(durationMs),
      updatedAt: Value(updatedAt),
    );
  }

  factory MediaPlaybackState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaPlaybackState(
      uri: serializer.fromJson<String>(json['uri']),
      title: serializer.fromJson<String>(json['title']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uri': serializer.toJson<String>(uri),
      'title': serializer.toJson<String>(title),
      'positionMs': serializer.toJson<int>(positionMs),
      'durationMs': serializer.toJson<int>(durationMs),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  MediaPlaybackState copyWith({
    String? uri,
    String? title,
    int? positionMs,
    int? durationMs,
    DateTime? updatedAt,
  }) => MediaPlaybackState(
    uri: uri ?? this.uri,
    title: title ?? this.title,
    positionMs: positionMs ?? this.positionMs,
    durationMs: durationMs ?? this.durationMs,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MediaPlaybackState copyWithCompanion(MediaPlaybackStatesCompanion data) {
    return MediaPlaybackState(
      uri: data.uri.present ? data.uri.value : this.uri,
      title: data.title.present ? data.title.value : this.title,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaPlaybackState(')
          ..write('uri: $uri, ')
          ..write('title: $title, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(uri, title, positionMs, durationMs, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaPlaybackState &&
          other.uri == this.uri &&
          other.title == this.title &&
          other.positionMs == this.positionMs &&
          other.durationMs == this.durationMs &&
          other.updatedAt == this.updatedAt);
}

class MediaPlaybackStatesCompanion extends UpdateCompanion<MediaPlaybackState> {
  final Value<String> uri;
  final Value<String> title;
  final Value<int> positionMs;
  final Value<int> durationMs;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const MediaPlaybackStatesCompanion({
    this.uri = const Value.absent(),
    this.title = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaPlaybackStatesCompanion.insert({
    required String uri,
    required String title,
    this.positionMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : uri = Value(uri),
       title = Value(title),
       updatedAt = Value(updatedAt);
  static Insertable<MediaPlaybackState> custom({
    Expression<String>? uri,
    Expression<String>? title,
    Expression<int>? positionMs,
    Expression<int>? durationMs,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uri != null) 'uri': uri,
      if (title != null) 'title': title,
      if (positionMs != null) 'position_ms': positionMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaPlaybackStatesCompanion copyWith({
    Value<String>? uri,
    Value<String>? title,
    Value<int>? positionMs,
    Value<int>? durationMs,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return MediaPlaybackStatesCompanion(
      uri: uri ?? this.uri,
      title: title ?? this.title,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaPlaybackStatesCompanion(')
          ..write('uri: $uri, ')
          ..write('title: $title, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CommunicationShortcutsTable extends CommunicationShortcuts
    with TableInfo<$CommunicationShortcutsTable, CommunicationShortcut> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CommunicationShortcutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionTypeMeta = const VerificationMeta(
    'actionType',
  );
  @override
  late final GeneratedColumn<String> actionType = GeneratedColumn<String>(
    'action_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetMeta = const VerificationMeta('target');
  @override
  late final GeneratedColumn<String> target = GeneratedColumn<String>(
    'target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packageNameMeta = const VerificationMeta(
    'packageName',
  );
  @override
  late final GeneratedColumn<String> packageName = GeneratedColumn<String>(
    'package_name',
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
    label,
    actionType,
    target,
    packageName,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'communication_shortcuts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CommunicationShortcut> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('action_type')) {
      context.handle(
        _actionTypeMeta,
        actionType.isAcceptableOrUnknown(data['action_type']!, _actionTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_actionTypeMeta);
    }
    if (data.containsKey('target')) {
      context.handle(
        _targetMeta,
        target.isAcceptableOrUnknown(data['target']!, _targetMeta),
      );
    } else if (isInserting) {
      context.missing(_targetMeta);
    }
    if (data.containsKey('package_name')) {
      context.handle(
        _packageNameMeta,
        packageName.isAcceptableOrUnknown(
          data['package_name']!,
          _packageNameMeta,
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CommunicationShortcut map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CommunicationShortcut(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      actionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_type'],
      )!,
      target: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target'],
      )!,
      packageName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CommunicationShortcutsTable createAlias(String alias) {
    return $CommunicationShortcutsTable(attachedDatabase, alias);
  }
}

class CommunicationShortcut extends DataClass
    implements Insertable<CommunicationShortcut> {
  final int id;
  final String label;
  final String actionType;
  final String target;
  final String? packageName;
  final DateTime createdAt;
  const CommunicationShortcut({
    required this.id,
    required this.label,
    required this.actionType,
    required this.target,
    this.packageName,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['label'] = Variable<String>(label);
    map['action_type'] = Variable<String>(actionType);
    map['target'] = Variable<String>(target);
    if (!nullToAbsent || packageName != null) {
      map['package_name'] = Variable<String>(packageName);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CommunicationShortcutsCompanion toCompanion(bool nullToAbsent) {
    return CommunicationShortcutsCompanion(
      id: Value(id),
      label: Value(label),
      actionType: Value(actionType),
      target: Value(target),
      packageName: packageName == null && nullToAbsent
          ? const Value.absent()
          : Value(packageName),
      createdAt: Value(createdAt),
    );
  }

  factory CommunicationShortcut.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CommunicationShortcut(
      id: serializer.fromJson<int>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      actionType: serializer.fromJson<String>(json['actionType']),
      target: serializer.fromJson<String>(json['target']),
      packageName: serializer.fromJson<String?>(json['packageName']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'label': serializer.toJson<String>(label),
      'actionType': serializer.toJson<String>(actionType),
      'target': serializer.toJson<String>(target),
      'packageName': serializer.toJson<String?>(packageName),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  CommunicationShortcut copyWith({
    int? id,
    String? label,
    String? actionType,
    String? target,
    Value<String?> packageName = const Value.absent(),
    DateTime? createdAt,
  }) => CommunicationShortcut(
    id: id ?? this.id,
    label: label ?? this.label,
    actionType: actionType ?? this.actionType,
    target: target ?? this.target,
    packageName: packageName.present ? packageName.value : this.packageName,
    createdAt: createdAt ?? this.createdAt,
  );
  CommunicationShortcut copyWithCompanion(
    CommunicationShortcutsCompanion data,
  ) {
    return CommunicationShortcut(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      actionType: data.actionType.present
          ? data.actionType.value
          : this.actionType,
      target: data.target.present ? data.target.value : this.target,
      packageName: data.packageName.present
          ? data.packageName.value
          : this.packageName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CommunicationShortcut(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('actionType: $actionType, ')
          ..write('target: $target, ')
          ..write('packageName: $packageName, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, label, actionType, target, packageName, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CommunicationShortcut &&
          other.id == this.id &&
          other.label == this.label &&
          other.actionType == this.actionType &&
          other.target == this.target &&
          other.packageName == this.packageName &&
          other.createdAt == this.createdAt);
}

class CommunicationShortcutsCompanion
    extends UpdateCompanion<CommunicationShortcut> {
  final Value<int> id;
  final Value<String> label;
  final Value<String> actionType;
  final Value<String> target;
  final Value<String?> packageName;
  final Value<DateTime> createdAt;
  const CommunicationShortcutsCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.actionType = const Value.absent(),
    this.target = const Value.absent(),
    this.packageName = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CommunicationShortcutsCompanion.insert({
    this.id = const Value.absent(),
    required String label,
    required String actionType,
    required String target,
    this.packageName = const Value.absent(),
    required DateTime createdAt,
  }) : label = Value(label),
       actionType = Value(actionType),
       target = Value(target),
       createdAt = Value(createdAt);
  static Insertable<CommunicationShortcut> custom({
    Expression<int>? id,
    Expression<String>? label,
    Expression<String>? actionType,
    Expression<String>? target,
    Expression<String>? packageName,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (actionType != null) 'action_type': actionType,
      if (target != null) 'target': target,
      if (packageName != null) 'package_name': packageName,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CommunicationShortcutsCompanion copyWith({
    Value<int>? id,
    Value<String>? label,
    Value<String>? actionType,
    Value<String>? target,
    Value<String?>? packageName,
    Value<DateTime>? createdAt,
  }) {
    return CommunicationShortcutsCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      actionType: actionType ?? this.actionType,
      target: target ?? this.target,
      packageName: packageName ?? this.packageName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<String>(actionType.value);
    }
    if (target.present) {
      map['target'] = Variable<String>(target.value);
    }
    if (packageName.present) {
      map['package_name'] = Variable<String>(packageName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CommunicationShortcutsCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('actionType: $actionType, ')
          ..write('target: $target, ')
          ..write('packageName: $packageName, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ConverterRecordsTable extends ConverterRecords
    with TableInfo<$ConverterRecordsTable, ConverterRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConverterRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromUnitMeta = const VerificationMeta(
    'fromUnit',
  );
  @override
  late final GeneratedColumn<String> fromUnit = GeneratedColumn<String>(
    'from_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toUnitMeta = const VerificationMeta('toUnit');
  @override
  late final GeneratedColumn<String> toUnit = GeneratedColumn<String>(
    'to_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputValueMeta = const VerificationMeta(
    'inputValue',
  );
  @override
  late final GeneratedColumn<double> inputValue = GeneratedColumn<double>(
    'input_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _outputValueMeta = const VerificationMeta(
    'outputValue',
  );
  @override
  late final GeneratedColumn<double> outputValue = GeneratedColumn<double>(
    'output_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    category,
    fromUnit,
    toUnit,
    inputValue,
    outputValue,
    isFavorite,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'converter_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConverterRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('from_unit')) {
      context.handle(
        _fromUnitMeta,
        fromUnit.isAcceptableOrUnknown(data['from_unit']!, _fromUnitMeta),
      );
    } else if (isInserting) {
      context.missing(_fromUnitMeta);
    }
    if (data.containsKey('to_unit')) {
      context.handle(
        _toUnitMeta,
        toUnit.isAcceptableOrUnknown(data['to_unit']!, _toUnitMeta),
      );
    } else if (isInserting) {
      context.missing(_toUnitMeta);
    }
    if (data.containsKey('input_value')) {
      context.handle(
        _inputValueMeta,
        inputValue.isAcceptableOrUnknown(data['input_value']!, _inputValueMeta),
      );
    } else if (isInserting) {
      context.missing(_inputValueMeta);
    }
    if (data.containsKey('output_value')) {
      context.handle(
        _outputValueMeta,
        outputValue.isAcceptableOrUnknown(
          data['output_value']!,
          _outputValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_outputValueMeta);
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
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
  ConverterRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConverterRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      fromUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_unit'],
      )!,
      toUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_unit'],
      )!,
      inputValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}input_value'],
      )!,
      outputValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}output_value'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ConverterRecordsTable createAlias(String alias) {
    return $ConverterRecordsTable(attachedDatabase, alias);
  }
}

class ConverterRecord extends DataClass implements Insertable<ConverterRecord> {
  final int id;
  final String category;
  final String fromUnit;
  final String toUnit;
  final double inputValue;
  final double outputValue;
  final bool isFavorite;
  final DateTime createdAt;
  const ConverterRecord({
    required this.id,
    required this.category,
    required this.fromUnit,
    required this.toUnit,
    required this.inputValue,
    required this.outputValue,
    required this.isFavorite,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['category'] = Variable<String>(category);
    map['from_unit'] = Variable<String>(fromUnit);
    map['to_unit'] = Variable<String>(toUnit);
    map['input_value'] = Variable<double>(inputValue);
    map['output_value'] = Variable<double>(outputValue);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ConverterRecordsCompanion toCompanion(bool nullToAbsent) {
    return ConverterRecordsCompanion(
      id: Value(id),
      category: Value(category),
      fromUnit: Value(fromUnit),
      toUnit: Value(toUnit),
      inputValue: Value(inputValue),
      outputValue: Value(outputValue),
      isFavorite: Value(isFavorite),
      createdAt: Value(createdAt),
    );
  }

  factory ConverterRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConverterRecord(
      id: serializer.fromJson<int>(json['id']),
      category: serializer.fromJson<String>(json['category']),
      fromUnit: serializer.fromJson<String>(json['fromUnit']),
      toUnit: serializer.fromJson<String>(json['toUnit']),
      inputValue: serializer.fromJson<double>(json['inputValue']),
      outputValue: serializer.fromJson<double>(json['outputValue']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'category': serializer.toJson<String>(category),
      'fromUnit': serializer.toJson<String>(fromUnit),
      'toUnit': serializer.toJson<String>(toUnit),
      'inputValue': serializer.toJson<double>(inputValue),
      'outputValue': serializer.toJson<double>(outputValue),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  ConverterRecord copyWith({
    int? id,
    String? category,
    String? fromUnit,
    String? toUnit,
    double? inputValue,
    double? outputValue,
    bool? isFavorite,
    DateTime? createdAt,
  }) => ConverterRecord(
    id: id ?? this.id,
    category: category ?? this.category,
    fromUnit: fromUnit ?? this.fromUnit,
    toUnit: toUnit ?? this.toUnit,
    inputValue: inputValue ?? this.inputValue,
    outputValue: outputValue ?? this.outputValue,
    isFavorite: isFavorite ?? this.isFavorite,
    createdAt: createdAt ?? this.createdAt,
  );
  ConverterRecord copyWithCompanion(ConverterRecordsCompanion data) {
    return ConverterRecord(
      id: data.id.present ? data.id.value : this.id,
      category: data.category.present ? data.category.value : this.category,
      fromUnit: data.fromUnit.present ? data.fromUnit.value : this.fromUnit,
      toUnit: data.toUnit.present ? data.toUnit.value : this.toUnit,
      inputValue: data.inputValue.present
          ? data.inputValue.value
          : this.inputValue,
      outputValue: data.outputValue.present
          ? data.outputValue.value
          : this.outputValue,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConverterRecord(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('fromUnit: $fromUnit, ')
          ..write('toUnit: $toUnit, ')
          ..write('inputValue: $inputValue, ')
          ..write('outputValue: $outputValue, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    category,
    fromUnit,
    toUnit,
    inputValue,
    outputValue,
    isFavorite,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConverterRecord &&
          other.id == this.id &&
          other.category == this.category &&
          other.fromUnit == this.fromUnit &&
          other.toUnit == this.toUnit &&
          other.inputValue == this.inputValue &&
          other.outputValue == this.outputValue &&
          other.isFavorite == this.isFavorite &&
          other.createdAt == this.createdAt);
}

class ConverterRecordsCompanion extends UpdateCompanion<ConverterRecord> {
  final Value<int> id;
  final Value<String> category;
  final Value<String> fromUnit;
  final Value<String> toUnit;
  final Value<double> inputValue;
  final Value<double> outputValue;
  final Value<bool> isFavorite;
  final Value<DateTime> createdAt;
  const ConverterRecordsCompanion({
    this.id = const Value.absent(),
    this.category = const Value.absent(),
    this.fromUnit = const Value.absent(),
    this.toUnit = const Value.absent(),
    this.inputValue = const Value.absent(),
    this.outputValue = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  ConverterRecordsCompanion.insert({
    this.id = const Value.absent(),
    required String category,
    required String fromUnit,
    required String toUnit,
    required double inputValue,
    required double outputValue,
    this.isFavorite = const Value.absent(),
    required DateTime createdAt,
  }) : category = Value(category),
       fromUnit = Value(fromUnit),
       toUnit = Value(toUnit),
       inputValue = Value(inputValue),
       outputValue = Value(outputValue),
       createdAt = Value(createdAt);
  static Insertable<ConverterRecord> custom({
    Expression<int>? id,
    Expression<String>? category,
    Expression<String>? fromUnit,
    Expression<String>? toUnit,
    Expression<double>? inputValue,
    Expression<double>? outputValue,
    Expression<bool>? isFavorite,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (category != null) 'category': category,
      if (fromUnit != null) 'from_unit': fromUnit,
      if (toUnit != null) 'to_unit': toUnit,
      if (inputValue != null) 'input_value': inputValue,
      if (outputValue != null) 'output_value': outputValue,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  ConverterRecordsCompanion copyWith({
    Value<int>? id,
    Value<String>? category,
    Value<String>? fromUnit,
    Value<String>? toUnit,
    Value<double>? inputValue,
    Value<double>? outputValue,
    Value<bool>? isFavorite,
    Value<DateTime>? createdAt,
  }) {
    return ConverterRecordsCompanion(
      id: id ?? this.id,
      category: category ?? this.category,
      fromUnit: fromUnit ?? this.fromUnit,
      toUnit: toUnit ?? this.toUnit,
      inputValue: inputValue ?? this.inputValue,
      outputValue: outputValue ?? this.outputValue,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (fromUnit.present) {
      map['from_unit'] = Variable<String>(fromUnit.value);
    }
    if (toUnit.present) {
      map['to_unit'] = Variable<String>(toUnit.value);
    }
    if (inputValue.present) {
      map['input_value'] = Variable<double>(inputValue.value);
    }
    if (outputValue.present) {
      map['output_value'] = Variable<double>(outputValue.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConverterRecordsCompanion(')
          ..write('id: $id, ')
          ..write('category: $category, ')
          ..write('fromUnit: $fromUnit, ')
          ..write('toUnit: $toUnit, ')
          ..write('inputValue: $inputValue, ')
          ..write('outputValue: $outputValue, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PdfLibraryItemsTable extends PdfLibraryItems
    with TableInfo<$PdfLibraryItemsTable, PdfLibraryItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PdfLibraryItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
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
  static const VerificationMeta _folderMeta = const VerificationMeta('folder');
  @override
  late final GeneratedColumn<String> folder = GeneratedColumn<String>(
    'folder',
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
  static const VerificationMeta _modifiedAtMeta = const VerificationMeta(
    'modifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> modifiedAt = GeneratedColumn<DateTime>(
    'modified_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thumbnailPathMeta = const VerificationMeta(
    'thumbnailPath',
  );
  @override
  late final GeneratedColumn<String> thumbnailPath = GeneratedColumn<String>(
    'thumbnail_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isStarredMeta = const VerificationMeta(
    'isStarred',
  );
  @override
  late final GeneratedColumn<bool> isStarred = GeneratedColumn<bool>(
    'is_starred',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_starred" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastPageMeta = const VerificationMeta(
    'lastPage',
  );
  @override
  late final GeneratedColumn<int> lastPage = GeneratedColumn<int>(
    'last_page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastOpenedAtMeta = const VerificationMeta(
    'lastOpenedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastOpenedAt = GeneratedColumn<DateTime>(
    'last_opened_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _indexedAtMeta = const VerificationMeta(
    'indexedAt',
  );
  @override
  late final GeneratedColumn<DateTime> indexedAt = GeneratedColumn<DateTime>(
    'indexed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    path,
    name,
    folder,
    sizeBytes,
    modifiedAt,
    pageCount,
    thumbnailPath,
    isStarred,
    lastPage,
    lastOpenedAt,
    indexedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pdf_library_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PdfLibraryItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('folder')) {
      context.handle(
        _folderMeta,
        folder.isAcceptableOrUnknown(data['folder']!, _folderMeta),
      );
    } else if (isInserting) {
      context.missing(_folderMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('modified_at')) {
      context.handle(
        _modifiedAtMeta,
        modifiedAt.isAcceptableOrUnknown(data['modified_at']!, _modifiedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_modifiedAtMeta);
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    }
    if (data.containsKey('thumbnail_path')) {
      context.handle(
        _thumbnailPathMeta,
        thumbnailPath.isAcceptableOrUnknown(
          data['thumbnail_path']!,
          _thumbnailPathMeta,
        ),
      );
    }
    if (data.containsKey('is_starred')) {
      context.handle(
        _isStarredMeta,
        isStarred.isAcceptableOrUnknown(data['is_starred']!, _isStarredMeta),
      );
    }
    if (data.containsKey('last_page')) {
      context.handle(
        _lastPageMeta,
        lastPage.isAcceptableOrUnknown(data['last_page']!, _lastPageMeta),
      );
    }
    if (data.containsKey('last_opened_at')) {
      context.handle(
        _lastOpenedAtMeta,
        lastOpenedAt.isAcceptableOrUnknown(
          data['last_opened_at']!,
          _lastOpenedAtMeta,
        ),
      );
    }
    if (data.containsKey('indexed_at')) {
      context.handle(
        _indexedAtMeta,
        indexedAt.isAcceptableOrUnknown(data['indexed_at']!, _indexedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_indexedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  PdfLibraryItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PdfLibraryItem(
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      folder: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      modifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}modified_at'],
      )!,
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      ),
      thumbnailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_path'],
      ),
      isStarred: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_starred'],
      )!,
      lastPage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_page'],
      )!,
      lastOpenedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_opened_at'],
      ),
      indexedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}indexed_at'],
      )!,
    );
  }

  @override
  $PdfLibraryItemsTable createAlias(String alias) {
    return $PdfLibraryItemsTable(attachedDatabase, alias);
  }
}

class PdfLibraryItem extends DataClass implements Insertable<PdfLibraryItem> {
  final String path;
  final String name;
  final String folder;
  final int sizeBytes;
  final DateTime modifiedAt;
  final int? pageCount;
  final String? thumbnailPath;
  final bool isStarred;
  final int lastPage;
  final DateTime? lastOpenedAt;
  final DateTime indexedAt;
  const PdfLibraryItem({
    required this.path,
    required this.name,
    required this.folder,
    required this.sizeBytes,
    required this.modifiedAt,
    this.pageCount,
    this.thumbnailPath,
    required this.isStarred,
    required this.lastPage,
    this.lastOpenedAt,
    required this.indexedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['path'] = Variable<String>(path);
    map['name'] = Variable<String>(name);
    map['folder'] = Variable<String>(folder);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['modified_at'] = Variable<DateTime>(modifiedAt);
    if (!nullToAbsent || pageCount != null) {
      map['page_count'] = Variable<int>(pageCount);
    }
    if (!nullToAbsent || thumbnailPath != null) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath);
    }
    map['is_starred'] = Variable<bool>(isStarred);
    map['last_page'] = Variable<int>(lastPage);
    if (!nullToAbsent || lastOpenedAt != null) {
      map['last_opened_at'] = Variable<DateTime>(lastOpenedAt);
    }
    map['indexed_at'] = Variable<DateTime>(indexedAt);
    return map;
  }

  PdfLibraryItemsCompanion toCompanion(bool nullToAbsent) {
    return PdfLibraryItemsCompanion(
      path: Value(path),
      name: Value(name),
      folder: Value(folder),
      sizeBytes: Value(sizeBytes),
      modifiedAt: Value(modifiedAt),
      pageCount: pageCount == null && nullToAbsent
          ? const Value.absent()
          : Value(pageCount),
      thumbnailPath: thumbnailPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailPath),
      isStarred: Value(isStarred),
      lastPage: Value(lastPage),
      lastOpenedAt: lastOpenedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedAt),
      indexedAt: Value(indexedAt),
    );
  }

  factory PdfLibraryItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PdfLibraryItem(
      path: serializer.fromJson<String>(json['path']),
      name: serializer.fromJson<String>(json['name']),
      folder: serializer.fromJson<String>(json['folder']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      modifiedAt: serializer.fromJson<DateTime>(json['modifiedAt']),
      pageCount: serializer.fromJson<int?>(json['pageCount']),
      thumbnailPath: serializer.fromJson<String?>(json['thumbnailPath']),
      isStarred: serializer.fromJson<bool>(json['isStarred']),
      lastPage: serializer.fromJson<int>(json['lastPage']),
      lastOpenedAt: serializer.fromJson<DateTime?>(json['lastOpenedAt']),
      indexedAt: serializer.fromJson<DateTime>(json['indexedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'path': serializer.toJson<String>(path),
      'name': serializer.toJson<String>(name),
      'folder': serializer.toJson<String>(folder),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'modifiedAt': serializer.toJson<DateTime>(modifiedAt),
      'pageCount': serializer.toJson<int?>(pageCount),
      'thumbnailPath': serializer.toJson<String?>(thumbnailPath),
      'isStarred': serializer.toJson<bool>(isStarred),
      'lastPage': serializer.toJson<int>(lastPage),
      'lastOpenedAt': serializer.toJson<DateTime?>(lastOpenedAt),
      'indexedAt': serializer.toJson<DateTime>(indexedAt),
    };
  }

  PdfLibraryItem copyWith({
    String? path,
    String? name,
    String? folder,
    int? sizeBytes,
    DateTime? modifiedAt,
    Value<int?> pageCount = const Value.absent(),
    Value<String?> thumbnailPath = const Value.absent(),
    bool? isStarred,
    int? lastPage,
    Value<DateTime?> lastOpenedAt = const Value.absent(),
    DateTime? indexedAt,
  }) => PdfLibraryItem(
    path: path ?? this.path,
    name: name ?? this.name,
    folder: folder ?? this.folder,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    modifiedAt: modifiedAt ?? this.modifiedAt,
    pageCount: pageCount.present ? pageCount.value : this.pageCount,
    thumbnailPath: thumbnailPath.present
        ? thumbnailPath.value
        : this.thumbnailPath,
    isStarred: isStarred ?? this.isStarred,
    lastPage: lastPage ?? this.lastPage,
    lastOpenedAt: lastOpenedAt.present ? lastOpenedAt.value : this.lastOpenedAt,
    indexedAt: indexedAt ?? this.indexedAt,
  );
  PdfLibraryItem copyWithCompanion(PdfLibraryItemsCompanion data) {
    return PdfLibraryItem(
      path: data.path.present ? data.path.value : this.path,
      name: data.name.present ? data.name.value : this.name,
      folder: data.folder.present ? data.folder.value : this.folder,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      modifiedAt: data.modifiedAt.present
          ? data.modifiedAt.value
          : this.modifiedAt,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      thumbnailPath: data.thumbnailPath.present
          ? data.thumbnailPath.value
          : this.thumbnailPath,
      isStarred: data.isStarred.present ? data.isStarred.value : this.isStarred,
      lastPage: data.lastPage.present ? data.lastPage.value : this.lastPage,
      lastOpenedAt: data.lastOpenedAt.present
          ? data.lastOpenedAt.value
          : this.lastOpenedAt,
      indexedAt: data.indexedAt.present ? data.indexedAt.value : this.indexedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PdfLibraryItem(')
          ..write('path: $path, ')
          ..write('name: $name, ')
          ..write('folder: $folder, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('pageCount: $pageCount, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('isStarred: $isStarred, ')
          ..write('lastPage: $lastPage, ')
          ..write('lastOpenedAt: $lastOpenedAt, ')
          ..write('indexedAt: $indexedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    path,
    name,
    folder,
    sizeBytes,
    modifiedAt,
    pageCount,
    thumbnailPath,
    isStarred,
    lastPage,
    lastOpenedAt,
    indexedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PdfLibraryItem &&
          other.path == this.path &&
          other.name == this.name &&
          other.folder == this.folder &&
          other.sizeBytes == this.sizeBytes &&
          other.modifiedAt == this.modifiedAt &&
          other.pageCount == this.pageCount &&
          other.thumbnailPath == this.thumbnailPath &&
          other.isStarred == this.isStarred &&
          other.lastPage == this.lastPage &&
          other.lastOpenedAt == this.lastOpenedAt &&
          other.indexedAt == this.indexedAt);
}

class PdfLibraryItemsCompanion extends UpdateCompanion<PdfLibraryItem> {
  final Value<String> path;
  final Value<String> name;
  final Value<String> folder;
  final Value<int> sizeBytes;
  final Value<DateTime> modifiedAt;
  final Value<int?> pageCount;
  final Value<String?> thumbnailPath;
  final Value<bool> isStarred;
  final Value<int> lastPage;
  final Value<DateTime?> lastOpenedAt;
  final Value<DateTime> indexedAt;
  final Value<int> rowid;
  const PdfLibraryItemsCompanion({
    this.path = const Value.absent(),
    this.name = const Value.absent(),
    this.folder = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.modifiedAt = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.lastPage = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PdfLibraryItemsCompanion.insert({
    required String path,
    required String name,
    required String folder,
    required int sizeBytes,
    required DateTime modifiedAt,
    this.pageCount = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.lastPage = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
    required DateTime indexedAt,
    this.rowid = const Value.absent(),
  }) : path = Value(path),
       name = Value(name),
       folder = Value(folder),
       sizeBytes = Value(sizeBytes),
       modifiedAt = Value(modifiedAt),
       indexedAt = Value(indexedAt);
  static Insertable<PdfLibraryItem> custom({
    Expression<String>? path,
    Expression<String>? name,
    Expression<String>? folder,
    Expression<int>? sizeBytes,
    Expression<DateTime>? modifiedAt,
    Expression<int>? pageCount,
    Expression<String>? thumbnailPath,
    Expression<bool>? isStarred,
    Expression<int>? lastPage,
    Expression<DateTime>? lastOpenedAt,
    Expression<DateTime>? indexedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (path != null) 'path': path,
      if (name != null) 'name': name,
      if (folder != null) 'folder': folder,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (modifiedAt != null) 'modified_at': modifiedAt,
      if (pageCount != null) 'page_count': pageCount,
      if (thumbnailPath != null) 'thumbnail_path': thumbnailPath,
      if (isStarred != null) 'is_starred': isStarred,
      if (lastPage != null) 'last_page': lastPage,
      if (lastOpenedAt != null) 'last_opened_at': lastOpenedAt,
      if (indexedAt != null) 'indexed_at': indexedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PdfLibraryItemsCompanion copyWith({
    Value<String>? path,
    Value<String>? name,
    Value<String>? folder,
    Value<int>? sizeBytes,
    Value<DateTime>? modifiedAt,
    Value<int?>? pageCount,
    Value<String?>? thumbnailPath,
    Value<bool>? isStarred,
    Value<int>? lastPage,
    Value<DateTime?>? lastOpenedAt,
    Value<DateTime>? indexedAt,
    Value<int>? rowid,
  }) {
    return PdfLibraryItemsCompanion(
      path: path ?? this.path,
      name: name ?? this.name,
      folder: folder ?? this.folder,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      pageCount: pageCount ?? this.pageCount,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      isStarred: isStarred ?? this.isStarred,
      lastPage: lastPage ?? this.lastPage,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      indexedAt: indexedAt ?? this.indexedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (folder.present) {
      map['folder'] = Variable<String>(folder.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (modifiedAt.present) {
      map['modified_at'] = Variable<DateTime>(modifiedAt.value);
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (thumbnailPath.present) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath.value);
    }
    if (isStarred.present) {
      map['is_starred'] = Variable<bool>(isStarred.value);
    }
    if (lastPage.present) {
      map['last_page'] = Variable<int>(lastPage.value);
    }
    if (lastOpenedAt.present) {
      map['last_opened_at'] = Variable<DateTime>(lastOpenedAt.value);
    }
    if (indexedAt.present) {
      map['indexed_at'] = Variable<DateTime>(indexedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PdfLibraryItemsCompanion(')
          ..write('path: $path, ')
          ..write('name: $name, ')
          ..write('folder: $folder, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('pageCount: $pageCount, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('isStarred: $isStarred, ')
          ..write('lastPage: $lastPage, ')
          ..write('lastOpenedAt: $lastOpenedAt, ')
          ..write('indexedAt: $indexedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaLibraryItemsTable extends MediaLibraryItems
    with TableInfo<$MediaLibraryItemsTable, MediaLibraryItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaLibraryItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uriMeta = const VerificationMeta('uri');
  @override
  late final GeneratedColumn<String> uri = GeneratedColumn<String>(
    'uri',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _albumMeta = const VerificationMeta('album');
  @override
  late final GeneratedColumn<String> album = GeneratedColumn<String>(
    'album',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _albumIdMeta = const VerificationMeta(
    'albumId',
  );
  @override
  late final GeneratedColumn<String> albumId = GeneratedColumn<String>(
    'album_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _folderIdMeta = const VerificationMeta(
    'folderId',
  );
  @override
  late final GeneratedColumn<String> folderId = GeneratedColumn<String>(
    'folder_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _folderNameMeta = const VerificationMeta(
    'folderName',
  );
  @override
  late final GeneratedColumn<String> folderName = GeneratedColumn<String>(
    'folder_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _trackNumberMeta = const VerificationMeta(
    'trackNumber',
  );
  @override
  late final GeneratedColumn<int> trackNumber = GeneratedColumn<int>(
    'track_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _modifiedAtMeta = const VerificationMeta(
    'modifiedAt',
  );
  @override
  late final GeneratedColumn<DateTime> modifiedAt = GeneratedColumn<DateTime>(
    'modified_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _indexedAtMeta = const VerificationMeta(
    'indexedAt',
  );
  @override
  late final GeneratedColumn<DateTime> indexedAt = GeneratedColumn<DateTime>(
    'indexed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    uri,
    path,
    kind,
    title,
    artist,
    album,
    albumId,
    folderId,
    folderName,
    durationMs,
    sizeBytes,
    width,
    height,
    trackNumber,
    isFavorite,
    modifiedAt,
    indexedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_library_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaLibraryItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uri')) {
      context.handle(
        _uriMeta,
        uri.isAcceptableOrUnknown(data['uri']!, _uriMeta),
      );
    } else if (isInserting) {
      context.missing(_uriMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('album')) {
      context.handle(
        _albumMeta,
        album.isAcceptableOrUnknown(data['album']!, _albumMeta),
      );
    }
    if (data.containsKey('album_id')) {
      context.handle(
        _albumIdMeta,
        albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta),
      );
    }
    if (data.containsKey('folder_id')) {
      context.handle(
        _folderIdMeta,
        folderId.isAcceptableOrUnknown(data['folder_id']!, _folderIdMeta),
      );
    }
    if (data.containsKey('folder_name')) {
      context.handle(
        _folderNameMeta,
        folderName.isAcceptableOrUnknown(data['folder_name']!, _folderNameMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    }
    if (data.containsKey('track_number')) {
      context.handle(
        _trackNumberMeta,
        trackNumber.isAcceptableOrUnknown(
          data['track_number']!,
          _trackNumberMeta,
        ),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('modified_at')) {
      context.handle(
        _modifiedAtMeta,
        modifiedAt.isAcceptableOrUnknown(data['modified_at']!, _modifiedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_modifiedAtMeta);
    }
    if (data.containsKey('indexed_at')) {
      context.handle(
        _indexedAtMeta,
        indexedAt.isAcceptableOrUnknown(data['indexed_at']!, _indexedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_indexedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uri};
  @override
  MediaLibraryItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaLibraryItem(
      uri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uri'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      )!,
      album: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album'],
      )!,
      albumId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_id'],
      )!,
      folderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_id'],
      )!,
      folderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_name'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      trackNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_number'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      modifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}modified_at'],
      )!,
      indexedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}indexed_at'],
      )!,
    );
  }

  @override
  $MediaLibraryItemsTable createAlias(String alias) {
    return $MediaLibraryItemsTable(attachedDatabase, alias);
  }
}

class MediaLibraryItem extends DataClass
    implements Insertable<MediaLibraryItem> {
  final String uri;
  final String path;
  final String kind;
  final String title;
  final String artist;
  final String album;
  final String albumId;
  final String folderId;
  final String folderName;
  final int durationMs;
  final int sizeBytes;
  final int width;
  final int height;
  final int trackNumber;
  final bool isFavorite;
  final DateTime modifiedAt;
  final DateTime indexedAt;
  const MediaLibraryItem({
    required this.uri,
    required this.path,
    required this.kind,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    required this.folderId,
    required this.folderName,
    required this.durationMs,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.trackNumber,
    required this.isFavorite,
    required this.modifiedAt,
    required this.indexedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uri'] = Variable<String>(uri);
    map['path'] = Variable<String>(path);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['artist'] = Variable<String>(artist);
    map['album'] = Variable<String>(album);
    map['album_id'] = Variable<String>(albumId);
    map['folder_id'] = Variable<String>(folderId);
    map['folder_name'] = Variable<String>(folderName);
    map['duration_ms'] = Variable<int>(durationMs);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    map['track_number'] = Variable<int>(trackNumber);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['modified_at'] = Variable<DateTime>(modifiedAt);
    map['indexed_at'] = Variable<DateTime>(indexedAt);
    return map;
  }

  MediaLibraryItemsCompanion toCompanion(bool nullToAbsent) {
    return MediaLibraryItemsCompanion(
      uri: Value(uri),
      path: Value(path),
      kind: Value(kind),
      title: Value(title),
      artist: Value(artist),
      album: Value(album),
      albumId: Value(albumId),
      folderId: Value(folderId),
      folderName: Value(folderName),
      durationMs: Value(durationMs),
      sizeBytes: Value(sizeBytes),
      width: Value(width),
      height: Value(height),
      trackNumber: Value(trackNumber),
      isFavorite: Value(isFavorite),
      modifiedAt: Value(modifiedAt),
      indexedAt: Value(indexedAt),
    );
  }

  factory MediaLibraryItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaLibraryItem(
      uri: serializer.fromJson<String>(json['uri']),
      path: serializer.fromJson<String>(json['path']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String>(json['artist']),
      album: serializer.fromJson<String>(json['album']),
      albumId: serializer.fromJson<String>(json['albumId']),
      folderId: serializer.fromJson<String>(json['folderId']),
      folderName: serializer.fromJson<String>(json['folderName']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      trackNumber: serializer.fromJson<int>(json['trackNumber']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      modifiedAt: serializer.fromJson<DateTime>(json['modifiedAt']),
      indexedAt: serializer.fromJson<DateTime>(json['indexedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uri': serializer.toJson<String>(uri),
      'path': serializer.toJson<String>(path),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String>(artist),
      'album': serializer.toJson<String>(album),
      'albumId': serializer.toJson<String>(albumId),
      'folderId': serializer.toJson<String>(folderId),
      'folderName': serializer.toJson<String>(folderName),
      'durationMs': serializer.toJson<int>(durationMs),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'trackNumber': serializer.toJson<int>(trackNumber),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'modifiedAt': serializer.toJson<DateTime>(modifiedAt),
      'indexedAt': serializer.toJson<DateTime>(indexedAt),
    };
  }

  MediaLibraryItem copyWith({
    String? uri,
    String? path,
    String? kind,
    String? title,
    String? artist,
    String? album,
    String? albumId,
    String? folderId,
    String? folderName,
    int? durationMs,
    int? sizeBytes,
    int? width,
    int? height,
    int? trackNumber,
    bool? isFavorite,
    DateTime? modifiedAt,
    DateTime? indexedAt,
  }) => MediaLibraryItem(
    uri: uri ?? this.uri,
    path: path ?? this.path,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    artist: artist ?? this.artist,
    album: album ?? this.album,
    albumId: albumId ?? this.albumId,
    folderId: folderId ?? this.folderId,
    folderName: folderName ?? this.folderName,
    durationMs: durationMs ?? this.durationMs,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    width: width ?? this.width,
    height: height ?? this.height,
    trackNumber: trackNumber ?? this.trackNumber,
    isFavorite: isFavorite ?? this.isFavorite,
    modifiedAt: modifiedAt ?? this.modifiedAt,
    indexedAt: indexedAt ?? this.indexedAt,
  );
  MediaLibraryItem copyWithCompanion(MediaLibraryItemsCompanion data) {
    return MediaLibraryItem(
      uri: data.uri.present ? data.uri.value : this.uri,
      path: data.path.present ? data.path.value : this.path,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      album: data.album.present ? data.album.value : this.album,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      folderId: data.folderId.present ? data.folderId.value : this.folderId,
      folderName: data.folderName.present
          ? data.folderName.value
          : this.folderName,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      trackNumber: data.trackNumber.present
          ? data.trackNumber.value
          : this.trackNumber,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      modifiedAt: data.modifiedAt.present
          ? data.modifiedAt.value
          : this.modifiedAt,
      indexedAt: data.indexedAt.present ? data.indexedAt.value : this.indexedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaLibraryItem(')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('albumId: $albumId, ')
          ..write('folderId: $folderId, ')
          ..write('folderName: $folderName, ')
          ..write('durationMs: $durationMs, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('indexedAt: $indexedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    uri,
    path,
    kind,
    title,
    artist,
    album,
    albumId,
    folderId,
    folderName,
    durationMs,
    sizeBytes,
    width,
    height,
    trackNumber,
    isFavorite,
    modifiedAt,
    indexedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaLibraryItem &&
          other.uri == this.uri &&
          other.path == this.path &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.album == this.album &&
          other.albumId == this.albumId &&
          other.folderId == this.folderId &&
          other.folderName == this.folderName &&
          other.durationMs == this.durationMs &&
          other.sizeBytes == this.sizeBytes &&
          other.width == this.width &&
          other.height == this.height &&
          other.trackNumber == this.trackNumber &&
          other.isFavorite == this.isFavorite &&
          other.modifiedAt == this.modifiedAt &&
          other.indexedAt == this.indexedAt);
}

class MediaLibraryItemsCompanion extends UpdateCompanion<MediaLibraryItem> {
  final Value<String> uri;
  final Value<String> path;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> artist;
  final Value<String> album;
  final Value<String> albumId;
  final Value<String> folderId;
  final Value<String> folderName;
  final Value<int> durationMs;
  final Value<int> sizeBytes;
  final Value<int> width;
  final Value<int> height;
  final Value<int> trackNumber;
  final Value<bool> isFavorite;
  final Value<DateTime> modifiedAt;
  final Value<DateTime> indexedAt;
  final Value<int> rowid;
  const MediaLibraryItemsCompanion({
    this.uri = const Value.absent(),
    this.path = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.albumId = const Value.absent(),
    this.folderId = const Value.absent(),
    this.folderName = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.modifiedAt = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaLibraryItemsCompanion.insert({
    required String uri,
    required String path,
    required String kind,
    required String title,
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.albumId = const Value.absent(),
    this.folderId = const Value.absent(),
    this.folderName = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.isFavorite = const Value.absent(),
    required DateTime modifiedAt,
    required DateTime indexedAt,
    this.rowid = const Value.absent(),
  }) : uri = Value(uri),
       path = Value(path),
       kind = Value(kind),
       title = Value(title),
       modifiedAt = Value(modifiedAt),
       indexedAt = Value(indexedAt);
  static Insertable<MediaLibraryItem> custom({
    Expression<String>? uri,
    Expression<String>? path,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? album,
    Expression<String>? albumId,
    Expression<String>? folderId,
    Expression<String>? folderName,
    Expression<int>? durationMs,
    Expression<int>? sizeBytes,
    Expression<int>? width,
    Expression<int>? height,
    Expression<int>? trackNumber,
    Expression<bool>? isFavorite,
    Expression<DateTime>? modifiedAt,
    Expression<DateTime>? indexedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uri != null) 'uri': uri,
      if (path != null) 'path': path,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      if (albumId != null) 'album_id': albumId,
      if (folderId != null) 'folder_id': folderId,
      if (folderName != null) 'folder_name': folderName,
      if (durationMs != null) 'duration_ms': durationMs,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (trackNumber != null) 'track_number': trackNumber,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (modifiedAt != null) 'modified_at': modifiedAt,
      if (indexedAt != null) 'indexed_at': indexedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaLibraryItemsCompanion copyWith({
    Value<String>? uri,
    Value<String>? path,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? artist,
    Value<String>? album,
    Value<String>? albumId,
    Value<String>? folderId,
    Value<String>? folderName,
    Value<int>? durationMs,
    Value<int>? sizeBytes,
    Value<int>? width,
    Value<int>? height,
    Value<int>? trackNumber,
    Value<bool>? isFavorite,
    Value<DateTime>? modifiedAt,
    Value<DateTime>? indexedAt,
    Value<int>? rowid,
  }) {
    return MediaLibraryItemsCompanion(
      uri: uri ?? this.uri,
      path: path ?? this.path,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumId: albumId ?? this.albumId,
      folderId: folderId ?? this.folderId,
      folderName: folderName ?? this.folderName,
      durationMs: durationMs ?? this.durationMs,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      trackNumber: trackNumber ?? this.trackNumber,
      isFavorite: isFavorite ?? this.isFavorite,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      indexedAt: indexedAt ?? this.indexedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uri.present) {
      map['uri'] = Variable<String>(uri.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (album.present) {
      map['album'] = Variable<String>(album.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<String>(albumId.value);
    }
    if (folderId.present) {
      map['folder_id'] = Variable<String>(folderId.value);
    }
    if (folderName.present) {
      map['folder_name'] = Variable<String>(folderName.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (trackNumber.present) {
      map['track_number'] = Variable<int>(trackNumber.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (modifiedAt.present) {
      map['modified_at'] = Variable<DateTime>(modifiedAt.value);
    }
    if (indexedAt.present) {
      map['indexed_at'] = Variable<DateTime>(indexedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MediaLibraryItemsCompanion(')
          ..write('uri: $uri, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('albumId: $albumId, ')
          ..write('folderId: $folderId, ')
          ..write('folderName: $folderName, ')
          ..write('durationMs: $durationMs, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('modifiedAt: $modifiedAt, ')
          ..write('indexedAt: $indexedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DashboardModulesTable dashboardModules = $DashboardModulesTable(
    this,
  );
  late final $ActivityLogsTable activityLogs = $ActivityLogsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $InstalledMiniAppsTable installedMiniApps =
      $InstalledMiniAppsTable(this);
  late final $MiniAppStorageTable miniAppStorage = $MiniAppStorageTable(this);
  late final $MiniAppPermissionsTable miniAppPermissions =
      $MiniAppPermissionsTable(this);
  late final $MiniAppPermissionGrantsTable miniAppPermissionGrants =
      $MiniAppPermissionGrantsTable(this);
  late final $MiniAppInstallLogsTable miniAppInstallLogs =
      $MiniAppInstallLogsTable(this);
  late final $MiniAppRecentsTable miniAppRecents = $MiniAppRecentsTable(this);
  late final $MiniAppCssOverridesTable miniAppCssOverrides =
      $MiniAppCssOverridesTable(this);
  late final $RegistryCacheEntriesTable registryCacheEntries =
      $RegistryCacheEntriesTable(this);
  late final $NotificationEntriesTable notificationEntries =
      $NotificationEntriesTable(this);
  late final $NoteEntriesTable noteEntries = $NoteEntriesTable(this);
  late final $CalendarEventsTable calendarEvents = $CalendarEventsTable(this);
  late final $CalendarHistoryTable calendarHistory = $CalendarHistoryTable(
    this,
  );
  late final $CalendarBookmarksTable calendarBookmarks =
      $CalendarBookmarksTable(this);
  late final $ExpenseEntriesTable expenseEntries = $ExpenseEntriesTable(this);
  late final $BrowserBookmarksTable browserBookmarks = $BrowserBookmarksTable(
    this,
  );
  late final $BrowserHistoryTable browserHistory = $BrowserHistoryTable(this);
  late final $MapBookmarksTable mapBookmarks = $MapBookmarksTable(this);
  late final $AiProvidersTable aiProviders = $AiProvidersTable(this);
  late final $LocalAiModelsTable localAiModels = $LocalAiModelsTable(this);
  late final $MediaPlaylistsTable mediaPlaylists = $MediaPlaylistsTable(this);
  late final $MediaPlaybackStatesTable mediaPlaybackStates =
      $MediaPlaybackStatesTable(this);
  late final $CommunicationShortcutsTable communicationShortcuts =
      $CommunicationShortcutsTable(this);
  late final $ConverterRecordsTable converterRecords = $ConverterRecordsTable(
    this,
  );
  late final $PdfLibraryItemsTable pdfLibraryItems = $PdfLibraryItemsTable(
    this,
  );
  late final $MediaLibraryItemsTable mediaLibraryItems =
      $MediaLibraryItemsTable(this);
  late final Index idxDashboardOrder = Index(
    'idx_dashboard_order',
    'CREATE INDEX idx_dashboard_order ON dashboard_modules (is_hidden, sort_order)',
  );
  late final Index idxActivityCreated = Index(
    'idx_activity_created',
    'CREATE INDEX idx_activity_created ON activity_logs (created_at)',
  );
  late final Index idxMiniappEnabled = Index(
    'idx_miniapp_enabled',
    'CREATE INDEX idx_miniapp_enabled ON installed_mini_apps (is_enabled)',
  );
  late final Index idxInstallLogsApp = Index(
    'idx_install_logs_app',
    'CREATE INDEX idx_install_logs_app ON mini_app_install_logs (app_id, created_at)',
  );
  late final Index idxMiniappRecentsUpdated = Index(
    'idx_miniapp_recents_updated',
    'CREATE INDEX idx_miniapp_recents_updated ON mini_app_recents (updated_at)',
  );
  late final Index idxRegistryCategory = Index(
    'idx_registry_category',
    'CREATE INDEX idx_registry_category ON registry_cache_entries (category, is_featured)',
  );
  late final Index idxNotificationsState = Index(
    'idx_notifications_state',
    'CREATE INDEX idx_notifications_state ON notification_entries (is_read, created_at)',
  );
  late final Index idxNotesUpdated = Index(
    'idx_notes_updated',
    'CREATE INDEX idx_notes_updated ON note_entries (is_pinned, updated_at)',
  );
  late final Index idxCalendarStart = Index(
    'idx_calendar_start',
    'CREATE INDEX idx_calendar_start ON calendar_events (start_time)',
  );
  late final Index idxCalendarHistoryViewed = Index(
    'idx_calendar_history_viewed',
    'CREATE INDEX idx_calendar_history_viewed ON calendar_history (viewed_at)',
  );
  late final Index idxExpensesOccurred = Index(
    'idx_expenses_occurred',
    'CREATE INDEX idx_expenses_occurred ON expense_entries (occurred_at, category)',
  );
  late final Index idxBrowserHistoryVisited = Index(
    'idx_browser_history_visited',
    'CREATE INDEX idx_browser_history_visited ON browser_history (visited_at)',
  );
  late final Index idxConverterCreated = Index(
    'idx_converter_created',
    'CREATE INDEX idx_converter_created ON converter_records (is_favorite, created_at)',
  );
  late final Index idxPdfLibraryRecent = Index(
    'idx_pdf_library_recent',
    'CREATE INDEX idx_pdf_library_recent ON pdf_library_items (is_starred, last_opened_at, modified_at)',
  );
  late final Index idxMediaLibraryKind = Index(
    'idx_media_library_kind',
    'CREATE INDEX idx_media_library_kind ON media_library_items (kind, modified_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    dashboardModules,
    activityLogs,
    appSettings,
    installedMiniApps,
    miniAppStorage,
    miniAppPermissions,
    miniAppPermissionGrants,
    miniAppInstallLogs,
    miniAppRecents,
    miniAppCssOverrides,
    registryCacheEntries,
    notificationEntries,
    noteEntries,
    calendarEvents,
    calendarHistory,
    calendarBookmarks,
    expenseEntries,
    browserBookmarks,
    browserHistory,
    mapBookmarks,
    aiProviders,
    localAiModels,
    mediaPlaylists,
    mediaPlaybackStates,
    communicationShortcuts,
    converterRecords,
    pdfLibraryItems,
    mediaLibraryItems,
    idxDashboardOrder,
    idxActivityCreated,
    idxMiniappEnabled,
    idxInstallLogsApp,
    idxMiniappRecentsUpdated,
    idxRegistryCategory,
    idxNotificationsState,
    idxNotesUpdated,
    idxCalendarStart,
    idxCalendarHistoryViewed,
    idxExpensesOccurred,
    idxBrowserHistoryVisited,
    idxConverterCreated,
    idxPdfLibraryRecent,
    idxMediaLibraryKind,
  ];
}

typedef $$DashboardModulesTableCreateCompanionBuilder =
    DashboardModulesCompanion Function({
      required String id,
      required String title,
      required String subtitle,
      required String category,
      required String route,
      required String iconKey,
      Value<bool> isPinned,
      Value<bool> isHidden,
      Value<int> sortOrder,
      Value<bool> isBuiltIn,
      Value<bool> offlineReady,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$DashboardModulesTableUpdateCompanionBuilder =
    DashboardModulesCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> subtitle,
      Value<String> category,
      Value<String> route,
      Value<String> iconKey,
      Value<bool> isPinned,
      Value<bool> isHidden,
      Value<int> sortOrder,
      Value<bool> isBuiltIn,
      Value<bool> offlineReady,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DashboardModulesTableFilterComposer
    extends Composer<_$AppDatabase, $DashboardModulesTable> {
  $$DashboardModulesTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get offlineReady => $composableBuilder(
    column: $table.offlineReady,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DashboardModulesTableOrderingComposer
    extends Composer<_$AppDatabase, $DashboardModulesTable> {
  $$DashboardModulesTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconKey => $composableBuilder(
    column: $table.iconKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get offlineReady => $composableBuilder(
    column: $table.offlineReady,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DashboardModulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DashboardModulesTable> {
  $$DashboardModulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumn<String> get iconKey =>
      $composableBuilder(column: $table.iconKey, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<bool> get isHidden =>
      $composableBuilder(column: $table.isHidden, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);

  GeneratedColumn<bool> get offlineReady => $composableBuilder(
    column: $table.offlineReady,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DashboardModulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DashboardModulesTable,
          DashboardModule,
          $$DashboardModulesTableFilterComposer,
          $$DashboardModulesTableOrderingComposer,
          $$DashboardModulesTableAnnotationComposer,
          $$DashboardModulesTableCreateCompanionBuilder,
          $$DashboardModulesTableUpdateCompanionBuilder,
          (
            DashboardModule,
            BaseReferences<
              _$AppDatabase,
              $DashboardModulesTable,
              DashboardModule
            >,
          ),
          DashboardModule,
          PrefetchHooks Function()
        > {
  $$DashboardModulesTableTableManager(
    _$AppDatabase db,
    $DashboardModulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DashboardModulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DashboardModulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DashboardModulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> subtitle = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> route = const Value.absent(),
                Value<String> iconKey = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<bool> offlineReady = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DashboardModulesCompanion(
                id: id,
                title: title,
                subtitle: subtitle,
                category: category,
                route: route,
                iconKey: iconKey,
                isPinned: isPinned,
                isHidden: isHidden,
                sortOrder: sortOrder,
                isBuiltIn: isBuiltIn,
                offlineReady: offlineReady,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String subtitle,
                required String category,
                required String route,
                required String iconKey,
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<bool> offlineReady = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DashboardModulesCompanion.insert(
                id: id,
                title: title,
                subtitle: subtitle,
                category: category,
                route: route,
                iconKey: iconKey,
                isPinned: isPinned,
                isHidden: isHidden,
                sortOrder: sortOrder,
                isBuiltIn: isBuiltIn,
                offlineReady: offlineReady,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DashboardModulesTable, DashboardModule>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DashboardModulesTable,
                    DashboardModule
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DashboardModulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DashboardModulesTable,
      DashboardModule,
      $$DashboardModulesTableFilterComposer,
      $$DashboardModulesTableOrderingComposer,
      $$DashboardModulesTableAnnotationComposer,
      $$DashboardModulesTableCreateCompanionBuilder,
      $$DashboardModulesTableUpdateCompanionBuilder,
      (
        DashboardModule,
        BaseReferences<_$AppDatabase, $DashboardModulesTable, DashboardModule>,
      ),
      DashboardModule,
      PrefetchHooks Function()
    >;
typedef $$ActivityLogsTableCreateCompanionBuilder =
    ActivityLogsCompanion Function({
      Value<int> id,
      required String moduleId,
      required String actionTitle,
      Value<String> subtitle,
      required String route,
      required DateTime createdAt,
    });
typedef $$ActivityLogsTableUpdateCompanionBuilder =
    ActivityLogsCompanion Function({
      Value<int> id,
      Value<String> moduleId,
      Value<String> actionTitle,
      Value<String> subtitle,
      Value<String> route,
      Value<DateTime> createdAt,
    });

class $$ActivityLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityLogsTable> {
  $$ActivityLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moduleId => $composableBuilder(
    column: $table.moduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionTitle => $composableBuilder(
    column: $table.actionTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActivityLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityLogsTable> {
  $$ActivityLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moduleId => $composableBuilder(
    column: $table.moduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionTitle => $composableBuilder(
    column: $table.actionTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActivityLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityLogsTable> {
  $$ActivityLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get moduleId =>
      $composableBuilder(column: $table.moduleId, builder: (column) => column);

  GeneratedColumn<String> get actionTitle => $composableBuilder(
    column: $table.actionTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ActivityLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActivityLogsTable,
          ActivityLog,
          $$ActivityLogsTableFilterComposer,
          $$ActivityLogsTableOrderingComposer,
          $$ActivityLogsTableAnnotationComposer,
          $$ActivityLogsTableCreateCompanionBuilder,
          $$ActivityLogsTableUpdateCompanionBuilder,
          (
            ActivityLog,
            BaseReferences<_$AppDatabase, $ActivityLogsTable, ActivityLog>,
          ),
          ActivityLog,
          PrefetchHooks Function()
        > {
  $$ActivityLogsTableTableManager(_$AppDatabase db, $ActivityLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> moduleId = const Value.absent(),
                Value<String> actionTitle = const Value.absent(),
                Value<String> subtitle = const Value.absent(),
                Value<String> route = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ActivityLogsCompanion(
                id: id,
                moduleId: moduleId,
                actionTitle: actionTitle,
                subtitle: subtitle,
                route: route,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String moduleId,
                required String actionTitle,
                Value<String> subtitle = const Value.absent(),
                required String route,
                required DateTime createdAt,
              }) => ActivityLogsCompanion.insert(
                id: id,
                moduleId: moduleId,
                actionTitle: actionTitle,
                subtitle: subtitle,
                route: route,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActivityLogsTable, ActivityLog>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ActivityLogsTable,
                    ActivityLog
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActivityLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActivityLogsTable,
      ActivityLog,
      $$ActivityLogsTableFilterComposer,
      $$ActivityLogsTableOrderingComposer,
      $$ActivityLogsTableAnnotationComposer,
      $$ActivityLogsTableCreateCompanionBuilder,
      $$ActivityLogsTableUpdateCompanionBuilder,
      (
        ActivityLog,
        BaseReferences<_$AppDatabase, $ActivityLogsTable, ActivityLog>,
      ),
      ActivityLog,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$InstalledMiniAppsTableCreateCompanionBuilder =
    InstalledMiniAppsCompanion Function({
      required String id,
      required String name,
      required String version,
      Value<String?> previousVersion,
      required String developer,
      required String description,
      required String type,
      required String entry,
      required String minimumHostVersion,
      Value<String> permissionsJson,
      Value<bool> networkAllowed,
      Value<bool> offlineCapable,
      Value<String?> iconPath,
      required String license,
      required String installPath,
      Value<String?> backupPath,
      required String sha256,
      Value<String?> sourceUrl,
      Value<String> manifestJson,
      Value<bool> isEnabled,
      required DateTime installedAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$InstalledMiniAppsTableUpdateCompanionBuilder =
    InstalledMiniAppsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> version,
      Value<String?> previousVersion,
      Value<String> developer,
      Value<String> description,
      Value<String> type,
      Value<String> entry,
      Value<String> minimumHostVersion,
      Value<String> permissionsJson,
      Value<bool> networkAllowed,
      Value<bool> offlineCapable,
      Value<String?> iconPath,
      Value<String> license,
      Value<String> installPath,
      Value<String?> backupPath,
      Value<String> sha256,
      Value<String?> sourceUrl,
      Value<String> manifestJson,
      Value<bool> isEnabled,
      Value<DateTime> installedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$InstalledMiniAppsTableFilterComposer
    extends Composer<_$AppDatabase, $InstalledMiniAppsTable> {
  $$InstalledMiniAppsTableFilterComposer({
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

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousVersion => $composableBuilder(
    column: $table.previousVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get developer => $composableBuilder(
    column: $table.developer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entry => $composableBuilder(
    column: $table.entry,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get minimumHostVersion => $composableBuilder(
    column: $table.minimumHostVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get networkAllowed => $composableBuilder(
    column: $table.networkAllowed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get offlineCapable => $composableBuilder(
    column: $table.offlineCapable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconPath => $composableBuilder(
    column: $table.iconPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get installPath => $composableBuilder(
    column: $table.installPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backupPath => $composableBuilder(
    column: $table.backupPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manifestJson => $composableBuilder(
    column: $table.manifestJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$InstalledMiniAppsTableOrderingComposer
    extends Composer<_$AppDatabase, $InstalledMiniAppsTable> {
  $$InstalledMiniAppsTableOrderingComposer({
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

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousVersion => $composableBuilder(
    column: $table.previousVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get developer => $composableBuilder(
    column: $table.developer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entry => $composableBuilder(
    column: $table.entry,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get minimumHostVersion => $composableBuilder(
    column: $table.minimumHostVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get networkAllowed => $composableBuilder(
    column: $table.networkAllowed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get offlineCapable => $composableBuilder(
    column: $table.offlineCapable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconPath => $composableBuilder(
    column: $table.iconPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get installPath => $composableBuilder(
    column: $table.installPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backupPath => $composableBuilder(
    column: $table.backupPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manifestJson => $composableBuilder(
    column: $table.manifestJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$InstalledMiniAppsTableAnnotationComposer
    extends Composer<_$AppDatabase, $InstalledMiniAppsTable> {
  $$InstalledMiniAppsTableAnnotationComposer({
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

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get previousVersion => $composableBuilder(
    column: $table.previousVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get developer =>
      $composableBuilder(column: $table.developer, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get entry =>
      $composableBuilder(column: $table.entry, builder: (column) => column);

  GeneratedColumn<String> get minimumHostVersion => $composableBuilder(
    column: $table.minimumHostVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get networkAllowed => $composableBuilder(
    column: $table.networkAllowed,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get offlineCapable => $composableBuilder(
    column: $table.offlineCapable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconPath =>
      $composableBuilder(column: $table.iconPath, builder: (column) => column);

  GeneratedColumn<String> get license =>
      $composableBuilder(column: $table.license, builder: (column) => column);

  GeneratedColumn<String> get installPath => $composableBuilder(
    column: $table.installPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backupPath => $composableBuilder(
    column: $table.backupPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => column);

  GeneratedColumn<String> get manifestJson => $composableBuilder(
    column: $table.manifestJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<DateTime> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$InstalledMiniAppsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $InstalledMiniAppsTable,
          InstalledMiniApp,
          $$InstalledMiniAppsTableFilterComposer,
          $$InstalledMiniAppsTableOrderingComposer,
          $$InstalledMiniAppsTableAnnotationComposer,
          $$InstalledMiniAppsTableCreateCompanionBuilder,
          $$InstalledMiniAppsTableUpdateCompanionBuilder,
          (
            InstalledMiniApp,
            BaseReferences<
              _$AppDatabase,
              $InstalledMiniAppsTable,
              InstalledMiniApp
            >,
          ),
          InstalledMiniApp,
          PrefetchHooks Function()
        > {
  $$InstalledMiniAppsTableTableManager(
    _$AppDatabase db,
    $InstalledMiniAppsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InstalledMiniAppsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InstalledMiniAppsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InstalledMiniAppsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<String?> previousVersion = const Value.absent(),
                Value<String> developer = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> entry = const Value.absent(),
                Value<String> minimumHostVersion = const Value.absent(),
                Value<String> permissionsJson = const Value.absent(),
                Value<bool> networkAllowed = const Value.absent(),
                Value<bool> offlineCapable = const Value.absent(),
                Value<String?> iconPath = const Value.absent(),
                Value<String> license = const Value.absent(),
                Value<String> installPath = const Value.absent(),
                Value<String?> backupPath = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<String?> sourceUrl = const Value.absent(),
                Value<String> manifestJson = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<DateTime> installedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => InstalledMiniAppsCompanion(
                id: id,
                name: name,
                version: version,
                previousVersion: previousVersion,
                developer: developer,
                description: description,
                type: type,
                entry: entry,
                minimumHostVersion: minimumHostVersion,
                permissionsJson: permissionsJson,
                networkAllowed: networkAllowed,
                offlineCapable: offlineCapable,
                iconPath: iconPath,
                license: license,
                installPath: installPath,
                backupPath: backupPath,
                sha256: sha256,
                sourceUrl: sourceUrl,
                manifestJson: manifestJson,
                isEnabled: isEnabled,
                installedAt: installedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String version,
                Value<String?> previousVersion = const Value.absent(),
                required String developer,
                required String description,
                required String type,
                required String entry,
                required String minimumHostVersion,
                Value<String> permissionsJson = const Value.absent(),
                Value<bool> networkAllowed = const Value.absent(),
                Value<bool> offlineCapable = const Value.absent(),
                Value<String?> iconPath = const Value.absent(),
                required String license,
                required String installPath,
                Value<String?> backupPath = const Value.absent(),
                required String sha256,
                Value<String?> sourceUrl = const Value.absent(),
                Value<String> manifestJson = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                required DateTime installedAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => InstalledMiniAppsCompanion.insert(
                id: id,
                name: name,
                version: version,
                previousVersion: previousVersion,
                developer: developer,
                description: description,
                type: type,
                entry: entry,
                minimumHostVersion: minimumHostVersion,
                permissionsJson: permissionsJson,
                networkAllowed: networkAllowed,
                offlineCapable: offlineCapable,
                iconPath: iconPath,
                license: license,
                installPath: installPath,
                backupPath: backupPath,
                sha256: sha256,
                sourceUrl: sourceUrl,
                manifestJson: manifestJson,
                isEnabled: isEnabled,
                installedAt: installedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$InstalledMiniAppsTable, InstalledMiniApp>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $InstalledMiniAppsTable,
                    InstalledMiniApp
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$InstalledMiniAppsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $InstalledMiniAppsTable,
      InstalledMiniApp,
      $$InstalledMiniAppsTableFilterComposer,
      $$InstalledMiniAppsTableOrderingComposer,
      $$InstalledMiniAppsTableAnnotationComposer,
      $$InstalledMiniAppsTableCreateCompanionBuilder,
      $$InstalledMiniAppsTableUpdateCompanionBuilder,
      (
        InstalledMiniApp,
        BaseReferences<
          _$AppDatabase,
          $InstalledMiniAppsTable,
          InstalledMiniApp
        >,
      ),
      InstalledMiniApp,
      PrefetchHooks Function()
    >;
typedef $$MiniAppStorageTableCreateCompanionBuilder =
    MiniAppStorageCompanion Function({
      required String appId,
      required String storageKey,
      required String storageValue,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MiniAppStorageTableUpdateCompanionBuilder =
    MiniAppStorageCompanion Function({
      Value<String> appId,
      Value<String> storageKey,
      Value<String> storageValue,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MiniAppStorageTableFilterComposer
    extends Composer<_$AppDatabase, $MiniAppStorageTable> {
  $$MiniAppStorageTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storageKey => $composableBuilder(
    column: $table.storageKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get storageValue => $composableBuilder(
    column: $table.storageValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MiniAppStorageTableOrderingComposer
    extends Composer<_$AppDatabase, $MiniAppStorageTable> {
  $$MiniAppStorageTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storageKey => $composableBuilder(
    column: $table.storageKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get storageValue => $composableBuilder(
    column: $table.storageValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MiniAppStorageTableAnnotationComposer
    extends Composer<_$AppDatabase, $MiniAppStorageTable> {
  $$MiniAppStorageTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get appId =>
      $composableBuilder(column: $table.appId, builder: (column) => column);

  GeneratedColumn<String> get storageKey => $composableBuilder(
    column: $table.storageKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get storageValue => $composableBuilder(
    column: $table.storageValue,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MiniAppStorageTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MiniAppStorageTable,
          MiniAppStorageData,
          $$MiniAppStorageTableFilterComposer,
          $$MiniAppStorageTableOrderingComposer,
          $$MiniAppStorageTableAnnotationComposer,
          $$MiniAppStorageTableCreateCompanionBuilder,
          $$MiniAppStorageTableUpdateCompanionBuilder,
          (
            MiniAppStorageData,
            BaseReferences<
              _$AppDatabase,
              $MiniAppStorageTable,
              MiniAppStorageData
            >,
          ),
          MiniAppStorageData,
          PrefetchHooks Function()
        > {
  $$MiniAppStorageTableTableManager(
    _$AppDatabase db,
    $MiniAppStorageTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MiniAppStorageTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MiniAppStorageTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MiniAppStorageTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> appId = const Value.absent(),
                Value<String> storageKey = const Value.absent(),
                Value<String> storageValue = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MiniAppStorageCompanion(
                appId: appId,
                storageKey: storageKey,
                storageValue: storageValue,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String appId,
                required String storageKey,
                required String storageValue,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MiniAppStorageCompanion.insert(
                appId: appId,
                storageKey: storageKey,
                storageValue: storageValue,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MiniAppStorageTable, MiniAppStorageData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MiniAppStorageTable,
                    MiniAppStorageData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MiniAppStorageTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MiniAppStorageTable,
      MiniAppStorageData,
      $$MiniAppStorageTableFilterComposer,
      $$MiniAppStorageTableOrderingComposer,
      $$MiniAppStorageTableAnnotationComposer,
      $$MiniAppStorageTableCreateCompanionBuilder,
      $$MiniAppStorageTableUpdateCompanionBuilder,
      (
        MiniAppStorageData,
        BaseReferences<_$AppDatabase, $MiniAppStorageTable, MiniAppStorageData>,
      ),
      MiniAppStorageData,
      PrefetchHooks Function()
    >;
typedef $$MiniAppPermissionsTableCreateCompanionBuilder =
    MiniAppPermissionsCompanion Function({
      required String appId,
      required String permission,
      Value<bool> granted,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MiniAppPermissionsTableUpdateCompanionBuilder =
    MiniAppPermissionsCompanion Function({
      Value<String> appId,
      Value<String> permission,
      Value<bool> granted,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MiniAppPermissionsTableFilterComposer
    extends Composer<_$AppDatabase, $MiniAppPermissionsTable> {
  $$MiniAppPermissionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permission => $composableBuilder(
    column: $table.permission,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get granted => $composableBuilder(
    column: $table.granted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MiniAppPermissionsTableOrderingComposer
    extends Composer<_$AppDatabase, $MiniAppPermissionsTable> {
  $$MiniAppPermissionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permission => $composableBuilder(
    column: $table.permission,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get granted => $composableBuilder(
    column: $table.granted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MiniAppPermissionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MiniAppPermissionsTable> {
  $$MiniAppPermissionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get appId =>
      $composableBuilder(column: $table.appId, builder: (column) => column);

  GeneratedColumn<String> get permission => $composableBuilder(
    column: $table.permission,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get granted =>
      $composableBuilder(column: $table.granted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MiniAppPermissionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MiniAppPermissionsTable,
          MiniAppPermission,
          $$MiniAppPermissionsTableFilterComposer,
          $$MiniAppPermissionsTableOrderingComposer,
          $$MiniAppPermissionsTableAnnotationComposer,
          $$MiniAppPermissionsTableCreateCompanionBuilder,
          $$MiniAppPermissionsTableUpdateCompanionBuilder,
          (
            MiniAppPermission,
            BaseReferences<
              _$AppDatabase,
              $MiniAppPermissionsTable,
              MiniAppPermission
            >,
          ),
          MiniAppPermission,
          PrefetchHooks Function()
        > {
  $$MiniAppPermissionsTableTableManager(
    _$AppDatabase db,
    $MiniAppPermissionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MiniAppPermissionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MiniAppPermissionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MiniAppPermissionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> appId = const Value.absent(),
                Value<String> permission = const Value.absent(),
                Value<bool> granted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MiniAppPermissionsCompanion(
                appId: appId,
                permission: permission,
                granted: granted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String appId,
                required String permission,
                Value<bool> granted = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MiniAppPermissionsCompanion.insert(
                appId: appId,
                permission: permission,
                granted: granted,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MiniAppPermissionsTable, MiniAppPermission>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MiniAppPermissionsTable,
                    MiniAppPermission
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MiniAppPermissionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MiniAppPermissionsTable,
      MiniAppPermission,
      $$MiniAppPermissionsTableFilterComposer,
      $$MiniAppPermissionsTableOrderingComposer,
      $$MiniAppPermissionsTableAnnotationComposer,
      $$MiniAppPermissionsTableCreateCompanionBuilder,
      $$MiniAppPermissionsTableUpdateCompanionBuilder,
      (
        MiniAppPermission,
        BaseReferences<
          _$AppDatabase,
          $MiniAppPermissionsTable,
          MiniAppPermission
        >,
      ),
      MiniAppPermission,
      PrefetchHooks Function()
    >;
typedef $$MiniAppPermissionGrantsTableCreateCompanionBuilder =
    MiniAppPermissionGrantsCompanion Function({
      required String appId,
      required String permission,
      Value<String> state,
      required DateTime updatedAt,
      Value<DateTime?> lastUsedAt,
      Value<int> rowid,
    });
typedef $$MiniAppPermissionGrantsTableUpdateCompanionBuilder =
    MiniAppPermissionGrantsCompanion Function({
      Value<String> appId,
      Value<String> permission,
      Value<String> state,
      Value<DateTime> updatedAt,
      Value<DateTime?> lastUsedAt,
      Value<int> rowid,
    });

class $$MiniAppPermissionGrantsTableFilterComposer
    extends Composer<_$AppDatabase, $MiniAppPermissionGrantsTable> {
  $$MiniAppPermissionGrantsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permission => $composableBuilder(
    column: $table.permission,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MiniAppPermissionGrantsTableOrderingComposer
    extends Composer<_$AppDatabase, $MiniAppPermissionGrantsTable> {
  $$MiniAppPermissionGrantsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permission => $composableBuilder(
    column: $table.permission,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MiniAppPermissionGrantsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MiniAppPermissionGrantsTable> {
  $$MiniAppPermissionGrantsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get appId =>
      $composableBuilder(column: $table.appId, builder: (column) => column);

  GeneratedColumn<String> get permission => $composableBuilder(
    column: $table.permission,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$MiniAppPermissionGrantsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MiniAppPermissionGrantsTable,
          MiniAppPermissionGrant,
          $$MiniAppPermissionGrantsTableFilterComposer,
          $$MiniAppPermissionGrantsTableOrderingComposer,
          $$MiniAppPermissionGrantsTableAnnotationComposer,
          $$MiniAppPermissionGrantsTableCreateCompanionBuilder,
          $$MiniAppPermissionGrantsTableUpdateCompanionBuilder,
          (
            MiniAppPermissionGrant,
            BaseReferences<
              _$AppDatabase,
              $MiniAppPermissionGrantsTable,
              MiniAppPermissionGrant
            >,
          ),
          MiniAppPermissionGrant,
          PrefetchHooks Function()
        > {
  $$MiniAppPermissionGrantsTableTableManager(
    _$AppDatabase db,
    $MiniAppPermissionGrantsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MiniAppPermissionGrantsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$MiniAppPermissionGrantsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MiniAppPermissionGrantsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> appId = const Value.absent(),
                Value<String> permission = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MiniAppPermissionGrantsCompanion(
                appId: appId,
                permission: permission,
                state: state,
                updatedAt: updatedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String appId,
                required String permission,
                Value<String> state = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MiniAppPermissionGrantsCompanion.insert(
                appId: appId,
                permission: permission,
                state: state,
                updatedAt: updatedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $MiniAppPermissionGrantsTable,
                    MiniAppPermissionGrant
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MiniAppPermissionGrantsTable,
                    MiniAppPermissionGrant
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MiniAppPermissionGrantsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MiniAppPermissionGrantsTable,
      MiniAppPermissionGrant,
      $$MiniAppPermissionGrantsTableFilterComposer,
      $$MiniAppPermissionGrantsTableOrderingComposer,
      $$MiniAppPermissionGrantsTableAnnotationComposer,
      $$MiniAppPermissionGrantsTableCreateCompanionBuilder,
      $$MiniAppPermissionGrantsTableUpdateCompanionBuilder,
      (
        MiniAppPermissionGrant,
        BaseReferences<
          _$AppDatabase,
          $MiniAppPermissionGrantsTable,
          MiniAppPermissionGrant
        >,
      ),
      MiniAppPermissionGrant,
      PrefetchHooks Function()
    >;
typedef $$MiniAppInstallLogsTableCreateCompanionBuilder =
    MiniAppInstallLogsCompanion Function({
      Value<int> id,
      required String appId,
      required String action,
      required String version,
      required bool success,
      required String message,
      required DateTime createdAt,
    });
typedef $$MiniAppInstallLogsTableUpdateCompanionBuilder =
    MiniAppInstallLogsCompanion Function({
      Value<int> id,
      Value<String> appId,
      Value<String> action,
      Value<String> version,
      Value<bool> success,
      Value<String> message,
      Value<DateTime> createdAt,
    });

class $$MiniAppInstallLogsTableFilterComposer
    extends Composer<_$AppDatabase, $MiniAppInstallLogsTable> {
  $$MiniAppInstallLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get success => $composableBuilder(
    column: $table.success,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MiniAppInstallLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $MiniAppInstallLogsTable> {
  $$MiniAppInstallLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get success => $composableBuilder(
    column: $table.success,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MiniAppInstallLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MiniAppInstallLogsTable> {
  $$MiniAppInstallLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get appId =>
      $composableBuilder(column: $table.appId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get success =>
      $composableBuilder(column: $table.success, builder: (column) => column);

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MiniAppInstallLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MiniAppInstallLogsTable,
          MiniAppInstallLog,
          $$MiniAppInstallLogsTableFilterComposer,
          $$MiniAppInstallLogsTableOrderingComposer,
          $$MiniAppInstallLogsTableAnnotationComposer,
          $$MiniAppInstallLogsTableCreateCompanionBuilder,
          $$MiniAppInstallLogsTableUpdateCompanionBuilder,
          (
            MiniAppInstallLog,
            BaseReferences<
              _$AppDatabase,
              $MiniAppInstallLogsTable,
              MiniAppInstallLog
            >,
          ),
          MiniAppInstallLog,
          PrefetchHooks Function()
        > {
  $$MiniAppInstallLogsTableTableManager(
    _$AppDatabase db,
    $MiniAppInstallLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MiniAppInstallLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MiniAppInstallLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MiniAppInstallLogsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> appId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<bool> success = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => MiniAppInstallLogsCompanion(
                id: id,
                appId: appId,
                action: action,
                version: version,
                success: success,
                message: message,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String appId,
                required String action,
                required String version,
                required bool success,
                required String message,
                required DateTime createdAt,
              }) => MiniAppInstallLogsCompanion.insert(
                id: id,
                appId: appId,
                action: action,
                version: version,
                success: success,
                message: message,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MiniAppInstallLogsTable, MiniAppInstallLog>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MiniAppInstallLogsTable,
                    MiniAppInstallLog
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MiniAppInstallLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MiniAppInstallLogsTable,
      MiniAppInstallLog,
      $$MiniAppInstallLogsTableFilterComposer,
      $$MiniAppInstallLogsTableOrderingComposer,
      $$MiniAppInstallLogsTableAnnotationComposer,
      $$MiniAppInstallLogsTableCreateCompanionBuilder,
      $$MiniAppInstallLogsTableUpdateCompanionBuilder,
      (
        MiniAppInstallLog,
        BaseReferences<
          _$AppDatabase,
          $MiniAppInstallLogsTable,
          MiniAppInstallLog
        >,
      ),
      MiniAppInstallLog,
      PrefetchHooks Function()
    >;
typedef $$MiniAppRecentsTableCreateCompanionBuilder =
    MiniAppRecentsCompanion Function({
      required String appId,
      required String appName,
      required String appType,
      Value<String?> iconPath,
      Value<String?> lastUrl,
      Value<String?> snapshotPath,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MiniAppRecentsTableUpdateCompanionBuilder =
    MiniAppRecentsCompanion Function({
      Value<String> appId,
      Value<String> appName,
      Value<String> appType,
      Value<String?> iconPath,
      Value<String?> lastUrl,
      Value<String?> snapshotPath,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MiniAppRecentsTableFilterComposer
    extends Composer<_$AppDatabase, $MiniAppRecentsTable> {
  $$MiniAppRecentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appName => $composableBuilder(
    column: $table.appName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appType => $composableBuilder(
    column: $table.appType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconPath => $composableBuilder(
    column: $table.iconPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastUrl => $composableBuilder(
    column: $table.lastUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotPath => $composableBuilder(
    column: $table.snapshotPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MiniAppRecentsTableOrderingComposer
    extends Composer<_$AppDatabase, $MiniAppRecentsTable> {
  $$MiniAppRecentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appName => $composableBuilder(
    column: $table.appName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appType => $composableBuilder(
    column: $table.appType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconPath => $composableBuilder(
    column: $table.iconPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastUrl => $composableBuilder(
    column: $table.lastUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotPath => $composableBuilder(
    column: $table.snapshotPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MiniAppRecentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MiniAppRecentsTable> {
  $$MiniAppRecentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get appId =>
      $composableBuilder(column: $table.appId, builder: (column) => column);

  GeneratedColumn<String> get appName =>
      $composableBuilder(column: $table.appName, builder: (column) => column);

  GeneratedColumn<String> get appType =>
      $composableBuilder(column: $table.appType, builder: (column) => column);

  GeneratedColumn<String> get iconPath =>
      $composableBuilder(column: $table.iconPath, builder: (column) => column);

  GeneratedColumn<String> get lastUrl =>
      $composableBuilder(column: $table.lastUrl, builder: (column) => column);

  GeneratedColumn<String> get snapshotPath => $composableBuilder(
    column: $table.snapshotPath,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MiniAppRecentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MiniAppRecentsTable,
          MiniAppRecent,
          $$MiniAppRecentsTableFilterComposer,
          $$MiniAppRecentsTableOrderingComposer,
          $$MiniAppRecentsTableAnnotationComposer,
          $$MiniAppRecentsTableCreateCompanionBuilder,
          $$MiniAppRecentsTableUpdateCompanionBuilder,
          (
            MiniAppRecent,
            BaseReferences<_$AppDatabase, $MiniAppRecentsTable, MiniAppRecent>,
          ),
          MiniAppRecent,
          PrefetchHooks Function()
        > {
  $$MiniAppRecentsTableTableManager(
    _$AppDatabase db,
    $MiniAppRecentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MiniAppRecentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MiniAppRecentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MiniAppRecentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> appId = const Value.absent(),
                Value<String> appName = const Value.absent(),
                Value<String> appType = const Value.absent(),
                Value<String?> iconPath = const Value.absent(),
                Value<String?> lastUrl = const Value.absent(),
                Value<String?> snapshotPath = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MiniAppRecentsCompanion(
                appId: appId,
                appName: appName,
                appType: appType,
                iconPath: iconPath,
                lastUrl: lastUrl,
                snapshotPath: snapshotPath,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String appId,
                required String appName,
                required String appType,
                Value<String?> iconPath = const Value.absent(),
                Value<String?> lastUrl = const Value.absent(),
                Value<String?> snapshotPath = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MiniAppRecentsCompanion.insert(
                appId: appId,
                appName: appName,
                appType: appType,
                iconPath: iconPath,
                lastUrl: lastUrl,
                snapshotPath: snapshotPath,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MiniAppRecentsTable, MiniAppRecent>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MiniAppRecentsTable,
                    MiniAppRecent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MiniAppRecentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MiniAppRecentsTable,
      MiniAppRecent,
      $$MiniAppRecentsTableFilterComposer,
      $$MiniAppRecentsTableOrderingComposer,
      $$MiniAppRecentsTableAnnotationComposer,
      $$MiniAppRecentsTableCreateCompanionBuilder,
      $$MiniAppRecentsTableUpdateCompanionBuilder,
      (
        MiniAppRecent,
        BaseReferences<_$AppDatabase, $MiniAppRecentsTable, MiniAppRecent>,
      ),
      MiniAppRecent,
      PrefetchHooks Function()
    >;
typedef $$MiniAppCssOverridesTableCreateCompanionBuilder =
    MiniAppCssOverridesCompanion Function({
      required String appId,
      required String cssVersion,
      required String cssContent,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MiniAppCssOverridesTableUpdateCompanionBuilder =
    MiniAppCssOverridesCompanion Function({
      Value<String> appId,
      Value<String> cssVersion,
      Value<String> cssContent,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MiniAppCssOverridesTableFilterComposer
    extends Composer<_$AppDatabase, $MiniAppCssOverridesTable> {
  $$MiniAppCssOverridesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cssVersion => $composableBuilder(
    column: $table.cssVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cssContent => $composableBuilder(
    column: $table.cssContent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MiniAppCssOverridesTableOrderingComposer
    extends Composer<_$AppDatabase, $MiniAppCssOverridesTable> {
  $$MiniAppCssOverridesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get appId => $composableBuilder(
    column: $table.appId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cssVersion => $composableBuilder(
    column: $table.cssVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cssContent => $composableBuilder(
    column: $table.cssContent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MiniAppCssOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MiniAppCssOverridesTable> {
  $$MiniAppCssOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get appId =>
      $composableBuilder(column: $table.appId, builder: (column) => column);

  GeneratedColumn<String> get cssVersion => $composableBuilder(
    column: $table.cssVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cssContent => $composableBuilder(
    column: $table.cssContent,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MiniAppCssOverridesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MiniAppCssOverridesTable,
          MiniAppCssOverride,
          $$MiniAppCssOverridesTableFilterComposer,
          $$MiniAppCssOverridesTableOrderingComposer,
          $$MiniAppCssOverridesTableAnnotationComposer,
          $$MiniAppCssOverridesTableCreateCompanionBuilder,
          $$MiniAppCssOverridesTableUpdateCompanionBuilder,
          (
            MiniAppCssOverride,
            BaseReferences<
              _$AppDatabase,
              $MiniAppCssOverridesTable,
              MiniAppCssOverride
            >,
          ),
          MiniAppCssOverride,
          PrefetchHooks Function()
        > {
  $$MiniAppCssOverridesTableTableManager(
    _$AppDatabase db,
    $MiniAppCssOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MiniAppCssOverridesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MiniAppCssOverridesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MiniAppCssOverridesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> appId = const Value.absent(),
                Value<String> cssVersion = const Value.absent(),
                Value<String> cssContent = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MiniAppCssOverridesCompanion(
                appId: appId,
                cssVersion: cssVersion,
                cssContent: cssContent,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String appId,
                required String cssVersion,
                required String cssContent,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MiniAppCssOverridesCompanion.insert(
                appId: appId,
                cssVersion: cssVersion,
                cssContent: cssContent,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MiniAppCssOverridesTable, MiniAppCssOverride>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MiniAppCssOverridesTable,
                    MiniAppCssOverride
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MiniAppCssOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MiniAppCssOverridesTable,
      MiniAppCssOverride,
      $$MiniAppCssOverridesTableFilterComposer,
      $$MiniAppCssOverridesTableOrderingComposer,
      $$MiniAppCssOverridesTableAnnotationComposer,
      $$MiniAppCssOverridesTableCreateCompanionBuilder,
      $$MiniAppCssOverridesTableUpdateCompanionBuilder,
      (
        MiniAppCssOverride,
        BaseReferences<
          _$AppDatabase,
          $MiniAppCssOverridesTable,
          MiniAppCssOverride
        >,
      ),
      MiniAppCssOverride,
      PrefetchHooks Function()
    >;
typedef $$RegistryCacheEntriesTableCreateCompanionBuilder =
    RegistryCacheEntriesCompanion Function({
      required String id,
      required String name,
      required String developer,
      required String description,
      required String category,
      Value<String> appType,
      required String version,
      Value<String?> cssVersion,
      Value<String?> cssUrl,
      required String packageUrl,
      required String sha256,
      Value<int> packageSizeBytes,
      Value<String> permissionsJson,
      Value<bool> networkRequired,
      Value<bool> offlineCapable,
      required String license,
      Value<String?> sourceRepo,
      Value<String> screenshotsJson,
      Value<bool> isFeatured,
      required DateTime addedAt,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$RegistryCacheEntriesTableUpdateCompanionBuilder =
    RegistryCacheEntriesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> developer,
      Value<String> description,
      Value<String> category,
      Value<String> appType,
      Value<String> version,
      Value<String?> cssVersion,
      Value<String?> cssUrl,
      Value<String> packageUrl,
      Value<String> sha256,
      Value<int> packageSizeBytes,
      Value<String> permissionsJson,
      Value<bool> networkRequired,
      Value<bool> offlineCapable,
      Value<String> license,
      Value<String?> sourceRepo,
      Value<String> screenshotsJson,
      Value<bool> isFeatured,
      Value<DateTime> addedAt,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$RegistryCacheEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $RegistryCacheEntriesTable> {
  $$RegistryCacheEntriesTableFilterComposer({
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

  ColumnFilters<String> get developer => $composableBuilder(
    column: $table.developer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appType => $composableBuilder(
    column: $table.appType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cssVersion => $composableBuilder(
    column: $table.cssVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cssUrl => $composableBuilder(
    column: $table.cssUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageUrl => $composableBuilder(
    column: $table.packageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get packageSizeBytes => $composableBuilder(
    column: $table.packageSizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get networkRequired => $composableBuilder(
    column: $table.networkRequired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get offlineCapable => $composableBuilder(
    column: $table.offlineCapable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceRepo => $composableBuilder(
    column: $table.sourceRepo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get screenshotsJson => $composableBuilder(
    column: $table.screenshotsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFeatured => $composableBuilder(
    column: $table.isFeatured,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RegistryCacheEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $RegistryCacheEntriesTable> {
  $$RegistryCacheEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get developer => $composableBuilder(
    column: $table.developer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appType => $composableBuilder(
    column: $table.appType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cssVersion => $composableBuilder(
    column: $table.cssVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cssUrl => $composableBuilder(
    column: $table.cssUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageUrl => $composableBuilder(
    column: $table.packageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get packageSizeBytes => $composableBuilder(
    column: $table.packageSizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get networkRequired => $composableBuilder(
    column: $table.networkRequired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get offlineCapable => $composableBuilder(
    column: $table.offlineCapable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get license => $composableBuilder(
    column: $table.license,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceRepo => $composableBuilder(
    column: $table.sourceRepo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get screenshotsJson => $composableBuilder(
    column: $table.screenshotsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFeatured => $composableBuilder(
    column: $table.isFeatured,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RegistryCacheEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RegistryCacheEntriesTable> {
  $$RegistryCacheEntriesTableAnnotationComposer({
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

  GeneratedColumn<String> get developer =>
      $composableBuilder(column: $table.developer, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get appType =>
      $composableBuilder(column: $table.appType, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get cssVersion => $composableBuilder(
    column: $table.cssVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cssUrl =>
      $composableBuilder(column: $table.cssUrl, builder: (column) => column);

  GeneratedColumn<String> get packageUrl => $composableBuilder(
    column: $table.packageUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get packageSizeBytes => $composableBuilder(
    column: $table.packageSizeBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get networkRequired => $composableBuilder(
    column: $table.networkRequired,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get offlineCapable => $composableBuilder(
    column: $table.offlineCapable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get license =>
      $composableBuilder(column: $table.license, builder: (column) => column);

  GeneratedColumn<String> get sourceRepo => $composableBuilder(
    column: $table.sourceRepo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get screenshotsJson => $composableBuilder(
    column: $table.screenshotsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFeatured => $composableBuilder(
    column: $table.isFeatured,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$RegistryCacheEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RegistryCacheEntriesTable,
          RegistryCacheEntry,
          $$RegistryCacheEntriesTableFilterComposer,
          $$RegistryCacheEntriesTableOrderingComposer,
          $$RegistryCacheEntriesTableAnnotationComposer,
          $$RegistryCacheEntriesTableCreateCompanionBuilder,
          $$RegistryCacheEntriesTableUpdateCompanionBuilder,
          (
            RegistryCacheEntry,
            BaseReferences<
              _$AppDatabase,
              $RegistryCacheEntriesTable,
              RegistryCacheEntry
            >,
          ),
          RegistryCacheEntry,
          PrefetchHooks Function()
        > {
  $$RegistryCacheEntriesTableTableManager(
    _$AppDatabase db,
    $RegistryCacheEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RegistryCacheEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RegistryCacheEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$RegistryCacheEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> developer = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> appType = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<String?> cssVersion = const Value.absent(),
                Value<String?> cssUrl = const Value.absent(),
                Value<String> packageUrl = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> packageSizeBytes = const Value.absent(),
                Value<String> permissionsJson = const Value.absent(),
                Value<bool> networkRequired = const Value.absent(),
                Value<bool> offlineCapable = const Value.absent(),
                Value<String> license = const Value.absent(),
                Value<String?> sourceRepo = const Value.absent(),
                Value<String> screenshotsJson = const Value.absent(),
                Value<bool> isFeatured = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RegistryCacheEntriesCompanion(
                id: id,
                name: name,
                developer: developer,
                description: description,
                category: category,
                appType: appType,
                version: version,
                cssVersion: cssVersion,
                cssUrl: cssUrl,
                packageUrl: packageUrl,
                sha256: sha256,
                packageSizeBytes: packageSizeBytes,
                permissionsJson: permissionsJson,
                networkRequired: networkRequired,
                offlineCapable: offlineCapable,
                license: license,
                sourceRepo: sourceRepo,
                screenshotsJson: screenshotsJson,
                isFeatured: isFeatured,
                addedAt: addedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String developer,
                required String description,
                required String category,
                Value<String> appType = const Value.absent(),
                required String version,
                Value<String?> cssVersion = const Value.absent(),
                Value<String?> cssUrl = const Value.absent(),
                required String packageUrl,
                required String sha256,
                Value<int> packageSizeBytes = const Value.absent(),
                Value<String> permissionsJson = const Value.absent(),
                Value<bool> networkRequired = const Value.absent(),
                Value<bool> offlineCapable = const Value.absent(),
                required String license,
                Value<String?> sourceRepo = const Value.absent(),
                Value<String> screenshotsJson = const Value.absent(),
                Value<bool> isFeatured = const Value.absent(),
                required DateTime addedAt,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => RegistryCacheEntriesCompanion.insert(
                id: id,
                name: name,
                developer: developer,
                description: description,
                category: category,
                appType: appType,
                version: version,
                cssVersion: cssVersion,
                cssUrl: cssUrl,
                packageUrl: packageUrl,
                sha256: sha256,
                packageSizeBytes: packageSizeBytes,
                permissionsJson: permissionsJson,
                networkRequired: networkRequired,
                offlineCapable: offlineCapable,
                license: license,
                sourceRepo: sourceRepo,
                screenshotsJson: screenshotsJson,
                isFeatured: isFeatured,
                addedAt: addedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RegistryCacheEntriesTable, RegistryCacheEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $RegistryCacheEntriesTable,
                    RegistryCacheEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RegistryCacheEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RegistryCacheEntriesTable,
      RegistryCacheEntry,
      $$RegistryCacheEntriesTableFilterComposer,
      $$RegistryCacheEntriesTableOrderingComposer,
      $$RegistryCacheEntriesTableAnnotationComposer,
      $$RegistryCacheEntriesTableCreateCompanionBuilder,
      $$RegistryCacheEntriesTableUpdateCompanionBuilder,
      (
        RegistryCacheEntry,
        BaseReferences<
          _$AppDatabase,
          $RegistryCacheEntriesTable,
          RegistryCacheEntry
        >,
      ),
      RegistryCacheEntry,
      PrefetchHooks Function()
    >;
typedef $$NotificationEntriesTableCreateCompanionBuilder =
    NotificationEntriesCompanion Function({
      Value<int> id,
      required String moduleId,
      required String title,
      required String body,
      Value<String?> route,
      Value<bool> isRead,
      Value<bool> showOnLockScreen,
      required DateTime createdAt,
    });
typedef $$NotificationEntriesTableUpdateCompanionBuilder =
    NotificationEntriesCompanion Function({
      Value<int> id,
      Value<String> moduleId,
      Value<String> title,
      Value<String> body,
      Value<String?> route,
      Value<bool> isRead,
      Value<bool> showOnLockScreen,
      Value<DateTime> createdAt,
    });

class $$NotificationEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationEntriesTable> {
  $$NotificationEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get moduleId => $composableBuilder(
    column: $table.moduleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showOnLockScreen => $composableBuilder(
    column: $table.showOnLockScreen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$NotificationEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationEntriesTable> {
  $$NotificationEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moduleId => $composableBuilder(
    column: $table.moduleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRead => $composableBuilder(
    column: $table.isRead,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showOnLockScreen => $composableBuilder(
    column: $table.showOnLockScreen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NotificationEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationEntriesTable> {
  $$NotificationEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get moduleId =>
      $composableBuilder(column: $table.moduleId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumn<bool> get isRead =>
      $composableBuilder(column: $table.isRead, builder: (column) => column);

  GeneratedColumn<bool> get showOnLockScreen => $composableBuilder(
    column: $table.showOnLockScreen,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$NotificationEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationEntriesTable,
          NotificationEntry,
          $$NotificationEntriesTableFilterComposer,
          $$NotificationEntriesTableOrderingComposer,
          $$NotificationEntriesTableAnnotationComposer,
          $$NotificationEntriesTableCreateCompanionBuilder,
          $$NotificationEntriesTableUpdateCompanionBuilder,
          (
            NotificationEntry,
            BaseReferences<
              _$AppDatabase,
              $NotificationEntriesTable,
              NotificationEntry
            >,
          ),
          NotificationEntry,
          PrefetchHooks Function()
        > {
  $$NotificationEntriesTableTableManager(
    _$AppDatabase db,
    $NotificationEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificationEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> moduleId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> route = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<bool> showOnLockScreen = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => NotificationEntriesCompanion(
                id: id,
                moduleId: moduleId,
                title: title,
                body: body,
                route: route,
                isRead: isRead,
                showOnLockScreen: showOnLockScreen,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String moduleId,
                required String title,
                required String body,
                Value<String?> route = const Value.absent(),
                Value<bool> isRead = const Value.absent(),
                Value<bool> showOnLockScreen = const Value.absent(),
                required DateTime createdAt,
              }) => NotificationEntriesCompanion.insert(
                id: id,
                moduleId: moduleId,
                title: title,
                body: body,
                route: route,
                isRead: isRead,
                showOnLockScreen: showOnLockScreen,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationEntriesTable, NotificationEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $NotificationEntriesTable,
                    NotificationEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationEntriesTable,
      NotificationEntry,
      $$NotificationEntriesTableFilterComposer,
      $$NotificationEntriesTableOrderingComposer,
      $$NotificationEntriesTableAnnotationComposer,
      $$NotificationEntriesTableCreateCompanionBuilder,
      $$NotificationEntriesTableUpdateCompanionBuilder,
      (
        NotificationEntry,
        BaseReferences<
          _$AppDatabase,
          $NotificationEntriesTable,
          NotificationEntry
        >,
      ),
      NotificationEntry,
      PrefetchHooks Function()
    >;
typedef $$NoteEntriesTableCreateCompanionBuilder =
    NoteEntriesCompanion Function({
      Value<int> id,
      required String title,
      required String content,
      Value<String> tags,
      Value<bool> isPinned,
      required DateTime createdAt,
      required DateTime updatedAt,
    });
typedef $$NoteEntriesTableUpdateCompanionBuilder =
    NoteEntriesCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> content,
      Value<String> tags,
      Value<bool> isPinned,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

class $$NoteEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $NoteEntriesTable> {
  $$NoteEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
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
}

class $$NoteEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $NoteEntriesTable> {
  $$NoteEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tags => $composableBuilder(
    column: $table.tags,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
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
}

class $$NoteEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $NoteEntriesTable> {
  $$NoteEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get tags =>
      $composableBuilder(column: $table.tags, builder: (column) => column);

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$NoteEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NoteEntriesTable,
          NoteEntry,
          $$NoteEntriesTableFilterComposer,
          $$NoteEntriesTableOrderingComposer,
          $$NoteEntriesTableAnnotationComposer,
          $$NoteEntriesTableCreateCompanionBuilder,
          $$NoteEntriesTableUpdateCompanionBuilder,
          (
            NoteEntry,
            BaseReferences<_$AppDatabase, $NoteEntriesTable, NoteEntry>,
          ),
          NoteEntry,
          PrefetchHooks Function()
        > {
  $$NoteEntriesTableTableManager(_$AppDatabase db, $NoteEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NoteEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NoteEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NoteEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> tags = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => NoteEntriesCompanion(
                id: id,
                title: title,
                content: content,
                tags: tags,
                isPinned: isPinned,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required String content,
                Value<String> tags = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => NoteEntriesCompanion.insert(
                id: id,
                title: title,
                content: content,
                tags: tags,
                isPinned: isPinned,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NoteEntriesTable, NoteEntry>(table),
                  BaseReferences<_$AppDatabase, $NoteEntriesTable, NoteEntry>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NoteEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NoteEntriesTable,
      NoteEntry,
      $$NoteEntriesTableFilterComposer,
      $$NoteEntriesTableOrderingComposer,
      $$NoteEntriesTableAnnotationComposer,
      $$NoteEntriesTableCreateCompanionBuilder,
      $$NoteEntriesTableUpdateCompanionBuilder,
      (NoteEntry, BaseReferences<_$AppDatabase, $NoteEntriesTable, NoteEntry>),
      NoteEntry,
      PrefetchHooks Function()
    >;
typedef $$CalendarEventsTableCreateCompanionBuilder =
    CalendarEventsCompanion Function({
      Value<int> id,
      required String title,
      Value<String> description,
      required DateTime startTime,
      required DateTime endTime,
      Value<int?> reminderMinutes,
      Value<String> recurrenceRule,
      Value<String> category,
      required DateTime createdAt,
    });
typedef $$CalendarEventsTableUpdateCompanionBuilder =
    CalendarEventsCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> description,
      Value<DateTime> startTime,
      Value<DateTime> endTime,
      Value<int?> reminderMinutes,
      Value<String> recurrenceRule,
      Value<String> category,
      Value<DateTime> createdAt,
    });

class $$CalendarEventsTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarEventsTable> {
  $$CalendarEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceRule => $composableBuilder(
    column: $table.recurrenceRule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalendarEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarEventsTable> {
  $$CalendarEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceRule => $composableBuilder(
    column: $table.recurrenceRule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarEventsTable> {
  $$CalendarEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<DateTime> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recurrenceRule => $composableBuilder(
    column: $table.recurrenceRule,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CalendarEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarEventsTable,
          CalendarEvent,
          $$CalendarEventsTableFilterComposer,
          $$CalendarEventsTableOrderingComposer,
          $$CalendarEventsTableAnnotationComposer,
          $$CalendarEventsTableCreateCompanionBuilder,
          $$CalendarEventsTableUpdateCompanionBuilder,
          (
            CalendarEvent,
            BaseReferences<_$AppDatabase, $CalendarEventsTable, CalendarEvent>,
          ),
          CalendarEvent,
          PrefetchHooks Function()
        > {
  $$CalendarEventsTableTableManager(
    _$AppDatabase db,
    $CalendarEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalendarEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<DateTime> startTime = const Value.absent(),
                Value<DateTime> endTime = const Value.absent(),
                Value<int?> reminderMinutes = const Value.absent(),
                Value<String> recurrenceRule = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CalendarEventsCompanion(
                id: id,
                title: title,
                description: description,
                startTime: startTime,
                endTime: endTime,
                reminderMinutes: reminderMinutes,
                recurrenceRule: recurrenceRule,
                category: category,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String> description = const Value.absent(),
                required DateTime startTime,
                required DateTime endTime,
                Value<int?> reminderMinutes = const Value.absent(),
                Value<String> recurrenceRule = const Value.absent(),
                Value<String> category = const Value.absent(),
                required DateTime createdAt,
              }) => CalendarEventsCompanion.insert(
                id: id,
                title: title,
                description: description,
                startTime: startTime,
                endTime: endTime,
                reminderMinutes: reminderMinutes,
                recurrenceRule: recurrenceRule,
                category: category,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalendarEventsTable, CalendarEvent>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CalendarEventsTable,
                    CalendarEvent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalendarEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarEventsTable,
      CalendarEvent,
      $$CalendarEventsTableFilterComposer,
      $$CalendarEventsTableOrderingComposer,
      $$CalendarEventsTableAnnotationComposer,
      $$CalendarEventsTableCreateCompanionBuilder,
      $$CalendarEventsTableUpdateCompanionBuilder,
      (
        CalendarEvent,
        BaseReferences<_$AppDatabase, $CalendarEventsTable, CalendarEvent>,
      ),
      CalendarEvent,
      PrefetchHooks Function()
    >;
typedef $$CalendarHistoryTableCreateCompanionBuilder =
    CalendarHistoryCompanion Function({
      Value<int> id,
      required String kind,
      Value<int?> eventId,
      required String title,
      required DateTime targetDate,
      required DateTime viewedAt,
    });
typedef $$CalendarHistoryTableUpdateCompanionBuilder =
    CalendarHistoryCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<int?> eventId,
      Value<String> title,
      Value<DateTime> targetDate,
      Value<DateTime> viewedAt,
    });

class $$CalendarHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarHistoryTable> {
  $$CalendarHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get viewedAt => $composableBuilder(
    column: $table.viewedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalendarHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarHistoryTable> {
  $$CalendarHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get viewedAt => $composableBuilder(
    column: $table.viewedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarHistoryTable> {
  $$CalendarHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get viewedAt =>
      $composableBuilder(column: $table.viewedAt, builder: (column) => column);
}

class $$CalendarHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarHistoryTable,
          CalendarHistoryData,
          $$CalendarHistoryTableFilterComposer,
          $$CalendarHistoryTableOrderingComposer,
          $$CalendarHistoryTableAnnotationComposer,
          $$CalendarHistoryTableCreateCompanionBuilder,
          $$CalendarHistoryTableUpdateCompanionBuilder,
          (
            CalendarHistoryData,
            BaseReferences<
              _$AppDatabase,
              $CalendarHistoryTable,
              CalendarHistoryData
            >,
          ),
          CalendarHistoryData,
          PrefetchHooks Function()
        > {
  $$CalendarHistoryTableTableManager(
    _$AppDatabase db,
    $CalendarHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalendarHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> eventId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> targetDate = const Value.absent(),
                Value<DateTime> viewedAt = const Value.absent(),
              }) => CalendarHistoryCompanion(
                id: id,
                kind: kind,
                eventId: eventId,
                title: title,
                targetDate: targetDate,
                viewedAt: viewedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                Value<int?> eventId = const Value.absent(),
                required String title,
                required DateTime targetDate,
                required DateTime viewedAt,
              }) => CalendarHistoryCompanion.insert(
                id: id,
                kind: kind,
                eventId: eventId,
                title: title,
                targetDate: targetDate,
                viewedAt: viewedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalendarHistoryTable, CalendarHistoryData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CalendarHistoryTable,
                    CalendarHistoryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalendarHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarHistoryTable,
      CalendarHistoryData,
      $$CalendarHistoryTableFilterComposer,
      $$CalendarHistoryTableOrderingComposer,
      $$CalendarHistoryTableAnnotationComposer,
      $$CalendarHistoryTableCreateCompanionBuilder,
      $$CalendarHistoryTableUpdateCompanionBuilder,
      (
        CalendarHistoryData,
        BaseReferences<
          _$AppDatabase,
          $CalendarHistoryTable,
          CalendarHistoryData
        >,
      ),
      CalendarHistoryData,
      PrefetchHooks Function()
    >;
typedef $$CalendarBookmarksTableCreateCompanionBuilder =
    CalendarBookmarksCompanion Function({
      Value<int> id,
      required String kind,
      Value<int?> eventId,
      required String label,
      Value<String> note,
      required DateTime targetDate,
      required DateTime createdAt,
    });
typedef $$CalendarBookmarksTableUpdateCompanionBuilder =
    CalendarBookmarksCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<int?> eventId,
      Value<String> label,
      Value<String> note,
      Value<DateTime> targetDate,
      Value<DateTime> createdAt,
    });

class $$CalendarBookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $CalendarBookmarksTable> {
  $$CalendarBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CalendarBookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $CalendarBookmarksTable> {
  $$CalendarBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CalendarBookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalendarBookmarksTable> {
  $$CalendarBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get targetDate => $composableBuilder(
    column: $table.targetDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CalendarBookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalendarBookmarksTable,
          CalendarBookmark,
          $$CalendarBookmarksTableFilterComposer,
          $$CalendarBookmarksTableOrderingComposer,
          $$CalendarBookmarksTableAnnotationComposer,
          $$CalendarBookmarksTableCreateCompanionBuilder,
          $$CalendarBookmarksTableUpdateCompanionBuilder,
          (
            CalendarBookmark,
            BaseReferences<
              _$AppDatabase,
              $CalendarBookmarksTable,
              CalendarBookmark
            >,
          ),
          CalendarBookmark,
          PrefetchHooks Function()
        > {
  $$CalendarBookmarksTableTableManager(
    _$AppDatabase db,
    $CalendarBookmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalendarBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalendarBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalendarBookmarksTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int?> eventId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> targetDate = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CalendarBookmarksCompanion(
                id: id,
                kind: kind,
                eventId: eventId,
                label: label,
                note: note,
                targetDate: targetDate,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                Value<int?> eventId = const Value.absent(),
                required String label,
                Value<String> note = const Value.absent(),
                required DateTime targetDate,
                required DateTime createdAt,
              }) => CalendarBookmarksCompanion.insert(
                id: id,
                kind: kind,
                eventId: eventId,
                label: label,
                note: note,
                targetDate: targetDate,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalendarBookmarksTable, CalendarBookmark>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CalendarBookmarksTable,
                    CalendarBookmark
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CalendarBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalendarBookmarksTable,
      CalendarBookmark,
      $$CalendarBookmarksTableFilterComposer,
      $$CalendarBookmarksTableOrderingComposer,
      $$CalendarBookmarksTableAnnotationComposer,
      $$CalendarBookmarksTableCreateCompanionBuilder,
      $$CalendarBookmarksTableUpdateCompanionBuilder,
      (
        CalendarBookmark,
        BaseReferences<
          _$AppDatabase,
          $CalendarBookmarksTable,
          CalendarBookmark
        >,
      ),
      CalendarBookmark,
      PrefetchHooks Function()
    >;
typedef $$ExpenseEntriesTableCreateCompanionBuilder =
    ExpenseEntriesCompanion Function({
      Value<int> id,
      required String title,
      required double amount,
      Value<String> currency,
      required String category,
      Value<bool> isIncome,
      Value<String> note,
      required DateTime occurredAt,
      required DateTime createdAt,
    });
typedef $$ExpenseEntriesTableUpdateCompanionBuilder =
    ExpenseEntriesCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<double> amount,
      Value<String> currency,
      Value<String> category,
      Value<bool> isIncome,
      Value<String> note,
      Value<DateTime> occurredAt,
      Value<DateTime> createdAt,
    });

class $$ExpenseEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $ExpenseEntriesTable> {
  $$ExpenseEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isIncome => $composableBuilder(
    column: $table.isIncome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExpenseEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ExpenseEntriesTable> {
  $$ExpenseEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isIncome => $composableBuilder(
    column: $table.isIncome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExpenseEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExpenseEntriesTable> {
  $$ExpenseEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get isIncome =>
      $composableBuilder(column: $table.isIncome, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ExpenseEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExpenseEntriesTable,
          ExpenseEntry,
          $$ExpenseEntriesTableFilterComposer,
          $$ExpenseEntriesTableOrderingComposer,
          $$ExpenseEntriesTableAnnotationComposer,
          $$ExpenseEntriesTableCreateCompanionBuilder,
          $$ExpenseEntriesTableUpdateCompanionBuilder,
          (
            ExpenseEntry,
            BaseReferences<_$AppDatabase, $ExpenseEntriesTable, ExpenseEntry>,
          ),
          ExpenseEntry,
          PrefetchHooks Function()
        > {
  $$ExpenseEntriesTableTableManager(
    _$AppDatabase db,
    $ExpenseEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpenseEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExpenseEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExpenseEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<String> currency = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> isIncome = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ExpenseEntriesCompanion(
                id: id,
                title: title,
                amount: amount,
                currency: currency,
                category: category,
                isIncome: isIncome,
                note: note,
                occurredAt: occurredAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required double amount,
                Value<String> currency = const Value.absent(),
                required String category,
                Value<bool> isIncome = const Value.absent(),
                Value<String> note = const Value.absent(),
                required DateTime occurredAt,
                required DateTime createdAt,
              }) => ExpenseEntriesCompanion.insert(
                id: id,
                title: title,
                amount: amount,
                currency: currency,
                category: category,
                isIncome: isIncome,
                note: note,
                occurredAt: occurredAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExpenseEntriesTable, ExpenseEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ExpenseEntriesTable,
                    ExpenseEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExpenseEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExpenseEntriesTable,
      ExpenseEntry,
      $$ExpenseEntriesTableFilterComposer,
      $$ExpenseEntriesTableOrderingComposer,
      $$ExpenseEntriesTableAnnotationComposer,
      $$ExpenseEntriesTableCreateCompanionBuilder,
      $$ExpenseEntriesTableUpdateCompanionBuilder,
      (
        ExpenseEntry,
        BaseReferences<_$AppDatabase, $ExpenseEntriesTable, ExpenseEntry>,
      ),
      ExpenseEntry,
      PrefetchHooks Function()
    >;
typedef $$BrowserBookmarksTableCreateCompanionBuilder =
    BrowserBookmarksCompanion Function({
      Value<int> id,
      required String title,
      required String url,
      Value<String> folder,
      required DateTime createdAt,
    });
typedef $$BrowserBookmarksTableUpdateCompanionBuilder =
    BrowserBookmarksCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> url,
      Value<String> folder,
      Value<DateTime> createdAt,
    });

class $$BrowserBookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $BrowserBookmarksTable> {
  $$BrowserBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BrowserBookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $BrowserBookmarksTable> {
  $$BrowserBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BrowserBookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BrowserBookmarksTable> {
  $$BrowserBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BrowserBookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BrowserBookmarksTable,
          BrowserBookmark,
          $$BrowserBookmarksTableFilterComposer,
          $$BrowserBookmarksTableOrderingComposer,
          $$BrowserBookmarksTableAnnotationComposer,
          $$BrowserBookmarksTableCreateCompanionBuilder,
          $$BrowserBookmarksTableUpdateCompanionBuilder,
          (
            BrowserBookmark,
            BaseReferences<
              _$AppDatabase,
              $BrowserBookmarksTable,
              BrowserBookmark
            >,
          ),
          BrowserBookmark,
          PrefetchHooks Function()
        > {
  $$BrowserBookmarksTableTableManager(
    _$AppDatabase db,
    $BrowserBookmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BrowserBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BrowserBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BrowserBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BrowserBookmarksCompanion(
                id: id,
                title: title,
                url: url,
                folder: folder,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required String url,
                Value<String> folder = const Value.absent(),
                required DateTime createdAt,
              }) => BrowserBookmarksCompanion.insert(
                id: id,
                title: title,
                url: url,
                folder: folder,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BrowserBookmarksTable, BrowserBookmark>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BrowserBookmarksTable,
                    BrowserBookmark
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BrowserBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BrowserBookmarksTable,
      BrowserBookmark,
      $$BrowserBookmarksTableFilterComposer,
      $$BrowserBookmarksTableOrderingComposer,
      $$BrowserBookmarksTableAnnotationComposer,
      $$BrowserBookmarksTableCreateCompanionBuilder,
      $$BrowserBookmarksTableUpdateCompanionBuilder,
      (
        BrowserBookmark,
        BaseReferences<_$AppDatabase, $BrowserBookmarksTable, BrowserBookmark>,
      ),
      BrowserBookmark,
      PrefetchHooks Function()
    >;
typedef $$BrowserHistoryTableCreateCompanionBuilder =
    BrowserHistoryCompanion Function({
      Value<int> id,
      required String title,
      required String url,
      required DateTime visitedAt,
    });
typedef $$BrowserHistoryTableUpdateCompanionBuilder =
    BrowserHistoryCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String> url,
      Value<DateTime> visitedAt,
    });

class $$BrowserHistoryTableFilterComposer
    extends Composer<_$AppDatabase, $BrowserHistoryTable> {
  $$BrowserHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BrowserHistoryTableOrderingComposer
    extends Composer<_$AppDatabase, $BrowserHistoryTable> {
  $$BrowserHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get visitedAt => $composableBuilder(
    column: $table.visitedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BrowserHistoryTableAnnotationComposer
    extends Composer<_$AppDatabase, $BrowserHistoryTable> {
  $$BrowserHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<DateTime> get visitedAt =>
      $composableBuilder(column: $table.visitedAt, builder: (column) => column);
}

class $$BrowserHistoryTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BrowserHistoryTable,
          BrowserHistoryData,
          $$BrowserHistoryTableFilterComposer,
          $$BrowserHistoryTableOrderingComposer,
          $$BrowserHistoryTableAnnotationComposer,
          $$BrowserHistoryTableCreateCompanionBuilder,
          $$BrowserHistoryTableUpdateCompanionBuilder,
          (
            BrowserHistoryData,
            BaseReferences<
              _$AppDatabase,
              $BrowserHistoryTable,
              BrowserHistoryData
            >,
          ),
          BrowserHistoryData,
          PrefetchHooks Function()
        > {
  $$BrowserHistoryTableTableManager(
    _$AppDatabase db,
    $BrowserHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BrowserHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BrowserHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BrowserHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<DateTime> visitedAt = const Value.absent(),
              }) => BrowserHistoryCompanion(
                id: id,
                title: title,
                url: url,
                visitedAt: visitedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required String url,
                required DateTime visitedAt,
              }) => BrowserHistoryCompanion.insert(
                id: id,
                title: title,
                url: url,
                visitedAt: visitedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BrowserHistoryTable, BrowserHistoryData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BrowserHistoryTable,
                    BrowserHistoryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BrowserHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BrowserHistoryTable,
      BrowserHistoryData,
      $$BrowserHistoryTableFilterComposer,
      $$BrowserHistoryTableOrderingComposer,
      $$BrowserHistoryTableAnnotationComposer,
      $$BrowserHistoryTableCreateCompanionBuilder,
      $$BrowserHistoryTableUpdateCompanionBuilder,
      (
        BrowserHistoryData,
        BaseReferences<_$AppDatabase, $BrowserHistoryTable, BrowserHistoryData>,
      ),
      BrowserHistoryData,
      PrefetchHooks Function()
    >;
typedef $$MapBookmarksTableCreateCompanionBuilder =
    MapBookmarksCompanion Function({
      Value<int> id,
      required String name,
      required double latitude,
      required double longitude,
      Value<String> notes,
      Value<String> category,
      required DateTime createdAt,
    });
typedef $$MapBookmarksTableUpdateCompanionBuilder =
    MapBookmarksCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<double> latitude,
      Value<double> longitude,
      Value<String> notes,
      Value<String> category,
      Value<DateTime> createdAt,
    });

class $$MapBookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $MapBookmarksTable> {
  $$MapBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MapBookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $MapBookmarksTable> {
  $$MapBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MapBookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $MapBookmarksTable> {
  $$MapBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$MapBookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MapBookmarksTable,
          MapBookmark,
          $$MapBookmarksTableFilterComposer,
          $$MapBookmarksTableOrderingComposer,
          $$MapBookmarksTableAnnotationComposer,
          $$MapBookmarksTableCreateCompanionBuilder,
          $$MapBookmarksTableUpdateCompanionBuilder,
          (
            MapBookmark,
            BaseReferences<_$AppDatabase, $MapBookmarksTable, MapBookmark>,
          ),
          MapBookmark,
          PrefetchHooks Function()
        > {
  $$MapBookmarksTableTableManager(_$AppDatabase db, $MapBookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MapBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MapBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MapBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => MapBookmarksCompanion(
                id: id,
                name: name,
                latitude: latitude,
                longitude: longitude,
                notes: notes,
                category: category,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required double latitude,
                required double longitude,
                Value<String> notes = const Value.absent(),
                Value<String> category = const Value.absent(),
                required DateTime createdAt,
              }) => MapBookmarksCompanion.insert(
                id: id,
                name: name,
                latitude: latitude,
                longitude: longitude,
                notes: notes,
                category: category,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MapBookmarksTable, MapBookmark>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MapBookmarksTable,
                    MapBookmark
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MapBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MapBookmarksTable,
      MapBookmark,
      $$MapBookmarksTableFilterComposer,
      $$MapBookmarksTableOrderingComposer,
      $$MapBookmarksTableAnnotationComposer,
      $$MapBookmarksTableCreateCompanionBuilder,
      $$MapBookmarksTableUpdateCompanionBuilder,
      (
        MapBookmark,
        BaseReferences<_$AppDatabase, $MapBookmarksTable, MapBookmark>,
      ),
      MapBookmark,
      PrefetchHooks Function()
    >;
typedef $$AiProvidersTableCreateCompanionBuilder =
    AiProvidersCompanion Function({
      required String id,
      required String name,
      required String kind,
      Value<String?> baseUrl,
      Value<String?> modelName,
      Value<String?> packageName,
      Value<String?> apiKeyRef,
      Value<bool> isEnabled,
      Value<bool> requiresConsent,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$AiProvidersTableUpdateCompanionBuilder =
    AiProvidersCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> kind,
      Value<String?> baseUrl,
      Value<String?> modelName,
      Value<String?> packageName,
      Value<String?> apiKeyRef,
      Value<bool> isEnabled,
      Value<bool> requiresConsent,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$AiProvidersTableFilterComposer
    extends Composer<_$AppDatabase, $AiProvidersTable> {
  $$AiProvidersTableFilterComposer({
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

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiKeyRef => $composableBuilder(
    column: $table.apiKeyRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requiresConsent => $composableBuilder(
    column: $table.requiresConsent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AiProvidersTableOrderingComposer
    extends Composer<_$AppDatabase, $AiProvidersTable> {
  $$AiProvidersTableOrderingComposer({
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

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelName => $composableBuilder(
    column: $table.modelName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiKeyRef => $composableBuilder(
    column: $table.apiKeyRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requiresConsent => $composableBuilder(
    column: $table.requiresConsent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AiProvidersTableAnnotationComposer
    extends Composer<_$AppDatabase, $AiProvidersTable> {
  $$AiProvidersTableAnnotationComposer({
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

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get modelName =>
      $composableBuilder(column: $table.modelName, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get apiKeyRef =>
      $composableBuilder(column: $table.apiKeyRef, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<bool> get requiresConsent => $composableBuilder(
    column: $table.requiresConsent,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$AiProvidersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AiProvidersTable,
          AiProvider,
          $$AiProvidersTableFilterComposer,
          $$AiProvidersTableOrderingComposer,
          $$AiProvidersTableAnnotationComposer,
          $$AiProvidersTableCreateCompanionBuilder,
          $$AiProvidersTableUpdateCompanionBuilder,
          (
            AiProvider,
            BaseReferences<_$AppDatabase, $AiProvidersTable, AiProvider>,
          ),
          AiProvider,
          PrefetchHooks Function()
        > {
  $$AiProvidersTableTableManager(_$AppDatabase db, $AiProvidersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AiProvidersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AiProvidersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AiProvidersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> modelName = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                Value<String?> apiKeyRef = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<bool> requiresConsent = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AiProvidersCompanion(
                id: id,
                name: name,
                kind: kind,
                baseUrl: baseUrl,
                modelName: modelName,
                packageName: packageName,
                apiKeyRef: apiKeyRef,
                isEnabled: isEnabled,
                requiresConsent: requiresConsent,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String kind,
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> modelName = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                Value<String?> apiKeyRef = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<bool> requiresConsent = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => AiProvidersCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                baseUrl: baseUrl,
                modelName: modelName,
                packageName: packageName,
                apiKeyRef: apiKeyRef,
                isEnabled: isEnabled,
                requiresConsent: requiresConsent,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AiProvidersTable, AiProvider>(table),
                  BaseReferences<_$AppDatabase, $AiProvidersTable, AiProvider>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AiProvidersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AiProvidersTable,
      AiProvider,
      $$AiProvidersTableFilterComposer,
      $$AiProvidersTableOrderingComposer,
      $$AiProvidersTableAnnotationComposer,
      $$AiProvidersTableCreateCompanionBuilder,
      $$AiProvidersTableUpdateCompanionBuilder,
      (
        AiProvider,
        BaseReferences<_$AppDatabase, $AiProvidersTable, AiProvider>,
      ),
      AiProvider,
      PrefetchHooks Function()
    >;
typedef $$LocalAiModelsTableCreateCompanionBuilder =
    LocalAiModelsCompanion Function({
      required String id,
      required String name,
      required String filePath,
      required String format,
      required int sizeBytes,
      required int estimatedRamBytes,
      Value<String> quantization,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$LocalAiModelsTableUpdateCompanionBuilder =
    LocalAiModelsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> filePath,
      Value<String> format,
      Value<int> sizeBytes,
      Value<int> estimatedRamBytes,
      Value<String> quantization,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$LocalAiModelsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalAiModelsTable> {
  $$LocalAiModelsTableFilterComposer({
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

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedRamBytes => $composableBuilder(
    column: $table.estimatedRamBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quantization => $composableBuilder(
    column: $table.quantization,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalAiModelsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalAiModelsTable> {
  $$LocalAiModelsTableOrderingComposer({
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

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedRamBytes => $composableBuilder(
    column: $table.estimatedRamBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quantization => $composableBuilder(
    column: $table.quantization,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalAiModelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalAiModelsTable> {
  $$LocalAiModelsTableAnnotationComposer({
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

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get estimatedRamBytes => $composableBuilder(
    column: $table.estimatedRamBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get quantization => $composableBuilder(
    column: $table.quantization,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalAiModelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalAiModelsTable,
          LocalAiModel,
          $$LocalAiModelsTableFilterComposer,
          $$LocalAiModelsTableOrderingComposer,
          $$LocalAiModelsTableAnnotationComposer,
          $$LocalAiModelsTableCreateCompanionBuilder,
          $$LocalAiModelsTableUpdateCompanionBuilder,
          (
            LocalAiModel,
            BaseReferences<_$AppDatabase, $LocalAiModelsTable, LocalAiModel>,
          ),
          LocalAiModel,
          PrefetchHooks Function()
        > {
  $$LocalAiModelsTableTableManager(_$AppDatabase db, $LocalAiModelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalAiModelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalAiModelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalAiModelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> estimatedRamBytes = const Value.absent(),
                Value<String> quantization = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAiModelsCompanion(
                id: id,
                name: name,
                filePath: filePath,
                format: format,
                sizeBytes: sizeBytes,
                estimatedRamBytes: estimatedRamBytes,
                quantization: quantization,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String filePath,
                required String format,
                required int sizeBytes,
                required int estimatedRamBytes,
                Value<String> quantization = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalAiModelsCompanion.insert(
                id: id,
                name: name,
                filePath: filePath,
                format: format,
                sizeBytes: sizeBytes,
                estimatedRamBytes: estimatedRamBytes,
                quantization: quantization,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalAiModelsTable, LocalAiModel>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalAiModelsTable,
                    LocalAiModel
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalAiModelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalAiModelsTable,
      LocalAiModel,
      $$LocalAiModelsTableFilterComposer,
      $$LocalAiModelsTableOrderingComposer,
      $$LocalAiModelsTableAnnotationComposer,
      $$LocalAiModelsTableCreateCompanionBuilder,
      $$LocalAiModelsTableUpdateCompanionBuilder,
      (
        LocalAiModel,
        BaseReferences<_$AppDatabase, $LocalAiModelsTable, LocalAiModel>,
      ),
      LocalAiModel,
      PrefetchHooks Function()
    >;
typedef $$MediaPlaylistsTableCreateCompanionBuilder =
    MediaPlaylistsCompanion Function({
      Value<int> id,
      required String name,
      Value<String> itemsJson,
      required DateTime updatedAt,
    });
typedef $$MediaPlaylistsTableUpdateCompanionBuilder =
    MediaPlaylistsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> itemsJson,
      Value<DateTime> updatedAt,
    });

class $$MediaPlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaPlaylistsTable> {
  $$MediaPlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaPlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaPlaylistsTable> {
  $$MediaPlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaPlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaPlaylistsTable> {
  $$MediaPlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MediaPlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaPlaylistsTable,
          MediaPlaylist,
          $$MediaPlaylistsTableFilterComposer,
          $$MediaPlaylistsTableOrderingComposer,
          $$MediaPlaylistsTableAnnotationComposer,
          $$MediaPlaylistsTableCreateCompanionBuilder,
          $$MediaPlaylistsTableUpdateCompanionBuilder,
          (
            MediaPlaylist,
            BaseReferences<_$AppDatabase, $MediaPlaylistsTable, MediaPlaylist>,
          ),
          MediaPlaylist,
          PrefetchHooks Function()
        > {
  $$MediaPlaylistsTableTableManager(
    _$AppDatabase db,
    $MediaPlaylistsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaPlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaPlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaPlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => MediaPlaylistsCompanion(
                id: id,
                name: name,
                itemsJson: itemsJson,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> itemsJson = const Value.absent(),
                required DateTime updatedAt,
              }) => MediaPlaylistsCompanion.insert(
                id: id,
                name: name,
                itemsJson: itemsJson,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaPlaylistsTable, MediaPlaylist>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MediaPlaylistsTable,
                    MediaPlaylist
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaPlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaPlaylistsTable,
      MediaPlaylist,
      $$MediaPlaylistsTableFilterComposer,
      $$MediaPlaylistsTableOrderingComposer,
      $$MediaPlaylistsTableAnnotationComposer,
      $$MediaPlaylistsTableCreateCompanionBuilder,
      $$MediaPlaylistsTableUpdateCompanionBuilder,
      (
        MediaPlaylist,
        BaseReferences<_$AppDatabase, $MediaPlaylistsTable, MediaPlaylist>,
      ),
      MediaPlaylist,
      PrefetchHooks Function()
    >;
typedef $$MediaPlaybackStatesTableCreateCompanionBuilder =
    MediaPlaybackStatesCompanion Function({
      required String uri,
      required String title,
      Value<int> positionMs,
      Value<int> durationMs,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$MediaPlaybackStatesTableUpdateCompanionBuilder =
    MediaPlaybackStatesCompanion Function({
      Value<String> uri,
      Value<String> title,
      Value<int> positionMs,
      Value<int> durationMs,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$MediaPlaybackStatesTableFilterComposer
    extends Composer<_$AppDatabase, $MediaPlaybackStatesTable> {
  $$MediaPlaybackStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaPlaybackStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaPlaybackStatesTable> {
  $$MediaPlaybackStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaPlaybackStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaPlaybackStatesTable> {
  $$MediaPlaybackStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MediaPlaybackStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaPlaybackStatesTable,
          MediaPlaybackState,
          $$MediaPlaybackStatesTableFilterComposer,
          $$MediaPlaybackStatesTableOrderingComposer,
          $$MediaPlaybackStatesTableAnnotationComposer,
          $$MediaPlaybackStatesTableCreateCompanionBuilder,
          $$MediaPlaybackStatesTableUpdateCompanionBuilder,
          (
            MediaPlaybackState,
            BaseReferences<
              _$AppDatabase,
              $MediaPlaybackStatesTable,
              MediaPlaybackState
            >,
          ),
          MediaPlaybackState,
          PrefetchHooks Function()
        > {
  $$MediaPlaybackStatesTableTableManager(
    _$AppDatabase db,
    $MediaPlaybackStatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaPlaybackStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaPlaybackStatesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MediaPlaybackStatesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> uri = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaPlaybackStatesCompanion(
                uri: uri,
                title: title,
                positionMs: positionMs,
                durationMs: durationMs,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String uri,
                required String title,
                Value<int> positionMs = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MediaPlaybackStatesCompanion.insert(
                uri: uri,
                title: title,
                positionMs: positionMs,
                durationMs: durationMs,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaPlaybackStatesTable, MediaPlaybackState>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $MediaPlaybackStatesTable,
                    MediaPlaybackState
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaPlaybackStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaPlaybackStatesTable,
      MediaPlaybackState,
      $$MediaPlaybackStatesTableFilterComposer,
      $$MediaPlaybackStatesTableOrderingComposer,
      $$MediaPlaybackStatesTableAnnotationComposer,
      $$MediaPlaybackStatesTableCreateCompanionBuilder,
      $$MediaPlaybackStatesTableUpdateCompanionBuilder,
      (
        MediaPlaybackState,
        BaseReferences<
          _$AppDatabase,
          $MediaPlaybackStatesTable,
          MediaPlaybackState
        >,
      ),
      MediaPlaybackState,
      PrefetchHooks Function()
    >;
typedef $$CommunicationShortcutsTableCreateCompanionBuilder =
    CommunicationShortcutsCompanion Function({
      Value<int> id,
      required String label,
      required String actionType,
      required String target,
      Value<String?> packageName,
      required DateTime createdAt,
    });
typedef $$CommunicationShortcutsTableUpdateCompanionBuilder =
    CommunicationShortcutsCompanion Function({
      Value<int> id,
      Value<String> label,
      Value<String> actionType,
      Value<String> target,
      Value<String?> packageName,
      Value<DateTime> createdAt,
    });

class $$CommunicationShortcutsTableFilterComposer
    extends Composer<_$AppDatabase, $CommunicationShortcutsTable> {
  $$CommunicationShortcutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CommunicationShortcutsTableOrderingComposer
    extends Composer<_$AppDatabase, $CommunicationShortcutsTable> {
  $$CommunicationShortcutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get target => $composableBuilder(
    column: $table.target,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CommunicationShortcutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CommunicationShortcutsTable> {
  $$CommunicationShortcutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get target =>
      $composableBuilder(column: $table.target, builder: (column) => column);

  GeneratedColumn<String> get packageName => $composableBuilder(
    column: $table.packageName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$CommunicationShortcutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CommunicationShortcutsTable,
          CommunicationShortcut,
          $$CommunicationShortcutsTableFilterComposer,
          $$CommunicationShortcutsTableOrderingComposer,
          $$CommunicationShortcutsTableAnnotationComposer,
          $$CommunicationShortcutsTableCreateCompanionBuilder,
          $$CommunicationShortcutsTableUpdateCompanionBuilder,
          (
            CommunicationShortcut,
            BaseReferences<
              _$AppDatabase,
              $CommunicationShortcutsTable,
              CommunicationShortcut
            >,
          ),
          CommunicationShortcut,
          PrefetchHooks Function()
        > {
  $$CommunicationShortcutsTableTableManager(
    _$AppDatabase db,
    $CommunicationShortcutsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CommunicationShortcutsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CommunicationShortcutsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CommunicationShortcutsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> actionType = const Value.absent(),
                Value<String> target = const Value.absent(),
                Value<String?> packageName = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CommunicationShortcutsCompanion(
                id: id,
                label: label,
                actionType: actionType,
                target: target,
                packageName: packageName,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String label,
                required String actionType,
                required String target,
                Value<String?> packageName = const Value.absent(),
                required DateTime createdAt,
              }) => CommunicationShortcutsCompanion.insert(
                id: id,
                label: label,
                actionType: actionType,
                target: target,
                packageName: packageName,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CommunicationShortcutsTable,
                    CommunicationShortcut
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CommunicationShortcutsTable,
                    CommunicationShortcut
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CommunicationShortcutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CommunicationShortcutsTable,
      CommunicationShortcut,
      $$CommunicationShortcutsTableFilterComposer,
      $$CommunicationShortcutsTableOrderingComposer,
      $$CommunicationShortcutsTableAnnotationComposer,
      $$CommunicationShortcutsTableCreateCompanionBuilder,
      $$CommunicationShortcutsTableUpdateCompanionBuilder,
      (
        CommunicationShortcut,
        BaseReferences<
          _$AppDatabase,
          $CommunicationShortcutsTable,
          CommunicationShortcut
        >,
      ),
      CommunicationShortcut,
      PrefetchHooks Function()
    >;
typedef $$ConverterRecordsTableCreateCompanionBuilder =
    ConverterRecordsCompanion Function({
      Value<int> id,
      required String category,
      required String fromUnit,
      required String toUnit,
      required double inputValue,
      required double outputValue,
      Value<bool> isFavorite,
      required DateTime createdAt,
    });
typedef $$ConverterRecordsTableUpdateCompanionBuilder =
    ConverterRecordsCompanion Function({
      Value<int> id,
      Value<String> category,
      Value<String> fromUnit,
      Value<String> toUnit,
      Value<double> inputValue,
      Value<double> outputValue,
      Value<bool> isFavorite,
      Value<DateTime> createdAt,
    });

class $$ConverterRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $ConverterRecordsTable> {
  $$ConverterRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fromUnit => $composableBuilder(
    column: $table.fromUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get toUnit => $composableBuilder(
    column: $table.toUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get inputValue => $composableBuilder(
    column: $table.inputValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get outputValue => $composableBuilder(
    column: $table.outputValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConverterRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConverterRecordsTable> {
  $$ConverterRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromUnit => $composableBuilder(
    column: $table.fromUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toUnit => $composableBuilder(
    column: $table.toUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get inputValue => $composableBuilder(
    column: $table.inputValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get outputValue => $composableBuilder(
    column: $table.outputValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConverterRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConverterRecordsTable> {
  $$ConverterRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get fromUnit =>
      $composableBuilder(column: $table.fromUnit, builder: (column) => column);

  GeneratedColumn<String> get toUnit =>
      $composableBuilder(column: $table.toUnit, builder: (column) => column);

  GeneratedColumn<double> get inputValue => $composableBuilder(
    column: $table.inputValue,
    builder: (column) => column,
  );

  GeneratedColumn<double> get outputValue => $composableBuilder(
    column: $table.outputValue,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ConverterRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConverterRecordsTable,
          ConverterRecord,
          $$ConverterRecordsTableFilterComposer,
          $$ConverterRecordsTableOrderingComposer,
          $$ConverterRecordsTableAnnotationComposer,
          $$ConverterRecordsTableCreateCompanionBuilder,
          $$ConverterRecordsTableUpdateCompanionBuilder,
          (
            ConverterRecord,
            BaseReferences<
              _$AppDatabase,
              $ConverterRecordsTable,
              ConverterRecord
            >,
          ),
          ConverterRecord,
          PrefetchHooks Function()
        > {
  $$ConverterRecordsTableTableManager(
    _$AppDatabase db,
    $ConverterRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConverterRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConverterRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConverterRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> fromUnit = const Value.absent(),
                Value<String> toUnit = const Value.absent(),
                Value<double> inputValue = const Value.absent(),
                Value<double> outputValue = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => ConverterRecordsCompanion(
                id: id,
                category: category,
                fromUnit: fromUnit,
                toUnit: toUnit,
                inputValue: inputValue,
                outputValue: outputValue,
                isFavorite: isFavorite,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String category,
                required String fromUnit,
                required String toUnit,
                required double inputValue,
                required double outputValue,
                Value<bool> isFavorite = const Value.absent(),
                required DateTime createdAt,
              }) => ConverterRecordsCompanion.insert(
                id: id,
                category: category,
                fromUnit: fromUnit,
                toUnit: toUnit,
                inputValue: inputValue,
                outputValue: outputValue,
                isFavorite: isFavorite,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConverterRecordsTable, ConverterRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ConverterRecordsTable,
                    ConverterRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConverterRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConverterRecordsTable,
      ConverterRecord,
      $$ConverterRecordsTableFilterComposer,
      $$ConverterRecordsTableOrderingComposer,
      $$ConverterRecordsTableAnnotationComposer,
      $$ConverterRecordsTableCreateCompanionBuilder,
      $$ConverterRecordsTableUpdateCompanionBuilder,
      (
        ConverterRecord,
        BaseReferences<_$AppDatabase, $ConverterRecordsTable, ConverterRecord>,
      ),
      ConverterRecord,
      PrefetchHooks Function()
    >;
typedef $$PdfLibraryItemsTableCreateCompanionBuilder =
    PdfLibraryItemsCompanion Function({
      required String path,
      required String name,
      required String folder,
      required int sizeBytes,
      required DateTime modifiedAt,
      Value<int?> pageCount,
      Value<String?> thumbnailPath,
      Value<bool> isStarred,
      Value<int> lastPage,
      Value<DateTime?> lastOpenedAt,
      required DateTime indexedAt,
      Value<int> rowid,
    });
typedef $$PdfLibraryItemsTableUpdateCompanionBuilder =
    PdfLibraryItemsCompanion Function({
      Value<String> path,
      Value<String> name,
      Value<String> folder,
      Value<int> sizeBytes,
      Value<DateTime> modifiedAt,
      Value<int?> pageCount,
      Value<String?> thumbnailPath,
      Value<bool> isStarred,
      Value<int> lastPage,
      Value<DateTime?> lastOpenedAt,
      Value<DateTime> indexedAt,
      Value<int> rowid,
    });

class $$PdfLibraryItemsTableFilterComposer
    extends Composer<_$AppDatabase, $PdfLibraryItemsTable> {
  $$PdfLibraryItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isStarred => $composableBuilder(
    column: $table.isStarred,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastPage => $composableBuilder(
    column: $table.lastPage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PdfLibraryItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $PdfLibraryItemsTable> {
  $$PdfLibraryItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folder => $composableBuilder(
    column: $table.folder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isStarred => $composableBuilder(
    column: $table.isStarred,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPage => $composableBuilder(
    column: $table.lastPage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PdfLibraryItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PdfLibraryItemsTable> {
  $$PdfLibraryItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get folder =>
      $composableBuilder(column: $table.folder, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isStarred =>
      $composableBuilder(column: $table.isStarred, builder: (column) => column);

  GeneratedColumn<int> get lastPage =>
      $composableBuilder(column: $table.lastPage, builder: (column) => column);

  GeneratedColumn<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => column);
}

class $$PdfLibraryItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PdfLibraryItemsTable,
          PdfLibraryItem,
          $$PdfLibraryItemsTableFilterComposer,
          $$PdfLibraryItemsTableOrderingComposer,
          $$PdfLibraryItemsTableAnnotationComposer,
          $$PdfLibraryItemsTableCreateCompanionBuilder,
          $$PdfLibraryItemsTableUpdateCompanionBuilder,
          (
            PdfLibraryItem,
            BaseReferences<
              _$AppDatabase,
              $PdfLibraryItemsTable,
              PdfLibraryItem
            >,
          ),
          PdfLibraryItem,
          PrefetchHooks Function()
        > {
  $$PdfLibraryItemsTableTableManager(
    _$AppDatabase db,
    $PdfLibraryItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PdfLibraryItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PdfLibraryItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PdfLibraryItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> path = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> folder = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<DateTime> modifiedAt = const Value.absent(),
                Value<int?> pageCount = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<bool> isStarred = const Value.absent(),
                Value<int> lastPage = const Value.absent(),
                Value<DateTime?> lastOpenedAt = const Value.absent(),
                Value<DateTime> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PdfLibraryItemsCompanion(
                path: path,
                name: name,
                folder: folder,
                sizeBytes: sizeBytes,
                modifiedAt: modifiedAt,
                pageCount: pageCount,
                thumbnailPath: thumbnailPath,
                isStarred: isStarred,
                lastPage: lastPage,
                lastOpenedAt: lastOpenedAt,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String path,
                required String name,
                required String folder,
                required int sizeBytes,
                required DateTime modifiedAt,
                Value<int?> pageCount = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<bool> isStarred = const Value.absent(),
                Value<int> lastPage = const Value.absent(),
                Value<DateTime?> lastOpenedAt = const Value.absent(),
                required DateTime indexedAt,
                Value<int> rowid = const Value.absent(),
              }) => PdfLibraryItemsCompanion.insert(
                path: path,
                name: name,
                folder: folder,
                sizeBytes: sizeBytes,
                modifiedAt: modifiedAt,
                pageCount: pageCount,
                thumbnailPath: thumbnailPath,
                isStarred: isStarred,
                lastPage: lastPage,
                lastOpenedAt: lastOpenedAt,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PdfLibraryItemsTable, PdfLibraryItem>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PdfLibraryItemsTable,
                    PdfLibraryItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PdfLibraryItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PdfLibraryItemsTable,
      PdfLibraryItem,
      $$PdfLibraryItemsTableFilterComposer,
      $$PdfLibraryItemsTableOrderingComposer,
      $$PdfLibraryItemsTableAnnotationComposer,
      $$PdfLibraryItemsTableCreateCompanionBuilder,
      $$PdfLibraryItemsTableUpdateCompanionBuilder,
      (
        PdfLibraryItem,
        BaseReferences<_$AppDatabase, $PdfLibraryItemsTable, PdfLibraryItem>,
      ),
      PdfLibraryItem,
      PrefetchHooks Function()
    >;
typedef $$MediaLibraryItemsTableCreateCompanionBuilder =
    MediaLibraryItemsCompanion Function({
      required String uri,
      required String path,
      required String kind,
      required String title,
      Value<String> artist,
      Value<String> album,
      Value<String> albumId,
      Value<String> folderId,
      Value<String> folderName,
      Value<int> durationMs,
      Value<int> sizeBytes,
      Value<int> width,
      Value<int> height,
      Value<int> trackNumber,
      Value<bool> isFavorite,
      required DateTime modifiedAt,
      required DateTime indexedAt,
      Value<int> rowid,
    });
typedef $$MediaLibraryItemsTableUpdateCompanionBuilder =
    MediaLibraryItemsCompanion Function({
      Value<String> uri,
      Value<String> path,
      Value<String> kind,
      Value<String> title,
      Value<String> artist,
      Value<String> album,
      Value<String> albumId,
      Value<String> folderId,
      Value<String> folderName,
      Value<int> durationMs,
      Value<int> sizeBytes,
      Value<int> width,
      Value<int> height,
      Value<int> trackNumber,
      Value<bool> isFavorite,
      Value<DateTime> modifiedAt,
      Value<DateTime> indexedAt,
      Value<int> rowid,
    });

class $$MediaLibraryItemsTableFilterComposer
    extends Composer<_$AppDatabase, $MediaLibraryItemsTable> {
  $$MediaLibraryItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get folderName => $composableBuilder(
    column: $table.folderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MediaLibraryItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $MediaLibraryItemsTable> {
  $$MediaLibraryItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uri => $composableBuilder(
    column: $table.uri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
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

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderId => $composableBuilder(
    column: $table.folderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get folderName => $composableBuilder(
    column: $table.folderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaLibraryItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MediaLibraryItemsTable> {
  $$MediaLibraryItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uri =>
      $composableBuilder(column: $table.uri, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get album =>
      $composableBuilder(column: $table.album, builder: (column) => column);

  GeneratedColumn<String> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<String> get folderId =>
      $composableBuilder(column: $table.folderId, builder: (column) => column);

  GeneratedColumn<String> get folderName => $composableBuilder(
    column: $table.folderName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get modifiedAt => $composableBuilder(
    column: $table.modifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => column);
}

class $$MediaLibraryItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MediaLibraryItemsTable,
          MediaLibraryItem,
          $$MediaLibraryItemsTableFilterComposer,
          $$MediaLibraryItemsTableOrderingComposer,
          $$MediaLibraryItemsTableAnnotationComposer,
          $$MediaLibraryItemsTableCreateCompanionBuilder,
          $$MediaLibraryItemsTableUpdateCompanionBuilder,
          (
            MediaLibraryItem,
            BaseReferences<
              _$AppDatabase,
              $MediaLibraryItemsTable,
              MediaLibraryItem
            >,
          ),
          MediaLibraryItem,
          PrefetchHooks Function()
        > {
  $$MediaLibraryItemsTableTableManager(
    _$AppDatabase db,
    $MediaLibraryItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaLibraryItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaLibraryItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaLibraryItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> uri = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> artist = const Value.absent(),
                Value<String> album = const Value.absent(),
                Value<String> albumId = const Value.absent(),
                Value<String> folderId = const Value.absent(),
                Value<String> folderName = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<int> trackNumber = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime> modifiedAt = const Value.absent(),
                Value<DateTime> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaLibraryItemsCompanion(
                uri: uri,
                path: path,
                kind: kind,
                title: title,
                artist: artist,
                album: album,
                albumId: albumId,
                folderId: folderId,
                folderName: folderName,
                durationMs: durationMs,
                sizeBytes: sizeBytes,
                width: width,
                height: height,
                trackNumber: trackNumber,
                isFavorite: isFavorite,
                modifiedAt: modifiedAt,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String uri,
                required String path,
                required String kind,
                required String title,
                Value<String> artist = const Value.absent(),
                Value<String> album = const Value.absent(),
                Value<String> albumId = const Value.absent(),
                Value<String> folderId = const Value.absent(),
                Value<String> folderName = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<int> trackNumber = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                required DateTime modifiedAt,
                required DateTime indexedAt,
                Value<int> rowid = const Value.absent(),
              }) => MediaLibraryItemsCompanion.insert(
                uri: uri,
                path: path,
                kind: kind,
                title: title,
                artist: artist,
                album: album,
                albumId: albumId,
                folderId: folderId,
                folderName: folderName,
                durationMs: durationMs,
                sizeBytes: sizeBytes,
                width: width,
                height: height,
                trackNumber: trackNumber,
                isFavorite: isFavorite,
                modifiedAt: modifiedAt,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaLibraryItemsTable, MediaLibraryItem>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MediaLibraryItemsTable,
                    MediaLibraryItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MediaLibraryItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MediaLibraryItemsTable,
      MediaLibraryItem,
      $$MediaLibraryItemsTableFilterComposer,
      $$MediaLibraryItemsTableOrderingComposer,
      $$MediaLibraryItemsTableAnnotationComposer,
      $$MediaLibraryItemsTableCreateCompanionBuilder,
      $$MediaLibraryItemsTableUpdateCompanionBuilder,
      (
        MediaLibraryItem,
        BaseReferences<
          _$AppDatabase,
          $MediaLibraryItemsTable,
          MediaLibraryItem
        >,
      ),
      MediaLibraryItem,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DashboardModulesTableTableManager get dashboardModules =>
      $$DashboardModulesTableTableManager(_db, _db.dashboardModules);
  $$ActivityLogsTableTableManager get activityLogs =>
      $$ActivityLogsTableTableManager(_db, _db.activityLogs);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$InstalledMiniAppsTableTableManager get installedMiniApps =>
      $$InstalledMiniAppsTableTableManager(_db, _db.installedMiniApps);
  $$MiniAppStorageTableTableManager get miniAppStorage =>
      $$MiniAppStorageTableTableManager(_db, _db.miniAppStorage);
  $$MiniAppPermissionsTableTableManager get miniAppPermissions =>
      $$MiniAppPermissionsTableTableManager(_db, _db.miniAppPermissions);
  $$MiniAppPermissionGrantsTableTableManager get miniAppPermissionGrants =>
      $$MiniAppPermissionGrantsTableTableManager(
        _db,
        _db.miniAppPermissionGrants,
      );
  $$MiniAppInstallLogsTableTableManager get miniAppInstallLogs =>
      $$MiniAppInstallLogsTableTableManager(_db, _db.miniAppInstallLogs);
  $$MiniAppRecentsTableTableManager get miniAppRecents =>
      $$MiniAppRecentsTableTableManager(_db, _db.miniAppRecents);
  $$MiniAppCssOverridesTableTableManager get miniAppCssOverrides =>
      $$MiniAppCssOverridesTableTableManager(_db, _db.miniAppCssOverrides);
  $$RegistryCacheEntriesTableTableManager get registryCacheEntries =>
      $$RegistryCacheEntriesTableTableManager(_db, _db.registryCacheEntries);
  $$NotificationEntriesTableTableManager get notificationEntries =>
      $$NotificationEntriesTableTableManager(_db, _db.notificationEntries);
  $$NoteEntriesTableTableManager get noteEntries =>
      $$NoteEntriesTableTableManager(_db, _db.noteEntries);
  $$CalendarEventsTableTableManager get calendarEvents =>
      $$CalendarEventsTableTableManager(_db, _db.calendarEvents);
  $$CalendarHistoryTableTableManager get calendarHistory =>
      $$CalendarHistoryTableTableManager(_db, _db.calendarHistory);
  $$CalendarBookmarksTableTableManager get calendarBookmarks =>
      $$CalendarBookmarksTableTableManager(_db, _db.calendarBookmarks);
  $$ExpenseEntriesTableTableManager get expenseEntries =>
      $$ExpenseEntriesTableTableManager(_db, _db.expenseEntries);
  $$BrowserBookmarksTableTableManager get browserBookmarks =>
      $$BrowserBookmarksTableTableManager(_db, _db.browserBookmarks);
  $$BrowserHistoryTableTableManager get browserHistory =>
      $$BrowserHistoryTableTableManager(_db, _db.browserHistory);
  $$MapBookmarksTableTableManager get mapBookmarks =>
      $$MapBookmarksTableTableManager(_db, _db.mapBookmarks);
  $$AiProvidersTableTableManager get aiProviders =>
      $$AiProvidersTableTableManager(_db, _db.aiProviders);
  $$LocalAiModelsTableTableManager get localAiModels =>
      $$LocalAiModelsTableTableManager(_db, _db.localAiModels);
  $$MediaPlaylistsTableTableManager get mediaPlaylists =>
      $$MediaPlaylistsTableTableManager(_db, _db.mediaPlaylists);
  $$MediaPlaybackStatesTableTableManager get mediaPlaybackStates =>
      $$MediaPlaybackStatesTableTableManager(_db, _db.mediaPlaybackStates);
  $$CommunicationShortcutsTableTableManager get communicationShortcuts =>
      $$CommunicationShortcutsTableTableManager(
        _db,
        _db.communicationShortcuts,
      );
  $$ConverterRecordsTableTableManager get converterRecords =>
      $$ConverterRecordsTableTableManager(_db, _db.converterRecords);
  $$PdfLibraryItemsTableTableManager get pdfLibraryItems =>
      $$PdfLibraryItemsTableTableManager(_db, _db.pdfLibraryItems);
  $$MediaLibraryItemsTableTableManager get mediaLibraryItems =>
      $$MediaLibraryItemsTableTableManager(_db, _db.mediaLibraryItems);
}
