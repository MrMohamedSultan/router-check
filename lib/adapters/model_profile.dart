/// A model profile is a plain data description of one router family's web UI:
/// which pages to open, which form fields to post and how to read the device
/// list. Adding a model is a JSON edit, not a code change.
class ModelProfile {
  ModelProfile({
    required this.id,
    required this.brand,
    required this.label,
    this.detectKeywords = const [],
    this.loginPaths = const ['/'],
    this.login,
    this.devices,
    this.block,
    this.wifi,
    this.notes,
  });

  final String id;
  final String brand;
  final String label;
  final List<String> detectKeywords;
  final List<String> loginPaths;
  final LoginSpec? login;
  final DeviceSpec? devices;
  final BlockSpec? block;
  final WifiSpec? wifi;
  final List<String>? notes;

  static ModelProfile fromJson(Map<String, dynamic> json) => ModelProfile(
        id: json['id'] as String,
        brand: json['brand'] as String? ?? '',
        label: json['label'] as String? ?? json['id'] as String,
        detectKeywords: (json['detect'] as List?)?.map((e) => '$e').toList() ?? const [],
        loginPaths: (json['loginPaths'] as List?)?.map((e) => '$e').toList() ?? const ['/'],
        login: json['login'] == null ? null : LoginSpec.fromJson(json['login'] as Map<String, dynamic>),
        devices: json['devices'] == null ? null : DeviceSpec.fromJson(json['devices'] as Map<String, dynamic>),
        block: json['block'] == null ? null : BlockSpec.fromJson(json['block'] as Map<String, dynamic>),
        wifi: json['wifi'] == null ? null : WifiSpec.fromJson(json['wifi'] as Map<String, dynamic>),
        notes: (json['notes'] as List?)?.map((e) => '$e').toList(),
      );
}

class LoginSpec {
  LoginSpec({
    required this.submitPath,
    this.method = 'form',
    this.userField = 'username',
    this.passField = 'password',
    this.passEncoding = 'plain',
    this.tokenField,
    this.tokenPattern,
    this.tokenPath,
    this.extraFields = const {},
    this.successMarkers = const [],
    this.failureMarkers = const [],
    this.refererPath,
  });

  final String submitPath;
  final String method; // form | basic | json
  final String userField;
  final String passField;
  final String passEncoding; // plain | sha256 | base64 | md5
  final String? tokenField;
  final String? tokenPattern;
  final String? tokenPath;
  final Map<String, String> extraFields;
  final List<String> successMarkers;
  final List<String> failureMarkers;
  final String? refererPath;

  static LoginSpec fromJson(Map<String, dynamic> j) => LoginSpec(
        submitPath: j['submitPath'] as String,
        method: j['method'] as String? ?? 'form',
        userField: j['userField'] as String? ?? 'username',
        passField: j['passField'] as String? ?? 'password',
        passEncoding: j['passEncoding'] as String? ?? 'plain',
        tokenField: j['tokenField'] as String?,
        tokenPattern: j['tokenPattern'] as String?,
        tokenPath: j['tokenPath'] as String?,
        extraFields: (j['extraFields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
        successMarkers: (j['successMarkers'] as List?)?.map((e) => '$e').toList() ?? const [],
        failureMarkers: (j['failureMarkers'] as List?)?.map((e) => '$e').toList() ?? const [],
        refererPath: j['refererPath'] as String?,
      );
}

class DeviceSpec {
  DeviceSpec({
    required this.path,
    this.parser = 'htmlTable',
    this.tableIndex = 0,
    this.columns = const {},
    this.jsArrayVar,
    this.jsRecordSize = 4,
    this.jsFieldOrder = const [],
    this.jsonListKey,
    this.jsonFields = const {},
    this.regexPattern,
    this.regexGroups = const {},
    this.blockedListPath,
    this.blockedMacPattern,
  });

  final String path;
  final String parser; // htmlTable | jsArray | json | regex
  final int tableIndex;
  final Map<String, int> columns;
  final String? jsArrayVar;
  final int jsRecordSize;
  final List<String> jsFieldOrder;
  final String? jsonListKey;
  final Map<String, String> jsonFields;
  final String? regexPattern;
  final Map<String, int> regexGroups;
  final String? blockedListPath;
  final String? blockedMacPattern;

  static DeviceSpec fromJson(Map<String, dynamic> j) => DeviceSpec(
        path: j['path'] as String,
        parser: j['parser'] as String? ?? 'htmlTable',
        tableIndex: (j['tableIndex'] as num?)?.toInt() ?? 0,
        columns: (j['columns'] as Map?)?.map((k, v) => MapEntry('$k', (v as num).toInt())) ?? const {},
        jsArrayVar: j['jsArrayVar'] as String?,
        jsRecordSize: (j['jsRecordSize'] as num?)?.toInt() ?? 4,
        jsFieldOrder: (j['jsFieldOrder'] as List?)?.map((e) => '$e').toList() ?? const [],
        jsonListKey: j['jsonListKey'] as String?,
        jsonFields: (j['jsonFields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
        regexPattern: j['regexPattern'] as String?,
        regexGroups: (j['regexGroups'] as Map?)?.map((k, v) => MapEntry('$k', (v as num).toInt())) ?? const {},
        blockedListPath: j['blockedListPath'] as String?,
        blockedMacPattern: j['blockedMacPattern'] as String?,
      );
}

class BlockSpec {
  BlockSpec({
    required this.mode,
    this.pagePath,
    this.submitPath,
    this.fields = const {},
    this.listPattern,
    this.listField,
    this.listSeparator = ';',
    this.blockPathTemplate,
    this.unblockPathTemplate,
    this.method = 'form',
  });

  final String mode; // macFilter | deviceAction
  final String? pagePath;
  final String? submitPath;
  final Map<String, String> fields;
  final String? listPattern;
  final String? listField;
  final String listSeparator;
  final String? blockPathTemplate;
  final String? unblockPathTemplate;
  final String method;

  static BlockSpec fromJson(Map<String, dynamic> j) => BlockSpec(
        mode: j['mode'] as String? ?? 'macFilter',
        pagePath: j['pagePath'] as String?,
        submitPath: j['submitPath'] as String?,
        fields: (j['fields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
        listPattern: j['listPattern'] as String?,
        listField: j['listField'] as String?,
        listSeparator: j['listSeparator'] as String? ?? ';',
        blockPathTemplate: j['blockPathTemplate'] as String?,
        unblockPathTemplate: j['unblockPathTemplate'] as String?,
        method: j['method'] as String? ?? 'form',
      );
}

class WifiSpec {
  WifiSpec({
    required this.getPath,
    required this.setPath,
    this.getPatterns = const {},
    this.setFields = const {},
    this.passEncoding = 'plain',
    this.extraFields = const {},
    this.hiddenValue = '1',
    this.visibleValue = '0',
  });

  final String getPath;
  final String setPath;
  final Map<String, String> getPatterns; // ssid / password / hidden -> regex with group 1
  final Map<String, String> setFields; // ssid / password / hidden -> form field name
  final String passEncoding;
  final Map<String, String> extraFields;
  final String hiddenValue;
  final String visibleValue;

  static WifiSpec fromJson(Map<String, dynamic> j) => WifiSpec(
        getPath: j['getPath'] as String,
        setPath: j['setPath'] as String,
        getPatterns: (j['getPatterns'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
        setFields: (j['setFields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
        passEncoding: j['passEncoding'] as String? ?? 'plain',
        extraFields: (j['extraFields'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? const {},
        hiddenValue: j['hiddenValue'] as String? ?? '1',
        visibleValue: j['visibleValue'] as String? ?? '0',
      );
}
